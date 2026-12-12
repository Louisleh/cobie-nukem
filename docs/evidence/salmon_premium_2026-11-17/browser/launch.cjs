const {chromium} = require('playwright-core');
const jpeg = require('jpeg-js');
const {gzipSync} = require('node:zlib');
const fs = require('node:fs/promises');
const path = require('node:path');
const {tmpdir} = require('node:os');

const [output, origin, device, pairs = '3'] = process.argv.slice(2);
const touch = device === 'tablet';
const size = touch ? {width: 1024, height: 768} : {width: 1280, height: 720};
const afterFieldMS = Number(process.env.COBIE_AFTER_FIELD_MS || 2100);
const pairOffset = Number(process.env.COBIE_PAIR_OFFSET || 0);

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
const diskCacheProbe = process.env.COBIE_PERSISTENT_CACHE === '1';
const traceEnabled = process.env.COBIE_SKIP_TRACE !== '1';
const profile = process.env.COBIE_INPUT || 'move';

const regions = touch ? {
  title: [.565,.582,.863,.613],
  titleBar: [.577,.615,.89,.628],
  menu: [.458,.174,.65,.214],
  doghouse: [.015,.152,.227,.195],
  selector: [.009,.131,.184,.157],
  start: [.869,.827,.984,.836],
  ammo: [.901,.818,.998,.862],
  armor: [.188,.818,.247,.858],
  movement: [.24,.395,.43,.54],
} : {
  title: [.565,.618,.863,.653],
  titleBar: [.577,.650,.89,.676],
  menu: [.458,.071,.65,.115],
  doghouse: [.015,.044,.227,.089],
  selector: [.009,.007,.184,.036],
  start: [.869,.941,.984,.951],
  ammo: [.89,.882,.985,.943],
  armor: [.303,.884,.368,.944],
  movement: [.13,.34,.315,.56],
};

function scan(img, rect, fn) {
  const [x,y,x2,y2] = rect;
  let count = 0;
  let total = 0;
  for (let row = Math.ceil(y * img.height); row < y2 * img.height; row++) {
    for (let col = Math.ceil(x * img.width); col < x2 * img.width; col++) {
      const index = (row * img.width + col) * 4;
      count += Number(fn(img.data[index], img.data[index + 1], img.data[index + 2]));
      total++;
    }
  }
  return count / total;
}

const gold = (r,g,b) => r > 87 && r > g * 1.14 && g > b * 1.39;
const cyan = (r,g,b) => b > 105 && b > r * 1.3 && g > r * 1.25;

function fingerprint(img, rect) {
  const [x,y,x2,y2] = rect;
  const values = [];
  for (let row = 0; row <= 17; row++) {
    for (let col = 0; col <= 24; col++) {
      const px = Math.floor((x + (x2 - x) * col / 24) * img.width);
      const py = Math.floor((y + (y2 - y) * row / 17) * img.height);
      const index = (py * img.width + px) * 4;
      values.push(img.data[index], img.data[index+1], img.data[index+2]);
    }
  }
  return values;
}

function delta(first, next) {
  return first.reduce((sum, v, i) => sum + Math.abs(v - next[i]), 0) / first.length;
}

async function run(browser, page, cdp, pair, phase) {
  const dir = path.join(output, `${device}-${pair}-${phase}`);
  await fs.mkdir(dir, {recursive: true});
  const report = {
    device, size, pair, phase, profile, chrome: browser.version(), origin,
    browserCacheMode: diskCacheProbe ? 'owned persistent profile, browser restarted for warm, 1GiB cap, fresh foreground tab' : 'isolated temporary context, warm same process',
    events: {}, frames: [], responses: [], networkExtras: [], requestHeaders: [], servedFromCache: [], console: [],
  };
  const saved = {};
  const bestScores = {};
  const names = ['title', 'menu', 'doghouse', 'selector', 'startEnabled', 'field'];
  const responseRegion = profile === 'shot' ? regions.ammo : regions.movement;
  let step = 0;
  const fieldFrames = [];
  let inputDone;
  let traceFinished = false;
  let traceStarted = false;
  let completed;
  const completedPromise = new Promise(resolve => { completed = resolve; });
  const shot = (x,y) => touch ? page.touchscreen.tap(x,y) : page.mouse.click(x,y);
  const selector = () => shot(touch ? 950 : 1188, touch ? 654 : 697);
  async function startShot() {
    if (touch) await shot(934, 428);
    else {
      await page.mouse.down();
      await page.mouse.up();
    }
  }
  async function movement() {
    if (touch) {
      const point = y => ({x:154, y, id:11, radiusX:2, radiusY:2, force:1});
      await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[point(515)]});
      await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[point(461)]});
      await sleep(600);
      await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
    } else {
      await page.keyboard.down('w');
      await sleep(600);
      await page.keyboard.up('w');
    }
  }

  async function recordTrace() {
    const bytes = await browser.stopTracing();
    await fs.writeFile(path.join(dir, 'chrome-trace.json.gz'), gzipSync(bytes));
    traceFinished = true;
  }

  function mark(name, metadata) {
    report.events[name] = {epoch: metadata, callbackEpoch: Date.now()};
    if (process.env.COBIE_DEBUG === '1') console.log(device, pair, phase, name, metadata);
  }

  const onFrame = event => {
    cdp.send('Page.screencastFrameAck', {sessionId:event.sessionId}).catch(()=>{});
    if (!report.events.goto || step >= 7) return;
    const bytes = Buffer.from(event.data, 'base64');
    const epoch = event.metadata.timestamp * 1000;
    if (epoch < report.events.goto.epoch) return;
    const img = jpeg.decode(bytes, {useTArray:true});
    const name = names[step];
    const f = {epoch, detector:name};
    report.frames.push(f);
    if (report.events.start && !report.events.field) {
      if (!saved['first-post-start']) saved['first-post-start'] = bytes;
    }
    if (step === 6) {
      if (epoch < report.events.field.epoch + 950) {
        fieldFrames.push({f, bytes, fingerprint: fingerprint(img, responseRegion)});
      }
      return;
    }

    f.score = name === 'startEnabled'
      ? scan(img, regions.start, (r,g,b) => r+g+b > 125)
      : scan(img, regions[name === 'field' ? 'ammo' : name], gold);
    if (name === 'title') f.titleBar = scan(img, regions.titleBar, (r,g,b) => r > 30 || g > 30 || b > 30);
    if (name === 'field') f.secondary = scan(img, regions.armor, cyan);
    if (f.score > (bestScores[name] ?? -1)) {
      bestScores[name] = f.score;
      saved['best-' + name] = bytes;
    }
    const threshold = {title: touch ? .021 : .045, menu:.095, doghouse:.085, selector:.065, startEnabled:.08, field:touch ? .013 : .024}[name];
    if (f.score < threshold || (name === 'title' && f.titleBar > .13) || (name === 'field' && f.secondary < .035)) {
      if (name === 'field') saved['last-pre-field'] = bytes;
      return;
    }
    saved[name] = bytes;
    mark(name, epoch);
    step++;
    if (name === 'title') void send('titleActivation', () => touch ? shot(760, 462) : page.keyboard.press('Enter'));
    if (name === 'menu') void send('menuActivation', () => touch ? shot(720, 209) : page.keyboard.press('Enter'));
    if (name === 'doghouse') void send('doghouseActivation', () => shot(touch ? 650 : 720, touch ? 401 : 385));
    if (name === 'startEnabled') void send('start', selector);
    if (name === 'field') {
      fieldFrames.push({f, bytes, fingerprint: fingerprint(img, responseRegion)});
      if (profile !== 'idle') inputDone = send('inputCommand', profile === 'shot' ? startShot : movement);
      completed();
    }
  };

  async function send(key, fn) {
    mark(key, Date.now());
    try { await fn(); }
    catch (error) { report.driverError = String(error); completed(); }
  }

  const onConsole = msg => report.console.push({epoch:Date.now(), type:msg.type(), text:msg.text()});
  const onFailed = request => report.console.push({epoch:Date.now(), type:'requestfailed', text:request.url() + ' ' + request.failure()?.errorText});
  const onPageError = error => report.console.push({epoch:Date.now(), type:'pageerror', text:String(error)});
  const onResponse = event => report.responses.push(event);
  const onResponseExtra = event => report.networkExtras.push(event);
  const onRequestExtra = event => report.requestHeaders.push({
    requestId:event.requestId,
    headers:Object.fromEntries(Object.entries(event.headers).filter(([key]) =>
      ['cache-control','if-none-match','if-modified-since','pragma','range'].includes(key.toLowerCase()))),
  });
  const onCached = event => report.servedFromCache.push(event.requestId);
  page.on('console', onConsole);
  page.on('pageerror', onPageError);
  page.on('requestfailed', onFailed);
  cdp.on('Network.responseReceived', onResponse);
  cdp.on('Network.responseReceivedExtraInfo', onResponseExtra);
  cdp.on('Network.requestWillBeSentExtraInfo', onRequestExtra);
  cdp.on('Network.requestServedFromCache', onCached);
  cdp.on('Page.screencastFrame', onFrame);
  try {
    await cdp.send('Network.enable');
    if (traceEnabled) {
      try {
        await browser.startTracing(page, {categories:['devtools.timeline','blink.user_timing','cc','gpu','v8','disabled-by-default-devtools.timeline.frame']});
        traceStarted = true;
      } catch (error) {
        report.traceError = String(error);
      }
    }
    await cdp.send('Page.startScreencast', {format:'jpeg', quality:78, maxWidth:640, maxHeight:480, everyNthFrame:1});
    mark('goto', Date.now());
    const nav = page.goto(origin + (touch ? '?touch=1' : ''), {waitUntil:'commit', timeout:45000})
      .catch(error => {report.driverError = String(error); completed();});
    let timeout;
    await Promise.race([completedPromise, new Promise(resolve => {
      timeout = setTimeout(() => {report.driverError = 'Timed out at ' + names[step]; resolve();}, Number(process.env.COBIE_NAV_TIMEOUT || 15000));
    })]);
    clearTimeout(timeout);
    await nav;
    if (report.events.field) {
      await sleep(afterFieldMS);
      await inputDone;
      mark('observationEnd', Date.now());
    }
  } finally {
    step = 7;
    await cdp.send('Page.stopScreencast').catch(() => {});

    report.browser = await page.evaluate(() => ({
      ...window.qa,
      navigation:performance.getEntriesByType('navigation').map(e => e.toJSON()),
      resources:performance.getEntriesByType('resource').map(e => e.toJSON()),
      devicePixelRatio, innerWidth, innerHeight,
      documentFocused: document.hasFocus(),
      visibility: document.visibilityState,
      activeElement: document.activeElement?.nodeName,
      pointerLocked: !!document.pointerLockElement,
      pointerCoarse: matchMedia('(pointer: coarse)').matches,
      renderer: (() => {
        const gl = document.getElementById('canvas')?.getContext('webgl2');
        const ext = gl?.getExtension('WEBGL_debug_renderer_info');
        return ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : null;
      })(),
    })).catch(error => ({error:String(error)}));
    if (fieldFrames.length) {
      const inputKind = profile === 'shot' ? 'pointerdown' : touch ? 'touchmove' : 'keydown';
      const earliest = (report.events.inputCommand?.epoch ?? report.events.field.epoch) - 2;
      const input = profile === 'idle' ? report.events.field :
        report.browser.inputs?.find(event => event.type === inputKind && event.trusted && event.epoch >= earliest);
      if (input) {
        const reference = fieldFrames.findLast(frame => frame.f.epoch <= input.epoch) ?? fieldFrames[0];
        saved['pre-input'] = reference.bytes;
        for (const frame of fieldFrames) {
          frame.f.responseDelta = delta(reference.fingerprint, frame.fingerprint);
        }
        const candidate = fieldFrames.find(frame => frame.f.epoch > input.epoch &&
          frame.f.responseDelta > (profile === 'shot' ? 3 : 10));
        if (candidate) {
          if (profile === 'idle') {
            report.events.idleDeltaCrossing = {epoch:candidate.f.epoch};
          } else {
            report.events.responseCandidate = {epoch:candidate.f.epoch, verifiedAfterTrustedEvent:true};
          }
          saved['response-candidate'] = candidate.bytes;
        }
        for (const ms of [100,250,500,800]) {
          const next = fieldFrames.find(frame => frame.f.epoch >= input.epoch + ms);
          if (next) saved['response-'+ms] = next.bytes;
        }
      }
    }
    if (report.events.field) await page.screenshot({path:path.join(dir, 'after.jpg'), type:'jpeg', quality:94, timeout:12000}).catch(error=>{report.screenshotError=String(error);});
    page.off('console',onConsole);
    page.off('pageerror',onPageError);
    page.off('requestfailed',onFailed);
    cdp.off('Network.responseReceived',onResponse);
    cdp.off('Network.responseReceivedExtraInfo',onResponseExtra);
    cdp.off('Network.requestWillBeSentExtraInfo',onRequestExtra);
    cdp.off('Network.requestServedFromCache',onCached);
    cdp.off('Page.screencastFrame',onFrame);
    await fs.writeFile(path.join(dir,'trial.json'),JSON.stringify(report,null,2)+'\n');
    if (traceStarted) {
      let timeout;
      try {
        await Promise.race([recordTrace(), new Promise((_,reject) => {
          timeout = setTimeout(() => reject(new Error('trace flush timeout')), 8000);
        })]);
      } catch (error) {
        report.traceError = String(error);
      } finally {
        clearTimeout(timeout);
      }
    }
    report.traceFinished = traceFinished;
    for (const [name, buffer] of Object.entries(saved)) await fs.writeFile(path.join(dir, name+'.jpg'), buffer);
    await fs.writeFile(path.join(dir,'trial.json'),JSON.stringify(report,null,2)+'\n');
    console.log(dir, report.driverError || Object.fromEntries(Object.entries(report.events).map(([key,event])=>[key,Math.round(event.epoch-report.events.goto.epoch)])));
  }
}

if (process.env.COBIE_CHECK) {
  for (const [key, r] of Object.entries(regions)) {
    const files = require('fs').readdirSync(process.env.COBIE_CHECK).filter(f=>f.endsWith('.jpg')&&(f.startsWith(device+'-')||process.env.COBIE_CHECK_ALL==='1'));
    console.log(key, files.map(f=>[f,scan(jpeg.decode(require('fs').readFileSync(path.join(process.env.COBIE_CHECK,f))),r,key==='armor'?cyan:key==='start'?(r,g,b)=>r+g+b>125:key==='titleBar'?(r,g,b)=>r>30||g>30||b>30:gold)]));
  }
  process.exit(0);
}

const launchOptions = {
  executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  headless:true,
  args:['--no-first-run','--no-default-browser-check'],
};
const contextOptions = {viewport:size,screen:size,isMobile:touch,hasTouch:touch,deviceScaleFactor:1};

async function instrument(context, openForeground = false) {
  await context.addInitScript(() => {
    const report = window.qa = {timeOrigin:performance.timeOrigin, longTasks:[], raf:[], inputs:[]};
    new PerformanceObserver(list => report.longTasks.push(...list.getEntries().map(e=>e.toJSON()))).observe({entryTypes:['longtask']});
    for (const type of ['keydown','keyup','pointerlockchange','pointerlockerror','focus','blur','visibilitychange','pointerdown','pointerup','touchstart','touchmove','touchend']) {
      window.addEventListener(type, event => {
        report.inputs.push({type, trusted:event.isTrusted, key:event.key, epoch:performance.timeOrigin+event.timeStamp,x:event.clientX,y:event.clientY,lock:!!document.pointerLockElement,focused:document.hasFocus(),visibility:document.visibilityState,target:event.target?.nodeName,firstTouchX:event.touches?.[0]?.clientX,firstTouchY:event.touches?.[0]?.clientY});
      },true);
    }
    const frame = time => {report.raf.push(time); requestAnimationFrame(frame);};
    requestAnimationFrame(frame);
  });
  const existing = context.pages();
  const page = openForeground ? await context.newPage() : existing[0] ?? await context.newPage();
  if (openForeground) {
    await page.bringToFront();
    for (const startupPage of existing) await startupPage.close();
    await page.bringToFront();
  }
  return {page, cdp: await context.newCDPSession(page)};
}

async function freshAndRevisit(pair) {
  const browser = await chromium.launch(launchOptions);
  try {
    const context = await browser.newContext(contextOptions);
    const {page, cdp} = await instrument(context);
    await run(browser,page,cdp,pair,'cold');
    await run(browser,page,cdp,pair,'warm');
  } finally {
    await browser.close();
  }
}

async function persistentAndRestart(pair) {
  const dataPath = await fs.mkdtemp(path.join(tmpdir(), 'cobie-web-disk-cache-'));
  try {
    for (const phase of ['cold','warm']) {
      const context = await chromium.launchPersistentContext(dataPath, {
        ...launchOptions,
        ...contextOptions,
        args:[...launchOptions.args, '--disk-cache-size=1073741824', '--disk-cache-dir='+path.join(dataPath,'qa-cache')],
      });
      try {
        const {page, cdp} = await instrument(context, process.env.COBIE_PERSISTENT_INITIAL_TAB !== '1');
        await run(context.browser(),page,cdp,pair,phase);
      } finally {
        await context.close();
      }
    }
  } finally {
    await fs.rm(dataPath,{recursive:true,force:true});
  }
}

(async () => {
  for (let pair=1; pair<=Number(pairs); pair++) {
    await (diskCacheProbe ? persistentAndRestart : freshAndRevisit)(pair+pairOffset);
  }
})().catch(error => {console.error(error); process.exitCode=1;});

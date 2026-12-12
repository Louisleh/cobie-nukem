/* Optional packaged launcher smoke. Run with playwright-core and Chromium.
 * node tools/performance/test_web_landing.js builds/pages
 * Set COBIE_CHROME_PATH when using an existing Chrome executable.
 *
 * Exercise the exported status markup without starting WASM. Drive it through
 * partial download, native error, cancellation and completion at a nested URL.
 */
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { chromium } = require("playwright-core");

const pages = path.resolve(process.argv[2] || "builds/pages");
const mount = "http://127.0.0.1/games/cobie/";
const html = fs.readFileSync(path.join(pages, "play/index.html"), "utf8");
const body = html.match(/<body[^>]*>([\s\S]*?)<script/);
assert.ok(body && body[1].includes('id="status-progress"'), "expected Godot export status markup");

async function check(browser, width, height, touch) {
  const context = await browser.newContext({
    viewport: { width, height }, hasTouch: touch, isMobile: touch, reducedMotion: "reduce",
  });
  const page = await context.newPage();
  page.setDefaultTimeout(6000);
  const errors = [];
  const requests = [];
  page.on("pageerror", (error) => errors.push(error.message));
  await context.route("**/*", async (route) => {
    const url = route.request().url();
    if (url.startsWith(mount)) {
      const name = url.slice(mount.length).split("?")[0] || "index.html";
      requests.push(name);
      if (name === "play/") {
        const content = '<!doctype html><meta name="viewport" content="width=device-width"><body>' + body[1];
        return route.fulfill({ contentType: "text/html", body: content });
      }
      const file = path.resolve(pages, name);
      if (file.startsWith(pages + path.sep) && fs.existsSync(file)) {
        return route.fulfill({ path: file });
      }
    }
    errors.push("Unexpected request " + url);
    return route.abort();
  });

  const query = touch ? "?touch=1" : "";
  const activate = (selector) => touch ? page.tap(selector) : page.click(selector);
  await page.goto(mount + query);
  await page.evaluate(() => document.fonts.ready);
  assert.equal(await page.evaluate(() => crossOriginIsolated), false);
  assert.equal(await page.evaluate(() => document.documentElement.scrollWidth), width);
  assert.equal(await page.evaluate(() => document.documentElement.scrollHeight), height);
  assert.doesNotMatch(await page.locator("footer").textContent(), /__(BUILD_VERSION|GIT_REVISION)__/);
  assert.equal(await page.locator("#launch").evaluate((a) => a.href), mount + "play/" + query);
  for (const id of ["#launch", "#controls", "#radio"]) {
    const box = await page.locator(id).boundingBox();
    assert.ok(box && box.height >= 44 && box.width >= 44, id + " target");
  }
  assert.ok(!requests.some((name) => /^(play\/)|\.wav$|comeback|cobie-nukem-cover/.test(name)));
  await activate("#controls");
  await page.waitForSelector("#guide[open]");
  await page.keyboard.press("Escape");
  await page.waitForSelector("#guide", { state: "hidden" });
  await activate("#radio");
  await page.waitForSelector('#radio[aria-pressed="true"]');

  const frame = page.frameLocator("#pitch iframe");
  async function start() {
    await activate("#launch");
    await frame.locator("#canvas").waitFor({ state: "attached" });
    assert.equal(page.frames().length, 2);
    assert.equal(page.frames()[1].url(), mount + "play/" + query);
    assert.ok(await page.locator("#theme").evaluate((media) => media.paused));
    assert.equal(await page.locator("#progress").getAttribute("value"), null);
    await frame.locator("#status-progress").evaluate((bar) => { bar.max = 200; bar.value = 144; });
    await page.waitForFunction(() => document.querySelector("#meter").textContent === "72%");
  }

  await start();
  await activate("#cancel");
  assert.equal(await page.locator("iframe").count(), 0);
  await start();
  const notice = "This browser needs <WebGL>.";
  await page.locator("iframe").evaluate((el, text) => {
    el.contentDocument.getElementById("status-notice").textContent = text;
  }, notice);
  await page.waitForSelector("#pitch iframe", { state: "detached" });
  assert.equal(await page.locator("#hint").textContent(), notice);
  assert.equal(await page.locator("#direct").evaluate((a) => a.href), mount + "play/" + query);
  await activate("#cancel");

  await start();
  await frame.locator("#status").evaluate((status) => status.remove());
  await page.waitForSelector("#poster", { state: "hidden" });
  if (!touch) {
    await activate("#fullscreen");
    await page.waitForFunction(() => document.fullscreenElement === document.querySelector("iframe"));
    await page.evaluate(() => document.exitFullscreen());
  }
  await activate("#leave");
  await activate("#confirm .ticket");
  assert.equal(await page.locator("iframe").count(), 1);
  await activate("#leave");
  await activate("#end");
  await page.waitForSelector("#launch:focus");
  assert.equal(page.frames().length, 1);
  assert.deepEqual(errors, []);
  await context.close();
  console.log("PASS", width, height, touch ? "touch" : "desktop");
}

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.COBIE_CHROME_PATH });
  try {
    await check(browser, 1280, 720, false);
    await check(browser, 1024, 768, true);
    await check(browser, 844, 390, true);
    await check(browser, 390, 844, true);
    await check(browser, 320, 568, true);
  } finally {
    await browser.close();
  }
})().catch((error) => { console.error(error); process.exitCode = 1; });

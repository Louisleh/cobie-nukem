# Salmon Creek Web launch and level design

The local playable candidate is game revision `e1e98c63f0baa78aea926b5ba603c05e676b98fb`. In twelve Chrome launches, the largest main-thread task after the title became interactive fell from 414 ms to 161 ms. The largest observed gap between composited frames in the candidate was 150 ms. All twelve launches showed the field within 213 ms of the trusted Start action.

[Play the local Web build](http://127.0.0.1:8209/) · [Build and file hashes](../../../builds/SalmonCreek-Premium-e1e98c6/BUILD-RECEIPT.json) · [Launch measurements](launch.json)

## From the ready title to the field

Each row covers three independent pairs on an M4 MacBook Air running Chrome 157.0.8103.79 with the ANGLE Metal renderer. Desktop is 1280×720 with keyboard and mouse. Tablet is 1024×768 with simulated touch at device pixel ratio 1. Both packages were served over loopback. Values are milliseconds. Ranges show the full observed spread. The stall columns show the worst interval from the first interactive title through the first detected movement.

| Run | Previous Start to field | Candidate Start to field | Worst main task, previous → candidate | Worst candidate rAF gap | Worst candidate compositor gap | Candidate Start to visible movement | Movement input to visible response |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Desktop cold | 452–481 | 171–173 | 401 → 158 | 150.0 | 150.0 | 189–205 | 9–23 |
| Desktop warm | 404–422 | 139–154 | 375 → 136 | 133.4 | 133.3 | 170–172 | 5–16 |
| Tablet cold | 468–537 | 204–213 | 414 → 161 | 150.0 | 150.0 | 313–347 | 36–75 |
| Tablet warm | 472–477 | 188–209 | 362 → 154 | 150.0 | 150.0 | 288–343 | 44–75 |

The driver used the ordinary title, Doghouse, Mission Map and first enabled Start button. It pressed Start as soon as the control became available. It detected the field from two HUD regions and compared later compositor frames with the last frame preceding a trusted key or touch event. A held W or a dragged virtual stick produced visible movement. Browser Long Tasks, requestAnimationFrame, compositor frames, DOM input timestamps and network receipts are recorded independently. The visual response measurements include compositor sampling and screenshot detection.

The earlier package reached the interactive title in 2.96–3.08 s on a cold desktop. The candidate took 3.91–5.46 s across those three launches. Preparation runs once behind the loading title, before the prompt accepts input. The first cold desktop sample shared the host with source validation. The original same-session revisits retained the browser process and reloaded the page. Resource Timing showed the WASM and PCK transferred again in those sessions. The main results retain every scheduled sample. [Baseline traces](../../../outputs/salmon-premium-20261117/web/frozen-9c19f5e) · [Candidate traces and screen sequence](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/launch)

## Where the time went

- The earlier Web build constructed the first playable world after Start. Profiling exposed synchronous encounter dependencies, first-use shader compilation and a new render/physics world at the handoff.
- The title now stages Salmon Creek’s real static world, preloads the critical encounter resources and warms the opening weapon, weather, HUD/touch and material variants. Static colliders use zero masks while parked. Gameplay actors, input, progression and the run clock start on activation. Selecting a different mission discards the prepared level.
- The selector temporarily raises a low Web frame cap and restores the original value on exit. The prepared course enters without the old extra loading frames. Normal cold routing remains available when there is no staged scene. Replay retains immutable encounter resources during replacement and constructs fresh gameplay state.
- Fifty Mini Balls now share their mesh, felt material and pickup shape. A seven-run native construction probe changed the median from 801 to 306 microseconds for all 50 together. The browser launch improvements above measure the entire build.

## Playable checks

Four additional traced trials entered the field and used Fire immediately. OCR confirmed exactly one round spent, 15 → 14, on both cold and warm runs in both geometries. A separate real Chrome tab focus loss and recapture preserved ammunition. Three subsequent shots spent exactly three rounds. Escape and Resume kept nine rounds. Normal menu selection also reached Rain City’s waterfront objective. [First-shot images and OCR](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/first-shot/shot-receipts.json) · [Focus and input evidence](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/focus) · [Second mission](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/rain-city/functional.json)

A browser run reached the lab, earned its checkpoint and reloaded the page. Continue restored the collar, 43 health and 14 rounds. Restart restored 100 health and 100 armor while retaining the 14 rounds. Ordinary game inputs then completed the Walker encounter, Golden Ball claim, results and Play Again route. The results recorded 01:31 and a B grade. Play Again restored the 100-health, 15-round field start. One shot and forward movement worked on replay. The long-route driver's final trace flush timed out. Gameplay screenshots, input events, checkpoint and results receipts survived, as did the trace from before the page reload. The twelve short launch traces all completed. [Route and replay evidence](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/ordinary-continue-replay/functional.json)

### Returning to the shipped preview

A second test served the delivered files directly from the local Preview launcher. Each geometry ran in a new temporary, persistent Chrome profile with a 1 GiB disk-cache allowance. Chrome closed completely and reopened the same profile for its warm trial. Every warm trial served the JS, 39.5 MB WASM and 73.8 MB PCK from disk with zero transfer bytes.

| Run | Ready title | Start to field | Longest main task after ready | Movement input to visible response |
| --- | ---: | ---: | ---: | ---: |
| Desktop, empty profile | 5.10 s | 188 ms | 166 ms | 8 ms |
| Desktop, reopened profile | 3.45 s | 172 ms | 149 ms | 14 ms |
| Simulated tablet, empty profile | 4.16 s | 213 ms | 160 ms | 62 ms |
| Simulated tablet, reopened profile | 3.56 s | 197 ms | 142 ms | 38 ms |

The active combat trace ran separately on the integrated build. Its timings and the launch measurements above describe this MacBook Air and its local browser. [Persistent-profile receipts](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/persistent-preview/metrics.json)

The first persistent desktop test used the browser’s startup automation tab. Pointer lock raised `WrongDocumentError` there on both launches. A repeat in a newly created foreground tab recorded browser focus, trusted pointer lock and immediate 15 → 14 firing on both cold and reopened runs. Start to field was 167/165 ms, and Start to confirmed fire was 217/215 ms. The reopened trial again read both binaries from disk. [Foreground repeat and input receipts](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/persistent-foreground-fire/shot-receipts.json)

In 11 live simulated-touch combat bouts, the game registered 88 rounds over 67.233 seconds. Across 2,008 compositor intervals, p95 was 33.459 ms, p99 was 33.516 ms, and the maximum was 84.857 ms. The browser callback series peaked at 83.3 ms. All 11 bouts qualified. Every ordinary-combat interval met the 100 ms limit, and the compositor met the 34 ms p95 and 50 ms p99 gates in the implementation plan. [Combat trace and measurements](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/tablet-combat/combat-metrics.json) · [Full playthrough in pictures](../../../outputs/salmon-premium-20261117/web/actual-e1e98c6/ordinary-route.jpg)

## The field, lab and recovery in play

![Matched field and maintenance tunnel frames](field-and-tunnel.jpg)

![Lab disconnect and packaged Golden Ball recovery](lab-and-recovery.jpg)

The field and tunnel comparison uses matched Godot review cameras. The lab plates show the actual switch from the player's side approach. The two recovery images come from the delivered native pack. Full-resolution field, shed, tunnel and arena comparisons are available at [16:9](../../../outputs/salmon-premium-20261117/design/facility/before-after-1280x720.jpg) and [4:3](../../../outputs/salmon-premium-20261117/design/facility/before-after-1024x768.jpg). [Final packaged ridgeline and iris frames](../../../outputs/salmon-premium-20261117/design/packaged/README.md) · [4:3 relay states](../../../outputs/salmon-premium-20261117/design/lab-relay/lab-relay-1024x768.jpg)

### What changed along the route

- **Sports field.** A covered grandstand and cedar press box give the player a sideline to follow toward the shed. Three original foothill profiles and a band of fir crowns put the sports complex in a Pacific Northwest watershed. The backdrop costs one mesh surface and has no collision or shadows.
- **Shed and tunnels.** A cable rack and overhead beams carry the eye through the shed. A larger pump wheel, angled intake, discharge pipes and relief ribs distinguish the two tunnel routes. In the arena, a deeper truss and cable train frame the Walker.
- **Compliance lab.** The player can see a physical gap in the amber disconnect before use. Activating the actual override seats the green bridge and opens the existing gate. Reduced motion moves it directly to its endpoint. In-place Retry keeps an already engaged relay. A cold Continue at the previously saved lab entry restores the open circuit.
- **Recovery.** The Walker’s defeat drives three mechanical leaves under the Golden Ball. A 1.58-second original mono cue follows the worm gear, three catches and a bronze stop. The existing collapse still controls when the player can collect the ball. An interrupted collapse reseats the blades. Reduced motion reveals their final pose immediately.
- **Weapon response.** The selected weapon starts ready in the deployed player’s hands. A later weapon swap keeps its raise animation. Immediate first fire and click-to-recapture have separate checks.

The facility source retains 679 named Blender parts. The exported environment uses eight single-surface meshes, 22,380 triangles and 1,179,108 bytes, down from 1,196,872 bytes. The additional mountain model is 140,068 bytes with one surface and 2,256 triangles. The four-piece recovery mechanism is 139,552 bytes and 2,936 triangles. Its runtime visibility ends at 45 meters. Authorship, material sources and digests are in the [asset manifest](../../ASSET_MANIFEST.md).

## Qualification and reproduction

All 19 external fixtures passed against each delivered PCK. They covered staged ownership, first fire, the lab relay, Walker Retry and claim, collision, progression and input. [Per-platform fixture results](../../../outputs/salmon-premium-20261117/packed-tests/e1e98c63f0ba/summary.json)

The clean Godot 4.7 Compatibility source passed all 84 Godot test scripts in the release validator, content validation, architecture and asset provenance checks, and Web and universal macOS export. The delivered builds were exported from a separate clean checkout of the same revision. Their PCKs passed converted-resource checks. The bundled universal macOS executable booted through the stock entry point with an isolated profile. The staged native art captures used the exported Mac PCK and a separate observer. Dedicated profile shutdown completed with zero warnings or leaks. [Release log](../../../outputs/salmon-premium-20261117/logs/frozen-release-validation.log) · [Packaged art captures and logs](../../../outputs/salmon-premium-20261117/design/packaged/README.md)

The shipped Web PCK SHA-256 is `0cd6acf88881c195a92dab6e4addbc73a75bd537e66cc4443be4496193f4e78a`. The macOS PCK SHA-256 is `0cdb754c95309319df5feb381e2135c9cb3385127bfc4ac113c8d289011bdceb`. All nine files served from port 8209 matched the build receipt byte for byte. [HTTP verification](../../../outputs/salmon-premium-20261117/logs/shipped-loopback-identity.json)

Build the game from its frozen revision. Run the archived browser scripts from the checkout containing this report. The cold/warm harness uses Node with Playwright Core 1.65.1, jpeg-js 0.4.4 and the installed macOS Google Chrome. Set `NODE_PATH` to the directory containing those two modules. Serve the frozen Web folder on loopback. Use a fresh output folder for each run. The commands below take the repository directory as their working directory.

```sh
QA_EXPORTS=1 bash tools/release_validate.sh
qa="$PWD/docs/evidence/salmon_premium_2026-11-17/browser"
result="$(mktemp -d)"
node "$qa/launch.cjs" "$result" http://127.0.0.1:8209/ desktop 3
node "$qa/launch.cjs" "$result" http://127.0.0.1:8209/ tablet 3
python3 "$qa/summarize.py" "$result" --commit e1e98c6
```

The [browser driver](browser/launch.cjs) and [summary program](browser/summarize.py) are archived with this report. [Raw local artifacts](../../../outputs/salmon-premium-20261117) include each qualifying Chrome trace, compositor image sequence, build receipt, runnable harness, thermal snapshots, reference Blender captures and intermediate pilots. Hardware input comfort, physical iPad Safari, thermal performance on the target Mac mini and first-time player response to the art and sound still require device or player sessions. The next WCB-SC1 packet is the existing blind first-play cohort and physical-device gate.

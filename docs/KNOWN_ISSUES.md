# Known Issues

## Blue Hour • 0.12.0-alpha.1

Salmon Creek remains the reference mission. The other four maps are beta. Controller dispatch and mirrored touch tests use simulated input. A physical flight stick and gamepad, iPad, Safari, comfort, independent playthroughs, difficulty balance and long-session behaviour still need direct review.

Web play can stall on first entry or on the first appearance of a material. Local tests cannot predict network time. The lighting uses local reflection captures, and decorative models can simplify or disappear at a distance. The Mac preview uses a separate profile and local signing. It has no Developer ID signature or notarization.

The default gamepad bindings changed. Existing profiles keep their bindings, including any old conflict, until the player loads the built-in Gamepad profile or resets it. Automatic checkpoint cleanup leaves newer save schemas intact. A profile created by a later build can block saving progress in an older one.

The entries below refer to earlier builds unless explicitly marked otherwise.

## RC3 local feedback preparation — October 3

Browser first-entry and first-fire stalls remain unresolved; the input repair is not a performance fix.

RC3 includes cumulative reviewed a8 repairs plus the HUD mouse-routing fix; published RC2 still uses b0 gameplay. Exact candidate identity and checks belong in RELEASE_0_11_0_ALPHA1_RC3_EVIDENCE.md. No publication is claimed. Native normal-Quit, full-route, sustained performance, Safari, physical-device and human quality gates remain open. The original desktop pointer-lock WrongDocumentError cause remains unattributed; subsequent qualified foreground capture/firing checks passed. Keep Levels2–5 BETA and native packages local/unsigned.

This file distinguishes confirmed product limitations from unperformed validation. Update it for every release candidate; do not silently convert “not tested” into “passed.”

## WCB-SC1 local review hold — 2026-11-11

- Final local review source `7d20dc6` passes the corrected full release/export gate. Its separately exported **debug-template Mac** passes actual menu-to-game, input, death/retry, menu return and clean shutdown; Web passes desktop and simulated touch flow checks, with one autoplay warning and browser timing limitations retained. The release-template Mac archive remains held. `outputs/salmon-overnight-20261111/review.html` links the exact isolated launcher, receipts and final evidence. This is a local review candidate; the save incident below still blocks acceptance.
- **Save preservation failed during agent UI testing.** An initial packaged launch rejected an unsupported CLI option; subsequent UI attachment launched the app without its isolated-save environment. The older save reader rejected an existing version-7 campaign, then a collectible write overwrote it as version 6. Original bytes were not captured and have not been recovered. The test-generated file and an older version-5 backup are preserved under `outputs/salmon-overnight-20261111/rollback/`; the owner explicitly authorized restoring that older backup on November 12. Its exact 700 bytes (schema 5, completed Salmon Creek and Rain City) are now restored to the default campaign slot and byte-verified. See `older-backup-restoration.json`; the original version-7 data remains unrecovered. See `save-incident.json` and the buildout log. Do not describe this sprint as preserving all user saves.
- SaveManager now refuses writes when either the live file or backup has a future schema, before any file mutation. Tests verify exact live/backup/temp preservation. The local candidate launcher uses a separate `review-saves` directory. This prevents the reproduced overwrite path; it does not recover the lost version-7 data.
- The earlier `f9a9cbb` package is rejected: Godot resource conversion omitted packed-array values despite passing source tests. Explicit packed-array constructors, fresh conversion caches, and probes of both shipped PCKs repair this in `0b80c4d`.
- Earlier `0b80c4d` passed source/export and native flow checks but reported particle shader/RID and zero-reference RefCounted leaks at shutdown. Later repairs and template disposition are recorded below; exit 0 alone is not a clean pass.
- Follow-up `edc1d40` removes the reproduced threaded-loader object leaks through real main-thread warmup. Rendered focused tests and actual macOS title preflight are free of ObjectDB diagnostics. The remaining particle shader/RID diagnostic was isolated as described below. Cold resource loading can briefly stall preparation; one resource per frame is not a bound on recursive I/O time.
- Minimal particle-only reproduction isolates the remaining shader/RID diagnostic to the matching Godot 4.7 release template: inactive and active particles reproduce it even after explicit emitter/material destruction, a released WeakRef and 60 further frames. No-material control, the editor running the same PCK, and the matching debug template are clean. Evidence is under `logs/export-repair/particle-repro/`. The local Mac review build will use the matching debug template, explicitly labeled in its receipt; the release-template artifact is retained with a failed shutdown check. This is a local review workaround, not a claim that release cleanup was repaired.
- The original Blender facility kit, measured eight-direction Walker atlas, committed charge/recovery, bridge/shoulder guards and exactly-once reward flow are integrated. Regular enemies/portrait and geometric environments still have mixed visual styles; the Walker's reaction row remains front-only. Human visual approval, weapon feel, mix listening, humor, 12–20-minute first-play pacing and physical device checks remain open. The 75-second recorded scripted-input completion does not establish these judgments.

## October 2 feedback candidate gates

- Rain City remains `BETA`; Terminal Use, the complete ordinary mission/finale and human combat readability are unverified on the current candidate. Staged production contact/damage tests pass, but do not prove historical ordinary shots hit.
- The native menu-owned WAV/playback leak was reproduced in a staged short baseline and narrowly repaired. Clean candidate staged runs include a 520-second pause. The original damaged 46 HP long-history C5 warning remains historically unattributed; current exported normal-Quit checks and any remaining release blocker must be recorded separately.
- Native/Web strict retention, continuous opening/audio, current browser/native traces, Safari, physical iPad, flight stick, mix, comfort and default-difficulty fairness remain open. No readiness score or human acceptance is increased by preparing this feedback package.

## Local progression candidate gates

- Progress is an offline guest profile stored in native/Web user storage. There is intentionally no login, cloud sync, telemetry, account recovery, paid currency, advertising, daily streak, randomized reward, or social leaderboard.
- Portable `COBIE1` backup codes cover campaign progression but require the player to copy and retain the code. Private browsing, browser storage clearing, or device loss can otherwise remove progress.
- Mini Ball collections are authored only for Salmon Creek and Rain City in this pass. Mount Hood, Moon, and Ventura accurately display `COLLECTION COMING SOON`.
- Automated tests prove save migration, duplicate protection, payout arithmetic, purchases, equips, backup integrity, Off-Leash lifecycle, and responsive Doghouse layout. They do not establish human economy balance, collectible placement quality, replay motivation, touch comfort, or whether rewards feel sufficiently valuable.
- The first Off-Leash mode is a denser Salmon Creek remix. It is not yet a campaign-wide prestige system; additional missions/mutators remain future content.

## Five-mission candidate gates

- **Dark Side of Fetch** and **Pier Pressure** are complete automated-route public betas, not human-approved final missions. Each has five zones, five checkpoints, five secrets, six objectives, 28 regular enemy placements, difficulty pressure caps, a typed 1,000-HP modular boss, post-defeat Golden Ball gating, checkpoint restore, and campaign continuation. Original presentation-only Blender kits and manifested Moon/Ventura material libraries are integrated; bespoke hero animation, imported mission-specific audio, final zone-by-zone composition, human encounter tuning, and physical-iPad review remain open.
- Levels 2–5 intentionally display `BETA`. No automated route simulation, headless boss cycle, screenshot, or packaged-browser smoke test authorizes removing those labels.
- The five-mission campaign graph, startup transaction guard, save-v5 checkpoints, mission loadouts, pointer recovery, and replay/continue routes have automated coverage. Full human title-to-Level-5 continuity on target Mac and iPad remains required.
- Moon and Ventura currently ship in the main public bundle. The reusable mission-pack loader is a validated future packaging boundary, not a claim that optional content is downloaded on demand.
- Moon vacuum/decompression hazards and Ventura tide/surf hazards are bounded typed gameplay components. Their timing, spectacle, readability, and comfort require human review.
- The Lunar Ordinance Walker and Municipal Tidebreaker use the shared modular boss framework with mission-specific phase data and presentation. Bespoke final hero art and motion remain open.

## Archived `0.8.0-alpha.1-rc1` candidate gates

- Mount Hood Whiteout is an always-available public-development `BETA`, not a human-approved final mission. Its five-zone route, objectives, encounters, navigation, traction profiles, chairlift resets, Snowcat gating, saves/resources, and package eligibility have automated coverage. Physical iPad touch/thermal/audio, target-Mac pacing, final environmental art, enemy animation quality, boss fairness, mix, humor, and photosensitivity remain human gates.
- Rain City remains labelled `BETA`. This cycle does not remove the badge because target-Mac, Safari/Chrome full routes, physical-iPad completion, route pacing, Towmaster feel, final art/mix, humor, and photosensitivity approval remain open.
- Snow traction offers Full/Reduced/Off. Automated physics contracts do not substitute for human steering comfort, especially on twin sticks.
- Mount Hood uses original mesh-primary production-preview enemies and modular environments. Directional hero atlases and fully authored mission-specific audio are quality follow-ups; no automated test claims those subjective gates passed.

## Archived `0.7.0-alpha.1-rc5` Rain City human gates

- RC5 converts Rain City's authored Blender batches to manifested albedo/normal/packed-ORM runtime families and adds a presentation-only Mount Hood pilot. The complete release matrix and public byte-identity gate pass; automated import/material/identity contracts still do not constitute human art approval.

- RC5 retains the selector ownership fix so merely hovering or focusing another mission cannot replace a committed selection. Rain City is intentionally public and immediately playable under its `BETA` badge; only Mount Hood, Moon, and Ventura remain locked teasers. Automated, packaged-Chrome, live-Chrome, and byte-identity gates passed; physical iPad/Safari pointer and touch feel remain human validation.

- RC3 separates card selection from launch, retains Web pointer lock across the Start transition, and enables proactive `R` reloads with authored HUD/audio feedback. Packaged and public Chrome verify the pointer and reload contracts; Safari, physical iPad, and full human route confirmation remain open.
- The Rain City RC is intended for open public development with an explicit `BETA` badge and warning. Automated gates do not convert the human/device checks below into passes; final publication identity and hashes are recorded only after deployment.

- Right-stick profiles are automated for response, frame-rate stability, cancellation, and settings wiring, but final friction/boost strength and thumb comfort require physical iPad Safari testing.
- The Web bootstrap and title preload are browser-tested; slow real-world mobile networks still need a physical first-load timing pass.
- Rain City Run has campaign continuity, five authored zones, 26 enemies, Compliance Gulls, a production Umbrella Shield Enforcer, four secrets, save-v5/loadout/upgrade continuity, and a four-phase 1,000-HP Municipal Towmaster finale. It has not had the required human 15–22 minute end-to-end playthrough; art, pacing, balance, navigation clarity, touch comfort, mix, and boss feel remain explicitly open.
- Three regular archetypes plus Compliance Hound and Walker have original directional/reaction atlases and typed presentation profiles. The generated Walker source produced three distinct authored rows, so its alternate locomotion slot intentionally reuses the primary gait; this is manifested provenance, not a claim of eight unique animation families.
- Imported primary-combat audio, Salmon Creek ambience, adaptive mission music states, and nonverbal Cobie bark events are contract-tested. Loudness, tonal character, repetition, spatial mix, emotional timing, and perceived weapon/enemy weight still require human listening.
- Salmon Creek now contains 17 required actors across staged waves while limiting peak authored density to three. Encounter completion, reset, pressure distance, boss phases, summons, and recovery are automated; 12–20 minute route pacing, fairness by difficulty, and spectacle remain human gates.
- Salmon Creek instantiates data-authored breakable, explosive, loot, and secret interactions across five arenas. Rain City’s three silent flat damage slabs were also removed after the same iPad readability issue was confirmed by the Level 2 QA report; the harbour placement is now a readable two-prop explosive-chain challenge. The reusable `HAZARD_ZONE` kind remains available for future telegraphed/timed hazards, but neither public mission currently relies on an invisible floor-damage slab. Collision, grounding, reset, bounded effects, and route safety are automated; visual density and usefulness still require a human playthrough.
- Walker phase thresholds, final-core damage to zero, post-defeat Golden Ball sequencing, summon cleanup, recovery drops, and repeated reset behavior are automated. A deterministic runtime capture proves the compact boss panel reaches `0% / DESTROYED` during the bounded defeat spectacle. Boss telegraph fairness, perceived speed, spectacle quality, and the approximately 1,000-HP pacing target still require human play.
- Rain City uses intentionally original low-poly authored geometry, project-original Blender/Material Maker sources, and independent gameplay collision/navigation. Its badge and launch notice identify the current RC as unfinished rather than falsely claiming final human approval.
- RC5's rendered native Compatibility profile uses 300 foreground-rendered frames per zone. Rain City p95/p99 is 17.447/23.337 ms in the alley, 20.978/21.625 in Rain City Slice, 17.532/21.546 at the seawall, 17.368/17.689 in the terminal, and 17.485/20.358 at the pier, with 200–403 draw calls and approximately 83.6 MB static memory. One isolated 1,054.530 ms macOS scheduling pause occurred at the pier; it was not recurring and remains reported. A packaged-Web trace still cannot establish long-session physical-iPad thermals, simultaneous-finger comfort, or human encounter feel.
- Convoy movement/reset, enemy navigation recovery, projectiles, pickup grounding, and encounter gating have deterministic coverage, but human observation is still required for contact motion, perceived acceleration, environmental snagging, and whether combat movement looks natural at ordinary play speed.

## Distribution and legal

- The working title requires an IP/name review before public commercial distribution. The original generated cover does not resolve title clearance.
- macOS exports are unsigned and unnotarized until owner-controlled Apple credentials and an explicit signing process are available. Gatekeeper may warn or block a downloaded build.
- The static landing page intentionally has no analytics, login, telemetry, or feedback submission backend. Testers copy a non-sensitive playtest report and send it separately.

## Input and browser limitations

- Keyboard/mouse and the fixed twin-stick touch layout are supported Web input paths. Browser hardware-joystick identity and mappings remain experimental and vary by browser.
- The Thrustmaster USB Joystick model 2960623 has not been physically verified on the target Mac and adapter/hub. Software diagnostics are not hardware evidence.
- Browser audio and pointer lock require a user gesture. Alpha.9 requests capture from mission launch, restores canvas focus on pointer-down, and shows `CLICK TO AIM` if a browser still requires a fresh gesture; that activation click is consumed and the player is protected while waiting. Physical Safari/Chrome focus behavior remains a human-device gate.

## Validation still requiring real hardware

- Packaged Web smoke passed at desktop and simulated 1024x768 tablet viewports on 2026-07-13: menu, level select, Salmon Creek launch, twin-stick HUD layout, and aim response rendered without game console warnings. This does not replace physical iPad Safari touch, thermal, or audio-mix validation.
- A complete non-debug human playthrough remains required on the owner’s target Mac for every final candidate.
- The new Story/Classic/Mayhem selector and difficulty-driven pickup/aim-assist scaling have automated contract coverage only; difficulty feel (especially Story for family players and Mayhem pressure) needs a human playtest pass, including on iPad touch.
- Chrome and Safari each require a full keyboard/mouse playthrough of the packaged Web artifact, including reload/audio, options, death, and victory states.
- Native frame pacing, GPU performance, memory ceiling, load time, and the 12–20 minute first-time pacing target cannot be inferred from headless smoke tests.
- Generic controller and flight-stick completion remain unverified until exact device models, connection path, diagnostics, reconnect, persistence, and playthrough results are recorded.

## World-class vertical-slice open gates

- RC5 renders genuine 1280×720 and 1024×768 Movie Maker evidence rather than relabeling the fixed project viewport. Its first real 4:3 capture exposed and fixed an overlong touch-onboarding line. Fixed twin-stick rendering, target sizing, settings, and left-handed transforms are automated, but physical iPad comfort, reach, simultaneous real-touch behavior, Safari focus recovery, and thermal validation remain open.
- Original, imported, bounded weapon lifecycle, enemy reaction/attack, four-surface footsteps, ambience, adaptive music, and event-driven nonverbal Cobie barks are primary. Procedural audio remains an emergency fallback plus a source for still-unauthored secondary cues; human mix review remains open.
- Enemy state motion, hit/stagger/death reactions, attack tokens, group alert, weak-point contracts, production navigation, bounded stuck recovery, and five directional sprite atlases including Hound/Walker are implemented. Human combat-path and animation-readability review remain open.
- Headless drift smoke and native 1080p Compatibility-renderer zone profiling are green, including draw calls, object/node counts, and static memory. Compatibility/OpenGL does not expose useful GPU task timing here; Web/iPad thermal behavior and audio-voice saturation remain unmeasured hardware evidence.
- Salmon Creek now combines the validated ball-return prop with a deterministic Blender-authored opening kit and an editable Material Maker pilot graph. The opening kit improves current-main draw calls/nodes/objects, but final scale, lighting, visual cohesion, projectile feel, and placement still need a human playthrough; shed/lab/tunnel/arena structural geometry remains intentionally simple.
- Existing Hound/Walker atlases are visually stronger than a quick procedural substitute and were retained. PR #36 corrects their world scale; the 2026-07-17 follow-up extends the explicit visible-size guard to Compliance Gull and Umbrella Shield Enforcer. Editable Blender rigs, fully bespoke directional animation, and a human motion/readability review remain open.
- Manny’s physical-iPad report that the HUD dog portrait was too small is addressed in RC5 with a tighter 512px Set A crop and a 104-logical-pixel frame (approximately 220 rendered pixels in the 1024×768 capture). This simulated-layout evidence does not claim the physical iPad follow-up has passed.
- Chrome DevTools now covers a real packaged-Web load at 1024×768 touch under Fast 4G and 2× CPU: LCP 797 ms, CLS 0.00, no game console warnings/errors, and a correctly rendered loading/title path. The MCP filesystem allowlist prevented persisting a heap snapshot; long-session Web memory growth, physical iPad thermals, and device input remain open.

## Reporting policy

Open Blocker/Critical defects cannot ship. Any Major issue retained for a candidate must be added here with its owner-approved disposition and workaround. Automated tests, browser automation, and debug-assisted route checks must not be described as a human full playthrough.

### Private local.6 • Raincheck

Use the review launcher for this candidate. Its separate empty profile will not show an installed campaign. Browser profiles must use a separate origin. The current timings measure scripted input and deliberately omit recording from performance trials. A long frame during active play or a post-ready browser freeze remains an open performance issue. Physical flight stick, touch comfort, photosensitivity, listening, pacing, manual discovery and an unassisted first run remain open. All four later missions retain beta status.

## September 29/30 gauntlet continuation — current limits

- Merged PR #74/main 5fdfe771 accepts bounded render-only preparation/Sky cancellation ownership and incremental original Slice presentation against runtime 86e6535. Pre-pass candidate 325a567/package a443102 is separately tested and remains PR #75 DRAFT/unmerged. The 65-entrypoint matrix/fresh exports and final CI 36695350182 pass; CI temporary merge ada8db3 has the same tree a491772c, not an actual merge. C7 repairs the earlier missing-rg false-PASS architecture gate; green CI does not erase the actual native shutdown warning.
- **Integration stop — native shutdown:** one ordinary final native long-pause→Main Menu→Quit logs four ObjectDB survivors despite exit 0; owner unknown. Clean shorter comparisons do not resolve it. N1 A1 death/no long pause and A2 failed menu delivery/no ordinary Quit are INVALID histories; A2's warning-free closed raw and 518.002 s command interval do not establish a fix. No speculative audio patch, cache purge, arbitrary delay or merge acceptance. Separately preregistered N2 menu control times out at 660.025 s after an inactive Computer Use binding rejects input before Quit; the long replay was never launched. N2 is INVALID and the original ownership gate remains blocked.
- Focus service ownership and precise rejection of touch-emulated player mouse firing have meaningful failing/passing regressions. Candidate public Web Pause/Next, named three-weapon Fire/reload and simultaneous move/aim pass without phantom shots. Genuine native mouse firing is verified narrowly. Actual OS focus delivery, physical touch/controller/flight-stick behavior and human feel remain open.
- Candidate ordinary public Web clears/crosses the first combat gate, reaches Slice alive, opens the existing fresh-stock crate once and collects drops. Slice's own encounter remains active/second gate closed; full mission, continuous movement/readability and human orientation/oven comprehension are unverified. Aggregate reserve 5→36 is multiple pickups, not a single 31-shell reward.
- One matched Web observation 849 ms entry/70 ms first fire versus prior 1026/107 ms is confounded and descriptive; no causal warmup-speedup acceptance. Render-only preparation is scoped to current title resources; CPU particle trails, arbitrary inherited SceneState overrides and a never-arriving post-draw timeout are not solved by that packet.
- The unchanged original 20-minute native comparator is PLATEAU_OPEN: active final static +40,828 B/peak +55,264 B, final interval declines 14,436 B, objects2536→2532 in both arms. No attributed gameplay leak/monotonic growth/GPU claim. The new eight-cycle Web characterization stopped INVALID at its first 300 s API sample, with only 0 s baseline/heap; no 20-minute comparison and no original 20-cycle acceptance. Preserve both original gates and failed evidence without silent rebaseline. The stateless sampler request repair avoids evaluate_script DOM-UID args; 39 offline checks, independent review and a fresh actual Chrome baseline/follow-up preflight pass. This repairs the measurement method, not the failed retention result.
- Native zone profiles use exported PCK under the pinned editor and do not substitute for ordinary standalone full play or physical-device thermals. Provisional static/sampled camera review does not approve continuous flicker, comfort, human taste, audio mix/fairness/humor, unfamiliar-player opening or a complete mission. Target-Mac/Chrome/Safari full routes and physical iPad/controller/flight-stick remain open. Previews are unsigned/unstamped; no deploy, public source identity claim or BETA removal.

## September 30 — 05:00 Pacific overall review addendum

Closed four-hour candidate16a0ee7 passes CI36706714955 on matching synthetic treec1a1004; local runtime/export remainsa443102. This supersedes pre-pass325a567/CI36695350182 current-identity pointers above, without changing historical outcomes. PR75 remains DRAFT/unmerged: original ordinary native four-ObjectDB warning is unresolved. N1/N2 remain invalid; N3 baseline-only; N4 first gate/stock/combat is partial and Slice exit barrier remains closed. No full ordinary mission/checkpoint persistence or human/device approval.

Historical architecture-gate correction: original PR74 CI36674664957 and merged-main36675101221 also emitted missing-rg then PASS, alongside97be15e36692791321. Their Actions status/other matrix/export scope stands; architecture searches were degraded. C7 validates subsequent search handling, not retroactive runs. Original gauntlet event seal verifies its374334-byte prefix after six later closed writer groups; current whole-file equality is not claimed. Preserve raw/sealed history.

New static validation risk: release_validate.sh strings-to-grep-quiet pipeline under pipefail can miss early forbidden matches on upstream SIGPIPE or extraction error. Reproduction/repair pending; no exported contamination alleged. Actual touch frames also show ALT ring intersecting ammo; digits remain readable but ART_BIBLE safe-area contract needs measured runtime/layout regression. Short native fresh-state/PID/observed-Quit driver qualification precedes another518-second replay. See [overall review and executable briefs](work_packets/gauntlet/20260930-overall-review.md).

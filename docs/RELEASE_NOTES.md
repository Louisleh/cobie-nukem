# Blue Hour • 0.12.0-alpha.1

Start at **No Dogs Allowed** on the mission map. Watch the scoreboard when Animal Control impounds the Golden Ball.

* The new opening leads through a wet sports ground, machinery rooms, the Animal Compliance Lab and a hearing with the Walker. The original fifty Mini Balls follow a new trail.
* Visit all five maps from the illustrated Doghouse. Rain City, Mount Hood, the Moon and Ventura Pier remain in beta.
* The five-part score follows action and exploration. Options include separate sound levels, reduced motion, larger text and a left-handed touch layout.
* Choose Gamepad under Input Setup to see named controls. Existing custom bindings stay intact. The results screen has its own focus and controls.
* A late collectible preserves the completed run. Retrying checkpoint cleanup in Rain City no longer pays twice in the same run. Automatic cleanup protects newer saves and backups.

Use the site archive for the illustrated launcher or the itch archive for the direct Web game. Serve from a local web server. The preview uses its own profile. See [known issues](KNOWN_ISSUES.md) for compatibility and testing limits.

## Release history

# Release Notes — 0.11.0-alpha.1-rc3 Feedback Candidate

Local preparation only; not published. Build `2026-10-03-feedback-rc3`, gameplay revision `cb52fce42ada92336b1fbba8dd10a033ba446dac`, Godot4.7.1. This candidate includes all reviewed repairs through `a8e1a321c97c5924faa157421c9c046d00888e44` and the independently reviewed HUD mouse-routing fix. Exact stamped source, packages and validation are recorded in `RELEASE_0_11_0_ALPHA1_RC3_EVIDENCE.md`.

Compared with the published RC2 (`fe2b1be`, gameplay `b0c8ed2`), RC3 adds:

- Display-only portrait, footer and boss HUD no longer swallow mouse firing when pointer capture starts over them. Interactive menus keep their normal click ownership.
- Encounter retry callbacks cannot affect a later encounter generation; specified Rain City actors clear solid props and encounter hold widths preserve combat transitions.
- The reticle aligns with camera aim and enemy health fill faces the camera.
- Initial Enforcer guard timing preserves the selected difficulty settings; native menu playback retirement on Quit is included without claiming the historical native shutdown case is closed.

Browser first entry and first fire can still stall; this input repair does not establish a performance fix.

Levels2–5 remain BETA. This is Web feedback preparation, not full-mission, native-shutdown, sustained-performance or human/device acceptance. Safari, physical iPad/controller, feel, fairness, mix, motion comfort and ordinary-distance combat readability remain open. The owner accepts disclosed native-only verification limits for Web feedback; no native public download or signing is proposed.

Current public rollback: RC2 PCK70,074,532 bytes, SHA256 `5077f60dc3ffb459616628af31f57f3a34e97633259153009110773bd09e6387`, website merge `74afe9ba5c5b9eeaec24ba1c87afeae24cf7f89d`. The older RC1 rollback and all frozen local candidates remain preserved. No remote mutation is authorized by this preparation; direct destination approval remains pending.

---

# Prior Local Preparation — 0.11.0-alpha.1-rc2 (not the published RC2)

Reviewed gameplay source: `a8e1a321c97c5924faa157421c9c046d00888e44`; reviewed documentation closeout: `a191a26a13ae5786dcd6bc8336c3b3ffdf4823db`. Release metadata identifies `2026-10-02-feedback-rc2`, built with Godot `4.7.1.stable.official.a13da4feb`. The final stamped source and artifact identities belong in `TEST_EVIDENCE.md`; this preparation entry does not claim publication.

Player-visible fixes include focus/touch input ownership, a separate touch ammo lane, camera-forward reticle alignment, camera-facing health fill, Rain City actor clearance and encounter holds, retry callback ownership, initial Enforcer guard timing, and native menu playback retirement on Quit. No new mission, weapon, enemy variant or balance expansion is included in this release packet.

For feedback, start Rain City on Best Friend. Check whether immediate hit feedback, health loss, guard opening and permanent shield break are clear at ordinary combat distances. Also check focus recovery, pause/menu return and touch ammo readability. Yellow target lock alone does not prove contact; four confirmed hits need not kill an Enforcer.

Levels 2–5 remain public `BETA`. Human combat readability, full Rain City/Terminal/finale playthroughs, feel, fairness, mix, motion comfort, Safari and physical-device acceptance remain open. The historical damaged 46 HP long-pause C5 shutdown was not retroactively attributed by the later staged menu-audio diagnosis. Current release checks must report their exact scope without rewriting that history. Readiness indices remain unchanged and unaccepted.

Owner release disposition (October 3): Louis explicitly authorizes publishing this latest playable **Web feedback RC**, accepting disclosed noncritical bugs and the unverified native shutdown check. Two bounded accessibility-driven native attempts did not verify ordinary pause/menu/Quit and are not counted as passing. No new leak diagnostic was observed. This is not native release certification, BETA removal, full-mission approval or human acceptance. Browser crash, data-loss, security and package-identity blockers still stop Web publication.

The current July RC package and exact downloaded public hash are preserved for rollback. Only a verified Web package will be copied into the existing owner website; macOS remains an unsigned local validation artifact.

---

# Prior Release Notes — 0.11.0-alpha.1-rc1 Doghouse Progression Pilot

Built on 2026-07-18 with Godot `4.7.stable.official.5b4e0cb0f`. Runtime feature revision: `3c2de29`; build ID: `2026-07-18-doghouse-progression-rc1`.

## Player-visible changes

- The new **Doghouse** hub connects missions to a replay loop: Mission Map, Gear Bench, Ball Shelf, Challenge Board, and Kennel Records.
- Salmon Creek and Rain City each gain 50 persistent Mini Balls with milestone Compliance Tags, HUD/weapon cosmetics, and completion trophies. Levels 3–5 clearly label their collections `COMING SOON`.
- Mission results now award an S–D rank plus time, secrets, enemy, accuracy, and zero-death medals. Best time/rank, completion count, and mode records persist locally.
- Ten permanent challenges and enemy/completion/rank/difficulty payouts feed a deterministic Compliance Tag wallet. Six one-per-weapon sidegrade mods and twelve cosmetic/milestone rewards are available without paid currency or randomized loot.
- Completing all five missions unlocks Salmon Creek **Off-Leash**, a denser remix with faster Walker reinforcements and a 1.5× tag multiplier.
- `COBIE1` backup codes let players copy and restore the campaign profile with checksum validation, strict sanitization, preview, confirmation, and an automatic pre-import backup.
- Equipped mods and cosmetics now survive Continue safely; checkpoint data may select only campaign-owned rewards. The Golden Fetch Trail has a bounded visible projectile effect instead of being a no-op.

## Engineering and validation

- Save schema v6 deterministically migrates v5 campaign/checkpoint data while keeping campaign, checkpoint, and settings ownership separate.
- Typed progression profiles, challenge/result calculators, catalog Resources, collection definitions, and reusable runtime APIs replace mission-specific reward logic.
- The complete non-export matrix passes 79 scenes, 183 Resources, five manifests, all parser/unit/integration/content/architecture/IP gates, 1,200 route simulations, 1,000 checkpoint restores, 100 shared route/checkpoint/touch/effect cycles, and 500 weapon transitions.
- Independent `gpt-5.3-codex-spark` review found no Blocker or Critical issue. Its one Major ownership finding was accepted, fixed, and covered by an adversarial loadout test.
- Native Doghouse and deterministic 1024×768 captures pass responsive-layout inspection. Full Web/macOS export, packaged-browser, public artifact identity, and human/device evidence are recorded in the release evidence file.

## Honest RC boundary

- This is a local-first guest profile, not an account system. Clearing browser storage can remove progress unless the player retained a backup code.
- Mini Ball collections for Mount Hood, Moon, and Ventura, more remix modes/challenges, and cloud/account sync remain future work.
- Economy feel, collectible placement/readability, repeat-session motivation, physical iPad touch, and full target-Mac/browser routes remain human gates. Levels 2–5 remain explicit `BETA`.
- The macOS ZIP remains unsigned and unnotarized. Working-title clearance remains outside this engineering gate.

## Artifacts

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `cobie-nukem-0.11.0-alpha.1-rc1-itch.zip` | 74,238,200 | `2a6d149a7da206f57ed726df374bb81994ea918a1521ad3fc05f95e929599cfd` |
| `cobie-nukem-0.11.0-alpha.1-rc1-macos-unsigned.zip` | 115,537,576 | `da62f5505b4f5d876ae8b1c99a6b71ae59cab01c8fc9824c6cedea09d1f464df` |
| Packaged Web PCK | 69,554,484 | `1d86d7747dd73f4a8f120da85d832a816018dbbfdcb8d01a1089e23f45e16501` |

Published through source [PR #63](https://github.com/Louisleh/cobie-nukem/pull/63) at integration `6e107e7`, [GitHub prerelease `v0.11.0-alpha.1-rc1`](https://github.com/Louisleh/cobie-nukem/releases/tag/v0.11.0-alpha.1-rc1), and website [PR #130](https://github.com/Louisleh/louislehmann-site/pull/130) at deployment `32bcd39`. Packaged and production-browser startup reached the Doghouse without attributable console errors; the downloaded 69,554,484-byte public PCK matches SHA-256 `1d86d7747dd73f4a8f120da85d832a816018dbbfdcb8d01a1089e23f45e16501` exactly.

---

# Prior Release Notes — 0.9.0-alpha.1-rc1 Five-Mission Public Beta

Built on 2026-07-18 with Godot `4.7.stable.official.5b4e0cb0f`. Runtime feature revision: `257d112`; build ID: `2026-07-18-five-mission-public-beta-rc1`.

## Player-visible changes

- The full five-mission Episode 1 route is now publicly testable. Salmon Creek remains the stable opening benchmark; Rain City, Mount Hood, **Dark Side of Fetch**, and **Pier Pressure** are clearly labelled public-development `BETA` missions.
- Dark Side of Fetch adds five lunar zones, low-gravity movement, five checkpoints and secrets, 28 regular enemy placements, six objectives, and a four-phase 1,000-HP Lunar Compliance Harvester finale.
- Pier Pressure adds five Ventura-coast zones, five checkpoints and secrets, 28 regular enemy placements, six objectives, and a four-phase 1,000-HP Municipal Tidebreaker finale.
- Replay and Continue now follow the active mission. Every finale gates its Golden Tennis Ball behind confirmed boss defeat, summon cleanup, and a persistent defeat state.
- Salmon Creek checkpoints now use save schema v5 and preserve loadout, ammunition, health, and armor while remapping obsolete legacy coordinates to authored anchors.
- Startup, Start-only mission launch, pointer capture, retry, focus recovery, proactive reload, twin-stick cancellation, and scene teardown remain transactional across all five missions.

## Engineering and validation

- One data-driven campaign graph and shared mission-pack, biome, movement-environment, set-piece, checkpoint, encounter, and boss-module contracts host all five missions without mission-specific runtime forks.
- Complete release validation passes 78 scenes, 180 Resources, five content manifests, parser/import, unit, integration, route, content, architecture, provenance/IP, smoke, Web export, and unsigned Universal macOS export gates.
- The deterministic five-mission gauntlet passes 1,200 route simulations and 1,000 checkpoint restores. Focused soaks cover 100 shared routes/checkpoints/touch cancellations/effects, 500 weapon transitions, and repeated Walker, Towmaster, Snowcat, Harvester, and Tidebreaker resets.
- Latest headless p95/p99 mission timing is Salmon Creek `22.1/24.2 ms`, Rain City `23.3/24.6 ms`, Mount Hood `22.0/23.5 ms`, Moon `21.0/23.3 ms`, and Ventura `21.8/22.7 ms`, with zero temporary-object/node drift in the new missions. These are CPU/stall signals, not rendered-GPU or physical-device claims.
- The exact packaged Web build passes desktop and 1024×768 touch flows: normalized boot identity, five-card selection, non-committing hover, explicit `START BETA`, Moon/Ventura launch, twin-stick HUD, death, retry, and menu return.

## Honest RC boundary

- Levels 2–5 remain `BETA`. Physical iPad Safari, full target-Mac and Safari/Chrome routes, final hero/environment animation and audio, pacing, boss fairness, art cohesion, touch comfort, humor, motion comfort, and photosensitivity remain human-only gates.
- Moon and Ventura are complete functional public-beta routes, not falsely claimed final world-class art or balance.
- The macOS ZIP remains unsigned and unnotarized. The working title requires clearance before commercial distribution.

## Artifacts

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `cobie-nukem-0.9.0-alpha.1-rc1-itch.zip` | 55,159,408 | `2a5a43d06b4c115fb25b163061613edbc6bcc3b9494f58c9df11f14c519d0ed0` |
| `cobie-nukem-0.9.0-alpha.1-rc1-macos-unsigned.zip` | 96,454,137 | `dcee949fc7e9987eb03db69bdeeb663674cb7f5fc6c501bf310bc5b3b624398a` |
| Packaged Web PCK | 50,340,256 | `56c1c49d3c0ffff180ba79eaba754055b4970a2e7f8718abc20f2fbf2d9b5d5d` |

Published through source [PR #59](https://github.com/Louisleh/cobie-nukem/pull/59) at integration `3854023`, [GitHub prerelease `v0.9.0-alpha.1-rc1`](https://github.com/Louisleh/cobie-nukem/releases/tag/v0.9.0-alpha.1-rc1), and website [PR #128](https://github.com/Louisleh/louislehmann-site/pull/128) at deployment `7392826`. The downloaded 50,340,256-byte public PCK matches SHA-256 `56c1c49d3c0ffff180ba79eaba754055b4970a2e7f8718abc20f2fbf2d9b5d5d` exactly.

---

# Prior Release Notes — 0.8.0-alpha.1-rc1 Mount Hood Public Beta

Built on 2026-07-18 with Godot `4.7.stable.official.5b4e0cb0f`. Runtime feature revision: `7e6684e`.

## Player-visible changes

- **Mount Hood Whiteout** is now an always-available third mission under an explicit public `BETA` label: five continuous snowbound zones, six objectives, five checkpoints, four secrets, 24 regular enemies, and a four-phase 1,000-HP Municipal Snowcat finale.
- The mission introduces bounded Full/Reduced/Off snow traction, a reset-safe player-carrying chairlift, Ski-Patrol Rangers, Avalanche Recon Drones, original lodge/lift/mountain scenery, and a post-defeat Golden Ball that appears only after boss summons clear.
- Mission selection now performs truthful asynchronous warmup. `PREPARING…` replaces misleading readiness text, repeated activation cannot overlap scene transitions, and only the explicit Start action launches a selected card.
- Pointer/touch actions are released transactionally across scene handoffs. Web builds derive `RETURN TO SITE` from their actual deployment path; native builds retain Quit.
- Rain City remains public `BETA` while its human/device/art gates remain open. Its production material families now cover every authored support batch rather than only route floors.

## Engineering and validation

- The shared mission-host assembly removes duplicated Rain City/Mount Hood runtime wiring; player interaction targeting moved into a reusable resolver so the player controller remains below the 500-line responsibility gate.
- Mount Hood owns typed mission, route, encounter, presentation, loadout, warmup, traction, and boss Resources. Production navigation bakes successfully and all authored signs pass route-facing/wall-clearance validation.
- An explicitly pinned `gpt-5.3-codex-spark` review found no Blocker or Critical issue. Its three Major findings—checkpoint-cleanup handling, true chairlift rider transport, and deployment-independent Return to Site—were fixed and retested.
- The complete non-export matrix passes 70 scenes, 126 resources, three content manifests, 300 Mount Hood route simulations, 100 chairlift cycles, 100 vertical-slice routes/checkpoints/touch cancellations, 500 weapon transitions, 100 Towmaster cycles, architecture, provenance/IP, and three-mission performance smoke.

## Honest RC boundary

- Mount Hood is a public-development `BETA`, not a final art, animation, balance, audio, or physical-device claim. Target-Mac and physical-iPad route/thermal/audio/touch review remain open.
- Rain City keeps its `BETA` badge until its recorded target-Mac, Safari/Chrome, and physical-iPad human gates pass.
- The macOS ZIP remains unsigned and unnotarized. The working title still requires clearance before commercial distribution.

Published through source [PR #57](https://github.com/Louisleh/cobie-nukem/pull/57) at integration `a03ef8f`, [GitHub prerelease `v0.8.0-alpha.1-rc1`](https://github.com/Louisleh/cobie-nukem/releases/tag/v0.8.0-alpha.1-rc1), and website [PR #127](https://github.com/Louisleh/louislehmann-site/pull/127) at deployment `76c1cad`. The downloaded 50,162,024-byte public PCK matches SHA-256 `40da43cbf6fa484feaf68397d4b58d3add786e3ebb0087ce3ea1b70a2c78ef51` exactly.

---

# Prior Release Notes — 0.7.0-alpha.1-rc3 Startup Stability

Built on 2026-07-17 with Godot `4.7.stable.official.5b4e0cb0f`. Runtime feature revision: `ba7c449`; stamped candidate: `4a65031`.

## Player-visible changes since RC2

- Mission cards now select and preview without launching. Gameplay begins only from the explicit `START MISSION` action, with double-launch protection and a clear `SELECTED // PRESS START` state.
- Desktop Web launch preserves the trusted Start-action pointer-lock request through scene startup. Packaged Chrome enters gameplay focused and captured; a released lock is restored by one direct canvas click.
- `R` proactively reloads a partially depleted magazine instead of waiting for empty. The HUD exposes reload availability and progress, while the existing original weapon-specific mechanical samples provide start, step, and completion feedback.
- The previously integrated iPad portrait sizing, two-state Cobie health art, forward-facing Salmon Creek signs, stable connector surfaces, bounded interaction placements, and deterministic Walker finale are included in this exact public candidate.

## Engineering and validation

- Reload presentation observes weapon lifecycle directly from the HUD, keeping `CobiePlayer` under the repository's 500-line responsibility gate.
- Focused UI, input, adversarial-state, imported-audio, and packaged-Web checks cover selection-only cards, explicit launch, pointer capture, proactive reload, and HUD lifecycle feedback.
- The complete release matrix passes parser/import, all unit/integration/content/smoke suites, 100 route/checkpoint/touch/effect cycles, 500 weapon transitions, 100 convoy cycles, architecture/provenance/IP/performance gates, Web export, and unsigned Universal macOS export.
- The exact cache-keyed package passes a fresh 1024×768 Chrome flow with no game-origin console warnings or errors.

## Honest RC boundary

- The Rain City `BETA` badge remains. Physical iPad Safari, target-Mac full routes, Safari completion, pacing, art, mix, fairness, humor, touch comfort, and photosensitivity remain human-only gates.
- The macOS ZIP is unsigned and unnotarized. The working title still requires clearance before commercial distribution.

## Artifacts

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `cobie-nukem-0.7.0-alpha.1-rc3-itch.zip` | 35,790,399 | `422d57137d327597d974e80511e135b987ff6b60545e9c3e47f8c11f6a370221` |
| `cobie-nukem-0.7.0-alpha.1-rc3-macos-unsigned.zip` | 85,155,304 | `976d6172336bb684392bcd7d2e2951837ccc6af7e6cf0158b6cb2d62810a7066` |
| Packaged Web PCK | 26,282,532 | `d4c763ae8e3a74fcd2671992aad520b8866cb01d5dbbcdd6db15f00f2359d2cb` |

Published through source [PR #47](https://github.com/Louisleh/cobie-nukem/pull/47) at integration `93984f1`, [GitHub prerelease `v0.7.0-alpha.1-rc3`](https://github.com/Louisleh/cobie-nukem/releases/tag/v0.7.0-alpha.1-rc3), and website [PR #124](https://github.com/Louisleh/louislehmann-site/pull/124) at deployment `03f15c0`. Ordinary/cache-busted public URLs identify RC3, and the downloaded 26,282,532-byte PCK matches SHA-256 `d4c763ae8e3a74fcd2671992aad520b8866cb01d5dbbcdd6db15f00f2359d2cb` exactly.

---

# Prior Release Notes — 0.7.0-alpha.1-rc2 Rain City Stabilization

Built on 2026-07-16 with Godot `4.7.stable.official.5b4e0cb0f`. Runtime feature revision: `0d80348`; stamped candidate: `6228ecd`.

## Player-visible changes since RC1

- Four visible encounter gates prevent route fragmentation and combat-wave skips; replaying a checkpoint re-closes the active gate until the wave is defeated again.
- All four Rain City secrets now grant their authored rewards, save exactly once, and restore ammo, health, armor, and the reduced finale reinforcement state.
- Umbrella shields correctly block/drain frontal hits, expose attack windows, reward rear flanks, and remain broken after depletion.
- Compliance Gulls use one physics movement authority and retain one CombatPressure token through their dive/recovery lifecycle.
- Ground enemies require a clear attack path, use difficulty-scaled damage, and recover from unreachable navigation only within a bounded local radius.
- Pickup collision roots remain grounded while only their visual children bob and spin.

## Engineering and validation

- Campaign completion is transactional: campaign progress must save and the completed checkpoint must delete before victory; either failure preserves a retry path.
- Checkpoints only announce after successful writes, secret rewards are included in the saved snapshot, and test saves are isolated from real player data.
- A serialized Godot runner adds per-project locking, stale-lock recovery, bounded timeouts, descendant cleanup, and unique logs. It prevents interrupted Codex tests from accumulating competing Godot processes—the root cause of the repeated local crash notifications.
- Production Rain City navigation is baked and verified once; mission-host tests no longer launch five redundant bakes.
- Rain City assembly, completion flow, and secret policy are extracted; all production scripts pass the 500-line architecture gate except the documented Salmon Creek legacy exemption.
- The complete export matrix passes parser/import, unit/integration/content/smoke, 100 route/checkpoint/touch/effect cycles, 500 weapon transitions, 100 convoy cycles, provenance/IP, architecture, drift/performance, Web export, and unsigned Universal macOS export gates.
- The exact packaged Web build passes a 1024×768 Chrome startup check: normalized title, first-tap activation, responsive menu, fitted mission selection, and no game-origin console errors.

## Honest RC boundary

- The `BETA` badge and opening warning remain. Physical iPad Safari, target-Mac 15–22 minute playthrough, Chrome/Safari completion, Story/Mayhem feel, boss fairness, art cohesion, mix, humor, and photosensitivity are human-only finalization gates.
- Mount Hood, Moon, and Ventura remain locked illustrated teasers.
- The macOS ZIP remains unsigned and unnotarized. The working title still requires clearance before commercial distribution.

## Artifacts and integration

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `cobie-nukem-0.7.0-alpha.1-rc2-itch.zip` | 35,359,299 | `a73918c42de978674c435b289f115a6889c3d870332062d694dbf67730619929` |
| `cobie-nukem-0.7.0-alpha.1-rc2-macos-unsigned.zip` | 84,723,809 | `98c215c24da7bf671f618a5cc3f293e7a85b48a4a3394ff6cc52f1cff2dd9b6a` |
| Packaged Web PCK | 25,851,096 | `03a3fe985217b303bc90bad881fd79760761e9119aff696091a29d0e7906abe2` |

Published through source [PR #42](https://github.com/Louisleh/cobie-nukem/pull/42) at integration `e016e44`, [GitHub prerelease `v0.7.0-alpha.1-rc2`](https://github.com/Louisleh/cobie-nukem/releases/tag/v0.7.0-alpha.1-rc2), and `Louisleh/louislehmann-site` [PR #123](https://github.com/Louisleh/louislehmann-site/pull/123) at deployment `c0d7171`. Ordinary and cache-busted public URLs identify RC2, and the downloaded public PCK matched the packaged 25,851,096-byte artifact and SHA-256 `03a3fe985217b303bc90bad881fd79760761e9119aff696091a29d0e7906abe2` exactly.

---

# Prior Release Notes — 0.6.0-alpha.9 Public Beta Focus

Built on 2026-07-14 with Godot `4.7.stable.official.5b4e0cb0f`. Runtime feature revision: `c00d54c`.

## Player-visible changes

- Vancouver Waterfront is now playable from the normal mission selector as a clearly marked `BETA` preview.
- The Vancouver card, launch action, status message, and opening caption all state that the mission is a public work in progress.
- Browser mouse aiming is requested directly from the mission-launch gesture instead of waiting until the new player scene is already loading.
- If a browser releases or declines pointer lock, the HUD shows `CLICK TO AIM • ESC FOR MENU`; the activation click is consumed and never doubles as a shot.
- Web canvas pointer-down restores keyboard focus, reducing silent menu/input disconnection after tab or window changes.
- Vancouver grants a ten-second opening/retry protection window. Desktop Web players also remain protected while the game is visibly waiting for pointer activation.

## Engineering and regression coverage

- Pointer-lock ownership moved into a dedicated scene-owned `PointerCaptureController`, keeping the player controller below the repository's 500-line responsibility gate.
- Level-card release state is data-driven through `release_badge`, `launch_notice`, `status_badge()`, and `is_preview_release()` rather than a Vancouver-specific UI branch.
- UI, input, gameplay-foundation, Vancouver content/host, and adversarial suites cover the beta route, badge/warning, touch isolation, rejected-capture behavior, first-click request, protection window, and prompt click-through.
- Packaged Web browser evidence covers title readiness, menu navigation, the visible `BETA` card, `START BETA`, work-in-progress status, Vancouver launch, and the recovery prompt. Physical-device and full human-route claims remain open.

## Validation boundary

- Salmon Creek remains the definitive polished slice. Vancouver is intentionally public and unfinished; its art, encounter feel, pacing, navigation clarity, mix, and complete human playthrough are not claimed complete.
- Browser pointer lock still requires a trusted user gesture by platform policy. Alpha.9 makes that state explicit, safe, and one-click recoverable rather than attempting to bypass it.
- Physical iPad Safari comfort/thermal/audio, full Chrome/Safari routes, boss/difficulty/interaction feel, art, mix, humor, and photosensitivity remain human-only gates.
- The macOS ZIP is unsigned and unnotarized. The working title still requires clearance before commercial distribution.

## Artifacts and integration

The exact stamped candidate at source revision `08e24deb25930dfae8b6f2a1eafe0de38ab40565` passed `QA_EXPORTS=1 bash tools/release_validate.sh` and produced:

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `cobie-nukem-0.6.0-alpha.9-itch.zip` | 33,406,380 | `66070b5495b8d601310c05e9a9124a3dacc7a034693e085b9cadc37a34f6d969` |
| `cobie-nukem-0.6.0-alpha.9-macos-unsigned.zip` | 82,771,158 | `1bbd378daffcffec5a872f335f1002edcf701b3872859fa173115a53e2fd9d74` |
| Web PCK | 23,801,320 | `a44af5d67ca30ccc3c69b315ae09286e5e299a0bd0a0dc3a1f31a918dea6e98c` |

Published through source [PR #34](https://github.com/Louisleh/cobie-nukem/pull/34) at integration `7326ff6`, [GitHub prerelease `v0.6.0-alpha.9`](https://github.com/Louisleh/cobie-nukem/releases/tag/v0.6.0-alpha.9), and `Louisleh/louislehmann-site` [PR #100](https://github.com/Louisleh/louislehmann-site/pull/100) at deployment `13eba81`. Ordinary and cache-busted public URLs identify Alpha.9 and its cache-keyed assets. The downloaded public 23,801,320-byte PCK matched SHA-256 `a44af5d67ca30ccc3c69b315ae09286e5e299a0bd0a0dc3a1f31a918dea6e98c` exactly.

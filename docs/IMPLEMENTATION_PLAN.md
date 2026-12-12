# World-Class 3/6/9 Implementation Plan

**Program:** Cobie Nukem quality-first buildout
**Status:** Active
**Started:** 2026-07-21
**Authoritative requirements:** `docs/PRD.md`, especially §1.5
**Live status and resumability:** `docs/WORLD_CLASS_BUILDOUT_LOG.md`

This plan replaces the historical scaffold milestones with an evidence-gated program for turning the existing five-mission public alpha into a polished original retro 2.5D shooter. It is deliberately quality-first: one definitive mission and one proven replication are more valuable than five superficially different betas.

## 2026-11-11 Salmon Creek priority override

WCB-SC1 extends the existing WCB-008 quality tranche across the complete first mission under explicit owner direction. Dependency order: fresh baseline and rollback → playable route/finale correctness → authored facility presentation and Walker counterplay → adversarial repair and full release validation → staged local candidate and honest human-review handoff. Rain City packets/history remain preserved; their open human gates are not closed by this work. Root owns integration, docs, world presentation, finale transaction and release tooling. A separate isolated writer owns Walker charge behavior and its focused test. All Godot processes are scheduled serially by root.

Acceptance: the actual Golden Ball interaction completes once (retryable after save failure), Walker charge is dodgeable and cover-safe, each route zone has a coherent authored presentation, and a fresh source-bound local macOS/Web candidate is accompanied by passing gates or explicit blockers.

### Salmon Creek production plan after the November 17 assessment

The [Web launch and level design qualification](evidence/salmon_premium_2026-11-17/README.md) records the measured entry and active-combat budgets for local build `e1e98c6`. The traced field, shed, tunnels, laboratory and recovery sequence are ready for the existing first-play and physical-device sessions.

**Execution update, November 17.** Game source `9c19f5e` implements the player-trust repairs, the facility and Walker vertical slice, the Web warmup and packaged qualification work described below. Blind route approval and target-device acceptance remain open. See the [playable production report](evidence/salmon_production_2026-11-17/README.md) and the [execution ledger](WORLD_CLASS_BUILDOUT_LOG.md#november-17-salmon-creek-playable-production).

**Ship goal.** A first-time player sees what was stolen, pursues it through a place they can understand, learns three distinct weapons, reads and counters the Walker, and claims the Golden Ball. A skilled player can take a faster line. Keep the existing enemies, weapons, rewards, original IP, high-resolution 2.5D art direction, and Web Compatibility renderer. The [assessment, filmstrip and measurements](evidence/salmon_first_level_2026-11-17/README.md) describe the starting build.

**Proposed sequence and effort.** The ranges are production estimates in person-days (PD), assuming the current tools, one integrator, one designer who can build in Godot, and part-time art, animation, audio and QA. They include one revision per packet. Larger redesigns, scheduling playtesters and engine-template work can extend the calendar. Rerun the first-play baseline before committing to the art scope.

| Order | Owner and effort | Work and proof required to advance |
|---|---|---|
| 1. Restore player trust | Input/UI + level/QA, 3–5 PD | Reproduce mouse launch from the actual Start button, then fix first-shot delivery and recapture safety. Remove switch/collar message contradictions. Make lab entry reliably save from all legal approaches, close or deliberately stage the lethal rear arena edge, and reconcile Walker, reward, and objective on preclaim Retry. Test left/center/right, pause and death Retry, cold Continue, and save-failure/retry. Pass when the first intended shot spends one round, the recapture gesture spends zero, the correct objective is visible after every restart, and the ball commits exactly once. |
| 2. Establish entry and frame budgets | Runtime/performance + UI/audio, 4–7 PD, can proceed alongside 1 with disjoint ownership | Trace cold boot, mission staging, shader variants and first use separately. Keep a drawable load state available through the expensive work. Verify cue priority and a shared active-voice cap on local and spatial pool reuse. Fix the 4:3 overlap and switch touch reload to its actual binding. Record three fresh-process and three warm runs per target. Test Web during 60 seconds of active combat, including the first effect of each kind. Proposed Web gates are p95 ≤34 ms, p99 ≤50 ms, zero ordinary-combat stalls >100 ms, and a responsive loading indication with no post-ready freeze >250 ms. Preserve the PRD's native 60 FPS, ordinary spikes <33 ms, sub-10-second launch/load and Web minimum 30 FPS. Inspect captured frames and engine counters together. |
| 3. Block and blind-test the whole route | Level + encounter designer, 5–8 PD, after 1 | Prototype the theft, shed lesson, tunnel fork/rejoin, lab choice, optional dog park and arena reveal in cheap geometry. Direct two approaches to the same checkpoint. Use existing enemies, cover, breakables and pickups to vary angle, range, relief and payoff. Verify navigation, actors, secrets and restoration on both lanes. Advance only after a first-time cohort can identify its goal and progress through the route unaided. The beat sheet below defines the design experiment. |
| 4. Build one finished stretch and the Walker payoff | Environment artist + animator + gameplay/audio, 8–14 PD, after 2 and 3 | First finish the shed-to-tunnel threshold and one Walker attack/counter sequence. Review at walking speed, in combat and in motion at 16:9 and 4:3. Apply the approved material, lighting and motion language across the remaining rooms. Preserve the collision/visual ownership boundary. Author direction-preserving reactions, distinct weapon reload actions, and a visible defeat and claim. For each new asset retain editable Blender/Material Maker source, scale/baseline metadata, manifested provenance and Web budget. Run the encounter, accessibility and performance gates again after each accepted batch. |
| 5. Qualify the complete experience | Integration + playtest lead, 3–5 PD plus participant/device availability, after 4 | Repeat fresh-player sessions on the candidate. Run continuous packaged title → results → replay, interrupted checkpoint → quit → Continue, browser focus/recapture, physical input, audio and thermal sessions. Record one exact source/package/hash and clean combined stdout/stderr for native and Web. Close the staged-profiler and release-template diagnostics separately. A candidate advances after blockers have owners and fixes verified, all release-blocking defects close, and named human/device gates have recorded outcomes. |

Total working estimate **23–39 person-days**. If capacity tightens, protect input, checkpoint, frame pacing, the opening pursuit and the Walker payoff. Reduce the number of bespoke background props or decorative variants first. Freeze gameplay geometry after the route playtest and before finishing art on top of it.

#### Beat sheet for a 15-minute first play

The times below are proposed design targets inside the existing 12–20-minute first-play requirement. Collect actual per-zone splits, individual detours and reorientation time. Let expert replays stay fast.

| First-play budget | Player decision and proposed payoff |
|---|---|
| Field · 0–2 min | Let the player see the ball on the turf and a compliance drone carry it toward a sodium-lit shed. The first shot activates the existing field encounter. Use the white field marking, shed entrance and flight path as one readable pursuit line. Leave the “No Animals” sign at the side of that line, where choosing to inspect it pays off. |
| Shed · 2–4 min | Stage the Barkshot pickup before a close threat. Put the switch in sight of the obstruction it opens. A physical change in the shed and an audible relay teach cause and effect with the audio muted or captions disabled independently. Leave a quiet moment to inspect a clue or reload. |
| Tunnels · 4–7 min | Try a short service ledge with a view of the collar and a lower maintenance lane with cover and an alternate angle. Each has an identifiable landmark, an understandable risk and a visible rejoin before the lab. Use an existing breakable or hatch to reward observation on one route. Preserve a step-free route and existing secret IDs in saves. |
| Lab and optional dog park · 7–10 min | Show the stolen ball's energy feeding one bank of test equipment. Place the release control in visual relation to the Walker bay. Pressing it changes the room and uncovers the arena approach. Give players a chance to learn a bank shot with the Fetch Launcher. Reward an observant player with the existing dog park and return chute, then point back to the critical path. |
| Walker · 10–14 min | Give a clear first view under the impound crane. Let a cannon volley teach cover, a mechanical brace teach the charge direction, and the exposed chassis teach the countershot. Reuse existing floor/cover and phase timings. Prototype distance, aim, recovery and damage carryover before changing health. Let mastery shorten the fight while a typical novice sees and can answer its signature move. |
| Claim and results · 14–15 min | Leave the broken Walker legible, flip the verdict board and let the sound drop away. Make the single hero reward distinct from nearby Mini Balls through silhouette, movement and sound. Preserve player agency over the claim. Resolve it once, show a consistent time/rank, and make Replay and Continue understandable from the result. |

#### Player and device acceptance

Run **six fresh players** on the baseline and **six other fresh players** on the candidate as a proposed small-sample design test. Include FPS newcomers and experienced players, and identify input/device per session. Observe silently on first exposure. Record help requests, first shot, first wrong door, time spent lost, checkpoint/retry outcome, secrets discovered, Walker attacks witnessed and countered, claim, and clear time. After play ask what the player pursued, what changed in the lab, how to evade the Walker and which moment they remember. Keep notes local. Report individual failures and sample sizes.

Proposed decision thresholds are **5 of 6** who can identify the pursuit and first destination within 30 seconds, **5 of 6** who finish without spoken directions, a **12–20 minute median** among completers with every abandonment reported, and **4 of 6** who can identify and execute a Walker counter by the second exposure. Re-test the failed beat with fresh players. Never extend traversal or inflate health solely to reach the time target.

For accessibility, run a muted route using visual tells and captions, a reduced-flash/reduced-motion route, 4:3 with large text at supported settings, and both handedness layouts. Measure visibility at fire, reload, pause, death and boss states. Listen on built-in speakers and headphones while firing. Test Mac Safari, physical iPad Safari after 15 minutes, and the target joystick/gamepad with default and remapped controls plus keyboard recovery. Record discomfort and missed warnings qualitatively. The MacBook Air traces are useful comparison data for the target M4 Mac mini.

## Eight milestones Louis can track

These V labels summarize the existing WCB dependency graph; they are not a parallel roadmap. Detailed engineering briefs are in `docs/work_packets/vision/20260929.md`; current status belongs to WORLD_CLASS_BUILDOUT_LOG. Evidence-backed readiness indices and category targets live in [QUALITY_SCORECARD](QUALITY_SCORECARD.md); use the unchanged dependency order and explicit acceptance gates when selecting a scored gauntlet.

| ID | Major outcome | Completion signal | Existing packets |
| --- | --- | --- | --- |
| V1 | Dependable play from launch to retry | Reliable responsive launch, combat, pause and retry with sustained native/Web/reset evidence | WCB-001–004, WCB-008 performance |
| V2 | Rain City's signature world | Coherent authored neighborhoods, landmarks, materials and environmental personality in real gameplay | WCB-008 |
| V3 | Combat with Cobie's swagger | Existing weapons feel distinct, enemy tells/counters read clearly, impact/audio/animation earn human approval | WCB-006/008 |
| V4 | A Rain City mission worth remembering | Exploration, escalating encounters, secrets and the existing finale form one approved complete mission | WCB-005–008 |
| V5 | An opening that makes players want more | Salmon Creek's first minutes communicate the fantasy and hook unfamiliar players | WCB-008J/K |
| V6 | One definitive slice, proven in real play | Integrated Rain City and opening satisfy technical, continuous human and physical-device gates | WCB-009 |
| V7 | Prove the quality can travel | Exactly one other existing mission reaches comparable quality at a measured production cost | WCB-010 |
| V8 | An honest release candidate | Approved reproducible packages/deployment with accurate identity, platform claims and remaining-campaign scope | WCB-011 |

V1 starts first and remains a cross-cutting gate. V2/V3/V5 can advance through non-overlapping bounded packets; V4 requires explicit transfers for frozen encounter/boss paths. V6 integrates their evidence. V7 waits for V6; V8 waits for the applicable accepted slice/replication/release gates. Nothing here lifts the frozen new mission/weapon/enemy/economy/meta breadth. Historical 3/6/9 timing is not a fresh deadline promise.

## Operating rules

1. `docs/PRD.md` defines product intent and acceptance criteria.
2. This file defines dependency order and ownership; `docs/WORLD_CLASS_BUILDOUT_LOG.md` records actual state.
3. Every writer owns a non-overlapping packet. Shared-file changes remain with the integration owner.
4. A packet is complete only after root review, applicable focused tests, integrated tests, and an updated log entry.
5. Automated evidence never claims human feel, taste, physical-device, mix, humor, fairness, or photosensitivity approval.
6. No Level 2–5 `BETA` badge is removed by automation.
7. No release is stamped while source commit, packaged artifact, website artifact, and public PCK identity disagree.
8. If Godot is unavailable, documentation and deterministic non-engine work may proceed, but gameplay packets remain blocked rather than being marked complete.
9. After every two major milestones—and before launching a large Spark batch—run the sanitized `gpt-usage-shortcut` workflow. Use GPT-5.3-Codex-Spark aggressively for useful bounded workers while GPT-5.6-sol/high owns architecture, review, integration, and final claims; never create low-value work solely to burn quota.
10. Ambitious pilots separate author, critic, and integration roles. Blind matched comparisons may rank coherent candidates, but no aspirational reference, critic score, or compute budget can override packet ownership, mechanical gates, provenance, or human-only acceptance.

## Program dependency graph

```text
WCB-000 governance/PRD
  └─ WCB-001 toolchain + baseline
       ├─ WCB-002 input ownership
       ├─ WCB-003 checkpoint restore
       └─ WCB-004 options reset + combat allocation baseline
             └─ WCB-005 Rain City spatial vertical slice
                  ├─ WCB-006 encounter choreography
                  ├─ WCB-007 Towmaster spectacle
                  └─ WCB-008 mission-specific art/audio
                         ├─ WCB-008J startup title first-impression pilot
                         ├─ WCB-008K Salmon Creek first-30-second pilot
                         └─ WCB-008L Rain City wetness/readability completion
                                └─ WCB-009 Rain City integrated evidence + replication selection
                              └─ WCB-010 second-mission implementation + validation
                                   └─ WCB-011 release identity + campaign roadmap
```

WCB-002, WCB-003, and the non-overlapping halves of WCB-004 may run in parallel after WCB-001. WCB-006–008 may use isolated writers only after WCB-005 freezes route/collision ownership.

## WCB-ENV — 2026-09 workstation recovery and iteration environment

Owner-approved setup program, started 2026-09-15. This repairs the environment before resuming the existing game packets; it does not replace the PRD, approve art, or reopen the rejected Movie Maker attempt implicitly. Actual results remain in `docs/WORLD_CLASS_BUILDOUT_LOG.md`.

| Phase | Scope | Exit evidence |
| --- | --- | --- |
| ENV-1 | Safe storage recovery, exact templates, read-only workstation doctor, fresh functional/export baseline, reconcile continuation state | Doctor tests, real import/release tests, fresh Web/macOS exports and hashes; storage warnings and protected-instruction approval reported separately |
| ENV-2 | Scoped Hermes/Codex access to existing Blender/Godot/Material Maker workflows; optional audited local editor/browser bridges | Real Python asset probe, Godot import/runtime inspection, named input and screenshot probe, console readback, shutdown and export exclusion; no unrelated global model/profile changes |
| ENV-3 | New bounded non-Movie-Maker evidence strategy for WCB-008L | Short non-evidence probe first; independent wall-time/frame/byte/disk/process limits; source-bound continuous run and durable matched captures only after clean probe |
| ENV-4 | One existing Rain City encounter quality pilot | Matched before/after environment, Pawstol and existing-enemy evidence; preserved collision/navigation/balance; source/provenance and native/Web budget checks |
| ENV-5 | Browser-first plus native iPhone/iPad preparation and device acceptance | Explicit iOS preset and signing setup, fresh native build, desktop/mobile Safari tests, physical device model/OS/thermal/touch evidence; human review remains mandatory |

ENV-1 remains partially closed by the 2026-09-15 receipt and its Telegram-authorized ownership follow-up. The protected `AGENTS.md` migration now assigns orchestration, review and integration to Astra (`gpt-6-astra` through Hermes), superseding historical GPT-5.6/Sol ownership references only; worker restrictions and all safety, provenance and human/device gates remain unchanged. The earlier Desktop approval timeout is retained in the ledger as history. Storage headroom remains open. Native iOS setup is owner-approved; minimum physical device models and Apple signing identity remain unknown.

Use `python3 tools/workstation_doctor.py --ios` for read-only prerequisites. `--require-headroom` fails below the chosen 20 GiB high-workload reserve; ordinary mode warns below that reserve and fails below 6 GiB. This check does not replace fresh tests, exports, browser inspection, or physical devices. Optional MCP health remains a separate gate.

ENV-2A is verified by `docs/evidence/environment-20260915/ENV-2A.md`: restored/audited Godot bridge, bounded synthetic editor/runtime probe and narrow Hermes registration. ENV-2B still owns Codex/ChatGPT discovery and Blender workflow verification. Do not confuse the synthetic probe with game or device evidence.

## Work packets

### WCB-000 — PRD, governance, and continuity

**Status:** Complete — integrated and pushed at `6b8077a`
**Owner:** Integration/documentation
**Paths:** `AGENTS.md`, `docs/PRD.md`, `docs/IMPLEMENTATION_PLAN.md`, `docs/WORLD_CLASS_BUILDOUT_LOG.md`, `docs/PHASE_ROADMAP_PRD.md`, `docs/DECISIONS.md`, `docs/design/README.md`, `.agents/skills/cobie-godot-production/SKILL.md`, `tools/validate_world_class_docs.py`

**Deliverables**

- Record the 2026-07-21 audit and the 3/6/9 quality mandate.
- Define evidence classes, milestone gates, ownership, and handoff format.
- Establish a durable current-state log that survives chat/session compaction.

**Exit**

- Cross-document links resolve.
- PRD requirements and implementation packets do not contradict current public-beta honesty rules.
- Documentation commit is pushed before gameplay edits begin.

### WCB-001 — Reproducible Godot 4.7 workstation and baseline

**Status:** Complete — integrated and pushed at `4479e2f`
**Owner:** Architecture/integration
**Paths:** tooling/docs only unless a verified compatibility fix is required

**Deliverables**

- Install or locate Godot 4.7 stable and export templates.
- Run `bash tools/game_dev_health.sh`.
- Run parser/import and full automated baseline through `tools/run_godot_safe.sh`.
- Record exact tool versions, failures, and the public/source build identity delta.
- Produce no gameplay changes until the baseline is attributable.

**Verification**

```bash
bash tools/game_dev_health.sh
bash tools/run_godot_safe.sh --timeout 600 -- --headless --path . --editor --quit
bash tools/run_godot_safe.sh --timeout 300 -- --headless --path . --script res://tests/run_tests.gd
```

**Exit:** clean import and test baseline, or explicit named failures entered in the log with the next bounded packet.

### WCB-002 — Effective input-profile ownership

**Status:** Complete — corrective runtime pass integrated at `f8a78e5`; physical joystick gate open
**Owner:** Input, with a surgical player integration seam
**Paths:** `scripts/input/`, `scripts/input/player_input_adapter.gd`, `scripts/player/player_controller.gd`, `scripts/ui/pause_menu.gd`, `resources/input_profiles/`, `tests/unit/input_system_test.gd`, `tests/integration/input_profile_service_boundary_test.gd`, `docs/design/input.md`

**Problem:** profile-aware input accessors exist, while the player also consumes global named actions and hard-coded shortcut paths. A saved profile is not accepted as functional until non-default bindings drive the real player.

**Deliverables**

- Establish one authority for gameplay actions.
- Keep raw axes/buttons inside diagnostics/adapters.
- Ensure profile activation updates the runtime action path consumed by `CobiePlayer`.
- Add a player-level regression for remapped movement, jump, fire, reload, and weapon switching.

**Exit:** a deliberately non-default profile controls the real player without modifying `project.godot`; keyboard recovery remains available.

### WCB-003 — Checkpoint restore invariants across all missions

**Status:** Complete — corrective runtime pass integrated at `f8a78e5`
**Owner:** Save/mission runtime
**Paths:** `scripts/level/rain_city_checkpoint_state.gd`, `scripts/level/mount_hood_whiteout.gd`, `scripts/level/biome_mission_controller.gd`, checkpoint/campaign tests, `docs/design/checkpoints.md`

**Problem:** later mission restore paths can call run initialization after applying checkpoint data, risking reset of pending progression state.

**Deliverables**

- Define restore order once and reuse it.
- Preserve route gate, objective, health, armor, loadout, ammo, tags, secrets, and mission mode.
- Reject checkpoint writes during active boss combat. Until WCB-007 owns phase serialization, continuation resumes from the last pre-boss checkpoint into a fresh deterministic boss.
- Add deterministic tests for Mount Hood, Moon, and Ventura matching Salmon/Rain City coverage.

**Exit:** 100 seeded restore cycles per mission reproduce the saved state and finish without orphaned progression or duplicate rewards.

### WCB-004 — Runtime setting truth and combat allocation budget

**Status:** Complete — corrective runtime pass integrated at `f8a78e5`
**Owner:** UI/presentation for settings; combat for effects
**Paths:** `scripts/core/settings_manager.gd`, `scripts/core/quality_manager.gd`, `scripts/core/projectile_pool.gd`, `scripts/player/player_runtime_settings.gd`, `scripts/player/player_impact_effects.gd`, `scripts/player/tactile_feedback.gd`, `scripts/combat/weapon_base.gd`, `scripts/combat/impact_effect_pool.gd`, `scripts/combat/fetch_launcher.gd`, `scripts/combat/fetch_projectile.gd`, focused settings/combat/pool/performance tests, `docs/design/performance-accessibility.md`

**Deliverables**

- Reset-to-default immediately reapplies render scale, FPS cap, effects, and audio/UI state.
- Establish an allocation/object-count baseline for sustained Pawstol, Barkshot, and Fetch Launcher fire.
- Replace per-hit mesh/material/timer churn with bounded reused effects where evidence shows churn.
- Preserve reduced-motion and quality-tier behavior.

**Exit:** settings UI and runtime agree in the same frame; after warm-up, sustained combat has bounded node/material counts and no monotonic growth.

### WCB-005 — Rain City authored spatial vertical slice

**Status:** Complete — integrated at `8a5a807`; human pacing, meaningfulness, and landmark readability remain open
**Owner:** Level
**Paths:** `scripts/level/rain_city_spatial_route_builder.gd`, Rain City world/mission controllers, route definition, interaction catalog, route/mission/capture tests, and `docs/design/rain-city-route.md`

**Deliverables**

- Freeze one definitive 15–22 minute route.
- At least three meaningful loops/shortcuts and two combat elevations.
- At least two cross-area sightline windows, one route-state change, four observation-based secrets, and a revisit with new access.
- Three unmistakable landmarks with 10-second orientation from canonical entrances.
- Presentation remains separate from collision/navigation ownership.

**Exit:** deterministic route tests prove the enumerated loops, elevations, sightline windows, route-state change, revisit, and secrets exist; a route map and multi-aspect images are prepared for review. Readability, orientation quality, and whether a loop is meaningful remain human-review decisions and cannot be closed by automation.

### WCB-006 — Authored encounter choreography

**Status:** Complete — schema-v3 cards/content/runtime metadata, secret reduction, 100 route/reset cycles, focused matrix, and packaged Web/macOS validation pass
**Owner:** Encounter/enemy
**Paths:** `resources/encounters/vancouver_*.tres`, Rain City encounter-only resources declared in the packet, and `tests/integration/rain_city_*encounter*.gd`. Any `scripts/ai/` change requires a separately recorded ownership transfer and cannot overlap another writer.

**Deliverables**

- Six visually and behaviorally readable roles across the mission.
- Each major encounter combines at least three roles, two attack directions, a recovery lane, and one environment-dependent choice.
- Add patrol, reveal, ambush, retreat/reposition, or reinforcement logic so fights are not only wave spawns in boxes.
- Preserve attacker budgets, fairness, checkpoint reset, and navigation recovery.

**Exit:** 100 route/reset cycles pass; encounter cards document intent and counters; human pacing/fairness remains open.

### WCB-007 — Municipal Towmaster production boss

**Status:** Complete — three attacks, four phases, two arena states, bounded 10.2-second defeat, 100-cycle combat/reset evidence, native multi-aspect comparison, and packaged Web/macOS validation pass
**Owner:** Enemy/boss + presentation integration
**Paths:** `scenes/set_pieces/citation_convoy.tscn`, `scripts/level/citation_convoy_actor.gd`, `scripts/level/rain_city_convoy_presentation.gd`, `resources/set_pieces/vancouver_citation_convoy.tres`, `resources/set_pieces/vancouver_convoy_phases/`, `assets/models/set_pieces/municipal_towmaster.glb`, `assets/source/blender/municipal_towmaster.blend`, `tests/integration/rain_city_convoy_boss_test.gd`. Additional paths require an integration-owner transfer recorded before editing.

**Deliverables**

- Unique readable silhouette at intended combat distance.
- At least three distinct attacks, four readable phases, and two arena-state changes.
- Phase-specific telegraph, audio, lighting, and counterplay.
- Bounded summons/effects, deterministic reset, and a memorable ten-second defeat payoff.

**Exit:** boss soak and checkpoint/reset tests pass; 16:9 and 4:3 evidence captures exist; human spectacle/fairness review remains open.

### WCB-008 — Mission-specific visual and audio identity

**Status:** In progress — readability/gate, authored harbour-backdrop, runtime audio-event evidence, post-draw hash/pose-bound route evidence, and compact HUD safety are implemented. WCB-008I now produces the declared exact 1280×720, 1680×1050, 1024×768, and 3440×1440 five-route set on the current macOS host through a fail-closed borderless capture path; automated capture/package prerequisites pass, while named human visual/audio/humor/accessibility acceptance remains open
**Owner:** Visual Foundry/audio
**Paths:** `assets/models/environment/rain_city_*`, `assets/source/blender/rain_city_run_foundry.blend`, `assets/source/material_maker/rain_city_*.ptex`, `assets/textures/materials/rain_city/`, `resources/presentation/vancouver_*.tres`, `resources/audio/vancouver_mission_audio.tres`, `assets/audio/**/vancouver_*.wav`, `scenes/levels/vancouver/rain_city_presentation.tscn`, `scripts/level/rain_city_material_applier.gd`, `docs/ART_BIBLE.md`, `docs/ASSET_MANIFEST.md`, and canonical non-boss captures. WCB-007 boss paths are explicitly excluded.

**Deliverables**

- Replace critical-route flat-color/blockout presentation with manifested material families and authored landmarks.
- Provide mission-specific exploration, combat, boss, and victory sound identity.
- Ensure hero enemies are not merely inherited scenes with renamed labels.
- Label promotional art as concept art until paired runtime evidence reaches the same identity target.
- Preserve editable Blender/Material Maker sources and provenance.

**Exit:** asset/IP/import gates pass; canonical multi-aspect captures and bounded audio evidence exist; human art/mix/humor/photosensitivity gates remain open.

#### WCB-008J–L — Opening-quality continuation

The 2026-07-27 owner direction makes the startup screen plus Levels 1–2 the opening-quality tranche without replacing Rain City as the definitive slice or bypassing WCB-008's human prerequisite. Writers remain sequential even when read-only critics run in parallel.

**WCB-008J — startup title first-impression pilot**

- **Status:** Integrated candidate at `c461441`; automated mechanics, four-aspect rendered evidence, and scoped performance parity pass. Human visual/accessibility review remains open.
- **Owner:** UI/presentation only.
- **Owned paths:** `scenes/menus/title_screen.tscn`, `scripts/ui/title_screen.gd`, the title-specific seam in `tests/unit/ui_scene_test.gd`, and title capture evidence. `main_menu`, level select, `scripts/core/`, campaign, and level paths remain frozen unless a later packet explicitly transfers them.
- **Acceptance:** the real warmup/readiness/input transaction remains deterministic; the title presents one clear Cobie/Golden-Ball/action hierarchy at 16:9, 16:10, 4:3, and ultrawide without clipping, dead space, false readiness, or loss of build identity. Human visual/accessibility review remains open.

**WCB-008K — Salmon Creek first-30-second pilot**

- **Status:** Integrated-candidate ready; the bounded sign/shed presentation pass, focused contracts, 12 matched four-aspect captures, and fresh Spark/high 80/100 artifact acceptance pass. The staged capture is only 7.3 seconds, so the declared continuous 0–30 second browser/target-Mac run remains open and WCB-008K is not baseline-approved.
- **Owner:** Level-1 pacing/presentation; collision/navigation/boss architecture frozen unless a defect is independently proven.
- **Owned paths:** exact Salmon Creek pacing/presentation resources, first-30-second test/capture adapters, and their focused tests, frozen in the buildout log before a writer starts.
- **Acceptance:** one reproducible 0–30 second run exposes the hero, immediate weapon affordance, the rule-break joke, first enemy contact, and the equipment-shed route cue while preserving mission identity, enemy/weapon breadth, route topology, save/progression semantics, and native/Web budgets. Human learning, humor, combat, and art judgment remain open.

**WCB-008L — Rain City 90-second production gauntlet**

- **Status:** **Blocked at M1R and stopped** on clean canonical source `21b406f`; contract remains frozen in `docs/work_packets/wcb008l/PRODUCTION_GAUNTLET.md` and the fail-closed receipt is `docs/work_packets/wcb008l/M1R_CAPTURE_BLOCKER.md`. Two bounded rendered probes proved process/disk containment but retained Movie Maker shader/RID teardown diagnostics, so the additive candidate was rejected, the canonical 90-second run was not launched, and M2–M5 remain frozen. WCB-008K remains honestly open for its rejected continuous-evidence continuation; no concurrent writer may run.
- **Owner:** GPT-5.6-sol/high architect, reviewer, integrator, art director, and final claimant; explicitly pinned GPT-5.3-Codex-Spark workers receive bounded, sequential, non-overlapping packets.
- **Milestones:** contract/baseline freeze; truthful 90-second input-driven baseline evidence; authored Downtown-to-waterfront environment/material/light uplift; bounded Pawstol/combat-feedback uplift; one existing enemy's deterministic Blender-to-directional-atlas and debug-only runtime-3D A/B; integrated native/Web evidence and human-review packet. GPT/Spark capacity is checked after every two major milestones.
- **Owned paths:** exact paths are frozen per milestone in the gauntlet. Environment presentation, combat presentation, and one-enemy source/runtime paths never have concurrent writers. WCB-007 boss, route collision/navigation, progression, damage/balance, enemy/weapon breadth, other missions, release identity, and BETA status remain frozen.
- **Acceptance:** the production candidate scores at least 82/100 with no category below 70%, passes milestone mechanical/performance/provenance gates, produces source-bound matched four-aspect stills plus a truthful 90-second automated moving run, and is a clear bounded improvement under fresh artifact criticism. Selective wetness avoids universal gloss; combat feedback preserves authoritative aim/damage; production retains high-resolution 2.5D. Human identity, art taste, humor, feel, mix, comfort, photosensitivity, target-Mac, browser, iPad, and controller approval remain open.

### WCB-009 — Rain City integrated evidence and replication selection

**Status:** Blocked pending WCB-008
**Owner:** Integration/release
**Paths:** tests, evidence, release docs, build info; website repo only after source RC is green

**Deliverables**

- Full import/unit/integration/route/soak/performance/export matrix.
- Native Mac, packaged Web, Chrome, Safari, and simulated 4:3 tablet checks.
- One 15–22 minute human target-Mac route and physical-iPad gate owned by a human.
- Source commit → package hash → website commit → public PCK identity ledger.
- Select exactly one second mission for pipeline replication using a recorded cost/quality/risk comparison.
- Freeze WCB-010's exact ownership manifest, acceptance condition, automated tests, and human-review packet before its writer starts.

**Exit:** Rain City's automated matrix and human-review packet are complete, and one second-mission implementation packet is decision-complete. Rain City may lose `BETA` only after every applicable automated and human gate is recorded; otherwise it remains honestly labelled.

### WCB-010 — Second-mission pipeline replication

**Status:** Pending WCB-009 selection
**Owner:** Assigned after the WCB-009 comparison
**Paths:** Exact non-overlapping mission paths are frozen in the buildout log before work starts; shared architecture and Rain City paths remain integration-owned.

**Deliverables**

- Apply the accepted route, encounter, boss, presentation, audio, performance, and evidence pipeline to exactly one selected mission.
- Replace inherited hero scenes/audio where reuse obscures that mission's identity.
- Run the mission's route, checkpoint, boss, soak, native/Web performance, import, and multi-aspect evidence gates.
- Preserve its `BETA` badge until its own human/device gates pass.

**Exit:** the selected mission meets the same mechanical production contract as Rain City, has a complete human-review packet, and demonstrates that the pipeline replicates without copying Rain City's identity.

### WCB-011 — Release identity and campaign roadmap

**Status:** Pending WCB-010
**Owner:** Integration/release
**Paths:** tests, evidence, release docs, build info, packages; website repository only after the source candidate is green

**Deliverables**

- Run the final import/unit/integration/route/checkpoint/soak/performance/Web/macOS matrix.
- Record source commit → package hashes → website commit → downloaded public PCK identity.
- Publish only an honestly labelled candidate and convert remaining missions into bounded packets.

**Exit:** one definitive mission, one proven replication, reproducible package identity, and a dependency-safe remaining campaign roadmap are recorded. Human and physical-device gates remain separate.

## Required packet handoff

Every agent or Codex worker must leave this exact information in its commit message, PR body, or `docs/WORLD_CLASS_BUILDOUT_LOG.md` entry:

- Packet ID and acceptance condition
- Source commit and owned paths
- Files changed
- Tests/commands with exact results
- Evidence created and evidence class
- Claims that remain human-only or blocked
- Risks/regressions reviewed
- Next dependency-safe packet

## Milestone reporting policy

Chat updates are limited to verified milestones:

1. Governance baseline pushed
2. Godot/toolchain baseline green
3. Correctness tranche green
4. Rain City route freeze green
5. Encounter/boss/presentation integration green
6. Rain City evidence and replication selection complete or explicitly blocked
7. Second-mission replication green
8. Release identity complete or explicitly blocked

Intermediate experimentation belongs in the repository log, not chat.
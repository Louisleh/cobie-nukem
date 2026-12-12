# Decisions

## D-022 — Rain City encounter holds contain the supported passage

The existing Clear Area holds retain encounter-completion ownership while their collision spans the traversable passage and stops next-zone checkpoint advancement. The narrow 9.6 m slabs allowed supported side lanes around all four holds; Slice and Waterfront slabs also sat beyond their successor-zone bounds. Repair the existing gameplay-owned geometry rather than changing shared MissionRouteRuntime semantics, adding invisible guard systems or altering encounter content.

The 2.4 m holds retain both authored cross-area sightlines. Actual-capsule ground and conservative jump-bound sweeps, closed/open/reset state checks and powered-return conjunction checks preserve the lower route, three loops and revisit contract. Presentation continues to dress the same authoritative dimensions without gaining collision ownership. Human readability, navigation and ordinary jump execution remain open.

## D-020 — Opening quality uses bounded author/critic loops, not autonomous score chasing

Rain City remains the definitive vertical slice, while the title/startup experience and Salmon Creek's first 30 seconds become bounded WCB-008 child packets because they determine whether a player reaches that slice with trust and excitement. This is an opening-quality tranche, not new mission, weapon, enemy, economy, or meta-progression breadth. It does not remove `BETA`, close Rain City's human prerequisite, or transfer collision/navigation/progression ownership.

The adopted ambitious-process pattern is staffing by explicit roles, one writer per owned path, separate harsh critics, matched captures, and blind comparison when two coherent candidates exist. The project rejects a literally unreachable acceptance bar: aspiration may drive iteration, but scope, performance, provenance, reproducibility, and human-only gates remain hard stops. The integration owner selects and verifies one coherent slice; no agent merges, promotes a baseline, or converts critic preference into human approval.

## D-019 — Rain City route topology is gameplay-owned, stateful, and mechanically inspectable

Rain City freezes three two-ended vertical loops (`seawall_overlook`, `terminal_control`, and `pier_crane_flank`) plus the terminal-powered `rainline_return` shortcut. `VancouverWaterfrontWorldBuilder` retains collision/navigation ownership and delegates only route geometry construction to `RainCitySpatialRouteBuilder`; presentation may style but never move or own those nodes. Completing `restore_terminal` opens the return gate and checkpoint restoration derives that gate state from the objective snapshot. The optional graph edge back to `waterfront_seawall` documents revisit reachability while ordered mission progression remains forward-only.

Mechanical tests own node topology, collision toggling, sightline raycasts, navigation presence, stable secret placement, and manifested landmark IDs. Human review owns 15–22 minute pacing, whether the alternatives are meaningful in combat, and ten-second landmark readability at 16:9/4:3. The contract is `docs/design/rain-city-route.md`.

## D-018 — Player input and checkpoint continuation use explicit runtime seams

The selected `InputProfile` owns player/UI gameplay intent through `InputManager`; direct gameplay polling may not bypass that seam. Checkpoint consumption is payload-only, and later-mission controllers execute one explicit `consume -> begin/restore progression -> mission runtime -> mission restore -> player` transaction so run initialization cannot erase saved tags or mode. Because complete boss phase state is not serialized, checkpoint writes are rejected during active boss combat; continuation restarts from the deterministic pre-boss checkpoint until WCB-007 owns phase snapshots. Settings reset emits restored values to runtime listeners, and combat hot paths use bounded shared reuse rather than allocate-then-cap cleanup. The contracts and regression commands live in `docs/design/`.

## D-017 — One active world-class buildout document stack

For the 2026-07-21 3/6/9 quality program, `docs/PRD.md` §1.5 owns active product requirements, `docs/IMPLEMENTATION_PLAN.md` owns dependency order and packet boundaries, and `docs/WORLD_CLASS_BUILDOUT_LOG.md` owns current execution state and packet evidence. `docs/PHASE_ROADMAP_PRD.md` remains the release-history and prior-candidate evidence record; it does not compete with the active stack.

Every packet records one acceptance condition, owned paths, exact commands/results, evidence class, remaining human gates, integrated commit, and next dependency-safe packet. New sessions resume from repository and Git state rather than chat history. This decision changes documentation governance only; it makes no gameplay, rendered, device, or human-quality claim.

## D-016 — Mount Hood enters public development as an explicit BETA

Mount Hood Whiteout retains stable ID `mount_hood_whiteout` and becomes an always-available public-development route once its five zones, typed objectives/encounters, five checkpoints, four secrets, navigation, bounded traction, chairlift lifecycle, Snowcat gating, parser/content checks, and export matrix are green. Its card, launch action, and opening presentation all say `BETA`. This supersedes D-010 and D-015 only for Mount Hood's locked/public boundary; Moon and Ventura remain locked.

Public access is not final approval. Physical iPad, target-Mac pacing, art cohesion, animation, audio mix, boss fairness, humor, motion comfort, and photosensitivity remain human gates. Collision/navigation stay independent from presentation, and the unused gallery GLB remains excluded even though its runtime material families now support the mission.

## D-015 — Environment identity and materials are validated production data

Every production zone declares its mission identity, texture set, material families, surface responses, dominant landmark, and optional background landmark through `ZonePresentationProfile`. Flat-color Blender batches remain valid blockout/import carriers, but a critical-route zone is not final until manifested runtime material Resources replace the applicable surfaces. Presentation scripts may apply materials, fog, bounded weather, and quality settings; they never take collision, navigation, progression, or save ownership.

Rain City uses ten original wet-city families generated from editable Material Maker graphs. Mount Hood began as a locked, presentation-only foundry and is now governed by D-016. Its ten snow/lodge/lift families support the public BETA route while the standalone foundry gallery remains a development-only artifact.

## D-014 — High-resolution 2.5D is the production constraint

Cobie remains a high-resolution retro 2.5D shooter: authored low-poly 3D environments carry collision, navigation, materials, lighting, and landmarks, while original directional billboard sprites carry character detail and readable animation. A pure pixel-art rewrite is rejected because it would not solve the actual consistency problems—sprite scale, baselines, animation vocabulary, collision agreement, and environmental authorship—and would discard the existing visual direction.

All manifested sprite atlases use a fixed grid and feet baseline and record opaque-frame height, intended world height, and `pixel_size = intended_world_height / opaque_frame_height`. Every mission follows the distinct identity matrix in `docs/ART_BIBLE.md`; shared systems are reusable, but environments cannot be mere palette swaps. Human review retains taste and cohesion ownership, while scale metadata, imports, safe areas, performance, and malformed captures are mechanical gates.

## D-013 — Cobie HUD portrait uses two unmistakable health states

The owner-selected Set A portrait is the sole HUD art direction. Cobie uses a clean portrait at 65–100% health and the most visibly damaged portrait below 65%; the nuanced middle image is intentionally omitted because it did not read distinctly at gameplay size. Runtime assets are 512×512 tight crops, the controller draws consistent HUD chrome, and source concepts remain under `assets/source/ui/` with provenance.

## D-011 — Audited local agentic game-development toolchain

Godot and Blender automation are privileged localhost-only development tools, not game dependencies. The permanent Godot MCP is an audited, locally pinned fork of `alexmeckes/godot-mcp` because it alone passed the required live InputMap, screenshot, output, and runtime-state capability gate. Its Node dependencies are upgraded to a zero-known-vulnerability production audit. Its temporary runtime autoload is removed when the plugin exits, and `tools/release_validate.sh` fails if bridge files or settings are present. The upstream package currently lacks a distributable top-level license file, so the bridge is not vendored into this repository.

Blender MCP is pinned locally with telemetry and all external asset services disabled. Blender output enters the game only as an intentional exported asset with provenance. TrenchBroom/FuncGodot and GdUnit4 remain isolated pilots until their acceptance gates pass; neither can replace the stock Godot test entry point or become an export dependency by default.

## D-009 — Fixed-speed twin-stick response with bounded assistance

The right stick remains a rate-based aiming control: displacement controls angular speed, not an unbounded swipe delta. Fine aim uses a configurable response curve and time-based smoothing; sustained outer-ring input receives a delayed, bounded turn boost; visible targets may reduce angular rate through configurable friction. No gyro or swipe-look is added in this pass. Profiles live in typed Resources and transient response state lives outside the player controller.

## D-010 — Future levels are illustrated promises, not false routes (superseded for Vancouver by D-012 and Mount Hood by D-016)

Moon and Ventura Pier remain original illustrated locked mission cards with no scene route. Vancouver followed this rule through Alpha.8 and is governed by D-012; Mount Hood is governed by D-016.

## D-012 — Public development uses explicit beta routes

Vancouver Waterfront is public from Alpha.9 onward because its shared mission/runtime contracts, complete route, persistence, encounters, and reset behavior pass automated gates. Its card, action, status, and opening caption all say `BETA` or public work in progress. Public accessibility is not a claim of finished art, balance, pacing, hardware validation, or human completion. Later missions stay locked until they reach an equivalent minimum contract.

## D-008 — iPad uses fixed twin-stick rate aiming

**Status:** accepted from owner direction on 2026-07-12.

The Web/iPad control model uses a left movement stick and a right aiming stick,
with action buttons retaining independent finger ownership. Right-side swipe look
is removed because a fixed rate stick is more discoverable, repeatable, and
compatible with simultaneous fire. Defaults are adjustable through size and
position presets and mirror completely for left-handed play. Aim advances during
physics ticks, making it independent of browser touch-event frequency.

## D-001 — Standard Godot 4.7 and Compatibility renderer

**Status:** accepted by PRD.

Use GDScript with the standard Godot 4.7 stable build and `gl_compatibility`. The original 320×180 baseline was superseded by D-007’s 640×360 clarity pass. This preserves native macOS and Web export support without C# or a custom-renderer dependency.

## D-002 — Explicit, limited autoload layer

**Status:** accepted by PRD.

Keep the autoload layer explicit and limited to cross-scene services documented in `project.godot`. D-007 adds event indexing, pressure budgeting, and quality selection because each spans independently loaded scenes; entity and mission state remain scene-owned.

## D-003 — Dependency-free core test entry point

**Status:** accepted.

Keep `tests/run_tests.gd` runnable by stock Godot so repository and CI validation do not depend on an add-on. Feature suites may use helpers beneath `tests`, but the canonical command remains available in a clean checkout.

## D-004 — Unsigned Universal macOS ZIP in CI

**Status:** accepted with release limitation.

CI exports an unsigned Universal macOS ZIP and a single-threaded Web build. Signing and notarization require owner credentials and are not simulated.

## D-005 — Clean-retro world rendering and illustrated enemy sprites

**Status:** accepted from owner visual feedback on 2026-07-10.

Use Godot's `canvas_items` stretch mode with original, camera-facing high-resolution illustrations; retain underlying 3D collision, telegraphs, AI, weak points, hit reactions, and boss logic. D-007 raises the internal baseline and normalizes UI rather than retaining the old 320×180 pixelated presentation.

## D-006 — Resource-driven mission contracts

**Status:** accepted for production Phase 1–2.

Objectives, encounters, difficulty profiles, and each mission's content inventory use typed custom Resources under `resources/`. Reusable runtime behavior lives in `scripts/gameplay`; mission controllers translate local signals into semantic objective/encounter events. This avoids a new autoload, keeps Web compatibility, allows headless validation, and prevents future missions from copying Salmon Creek's hard-coded wave and progression tables.
## D-007 — World-class vertical-slice foundation

- Salmon Creek remains the definitive slice; Vancouver stayed locked through Alpha.8 and is public only under D-012's explicit beta contract.
- Internal rendering moves from 320×180 nearest-filtered output to 640×360 with linear canvas filtering. UI keeps the original proportions through a 2× theme scale and normalized fixed panels.
- Checkpoints use schema v3 and persist objective, completed-encounter, and secret snapshots. Live actors/timers/projectiles intentionally restart from authored state.
- Frequent interaction and auto-aim queries use event-maintained registries. A 250 ms route-recovery timer replaces per-physics-frame fallback checks.
- Web/mobile and native quality budgets are typed Resources selected automatically, with manual override reserved in settings.
- Imported audio samples become the production path through `AudioCueSet`; synthesized audio remains an explicit fallback until manifested samples exist.
- Local playtest metrics contain gameplay/performance counters only, are written only on explicit local export, and have no network transport or identity fields.

## D-020 — Physical collectible pipeline

**Status:** accepted for the figurine V1 sprint, 2026-07-29.

A new `cobie-collectible/` sub-project produces a 140 mm static resin display
figurine of Cobie via image-to-3D, Blender consolidation, and outsourced resin
printing. It is deliberately isolated from the game runtime: it carries a
`.gdignore`, contains no Godot resources, and is not referenced by any packed
scene.

- **Millimetre scale contract.** The figurine authors at 1 Blender unit = 1 mm,
  departing from the game's 1 unit = 1 m. STL carries no units and every print
  service reads a unit as one millimetre, so authoring in millimetres makes the
  exported number literally correct. The deviation is stamped into the `.blend`
  as a scene custom property.
- **Generation never goes through an MCP.** Image-to-3D runs as hosted browser
  demos and arrives as files. This preserves `docs/design/agentic-toolchain.md`'s
  rule that external asset services (Poly Haven, Sketchfab, Hyper3D, Hunyuan)
  stay disabled in the Blender MCP. BlenderMCP remains optional, local, and
  scoped to `cobie-collectible/`; scripts stay authoritative.
- **Python 3.13 for this sub-project only.** `bpy` 5.2.0 publishes cp313 wheels
  only. `tools/visual_quality` stays on >=3.11.
- **Print checks are reimplemented, not delegated.** Blender's 3D Print Toolbox
  is absent from the `bpy` PyPI wheel, so manifold, thickness, floating-shell
  and balance checks are implemented on trimesh and pymeshlab. They run
  headless, fail with specific numbers, and are unit-tested against controls.
- **Collectible tests are not in `tools/release_validate.sh`.** That script runs
  its Python tests under bare `python3`; these require numpy, trimesh and scipy.
- **Generator choice is deliberately swappable.** The bakeoff consumes any GLB
  from any source, normalises it, and scores it on neutral clay — so a new
  generator (e.g. TRELLIS.2, released mid-project) slots in without pipeline
  changes, per the PRD nonfunctional requirement. Hosted-only remains a
  hardware fact, not a preference: TRELLIS.2 requires Linux plus an NVIDIA GPU
  with at least 24 GB VRAM.

## D-SC1 — 2026-11-11 full Salmon Creek priority

Explicit owner direction makes the complete Salmon Creek mission the definitive local sprint target, superseding Rain City-first ordering and opening-only restrictions. Preserve Rain City source/history and all human/device gates. No new content breadth, paid services, remote publication, or installed-build replacement. Actual reward interaction and bounded collision-aware boss attacks are required contracts; direct callback tests cannot certify player completion.

WCB-SC1 integration contract: Salmon Creek retains its procedural route and two existing checkpoints. Its manifest explicitly opts into `presentation_uses_encounter_zones`; all five ZonePresentationProfiles must match its real encounter registry. Route-authored missions retain mandatory route validation. No synthetic checkpoint/patrol data is introduced merely to satisfy presentation validation. A focused test rejects missing profiles and accidental removal of this opt-in.

WCB-SC1 bridge safety exception: recorded ordinary boss-entry strafing fell beside ConnectorD. Add low guardrails while preserving the10m bridge width, all gate placements and bidirectional center traversal. World-builder owns physics/navigation; the Blender kit owns only matching caps/ribs. Four lateral, four outer-lab forward/diagonal, and two center real-capsule regressions plus navigation/route contracts gate the change.

### WCB-SC1 • Private Raincheck integration, December 11, 2026

The November override still governs mission order. The title preloads the real field on rendered Compatibility targets. Only detached rendering samples are warmed. The parked world has no active gameplay until the existing route commits. SceneRouter keeps a single Music voice alive across the four front-end scenes, fades it on exit and owns teardown. The active menu stays responsible for its own focus, gestures and sound effects. The private project uses a distinct user data namespace, including when the packaged binary is invoked directly. The review launcher also redirects the home directory and save slots. A future public release must deliberately restore the normal profile policy.

Input remains in the existing adapter. The live player consumes one timed jump edge on the floor or during coyote time, clears it on respawn, transport or input cancellation, and caps the two-dimensional movement vector without amplifying small analog input. Reversal acceleration is a profile setting. Authored state changes and hit tints stay immediate while sprite displacement eases between poses. The shared controller and visual-only landmark nodes add no autoload or save key.

## D-021 — Focus loss retires only locally owned physical input

The input service delegates its existing keyboard/mouse event cache to `PhysicalInputState` and clears that owner on application focus loss. Only a discrete action whose removed physical source was its last held source is rearmed. Shared touch/controller/engine action state, profile/device/calibration, axis latches and player momentum are not reset. This keeps recovery local without a global input release; deterministic service/player regression evidence remains separate from OS/hardware acceptance.

## 2026-09-30 — Keep GUI touch mouse emulation out of player action matching

A fresh packaged Web Pause-only touch consumed a Barkshot round. Keep Godot GUI emulation enabled, but reject device-emulated mouse-button events in PlayerInputAdapter.event_action before named-action matching. MobileControls already emits explicit named actions; physical mouse remains supported. Do not globally release or disable input to solve this ownership mismatch. Exact real-player negative/positive regression and fresh packaged controls are required; physical devices remain a separate gate.

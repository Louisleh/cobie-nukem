# Build and Release

## Blue Hour • 0.12.0-alpha.1

The local preview uses the Godot 4.7 stable standard binary and matching templates. The hosted Linux workflow uses the 4.7.1 patch and Python 3.11. Keep the editor, runner and export templates paired on each machine. The preview profile name is `Cobie Blue Hour Preview`.

For a fresh pair of exports run `QA_EXPORTS=1 bash tools/release_validate.sh` from the project root. Follow a successful run immediately with `SKIP_VALIDATION=1 bash tools/package_release.sh` on the same source. Running the packager without that environment variable repeats validation. Do not reuse a prior build directory after an edit without repeating export.

The `-site.zip` archive includes a launcher, illustrated controls and a versioned game under `play/`. The `-itch.zip` archive opens the game directly at its root. Serve either extracted folder over HTTP. The packaging check compares the site pack with the newly exported Web pack. Keep unsigned or locally signed Mac builds off the public release.

The historical notes below describe previous candidates and the general release process.

## Toolchain pin

Use the standard Godot **4.7.1 stable** executable and matching export templates. Do not use a .NET editor/build. `project.godot` declares the `4.7` and `GL Compatibility` features; CI requests 4.7.1 explicitly to match the recovered workstation baseline.

Verify locally:

```bash
godot --version
godot --headless --path . --editor --quit
```

The version output must begin with `4.7`. A newer patch in the 4.7 stable line is acceptable after recording the exact version in release evidence. An RC/dev build is not a release toolchain.

## Local validation

```bash
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --path . --quit-after 5
```

The editor import catches resource/import/parser failures. The test runner checks contracts and feature suites. The bounded runtime launch catches bootstrap/autoload failures.

Interactive commands:

```bash
godot --editor --path .
godot --path .
godot --path . -- --input-diagnostics
```

Arguments after `--` are passed to the game and are read through `OS.get_cmdline_user_args()`.

## Export templates

In Godot, install the templates matching the exact editor version via **Editor → Manage Export Templates**. CI installs them through the setup action.

For a read-only prerequisite check, run `python3 tools/workstation_doctor.py --ios` (omit `--ios` for Web/macOS only). It validates the exact embedded template version and ZIP integrity, reports disk headroom, and checks the source bridge boundary. Use `--require-headroom` before expensive captures or parallel builds to require the chosen 20 GiB scratch reserve. Exit zero with `WARN` is not release acceptance: native iOS signing/device gates and optional MCPs are separate, and fresh import/tests/exports are still required. Run its regression tests with `python3 -m unittest discover -s tools/tests -p test_workstation_doctor.py -v`.

The recovered Mac mini installation contains the official 4.7.1 Web, macOS and iOS template subset; Android/Linux/Windows templates are not claimed installed. The verified archive SHA-256 is recorded in the dated environment receipt. Install additional targets explicitly rather than assuming a complete all-platform template bundle.

### macOS

```bash
mkdir -p builds/macos
godot --headless --path . --export-release macOS builds/macos/CobieNukem.zip
```

The preset targets a Universal binary and intentionally performs no code signing or notarization. Those steps require owner-controlled Apple credentials and an explicit release process. Unsigned local artifacts may trigger Gatekeeper warnings.

### Web

```bash
mkdir -p builds/web
godot --headless --path . --export-release Web builds/web/index.html
python3 -m http.server 8060 --directory builds/web
```

Open `http://localhost:8060`. The preset is single-threaded and does not require cross-origin isolation headers. Production hosting must use HTTPS. Browser input activation begins after user interaction and keyboard/mouse remains the supported baseline.

### Distribution packages

After both exports pass, stage the landing page and create verified distribution archives:

```bash
SKIP_VALIDATION=1 bash tools/package_release.sh
python3 -m http.server 8060 --directory builds/pages
```

Omit `SKIP_VALIDATION=1` to have the packager rerun the full validator and both exports itself. The itch.io ZIP is verified to contain `index.html`, `index.js`, `index.pck`, and `index.wasm` at archive root. `builds/packages/SHA256SUMS.txt` records both distribution archives. See [DEPLOYMENT.md](DEPLOYMENT.md) for host-specific instructions.

## CI behavior

`.github/workflows/ci.yml` runs the full release validator, macOS/Web exports, package verification, and evidence upload on pull requests and `main`. A `main` build publishes the tested Pages artifact: a static landing page at `/` and the Godot build under `/play/`, when Pages is enabled for GitHub Actions in repository settings.

CI does not notarize, claim physical hardware testing, perform a gameplay feel assessment, or establish asset licensing. Those remain explicit release checks.

## Release evidence

### WCB-SC1 isolated local review

Local review packages are staged as `builds/SalmonCreek-Local-<source-sha>/` with `BUILD-RECEIPT.json`, Web files, a macOS archive/app, and `Launch Salmon Creek.command`. Use the launcher so campaign writes go to that candidate's `review-saves` directory. Application preferences still use the existing preferences; back them up before tests that change settings. Do not launch the `.app` directly for automated review.

Run the launcher directly, without `--path`: the release executable rejects that option. Before attaching UI automation, confirm that the isolated process actually started. UI app lookup can launch a stopped app without the launcher's environment; after Quit, confirm exit through process inspection or app inventory instead of looking up the app again.

Capture **combined stdout/stderr** as well as any Godot `--log-file`. Shutdown diagnostics may appear only on stderr. A zero exit code or clean engine log alone does not establish a clean runtime. The release validator clears converted-resource caches and runs `tools/run_exported_contract.sh` against both actual PCKs; source resource checks do not replace those probes.

The WCB-SC1 save incident and runtime review holds are recorded in `KNOWN_ISSUES.md` and `WORLD_CLASS_BUILDOUT_LOG.md`. A staged package is not authorization to publish, overwrite an installed build, or claim human/device acceptance.

The frozen `7d20dc6` local package uses the matching Godot 4.7 debug template for macOS because a minimal particle-only reproduction isolates a shutdown diagnostic to the release template. The window identifies itself as DEBUG; no remote debugger or development bridge is enabled. The Web package remains a release export, and `macos-release-hold/` preserves the failed release-native artifact. Reproduce the additional Mac export with:

```bash
bash tools/run_godot_safe.sh --timeout 900 -- --headless --path . --export-debug macOS builds/macos-local-debug/CobieNukem.zip
```

The debug PCK also passes `tools/validate_export_pack.py` and `tools/run_exported_contract.sh`; actual packaged UI/combined-output verification is recorded separately. This local workaround does not clear the release-template shutdown gate.

For a release candidate, record in release notes:

- commit and game version;
- exact Godot/editor and export-template version;
- commands and exit codes;
- artifact names, sizes, and SHA-256 hashes;
- native macOS model/OS/manual playthrough result;
- Chrome and Safari Web playthrough result;
- controller models physically tested, adapter/hub, and diagnostics report;
- remaining known issues and any unverified Definition of Done item.

Signing and notarization are a later credentialed operation. Never place certificates, profiles, API keys, or `export_credentials.cfg` in the repository.

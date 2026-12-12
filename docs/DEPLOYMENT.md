# Deployment

## Produce verified artifacts

Install Godot 4.7 stable plus matching export templates, then run from the repository root:

```bash
QA_EXPORTS=1 bash tools/release_validate.sh
SKIP_VALIDATION=1 bash tools/package_release.sh
```

Outputs:

- `builds/web/` — raw Godot Web export.
- `builds/pages/` — static landing page at `/` and game at `/play/`.
- `builds/packages/cobie-nukem-0.12.0-alpha.1-itch.zip` — itch.io Web upload with `index.html` at ZIP root.
- `builds/packages/cobie-nukem-0.12.0-alpha.1-macos-unsigned.zip` — unsigned macOS build.
- `builds/packages/SHA256SUMS.txt` and `BUILD_INFO.txt` — distribution evidence.

Serve the staged site locally:

```bash
python3 -m http.server 8060 --directory builds/pages
```

Visit `http://127.0.0.1:8060/`; direct game URL is `http://127.0.0.1:8060/play/`. Do not open the HTML with `file://` because WebAssembly loading requires HTTP.

## GitHub and the hosted demo

The [public game repository](https://github.com/Louisleh/cobie-nukem) runs the release checks and builds Web and Mac exports on pull requests and pushes to main. The workflow uploads validation evidence and a Web package. The Mac package stays off the public artifact list.

Merging a change does not deploy the separate family-playtest site. When that site is updated, verify the version in-game, Web audio activation, pointer lock and the return path on the host. The standalone Web ZIP can also be served locally as described above.

## itch.io

1. Create or open the game project on itch.io.
2. Choose **HTML** as the project kind.
3. Upload only the versioned `*-itch.zip` from `builds/packages`.
4. Select **This file will be played in the browser**.
5. Enable fullscreen and choose a viewport suitable for 16:9 gameplay (1280×720 is the validation baseline).
6. Save as draft, open the itch preview, and test loading, audio activation, pointer lock, pause, death/retry, and one full route.
7. Compare the uploaded file’s local SHA-256 against `SHA256SUMS.txt` before publishing.

## macOS distribution

The produced ZIP is intentionally unsigned. For private playtests, disclose the Gatekeeper limitation. Public distribution needs Developer ID signing, hardened runtime review, notarization, and stapling performed with owner-controlled Apple credentials. Never commit certificates, passwords, profiles, API keys, or `export_credentials.cfg`.

## Hosting requirements

- HTTPS in production.
- `application/wasm` for `.wasm` and normal JavaScript MIME types.
- Byte-range requests and compression are recommended.
- Do not rewrite `/play/index.pck`, `.wasm`, `.js`, or worklet requests to the landing page.
- The current single-thread Web export does not require cross-origin isolation headers.

After any host/CDN change, clear cache or use a new asset revision, then repeat the Web manual matrix in `docs/RELEASE_AUDIT.md`.

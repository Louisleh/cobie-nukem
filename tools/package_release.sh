#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

RUNTIME_VERSION="$(sed -n 's/^const VERSION := "\([^"]*\)"/\1/p' scripts/core/build_info.gd | head -1)"
[[ -n "$RUNTIME_VERSION" ]] || { echo "ERROR runtime version missing from BuildInfo"; exit 1; }
VERSION="${VERSION:-$RUNTIME_VERSION}"
[[ "$VERSION" == "$RUNTIME_VERSION" ]] || { echo "ERROR package/runtime version mismatch"; exit 1; }
REVISION="${GITHUB_SHA:-$(git rev-parse --verify HEAD 2>/dev/null || printf unknown)}"
SHORT_REVISION="${REVISION:0:12}"
RUNTIME_REVISION="$(sed -n 's/^const REVISION := "\([^"]*\)"/\1/p' scripts/core/build_info.gd | head -1)"
[[ -n "$RUNTIME_REVISION" ]] || { echo "ERROR runtime revision missing from BuildInfo"; exit 1; }
PACKAGES_DIR="builds/packages"
PAGES_DIR="builds/pages"
WEB_CACHE_KEY="$(printf '%s-%s' "$VERSION" "$RUNTIME_REVISION" | tr -c 'A-Za-z0-9._-' '-')"

if [[ "${SKIP_VALIDATION:-0}" != "1" ]]; then
  QA_EXPORTS=1 bash tools/release_validate.sh
fi

required=(
  builds/web/index.html
  builds/web/index.js
  builds/web/index.pck
  builds/web/index.wasm
  builds/macos/CobieNukem.zip
  web/landing/index.html
  web/landing/styles.css
  assets/brand/cobie_nukem_cover.png
)
for path in "${required[@]}"; do
  [[ -s "$path" ]] || { echo "ERROR required package input missing/empty: $path"; exit 1; }
done

rm -rf "$PACKAGES_DIR" "$PAGES_DIR"
mkdir -p "$PACKAGES_DIR" "$PAGES_DIR/play" "$PAGES_DIR/assets"

cp -R builds/web/. "$PAGES_DIR/play/"
# macOS cloud-storage conflict copies use names such as `index 2.wasm`. They are
# byte-identical local debris, not Godot outputs, and must never inflate or ship
# inside a public archive even if the sync provider recreates them after export.
python3 - "$PAGES_DIR/play" <<'PY'
from pathlib import Path
import sys

for path in Path(sys.argv[1]).rglob("*"):
    if path.is_file() and " 2" in path.stem:
        path.unlink()
PY
# GitHub Pages and browsers may retain Godot's large immutable-looking index
# payloads between public alphas. Give every packaged release a distinct
# executable basename so an updated HTML shell can never boot an older PCK
# from memory or disk cache.
for extension in js pck wasm audio.position.worklet.js audio.worklet.js; do
  mv "$PAGES_DIR/play/index.$extension" "$PAGES_DIR/play/index-$WEB_CACHE_KEY.$extension"
done
python3 - "$PAGES_DIR/play/index.html" "$WEB_CACHE_KEY" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
cache_key = sys.argv[2]
html = path.read_text()
html = html.replace('"executable":"index"', f'"executable":"index-{cache_key}"')
for extension in ("js", "pck", "wasm"):
    html = html.replace(f'index.{extension}', f'index-{cache_key}.{extension}')
path.write_text(html)
PY
for extension in js pck wasm audio.position.worklet.js audio.worklet.js; do
  [[ -s "$PAGES_DIR/play/index-$WEB_CACHE_KEY.$extension" ]] || {
    echo "ERROR cache-keyed Pages payload missing: index-$WEB_CACHE_KEY.$extension"
    exit 1
  }
done
if find "$PAGES_DIR/play" -maxdepth 1 -type f \
    \( -name 'index.js' -o -name 'index.pck' -o -name 'index.wasm' \
       -o -name 'index.audio*.js' \) | grep -q .; then
  echo "ERROR unversioned cache-sensitive Pages payload survived packaging"
  exit 1
fi
cp web/landing/styles.css "$PAGES_DIR/styles.css"
cp web/landing/kickoff.js web/landing/pennant.svg "$PAGES_DIR/"
cp assets/ui/blue_hour/halftime.png assets/ui/blue_hour/comeback.png assets/ui/blue_hour/brass.ttf assets/ui/blue_hour/wordmark.svg "$PAGES_DIR/assets/"
cp assets/audio/music/mud_on_the_seats.wav "$PAGES_DIR/assets/mud-on-the-seats.wav"
cp assets/brand/cobie_nukem_cover.png "$PAGES_DIR/assets/cobie-nukem-cover.png"
sed -e "s/__BUILD_VERSION__/$VERSION/g" \
    -e "s/__GIT_REVISION__/$RUNTIME_REVISION/g" \
    web/landing/index.html > "$PAGES_DIR/index.html"
touch "$PAGES_DIR/.nojekyll"

python3 - "$VERSION" <<'PY'
from pathlib import Path
import sys
import zipfile

version = sys.argv[1]
for origin, kind in [("web", "itch"), ("pages", "site")]:
    source = Path("builds") / origin
    target = Path("builds/packages") / f"cobie-nukem-{version}-{kind}.zip"
    with zipfile.ZipFile(target, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in sorted(source.rglob("*")):
            if path.is_file() and not path.name.endswith(".import") and " 2" not in path.stem and path.name != ".DS_Store":
                archive.write(path, path.relative_to(source).as_posix())
    with zipfile.ZipFile(target) as archive:
        if archive.testzip() or "index.html" not in archive.namelist():
            raise SystemExit(f"Unreadable package {target}")
        if kind == "site":
            names = set(archive.namelist())
            if not {"kickoff.js", "styles.css", "play/index.html", "assets/wordmark.svg"} <= names:
                raise SystemExit("Missing site files")
            packs = [n for n in names if n.startswith("play/index-") and n.endswith(".pck")]
            if len(packs) != 1 or archive.read(packs[0]) != Path("builds/web/index.pck").read_bytes():
                raise SystemExit("The site must serve the validated Web pack")
PY

cp builds/macos/CobieNukem.zip "$PACKAGES_DIR/cobie-nukem-$VERSION-macos-unsigned.zip"

python3 - "$PACKAGES_DIR/cobie-nukem-$VERSION-itch.zip" <<'PY'
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1]) as archive:
    names = set(archive.namelist())
    required = {"index.html", "index.js", "index.pck", "index.wasm"}
    missing = sorted(required - names)
    if missing:
        raise SystemExit(f"ERROR itch.io archive missing root entries: {', '.join(missing)}")
    if any(name.startswith("builds/") for name in names):
        raise SystemExit("ERROR itch.io archive contains an extra builds/ directory")
PY

(
  cd "$PACKAGES_DIR"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum ./*.zip > SHA256SUMS.txt
  else
    shasum -a 256 ./*.zip > SHA256SUMS.txt
  fi
)

cat > "$PACKAGES_DIR/BUILD_INFO.txt" <<EOF
Cobie Nukem release package
Version: $VERSION
Git revision: $REVISION
Runtime gameplay/export revision: $RUNTIME_REVISION
Generated UTC: $(date -u +%FT%TZ)
Web entry: builds/web/index.html
Pages entry: builds/pages/index.html
Site archive: cobie-nukem-$VERSION-site.zip
itch.io archive: cobie-nukem-$VERSION-itch.zip
macOS archive: cobie-nukem-$VERSION-macos-unsigned.zip
EOF

echo "Packaged release $VERSION ($SHORT_REVISION)"
echo "  Pages: $PAGES_DIR/index.html"
echo "  itch.io: $PACKAGES_DIR/cobie-nukem-$VERSION-itch.zip"
echo "  macOS: $PACKAGES_DIR/cobie-nukem-$VERSION-macos-unsigned.zip"
cat "$PACKAGES_DIR/SHA256SUMS.txt"

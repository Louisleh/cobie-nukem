#!/usr/bin/env bash
set -euo pipefail
[[ $# -eq 1 && -f "$1" ]] || { echo 'Usage: run_exported_contract.sh PACK.pck'; exit 2; }
project_dir="$(cd "$(dirname "$0")/.." && pwd)"
pack_path="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
probe_dir="$(mktemp -d)"
trap 'rm -rf "$probe_dir"' EXIT
# Work outside the source project and require converted-resource remaps. The
# external test is excluded from exports; all observed game data comes from PCK.
# Read expected identity from this checkout, not from the artifact or a receipt.
build_info="$project_dir/scripts/core/build_info.gd"
read_identity() {
  sed -n "s/^const $1 := \"\([^\"]*\)\"$/\1/p" "$build_info"
}
version="$(read_identity VERSION)"
revision="$(read_identity REVISION)"
build_id="$(read_identity BUILD_ID)"
if [[ -z "$version" || -z "$revision" || -z "$build_id" ]]; then
  echo 'ERROR expected source build identity is incomplete'
  exit 1
fi
mkdir -p "$probe_dir/home" "$probe_dir/saves"
set +e
(
  cd "$probe_dir"
  env HOME="$probe_dir/home" CFFIXED_USER_HOME="$probe_dir/home" \
    XDG_DATA_HOME="$probe_dir/home/data" XDG_CONFIG_HOME="$probe_dir/home/config" \
    XDG_CACHE_HOME="$probe_dir/home/cache" COBIE_TEST_SAVE_ROOT="$probe_dir/saves" bash "$project_dir/tools/run_godot_safe.sh" --timeout 300 -- \
    --headless --main-pack "$pack_path" --script "$project_dir/tests/exported/resource_contract_probe.gd" -- --require-pack --expect-build "$version" "$revision" "$build_id"
) 2>&1 | tee "$probe_dir/probe.log"
status=${PIPESTATUS[0]}
set -e
[[ $status -eq 0 ]] || exit "$status"
if grep -Eq '^ERROR:|^SCRIPT ERROR:|instances? (was|were) leaked|resources? still in use|orphan nodes?' "$probe_dir/probe.log"; then
  echo 'ERROR: exported resource probe emitted engine diagnostics'
  exit 1
fi

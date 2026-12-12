#!/usr/bin/env python3
"""Reject development markers in exported PCK bytes; fail closed on I/O errors."""
import argparse
from pathlib import Path

FORBIDDEN_MARKERS = (
    b"godot_ai_bridge", b"GodotAIBridgeRuntime", b"production_asset_gallery",
    b"vertical_slice_capture", b"assets/models/pilot", b"assets/sprites/experiments",
    b"docs/evidence", b"cobie_production_pilot.blend", b"/Users/",
)


def inspect_pack(path: Path) -> None:
    payload = path.read_bytes()
    if not payload.startswith(b"GDPC"):
        raise ValueError(f"Not a standalone Godot PCK: {path}")
    for marker in FORBIDDEN_MARKERS:
        if marker in payload:
            raise ValueError(f"Forbidden development marker in {path}: {marker.decode()}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pack", type=Path)
    args = parser.parse_args()
    try:
        inspect_pack(args.pack)
    except (OSError, ValueError) as error:
        print(f"ERROR: {error}")
        return 1
    print(f"EXPORT PACK MARKERS: PASS ({args.pack})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

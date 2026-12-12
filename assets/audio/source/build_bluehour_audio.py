#!/usr/bin/env python3
"""Offline rendering and exact reproducibility checks for Off the Lead.

Run from a clean checkout with Python 3.11 and NumPy 2.1.2.
   python3 -B assets/audio/source/build_bluehour_audio.py --check
   python3 -B assets/audio/source/build_bluehour_audio.py
"""
import argparse
from hashlib import sha256
import io
from pathlib import Path
import re
import sys
import wave

import numpy as np

sys.dont_write_bytecode = True
from bluehour_instruments import RATE
from bluehour_score import BOOKS, LEVELS, PARTS, arrange, arrangements
from bluehour_foley import STEPS, WORLD, ambient, bark, bounce, paw, ui_sound

ROOT = Path(__file__).resolve().parents[1]
UI = ("move", "accept", "back", "pickup", "secret", "victory", "hit", "hurt", "error")


def render():
    for map_id in BOOKS:
        for state in LEVELS:
            for part in range(arrangements(map_id, state)):
                name = f"{map_id}_{state}{PARTS[part]}"
                yield f"music/{name}.wav", arrange(map_id, state, part), True
    for name in WORLD:
        yield f"ambience/{name}.wav", ambient(name), True
    for variant in range(3):
        yield f"characters/cobie_bark_{variant+1:02d}.wav", bark(variant), False
        yield f"ui/bounce_{variant+1:02d}.wav", bounce(variant), False
        for surface in STEPS:
            yield f"footsteps/{surface}_{variant+1:02d}.wav", paw(surface, variant), False
    for name in UI:
        yield f"ui/{name}.wav", ui_sound(name), False


def encoded(samples):
    buf = io.BytesIO()
    with wave.open(buf, "wb") as wav:
        wav.setparams((1, 2, RATE, 0, "NONE", ""))
        wav.writeframes(np.rint(samples * 32767).astype("<i2").tobytes())
    return buf.getvalue()


def import_settings(path, length, loop):
    """Keep Godot-generated UIDs and import destinations intact."""
    text = path.read_text() if path.is_file() else '[remap]\n\nimporter="wav"\n\n[params]\n'
    settings = {"edit/loop_mode": 2 if loop else 1, "edit/loop_begin": 0,
                "edit/loop_end": length if loop else -1, "compress/mode": 2 if loop else 0}
    for key, value in settings.items():
        if f"{key}=" in text:
            text = re.sub(f"^{key}=.*$", f"{key}={value}", text, flags=re.MULTILINE)
        else:
            text += f"{key}={value}\n"
    return text


def store(path, data, check):
    if path.is_file() and path.read_bytes() == data:
        return
    if check:
        raise ValueError(f"Stale or missing {path.relative_to(ROOT)}")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true", help="Check committed bytes without writing files")
    args = ap.parse_args()
    files = set()
    loops = 0
    seconds = 0.0
    for name, samples, loop in render():
        if not np.isfinite(samples).all() or np.max(abs(samples)) > .90:
            raise ValueError(f"Invalid level in {name}")
        if loop:
            if len(samples) > 10*RATE or abs(samples[0]-samples[-1]) > .001:
                raise ValueError(f"Loop discontinuity or length in {name}")
            loops += 1
        seconds += len(samples) / RATE
        path = ROOT / name
        wav = encoded(samples)
        digest = sha256(wav).digest()
        if digest in files:
            raise ValueError(f"Repeated audio file {name}")
        files.add(digest)
        store(path, wav, args.check)
        meta = path.with_suffix(".wav.import")
        store(meta, import_settings(meta, len(samples), loop).encode(), args.check)
    entries = [f"{sha256(p.read_bytes()).hexdigest()}  {p.relative_to(ROOT)}"
               for p in sorted(ROOT.rglob("*.wav"))]
    store(ROOT / "SHA256SUMS.txt", ("\n".join(entries) + "\n").encode(), args.check)
    print("Verified" if args.check else "Rendered", f"{len(files)} original WAVs, "
          f"{loops} loops, {seconds:.2f}s, {len(entries)} total hashes")


if __name__ == "__main__":
    main()

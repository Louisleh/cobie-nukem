#!/usr/bin/env python3
"""Regression for early matches lost by a strings/grep-q SIGPIPE pipeline."""
from pathlib import Path
import tempfile
import unittest

from validate_export_pack import FORBIDDEN_MARKERS, inspect_pack


class ExportPackScannerTests(unittest.TestCase):
    def test_large_early_and_late_markers_are_rejected(self):
        # Exceeds pipe capacity: the former strings | grep -q under pipefail
        # returned 141 for an early match and incorrectly accepted the pack.
        padding = b"ordinary resource name\n" * 450_000
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "fixture.pck"
            for marker in FORBIDDEN_MARKERS:
                for content in (marker + padding, padding + marker):
                    path.write_bytes(b"GDPC\0" + content)
                    with self.subTest(marker=marker, early=content.startswith(marker)):
                        with self.assertRaises(ValueError):
                            inspect_pack(path)

    def test_clean_bytes_and_missing_or_invalid_files(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "fixture.pck"
            with self.assertRaises(OSError):
                inspect_pack(path)
            path.write_bytes(b"GDPC\0res://scenes/levels/episode_1_level_1.tscn\0")
            inspect_pack(path)
            path.write_bytes(b"not a pack")
            with self.assertRaises(ValueError):
                inspect_pack(path)


if __name__ == "__main__":
    unittest.main()

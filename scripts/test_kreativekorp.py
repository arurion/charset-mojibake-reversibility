#!/usr/bin/env python3
"""Tests for the KreativeKorp charsets parser in parse_all.py.

Source: github.com/kreativekorp/charsets @ 0d9db295 (tables/*.txt),
fetched into .sources/ by fetch_sources.py.  No license is stated
upstream; only mapping facts are extracted, with attribution to
KreativeKorp / Rebecca Bettencourt (see THIRD_PARTY_NOTICES.md).
Run: python3 scripts/test_kreativekorp.py
"""

import sys
import unittest
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

# Skip cleanly when pinned sources have not been fetched (.sources/ absent).
_REQUIRED_SOURCES = ['kreativekorp-charsets']
_missing = [d for d in _REQUIRED_SOURCES if not (P.SOURCES / d).exists()]
if _missing:
    print(f"SKIP: test_kreativekorp.py: .sources/ missing {_missing} (run scripts/fetch_sources.py)")
    sys.exit(0)

SPECS_LIST = P.parse_kreativekorp()
SPECS = {s["id"]: s for s in SPECS_LIST}


def entries(eid, bs):
    return [(cps, flag) for b, cps, flag in SPECS[eid]["mappings"] if b == bs]


class TestKreativeKorp(unittest.TestCase):
    def test_counts(self):
        # 849 files at the pinned commit = 632 real tables + 217 aliases.
        self.assertEqual(len(SPECS_LIST), 849)
        self.assertEqual(len(SPECS), 849)
        unique = {id(s["mappings"]) for s in SPECS_LIST}
        self.assertEqual(len(unique), 632)
        self.assertEqual(Counter(s["uconv_class"] for s in SPECS_LIST),
                         {"SBCS": 776, "MBCS": 73})

    def test_alias_resolution(self):
        # x-IBM037 is an alias file pointing at x-IBM037-generic.
        self.assertIs(SPECS["kreative:x-IBM037"]["mappings"],
                      SPECS["kreative:x-IBM037-generic"]["mappings"])
        # Alias chains (alias -> alias -> table) resolve too.
        self.assertIn("kreative:x-apple2c-apple", SPECS)
        self.assertTrue(SPECS["kreative:x-apple2c-apple"]["mappings"])

    def test_ebcdic_detection(self):
        ibm037 = SPECS["kreative:x-IBM037"]
        self.assertEqual(ibm037["charset_family"], "EBCDIC")
        self.assertIn(((0x41,), 0), entries("kreative:x-IBM037", (0xC1,)))
        self.assertIn(((0x20,), 0), entries("kreative:x-IBM037", (0x40,)))
        # ASCII-based IBM tables are not EBCDIC.
        self.assertEqual(SPECS["kreative:x-windows-932"]["charset_family"],
                         "ASCII")

    def test_retro_and_video_variants(self):
        self.assertIn(((0x41,), 0), entries("kreative:x-trs80m3", (0x41,)))
        # Video-memory and interchange variants are kept as separate specs.
        self.assertIn("kreative:x-trs80m3-video", SPECS)
        self.assertIn("video", SPECS["kreative:x-trs80m3-video"]["name"])

    def test_multibyte_and_flags(self):
        w932 = SPECS["kreative:x-windows-932"]
        self.assertEqual(w932["uconv_class"], "MBCS")
        self.assertIn(((0x3042,), 0), entries("kreative:x-windows-932",
                                              (0x82, 0xA0)))
        flags = Counter(f for s in SPECS_LIST for _, _, f in s["mappings"])
        # Roundtrip |0, encode-only |1 and decode-only |3 all occur.
        self.assertEqual(set(flags), {0, 1, 3})

    def test_multi_codepoint(self):
        # Directional variants map one byte to U+202D+0020+202C etc.
        found = [1 for bs, cps, _ in SPECS["kreative:x-MacArabic-dir"]["mappings"]
                 if bs == (0x20,) and cps == (0x202D, 0x20, 0x202C)]
        self.assertTrue(found)

    def test_source_attribution(self):
        for s in SPECS_LIST:
            self.assertEqual(s["source"], "kreativekorp-charsets")
            self.assertTrue(s["source_file"].startswith(
                ".sources/kreativekorp-charsets/tables/"))


if __name__ == "__main__":
    unittest.main()

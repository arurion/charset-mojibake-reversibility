#!/usr/bin/env python3
"""Known-vector tests for the .NET CodePages parser in parse_all.py.

Source: dotnet/runtime System.Text.Encoding.CodePages (MIT), pinned in
sources.lock.json.  Run: python3 scripts/test_dotnet.py
"""

import sys
import unittest
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

# Skip cleanly when pinned sources have not been fetched (.sources/ absent).
_REQUIRED_SOURCES = ['dotnet']
_missing = [d for d in _REQUIRED_SOURCES if not (P.SOURCES / d).exists()]
if _missing:
    print(f"SKIP: test_dotnet.py: .sources/ missing {_missing} (run scripts/fetch_sources.py)")
    sys.exit(0)

SPECS = {s["id"]: s for s in P.parse_dotnet_codepages()}


def entries(eid, bs):
    return [(cps, flag) for b, cps, flag in SPECS[eid]["mappings"] if b == bs]


class TestDotnetCodePages(unittest.TestCase):
    def test_counts(self):
        # 109 codepages.nlp tables + 6 table-reuse aliases + 51932 EUC-JP
        # + 10 ISCII = 126 of the 132 supported code pages.  The other six
        # (50220/50221/50222/50225/52936/54936) are stateful/algorithmic
        # and covered by std:/whatwg: specs.
        self.assertEqual(len(SPECS), 126)
        self.assertEqual(Counter(s["uconv_class"] for s in SPECS.values()),
                         {"SBCS": 93, "MBCS": 33})
        for cp in (50220, 50221, 50222, 50225, 52936, 54936):
            self.assertNotIn(f"dotnet:cp{cp}", SPECS)
        for cp in range(57002, 57012):
            self.assertIn(f"dotnet:cp{cp}", SPECS)

    def test_sbcs_windows1252(self):
        self.assertIn(((0x20AC,), 0), entries("dotnet:cp1252", (0x80,)))
        # Undefined in Microsoft's table; .NET maps it to the C1 control.
        self.assertIn(((0x0081,), 0), entries("dotnet:cp1252", (0x81,)))
        flags = Counter(f for _, _, f in SPECS["dotnet:cp1252"]["mappings"])
        self.assertEqual(flags, {0: 256, 1: 442})  # best-fit encode only

    def test_dbcs_shift_jis(self):
        self.assertIn(((0x3042,), 0), entries("dotnet:cp932", (0x82, 0xA0)))
        self.assertIn(((0xFF61,), 0), entries("dotnet:cp932", (0xA1,)))
        flags = Counter(f for _, _, f in SPECS["dotnet:cp932"]["mappings"])
        # 398 best-fit decode-only, 86 best-fit encode-only.
        self.assertEqual(flags, {0: 9402, 3: 398, 1: 86})

    def test_table_reuse_aliases(self):
        self.assertEqual(SPECS["dotnet:cp51949"]["mappings"],
                         SPECS["dotnet:cp20949"]["mappings"])
        self.assertEqual(SPECS["dotnet:cp38598"]["mappings"],
                         SPECS["dotnet:cp28598"]["mappings"])

    def test_eucjp_derived_from_932(self):
        self.assertIn(((0x3042,), 0), entries("dotnet:cp51932", (0xA4, 0xA2)))
        # Halfwidth katakana gets the 0x8E lead byte.
        self.assertIn(((0xFF76,), 0), entries("dotnet:cp51932", (0x8E, 0xB6)))

    def test_iscii(self):
        # Devanagari default: 0xA4 = U+0905; ATR switch to Bengali.
        self.assertIn(((0x0905,), 0), entries("dotnet:cp57002", (0xA4,)))
        self.assertIn(((0x0985,), 0),
                      entries("dotnet:cp57002", (0xEF, 0x43, 0xA4)))
        self.assertIn(((0x0905,), 0),
                      entries("dotnet:cp57003", (0xEF, 0x42, 0xA4)))


if __name__ == "__main__":
    unittest.main()

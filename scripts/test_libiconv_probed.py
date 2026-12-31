#!/usr/bin/env python3
"""Tests for probed GNU libiconv tables (scripts/probe_libiconv.py).

Requires .sources/libiconv-probed/*.json (run probe_libiconv.py first);
skips if probing has not been run.
Run: python3 scripts/test_libiconv_probed.py
"""

import re
import sys
import unittest
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P
import probe_libiconv as PR

PROBED = P.parse_libiconv_probed()
SPECS = {s["id"]: s for s in PROBED}


def entries(eid, bs):
    return [(cps, flag) for b, cps, flag in SPECS[eid]["mappings"] if b == bs]


@unittest.skipUnless(PROBED, "run scripts/probe_libiconv.py first")
class TestLibiconvProbed(unittest.TestCase):
    def test_coverage_accounting(self):
        # 199 DEFENCODING entries = 112 header SBCS + 56 probed
        # + 20 algorithmic + 9 stateful + 2 local (excluded, see
        # probe_libiconv.py docstring).
        self.assertEqual(len(PR.TARGETS), 56)
        self.assertEqual(len(PR.EXCLUDED), 31)
        self.assertEqual(len(PROBED), 56)
        sbcs_ids = {s["id"] for s in P.parse_libiconv_sbcs()}
        self.assertEqual(len(sbcs_ids), 112)
        self.assertFalse(sbcs_ids & set(SPECS))
        # Every DEFENCODING stem is accounted for exactly once.
        stems = set()
        for def_file in sorted((P.SOURCES / "libiconv/lib").glob("encodings*.def")):
            txt = re.sub(r"/\*.*?\*/", "", def_file.read_text(
                encoding="utf-8", errors="replace"), flags=re.S)
            stems |= {m.group(2) for m in re.finditer(
                r'DEFENCODING\(\(\s*(.*?)\s*\),\s*([a-zA-Z0-9_]+),',
                txt, re.S)}
        accounted = ({i.split(":", 1)[1] for i in sbcs_ids}
                     | set(PR.TARGETS) | PR.EXCLUDED)
        self.assertEqual(stems, accounted)

    def test_johab(self):
        spec = SPECS["libiconv:johab"]
        self.assertEqual(spec["uconv_class"], "MBCS")
        self.assertEqual(len(spec["mappings"]), 17177)
        self.assertTrue(all(f == 0 for _, _, f in spec["mappings"]))

    def test_big5_2003(self):
        spec = SPECS["libiconv:big5_2003"]
        self.assertEqual(len(spec["mappings"]), 19710)
        flags = Counter(f for _, _, f in spec["mappings"])
        self.assertEqual(flags, Counter({0: 19706, 3: 4}))

    def test_known_vectors(self):
        # Shift_JIS あ, EUC-JP あ, GB18030 four-byte U+10000.
        self.assertIn(((0x3042,), 0), entries("libiconv:sjis", (0x82, 0xA0)))
        self.assertIn(((0x3042,), 0), entries("libiconv:euc_jp", (0xA4, 0xA2)))
        self.assertIn(((0x10000,), 0),
                      entries("libiconv:gb18030", (0x90, 0x30, 0x81, 0x30)))
        # Charset table: JIS X 0208 has no 1-byte words.
        jis = SPECS["libiconv:jisx0208"]
        self.assertEqual((jis["mb_cur_min"], jis["mb_cur_max"]), (2, 2))
        # TCVN encoder emits 2-byte combining sequences (|1) while the
        # decoder only yields single bytes.
        tcvn_flags = Counter(f for _, _, f in SPECS["libiconv:tcvn"]["mappings"])
        self.assertEqual(tcvn_flags, Counter({0: 192, 1: 128}))

    def test_analyze_profile(self):
        import analyze_all as A
        for eid in ("libiconv:johab", "libiconv:big5_2003",
                    "libiconv:jisx0208", "libiconv:ascii"):
            prof = A.build_profile(SPECS[eid])
            self.assertTrue(prof["exact_sig"])
            self.assertGreater(prof["defined_count"], 0)
        prof = A.build_profile(SPECS["libiconv:jisx0208"])
        self.assertEqual(prof["kind"], "charset-table")


if __name__ == "__main__":
    unittest.main()

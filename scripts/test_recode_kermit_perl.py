#!/usr/bin/env python3
"""Tests for the GNU recode / C-Kermit / Perl Encode parsers.

Sources are fetched into .sources/ by fetch_sources.py at pinned
versions (recode commit 5a5177f, C-Kermit 9.0.302 tarball, CPAN
Encode 3.26 / Encode-JIS2K 0.05 / Encode-HanExtra 0.23).
Run: python3 scripts/test_recode_kermit_perl.py
"""

import sys
import unittest
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

# Skip cleanly when pinned sources have not been fetched (.sources/ absent).
_REQUIRED_SOURCES = ['recode', 'kermit', 'perl-encode', 'perl-encode-jis2k', 'perl-encode-hanextra']
_missing = [d for d in _REQUIRED_SOURCES if not (P.SOURCES / d).exists()]
if _missing:
    print(f"SKIP: test_recode_kermit_perl.py: .sources/ missing {_missing} (run scripts/fetch_sources.py)")
    sys.exit(0)

RECODE = {s["id"]: s for s in P.parse_recode()}
KERMIT = {s["id"]: s for s in P.parse_kermit()}
PERL = {s["id"]: s for s in P.parse_perl_encode()}


def entries(specs, eid, bs):
    return [(cps, flag) for b, cps, flag in specs[eid]["mappings"]
            if b == bs]


class TestRecode(unittest.TestCase):
    def test_counts(self):
        # 158 RFC 1345 strip charsets + varia 3 + african 2 + vn 3
        # + AtariST 1.
        self.assertEqual(len(RECODE), 167)
        self.assertTrue(all(s["uconv_class"] == "SBCS"
                            for s in RECODE.values()))

    def test_strip_tables(self):
        self.assertIn(((0xE9,), 0),
                      entries(RECODE, "recode:ISO-8859-1", (0xE9,)))
        self.assertIn(((0xFC,), 0),
                      entries(RECODE, "recode:IBM437", (0x81,)))
        self.assertIn("recode:ANSI_X3.4-1968", RECODE)
        # Surfaces/escapes are not byte tables and stay out.
        for name in ("ANSEL", "ISO_5426", "CDC-NOS", "Bang-Bang"):
            self.assertNotIn(f"recode:{name}", RECODE)

    def test_explode_and_pool(self):
        # KEYBCS2 128 -> U+010C; unlisted bytes are identity.
        self.assertIn(((0x010C,), 0),
                      entries(RECODE, "recode:KEYBCS2", (128,)))
        self.assertIn(((0x41,), 0),
                      entries(RECODE, "recode:KEYBCS2", (0x41,)))
        # African explode with two code points.
        self.assertIn(((0x018E, 0x0301), 0),
                      entries(RECODE, "recode:AFRFUL-102-BPI_OCIL", (221,)))
        self.assertIn("recode:TCVN", RECODE)
        self.assertIn("recode:AtariST", RECODE)


class TestKermit(unittest.TestCase):
    def test_counts(self):
        # 92 unique x_to_unicode tables minus empty c1-display-controls.
        self.assertEqual(len(KERMIT), 91)

    def test_tables(self):
        # Mazovia 0x80 -> U+00C7 (128/0 table, base 0x80).
        self.assertIn(((0xC7,), 0), entries(KERMIT, "kermit:mazovia",
                                            (0x80,)))
        # British NRC 0x23 -> pound sign (94/33 table).
        self.assertIn(((0xA3,), 0), entries(KERMIT, "kermit:british",
                                            (0x23,)))
        # ELOT 927 0x61 -> capital alpha.
        self.assertIn(((0x391,), 0),
                      entries(KERMIT, "kermit:elot927-greek", (0x61,)))
        # DG International GR table base 0xA0; 0xFF is full block.
        self.assertIn(((0x2588,), 0),
                      entries(KERMIT, "kermit:dg-international", (0xFF,)))
        self.assertIn("kermit:short-koi", KERMIT)
        self.assertNotIn("kermit:c1-display-controls", KERMIT)


class TestPerlEncode(unittest.TestCase):
    def test_counts(self):
        # Encode 102 UCM (null.ucm empty) + GSM0338 + JIS2K 4
        # + HanExtra 16.
        self.assertEqual(len(PERL), 123)
        self.assertEqual(Counter(s["source"] for s in PERL.values()),
                         {"perl-encode": 103, "perl-encode-jis2k": 4,
                          "perl-encode-hanextra": 16})

    def test_tables(self):
        self.assertEqual(len(PERL["perl:cccii"]["mappings"]), 46089)
        self.assertIn("perl:symbol", PERL)
        self.assertIn("perl:AdobeZdingbat", PERL)
        self.assertIn("perl:euc-jisx0213", PERL)
        # GSM0338: septet 0x00 is '@', 0x1B 0x65 is euro sign.
        self.assertIn(((0x40,), 0), entries(PERL, "perl:gsm0338", (0,)))
        self.assertIn(((0x20AC,), 0),
                      entries(PERL, "perl:gsm0338", (0x1B, 0x65)))


if __name__ == "__main__":
    unittest.main()

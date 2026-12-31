#!/usr/bin/env python3
"""Tests for Adobe PDF encodings, CEA-608, WST Teletext, PCL symbol
sets and IANA-missing extras in parse_all.py.

Sources are fetched into .sources/ by fetch_sources.py at pinned
commits (see THIRD_PARTY_NOTICES.md).  Run:
python3 scripts/test_adobe_broadcast_iana.py
"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

# Skip cleanly when pinned sources have not been fetched (.sources/ absent).
_REQUIRED_SOURCES = ['adobe-agl', 'pdfminer', 'pdf-reader-encodings', 'libcaption', 'zvbi', 'ghostpdl', 'iana', 'recode']
_missing = [d for d in _REQUIRED_SOURCES if not (P.SOURCES / d).exists()]
if _missing:
    print(f"SKIP: test_adobe_broadcast_iana.py: .sources/ missing {_missing} (run scripts/fetch_sources.py)")
    sys.exit(0)

SPECS = {}
for fn in (P.parse_adobe_pdf_encodings, P.parse_cea608,
           P.parse_teletext_wst, P.parse_pcl_symbol_sets,
           P.parse_iana_missing_extra):
    for spec in fn():
        assert spec["id"] not in SPECS, spec["id"]
        SPECS[spec["id"]] = spec


def entries(eid, bs):
    return [(cps, flag) for b, cps, flag in SPECS[eid]["mappings"]
            if b == bs]


class TestAdobe(unittest.TestCase):
    def test_counts(self):
        adobe = [i for i in SPECS if i.startswith("adobe:")]
        self.assertEqual(len(adobe), 6)

    def test_spot_values(self):
        self.assertIn(((0x41,), 0),
                      entries("adobe:StandardEncoding", (0x41,)))
        self.assertIn(((0x20AC,), 0),
                      entries("adobe:WinAnsiEncoding", (0x80,)))
        self.assertIn(((0x00C4,), 0),
                      entries("adobe:MacRomanEncoding", (0x80,)))
        # MacRoman 0xCA is NBSP, not space (latin_enc lists both).
        self.assertIn(((0x00A0,), 0),
                      entries("adobe:MacRomanEncoding", (0xCA,)))
        self.assertIn(((0x02D8,), 0),
                      entries("adobe:PDFDocEncoding", (0x18,)))
        self.assertIn(((0x03B1,), 0),
                      entries("adobe:SymbolEncoding", (0x61,)))
        self.assertIn(((0x2701,), 0),
                      entries("adobe:ZapfDingbatsEncoding", (0x21,)))


class TestCea608(unittest.TestCase):
    def test_counts_and_wire_bytes(self):
        cea = [i for i in SPECS if i.startswith("cea608:")]
        self.assertEqual(len(cea), 6)
        self.assertIn(((0x00E1,), 0),
                      entries("cea608:basic-north-american", (0x2A,)))
        self.assertIn(((0x00AE,), 0),
                      entries("cea608:special-north-american",
                              (0x11, 0x30)))
        self.assertIn(((0x00C4,), 0),
                      entries("cea608:extended-german-danish",
                              (0x13, 0x30)))


class TestTeletext(unittest.TestCase):
    def test_counts(self):
        wst = [i for i in SPECS if i.startswith("wst:")]
        # Latin G0 primary + 13 national subsets + 12 other sets.
        self.assertEqual(len(wst), 26)

    def test_spot_values(self):
        self.assertIn(((0x00A4,), 0),
                      entries("wst:latin-g0-primary", (0x24,)))
        self.assertIn(((0x00A3,), 0),
                      entries("wst:latin-g0-english", (0x23,)))
        self.assertIn(((0x00C4,), 0),
                      entries("wst:latin-g0-german", (0x5B,)))
        self.assertIn(((0x0391,), 0), entries("wst:greek-g0", (0x41,)))
        self.assertIn(((0x2190,), 0), entries("wst:hebrew-g0", (0x5B,)))
        # Mosaics keep zvbi private-use assignments, explicitly.
        self.assertIn(((0xEE20,), 0),
                      entries("wst:g1-block-mosaic", (0x20,)))
        self.assertEqual(entries("wst:g1-block-mosaic", (0x40,)), [])


class TestPclAndIana(unittest.TestCase):
    def test_pcl_counts_and_spot(self):
        pcl = [i for i in SPECS if i.startswith("pcl:")]
        self.assertEqual(len(pcl), 14)
        for name in ("Ventura-US", "Ventura-International",
                     "Ventura-Math", "HP-Legal", "HP-Pi-font",
                     "HP-Math8", "HP-DeskTop", "Microsoft-Publishing",
                     "PC8-Danish-Norwegian", "PC8-Turkish"):
            self.assertIn(f"pcl:{name}", SPECS)
        self.assertIn(((0x00B6,), 0), entries("pcl:HP-DeskTop", (0xA1,)))

    def test_iana_extras(self):
        self.assertIn(((0x20AC,), 0),
                      entries("iana:Amiga-1251", (0xA4,)))
        self.assertEqual(len(SPECS["iana:Amiga-1251"]["mappings"]), 256)
        self.assertIn(((0x1EAE,), 0),
                      entries("iana:VIQR", tuple(b"A('")))
        self.assertIn(((0x0110,), 0),
                      entries("iana:VIQR", tuple(b"DD")))
        # us-dk &duplicate: primary |0 plus decode-only alternates.
        self.assertIn(((0x5B,), 0), entries("rfc1345:us-dk", (0x5B,)))
        self.assertIn(((0x00C6,), 3), entries("rfc1345:us-dk", (0x5B,)))
        self.assertIn("rfc1345:latin-lap", SPECS)
        self.assertIn("rfc1345:dk-us", SPECS)

    def test_exclusions_documented(self):
        for name in ("IBM-Symbols", "IBM-Thai", "SCSU", "BOCU-1",
                     "UNKNOWN-8BIT", "MNEMONIC"):
            self.assertIn(name, P.IANA_MISSING_EXCLUDED)
            self.assertTrue(P.IANA_MISSING_EXCLUDED[name])


if __name__ == "__main__":
    unittest.main()

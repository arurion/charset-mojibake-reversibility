#!/usr/bin/env python3
"""Known-vector tests for the OpenJDK / Microsoft parsers in parse_all.py.

Sources: Temurin 25.0.5.1+2 JDK probed tables
(.sources/openjdk-probed/, GPL-2.0-only with Classpath Exception) and
Microsoft "Windows Supported Code Page Data Files.zip" (111 tables,
no license stated; mapping facts only).  Both pinned in
sources.lock.json.  Run: python3 scripts/test_openjdk_microsoft.py
"""

import sys
import unittest
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

JDK = {s["id"]: s for s in P.parse_openjdk_probed()}
MS = {s["id"]: s for s in P.parse_microsoft_codepages()}


def entries(specs, eid, bs):
    return [(cps, flag) for b, cps, flag in specs[eid]["mappings"]
            if b == bs]


@unittest.skipUnless(JDK, "openjdk-probed not generated")
class TestOpenJdk(unittest.TestCase):
    def test_counts(self):
        # 152 of 173 charsets; 21 excluded in openjdk_probe.java
        # (algorithmic UTF/CESU-8, stateful ISO-2022, JISAutoDetect).
        self.assertEqual(len(JDK), 152)
        for stem in ("utf_8", "utf_16be", "cesu_8", "iso_2022_jp",
                     "x_jisautodetect", "x_windows_50220"):
            self.assertNotIn(f"openjdk:{stem}", JDK)
        for stem in ("x_ibm1364", "x_ibm1381", "x_ibm1383",
                     "x_iscii91", "big5_hkscs", "x_macroman",
                     "windows_31j", "x_ms932_0213", "jis_x0212_1990"):
            self.assertIn(f"openjdk:{stem}", JDK)

    def test_windows_31j(self):
        self.assertIn(((0x3042,), 0),
                      entries(JDK, "openjdk:windows_31j", (0x82, 0xA0)))
        self.assertIn(((0xFF61,), 0),
                      entries(JDK, "openjdk:windows_31j", (0xA1,)))

    def test_ebcdic_stateful_unwrapped(self):
        spec = JDK["openjdk:x_ibm930"]
        self.assertEqual(spec["uconv_class"], "EBCDIC_STATEFUL")
        self.assertEqual(spec["charset_family"], "EBCDIC")
        # DBCS words stored without SO/SI wrapping.
        self.assertIn(((0x3042,), 0),
                      entries(JDK, "openjdk:x_ibm930", (0x44, 0x81)))
        self.assertFalse(any(b[0] in (0x0E, 0x0F) and len(b) > 1
                             for b, _, _ in spec["mappings"]))

    def test_iscii91(self):
        # Byte 0xA1 = U+0901; encoder emits it but the decoder holds
        # it pending a possible nukta byte, so the single-byte word
        # is encode-only in the probed table.
        self.assertIn(((0x0901,), 1),
                      entries(JDK, "openjdk:x_iscii91", (0xA1,)))

    def test_jis_x0212_charset_table(self):
        spec = JDK["openjdk:jis_x0212_1990"]
        self.assertEqual((spec["mb_cur_min"], spec["mb_cur_max"]), (2, 2))
        self.assertEqual(len(spec["mappings"]), 6067)

    def test_gb18030(self):
        spec = JDK["openjdk:gb18030"]
        self.assertEqual(spec["mb_cur_max"], 4)
        self.assertIn(((0x20AC,), 0),
                      entries(JDK, "openjdk:gb18030", (0xA2, 0xE3)))


@unittest.skipUnless(MS, "microsoft zip not fetched")
class TestMicrosoft(unittest.TestCase):
    def test_counts(self):
        self.assertEqual(len(MS), 111)
        self.assertEqual(Counter(s["uconv_class"] for s in MS.values()),
                         {"SBCS": 95, "MBCS": 16})
        self.assertEqual(
            Counter(s["charset_family"] for s in MS.values()),
            {"ASCII": 77, "EBCDIC": 34})

    def test_cp1252(self):
        self.assertIn(((0x20AC,), 0),
                      entries(MS, "microsoft:cp1252", (0x80,)))
        # Undefined in the official table: decode to the C1 control
        # and roundtrip, as Windows does.
        self.assertIn(((0x0081,), 0),
                      entries(MS, "microsoft:cp1252", (0x81,)))
        flags = Counter(f for _, _, f in MS["microsoft:cp1252"]["mappings"])
        self.assertEqual(flags, {0: 256, 1: 442})  # best-fit encode only

    def test_cp932(self):
        self.assertIn(((0x3042,), 0),
                      entries(MS, "microsoft:cp932", (0x82, 0xA0)))
        self.assertIn(((0xFF61,), 0),
                      entries(MS, "microsoft:cp932", (0xA1,)))
        # Undefined single byte 0xA0 decodes to EUDC U+F8F0, roundtrip.
        self.assertIn(((0xF8F0,), 0),
                      entries(MS, "microsoft:cp932", (0xA0,)))
        flags = Counter(f for _, _, f in MS["microsoft:cp932"]["mappings"])
        self.assertEqual(flags, {0: 9401, 3: 404, 1: 85})

    def test_cp20127_ascii(self):
        # High bytes decode masked to 7 bits, do not encode back.
        self.assertIn(((0x0000,), 3),
                      entries(MS, "microsoft:cp20127", (0x80,)))
        flags = Counter(f for _, _, f in MS["microsoft:cp20127"]["mappings"])
        self.assertEqual(flags, {0: 128, 3: 128, 1: 398})


if __name__ == "__main__":
    unittest.main()

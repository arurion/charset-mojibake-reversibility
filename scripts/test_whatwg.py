#!/usr/bin/env python3
"""Known-vector tests for the WHATWG multi-byte encodings in parse_all.py.

Algorithms and index definitions: WHATWG Encoding Standard (Living
Standard), sections 5, 10, 11, 12, 13. https://encoding.spec.whatwg.org/
Run: python3 scripts/test_whatwg.py
"""

import sys
import unittest
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

# Skip cleanly when pinned sources have not been fetched (.sources/ absent).
_REQUIRED_SOURCES = ['whatwg']
_missing = [d for d in _REQUIRED_SOURCES if not (P.SOURCES / d).exists()]
if _missing:
    print(f"SKIP: test_whatwg.py: .sources/ missing {_missing} (run scripts/fetch_sources.py)")
    sys.exit(0)

SPECS = {s["id"]: s for s in P.parse_whatwg()}


def entries(eid, bs):
    """All (cps, flag) mappings for one byte sequence."""
    return [(cps, flag) for b, cps, flag in SPECS[eid]["mappings"] if b == bs]


def assert_mapping(case, eid, bs, cps, flag):
    case.assertIn((cps, flag), entries(eid, bs),
                  f"{eid} {bytes(bs).hex()} -> {cps} |{flag}")


class TestWhatwgMultibyte(unittest.TestCase):
    def test_all_seven_present(self):
        for eid in ("whatwg:big5", "whatwg:euc-jp", "whatwg:euc-kr",
                    "whatwg:gbk", "whatwg:gb18030", "whatwg:iso-2022-jp",
                    "whatwg:shift_jis"):
            self.assertIn(eid, SPECS)
        # UTF-8/16 duplicate std:* and replacement is not an encoding here.
        self.assertNotIn("whatwg:utf-8", SPECS)
        self.assertNotIn("whatwg:replacement", SPECS)

    def test_shift_jis(self):
        assert_mapping(self, "whatwg:shift_jis", (0x82, 0xA0), (0x3042,), 0)  # あ
        assert_mapping(self, "whatwg:shift_jis", (0xA1,), (0xFF61,), 0)       # ｡
        assert_mapping(self, "whatwg:shift_jis", (0x80,), (0x0080,), 0)
        # EUDC/PUA range (pointer 8836): decodes, encoder rejects -> |3.
        assert_mapping(self, "whatwg:shift_jis", (0xF0, 0x40), (0xE000,), 3)
        # U+00A5 encodes as 0x5C, which decodes as U+005C.
        assert_mapping(self, "whatwg:shift_jis", (0x5C,), (0x005C,), 0)
        assert_mapping(self, "whatwg:shift_jis", (0x5C,), (0x00A5,), 1)

    def test_big5(self):
        assert_mapping(self, "whatwg:big5", (0xA4, 0x40), (0x4E00,), 0)  # 一
        # HKSCS extension (pointer 942 < (0xA1-0x81)*157): decode-only.
        assert_mapping(self, "whatwg:big5", (0x87, 0x40), (0x43F0,), 3)
        # Pointer 1133 decodes to two code points, never re-encoded as-is.
        assert_mapping(self, "whatwg:big5", (0x88, 0x62), (0x00CA, 0x0304), 3)

    def test_euc_jp(self):
        assert_mapping(self, "whatwg:euc-jp", (0xA4, 0xA2), (0x3042,), 0)      # あ
        assert_mapping(self, "whatwg:euc-jp", (0x8E, 0xA1), (0xFF61,), 0)      # ｡ SS2
        # jis0212 via 0x8F (SS3) is decode-only.
        assert_mapping(self, "whatwg:euc-jp", (0x8F, 0xA2, 0xAF), (0x02D8,), 3)
        assert_mapping(self, "whatwg:euc-jp", (0x5C,), (0x00A5,), 1)

    def test_euc_kr(self):
        assert_mapping(self, "whatwg:euc-kr", (0xB0, 0xA1), (0xAC00,), 0)  # 가
        flags = Counter(f for _, _, f in SPECS["whatwg:euc-kr"]["mappings"])
        self.assertEqual(flags, Counter({0: 17176}))

    def test_gbk_gb18030(self):
        # GBK encoder emits 0x80 for U+20AC; gb18030 emits 0xA2 0xE3, so in
        # gb18030 the single byte 0x80 is decode-only.
        assert_mapping(self, "whatwg:gbk", (0x80,), (0x20AC,), 0)
        assert_mapping(self, "whatwg:gb18030", (0x80,), (0x20AC,), 3)
        assert_mapping(self, "whatwg:gb18030", (0xA2, 0xE3), (0x20AC,), 0)
        assert_mapping(self, "whatwg:gbk", (0xA2, 0xE3), (0x20AC,), 3)
        # Four-byte ranges form: U+10000. GBK decodes it (shared decoder)
        # but its encoder cannot emit it.
        assert_mapping(self, "whatwg:gb18030", (0x82, 0x62, 0x81, 0x30), (0x10000,), 0)
        assert_mapping(self, "whatwg:gbk", (0x82, 0x62, 0x81, 0x30), (0x10000,), 3)
        # Side-table PUA keeps its two-byte form; those bytes decode to a
        # different code point (which itself roundtrips), hence |1.
        assert_mapping(self, "whatwg:gb18030", (0xA6, 0xD9), (0xE78D,), 1)
        assert_mapping(self, "whatwg:gb18030", (0xA6, 0xD9), (0xFE10,), 0)
        # 0xA3 0xA0 decodes to U+3000 (not U+E5E5, which the encoder
        # rejects), but the encoder emits the earlier index pointer
        # 0xA1 0xA1 for U+3000, so 0xA3 0xA0 is decode-only.
        assert_mapping(self, "whatwg:gb18030", (0xA3, 0xA0), (0x3000,), 3)
        assert_mapping(self, "whatwg:gb18030", (0xA1, 0xA1), (0x3000,), 0)
        self.assertFalse(any(cps == (0xE5E5,) and flag in (0, 1)
                             for _, cps, flag in SPECS["whatwg:gb18030"]["mappings"]))

    def test_iso_2022_jp(self):
        spec = SPECS["whatwg:iso-2022-jp"]
        self.assertEqual(spec["uconv_class"], "ISO2022_STATEFUL")
        self.assertEqual(spec.get("algo"), "ISO-2022-JP")
        # ESC ( I katakana state is decoder-only.
        assert_mapping(self, "whatwg:iso-2022-jp", (0x1B, 0x28, 0x49, 0x21), (0xFF61,), 3)
        # Encoder emits ESC $ B, not ESC $ @.
        assert_mapping(self, "whatwg:iso-2022-jp",
                       (0x1B, 0x24, 0x42, 0x24, 0x22), (0x3042,), 0)  # あ
        assert_mapping(self, "whatwg:iso-2022-jp",
                       (0x1B, 0x24, 0x40, 0x24, 0x22), (0x3042,), 3)
        # Roman state for U+00A5.
        assert_mapping(self, "whatwg:iso-2022-jp", (0x1B, 0x28, 0x4A, 0x5C), (0x00A5,), 0)
        # Halfwidth katakana encodes through its fullwidth form (|1).
        full = entries("whatwg:iso-2022-jp", (0x1B, 0x24, 0x42, 0x21, 0x23))
        self.assertIn(((0x3002,), 0), full)
        self.assertIn(((0xFF61,), 1), full)


if __name__ == "__main__":
    unittest.main(verbosity=2)

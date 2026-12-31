#!/usr/bin/env python3
"""Small tests for export_converter_data table builders + aux.

Run: python3 scripts/test_export_converter.py
Full export is exercised separately with --limit (see module docstring).
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import export_converter_data as E
import parse_all as P

# Only the CNS 11643 aux tables read .sources/ (icu-data UCM); the rest of
# this file uses synthetic specs / Python codecs, so skip just that part
# when pinned sources have not been fetched.
_CNS_UCM = [P.SOURCES / "icu-data/charset/data/ucm" / name for name in
            ("aix-CNS11643.1986_1-4.3.6.ucm",
             "aix-CNS11643.1986_2-4.3.6.ucm")]
_HAS_CNS_UCM = all(p.exists() for p in _CNS_UCM)


def spec(mappings, sid="test:x"):
    return {"id": sid, "name": "X", "source": "test", "source_file": "-",
            "uconv_class": "MBCS", "charset_family": "ASCII",
            "mb_cur_min": 1, "mb_cur_max": 2, "subchar": None,
            "states": [], "mappings": mappings}


class SbcsTableTest(unittest.TestCase):
    def test_slots_flags_and_encode_only(self):
        table, stats = E.build_sbcs_table(spec([
            ((0x41,), (0x41,), 0),
            ((0x42,), (0x41,), 3),          # decode-only duplicate
            ((0x43,), (0x3042, 0x3044), 0),  # multi-codepoint slot
            ((0x44,), (0x20AC,), 1),         # encode-only
            ((0x45,), (0x41,), 1),           # encode-only but primary exists
            ((0x46, 0x47), (0x61,), 0),      # multibyte: ignored in SBCS
        ]))
        self.assertEqual(table["format"], "sbcs")
        self.assertEqual(table["slots"][0x41], 0x41)
        self.assertEqual(table["flags"][0x42], 3)
        self.assertEqual(table["slots"][0x43], [0x3042, 0x3044])
        self.assertIsNone(table["slots"][0x44])
        self.assertEqual(table["e"], [[0x44, 0x20AC]])
        self.assertEqual(stats["ignored_multibyte"], 1)

    def test_flag0_overrides_flag3_same_byte(self):
        table, _ = E.build_sbcs_table(spec([
            ((0x41,), (0x62,), 3),
            ((0x41,), (0x61,), 0),
        ]))
        self.assertEqual(table["slots"][0x41], 0x61)
        self.assertEqual(table["flags"][0x41], 0)


class WordsTableTest(unittest.TestCase):
    def test_primary_duplicate_decode_only_encode_only(self):
        table, stats = E.build_words_table(spec([
            ((0x82, 0xA0), (0x3042,), 0),   # primary
            ((0x82, 0xA1), (0x3042,), 0),   # duplicate |0 -> flag 4
            ((0x82, 0xA2), (0x3044,), 3),   # decode-only
            ((0x82, 0xA3), (0x3046,), 1),   # encode-only -> e
            ((0x41,), (0x41,), 0),
        ]))
        d = {(row[0], row[1]): row for row in table["d"]}
        self.assertEqual(d[(0x82A0, 2)][3], 0)
        self.assertEqual(d[(0x82A1, 2)][3], 4)
        self.assertEqual(d[(0x82A2, 2)][3], 3)
        self.assertNotIn((0x82A3, 2), d)
        self.assertEqual(table["e"], [[0x3046, 0x82A3, 2]])
        self.assertEqual(table["maxLen"], 2)
        self.assertFalse(stats["no_rt"])

    def test_conflicting_decode_and_rt(self):
        # Same word: |3 decode value differs from |0 value (flag 5 + e).
        table, _ = E.build_words_table(spec([
            ((0x82, 0xA0), (0x3042,), 3),
            ((0x82, 0xA0), (0x3044,), 0),
        ]))
        self.assertEqual(table["d"], [[0x82A0, 2, 0x3042, 5]])
        self.assertEqual(table["e"], [[0x3044, 0x82A0, 2]])

    def test_no_rt_uses_decode_vocab(self):
        table, stats = E.build_words_table(spec([
            ((0x82, 0xA0), (0x3042,), 3),
            ((0x82, 0xA1), (0x3042,), 3),
        ]))
        self.assertTrue(stats["no_rt"])
        flags = [row[3] for row in table["d"]]
        self.assertEqual(flags, [0, 4])


class AuxTest(unittest.TestCase):
    def test_aux_tables_nonempty(self):
        aux = E.build_aux()
        for name in ("jis0208", "jis0212", "jis0213_1", "jis0213_2",
                     "gb2312", "ksc5601"):
            self.assertGreater(len(aux[name]["d"]), 1000, name)
        # JIS X 0208 ku=4 ten=2 is あ U+3042.
        d = {(row[0], row[1]): row[2] for row in aux["jis0208"]["d"]}
        self.assertEqual(d[(0x2422, 2)], 0x3042)
        slots = aux["jis0201_katakana"]["slots"]
        self.assertEqual(slots[0x21], 0xFF61)

    @unittest.skipUnless(_HAS_CNS_UCM,
                         ".sources/icu-data UCM not fetched "
                         "(run scripts/fetch_sources.py)")
    def test_aux_cns11643_tables_nonempty(self):
        aux = E.build_aux()
        for name in ("cns11643_1", "cns11643_2"):
            self.assertGreater(len(aux[name]["d"]), 1000, name)


if __name__ == "__main__":
    unittest.main(verbosity=2)

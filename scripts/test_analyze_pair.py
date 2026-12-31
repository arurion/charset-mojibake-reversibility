#!/usr/bin/env python3
"""Regression tests for the strict pair-classification boundaries.

Run: python3 -m unittest scripts.test_analyze_pair  (from repo root)
 or: python3 scripts/test_analyze_pair.py
"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import analyze_all as A  # noqa: E402

C0 = {b: b for b in list(range(32)) + [127]}


def algo(algo_name, model="UTF"):
    return {
        "id": f"std:{algo_name.lower()}",
        "name": algo_name,
        "model_type": model,
        "algo": algo_name,
        "self_roundtrip_safe": True,
        "ctrl_map": dict(C0),
        "ctrl_zero": False,
        "is_7bit": model == "STATEFUL_7BIT",
        "valid_out_mask": (1 << 128) - 1,
        "standalone_1byte_mask": (1 << 128) - 1,
        "bytes_used_nonctrl": sum(1 << b for b in range(0x20, 0x7F)),
        "has_multibyte_c1": model == "UTF",
        "many_to_one_count": 0,
        "rev_fallback_count": 0,
    }


def sbcs_spec(name, mappings):
    return {
        "id": f"test:{name}",
        "name": name,
        "source": "test",
        "source_file": "test",
        "uconv_class": "SBCS",
        "charset_family": "ASCII",
        "mb_cur_min": 1,
        "mb_cur_max": 1,
        "mappings": mappings,
    }


class Validators(unittest.TestCase):
    def test_supplementary(self):
        word = (0xF0, 0x9F, 0x98, 0x80)  # U+1F600 in UTF-8
        self.assertTrue(A.valid_utf8_word(word))
        self.assertFalse(A.valid_cesu8_word(word))
        self.assertFalse(A.valid_mutf8_word(word))
        pair = (0xED, 0xA0, 0xBD, 0xED, 0xB8, 0x80)  # CESU-8 surrogate pair
        self.assertFalse(A.valid_utf8_word(pair))
        self.assertTrue(A.valid_cesu8_word(pair))
        self.assertTrue(A.valid_mutf8_word(pair))

    def test_nul(self):
        self.assertTrue(A.valid_cesu8_word((0x00,)))
        self.assertFalse(A.valid_mutf8_word((0x00,)))
        self.assertTrue(A.valid_mutf8_word((0xC0, 0x80)))
        self.assertFalse(A.valid_cesu8_word((0xC0, 0x80)))


class PairBoundaries(unittest.TestCase):
    def test_cesu_to_mutf_is_broken(self):
        # U+0000: 0x00 in CESU-8 expands to C0 80 in MUTF-8.
        lvl, code, _ = A.check_pair(algo("CESU-8"), algo("MUTF-8"))
        self.assertEqual(lvl, 0)
        self.assertEqual(code, "OVERLONG_NUL_EXPANSION")

    def test_stateful_to_utf8_is_level1(self):
        # ESC is a structural byte in ISO-2022 but a C0 control in UTF-8.
        a = algo("ISO-2022-JP", model="STATEFUL_7BIT")
        a["bytes_used_nonctrl"] |= 1 << 0x1B
        lvl, code, _ = A.check_pair(a, algo("UTF-8"))
        self.assertEqual(lvl, 1)
        self.assertEqual(code, "NONCTRL_TO_CTRL")

    def test_mbcs_supplementary_to_cesu_is_broken(self):
        a = {
            "id": "test:mbcs", "name": "MBCS", "model_type": "MBCS",
            "algo": None, "self_roundtrip_safe": True,
            "ctrl_map": dict(C0), "ctrl_zero": False, "is_7bit": False,
            "valid_out_mask": 0, "standalone_1byte_mask": 0,
            "bytes_used_nonctrl": 1 << 0x41,
            "rt_words": {(0x41,): (0x41,),
                         (0xF0, 0x9F, 0x98, 0x80): (0x1F600,)},
            "many_to_one_count": 0, "rev_fallback_count": 0,
        }
        self.assertEqual(A.check_pair(a, algo("UTF-8"))[0], 2)
        self.assertEqual(A.check_pair(a, algo("CESU-8"))[0], 0)
        self.assertEqual(A.check_pair(a, algo("MUTF-8"))[0], 0)

    def test_duplicate_sbcs_nonprimary_byte_is_broken(self):
        # B decodes both 0x41 and 0x42 to U+0041 as |0; only the smallest
        # byte is primary, so A emitting 0x42 does not roundtrip through B.
        b = A.build_profile(sbcs_spec("B", [
            ((0x41,), (0x41,), 0),
            ((0x42,), (0x41,), 0),
            ((0x43,), (0x43,), 0),
        ]))
        a = A.build_profile(sbcs_spec("A", [
            ((0x42,), (0x42,), 0),
            ((0x43,), (0x43,), 0),
        ]))
        self.assertEqual(A.check_pair(a, b)[0], 0)
        a2 = A.build_profile(sbcs_spec("A2", [
            ((0x41,), (0x41,), 0),
            ((0x43,), (0x43,), 0),
        ]))
        self.assertGreaterEqual(A.check_pair(a2, b)[0], 1)

    def test_ucm_flag4_is_encode_only(self):
        prof = A.build_profile(sbcs_spec("F4", [
            ((0x41,), (0x41,), 0),
            ((0x42,), (0x42,), 4),  # good one-way: must not decode
        ]))
        self.assertIsNone(prof["slots"][0x42])
        self.assertEqual(prof["fallback_count"], 1)

    def test_7bit_table_to_stateful_standalone_passes(self):
        # GL table (2-byte words, bytes 0x21-0x7E) into ISO-2022-JP:
        # every byte is standalone ASCII in B, so bytes are preserved.
        spec = {"id": "test:gl", "name": "GL", "source": "test",
                "source_file": "test", "uconv_class": "MBCS",
                "charset_family": "ASCII", "mb_cur_min": 2, "mb_cur_max": 2,
                "mappings": [((0x21, 0x21), (0x4E00,), 0),
                             ((0x7E, 0x7E), (0x4E01,), 0)]}
        a = A.build_profile(spec)
        b = algo("ISO-2022-JP", model="STATEFUL_7BIT")
        self.assertGreaterEqual(A.check_pair(a, b)[0], 1)

    def test_fixed_2byte_table_to_utf16(self):
        spec = {"id": "test:gl2", "name": "GL2", "source": "test",
                "source_file": "test", "uconv_class": "MBCS",
                "charset_family": "ASCII", "mb_cur_min": 2, "mb_cur_max": 2,
                "mappings": [((0x21, 0x21), (0x4E00,), 0),
                             ((0x7E, 0x7E), (0x4E01,), 0)]}
        a = A.build_profile(spec)
        self.assertGreaterEqual(A.check_pair(a, algo("UTF-16LE"))[0], 1)
        self.assertGreaterEqual(A.check_pair(a, algo("UTF-16BE"))[0], 1)

    def test_utf8_to_table_witness_is_pair_specific(self):
        # B lacks [C2 80]: witness must name that sequence.
        spec = {"id": "test:dbcs", "name": "DBCS", "source": "test",
                "source_file": "test", "uconv_class": "MBCS",
                "charset_family": "ASCII", "mb_cur_min": 1, "mb_cur_max": 2,
                "mappings": [((0x41,), (0x41,), 0),
                             ((0x82, 0xA0), (0x3042,), 0)]}
        b = A.build_profile(spec)
        lvl, code, detail = A.check_pair(algo("UTF-8"), b)
        self.assertEqual(lvl, 0)
        self.assertIn("[00]", detail)


    def test_utf7_to_iso2022_and_hz_pass(self):
        # UTF-7 emits no ESC/SO/SI/tilde, so ISO-2022/HZ read it as ASCII.
        def stateful(name, algo_name):
            return A.build_profile({
                "id": f"std:{name}", "name": algo_name, "source": "test",
                "source_file": "test", "uconv_class": "ISO2022_STATEFUL",
                "charset_family": "ASCII", "mb_cur_min": 1, "mb_cur_max": 8,
                "algo": algo_name, "mappings": []})
        utf7 = stateful("utf-7", "UTF-7")
        for name, algo_name in [("iso-2022-jp", "ISO-2022-JP"), ("hz", "HZ")]:
            lvl, code, _ = A.check_pair(utf7, stateful(name, algo_name))
            self.assertGreaterEqual(lvl, 1, (name, code))
        # Reverse direction still collides ('+' is UTF-7's shift trigger).
        lvl, _, _ = A.check_pair(stateful("iso-2022-jp", "ISO-2022-JP"), utf7)
        self.assertEqual(lvl, 0)

    def test_sbcs_decode_only_byte_not_in_output_masks(self):
        # |3 byte 0x02 decodes to a graphic char but is never emitted;
        # it must not make A->B look like nonctrl->ctrl (L1).
        a = A.build_profile(sbcs_spec("A3", [
            ((0x41,), (0x41,), 0),
            ((0x02,), (0x1EF4,), 3),
        ]))
        self.assertEqual(a["valid_out_mask"], 1 << 0x41)
        self.assertEqual(a["nonctrl_mask"], 1 << 0x41)
        b = A.build_profile(sbcs_spec("B3", [
            ((0x41,), (0x41,), 0),
            ((0x02,), (0x02,), 0),
        ]))
        self.assertGreaterEqual(A.check_pair(a, b)[0], 2)

    def test_sbcs_duplicate_primary_only_in_output_masks(self):
        # Duplicate |0 bytes 0x41/0x42 -> U+0041: only 0x41 is emitted,
        # so A->B must not break just because B lacks 0x42.
        a = A.build_profile(sbcs_spec("AD", [
            ((0x41,), (0x41,), 0),
            ((0x42,), (0x41,), 0),
        ]))
        self.assertEqual(a["valid_out_mask"], 1 << 0x41)
        b = A.build_profile(sbcs_spec("BD", [((0x41,), (0x41,), 0)]))
        self.assertGreaterEqual(A.check_pair(a, b)[0], 1)

    def test_mbcs_primary_only_byte_masks(self):
        # Duplicate |0 words for U+0041: primary (82 A0) only; the
        # non-primary word's bytes (02) must not enter usage masks.
        spec = {"id": "test:mbdup", "name": "MBDUP", "source": "test",
                "source_file": "test", "uconv_class": "MBCS",
                "charset_family": "ASCII", "mb_cur_min": 1, "mb_cur_max": 2,
                "mappings": [((0x82, 0xA0), (0x41,), 0),
                             ((0x02,), (0x41,), 0)]}
        a = A.build_profile(spec)
        self.assertFalse(a["bytes_used_nonctrl"] >> 0x02 & 1)
        self.assertTrue(a["valid_out_mask"] >> 0x82 & 1)
        self.assertFalse(a["valid_out_mask"] >> 0x02 & 1)


if __name__ == "__main__":
    unittest.main()

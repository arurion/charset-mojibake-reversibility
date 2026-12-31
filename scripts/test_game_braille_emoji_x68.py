#!/usr/bin/env python3
"""Tests for game font tables / Braille ASCII / carrier emoji
extension / X68000 parsers in parse_all.py (added 2026-12-31).

Game tables are curated famous titles only (per-title font tile
order; all-titles coverage is unbounded).  ITA2/Baudot and
Wingdings/Webdings come from KreativeKorp and are asserted here so
the coverage claim stays checked.
Run: python3 scripts/test_game_braille_emoji_x68.py
"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

# Skip cleanly when pinned sources have not been fetched (.sources/ absent).
_REQUIRED_SOURCES = ['game-pokemon', 'game-pokemon-ja', 'game-earthbound', 'game-ff6', 'braille', 'emoji', 'x68000', 'kreativekorp-charsets']
_missing = [d for d in _REQUIRED_SOURCES if not (P.SOURCES / d).exists()]
if _missing:
    print(f"SKIP: test_game_braille_emoji_x68.py: .sources/ missing {_missing} (run scripts/fetch_sources.py)")
    sys.exit(0)

GAME = {s["id"]: s for s in P.parse_game_font_tables()}
BRAILLE = {s["id"]: s for s in P.parse_braille_ascii()}
EMOJI = {s["id"]: s for s in P.parse_carrier_emoji_extension()}
X68 = {s["id"]: s for s in P.parse_x68000()}


def decode(spec):
    return {bs: cps for bs, cps, flag in spec["mappings"] if flag == 0}


class TestGameFontTables(unittest.TestCase):
    def test_counts_and_kind(self):
        self.assertEqual(len(GAME), 12)
        for spec in GAME.values():
            self.assertEqual(spec["kind"], "game-font-table")
            self.assertIn("(game font table)", spec["name"])

    def test_pokemon_gen1_en(self):
        d = decode(GAME["game:pokemon-gen1-en"])
        self.assertEqual(d[(0x80,)], (ord("A"),))
        self.assertEqual(d[(0xA0,)], (ord("a"),))
        self.assertEqual(d[(0xF6,)], (ord("0"),))
        self.assertEqual(d[(0x7F,)], (0x20,))

    def test_pokemon_gen1_ja(self):
        d = decode(GAME["game:pokemon-gen1-ja"])
        self.assertEqual(d[(0x80,)], (ord("ア"),))
        self.assertEqual(d[(0xF6,)], (ord("０"),))
        self.assertGreater(len(d), 200)

    def test_pokemon_gen3_modes(self):
        latin = decode(GAME["game:pokemon-gen3-firered"])
        ja = decode(GAME["game:pokemon-gen3-firered-ja"])
        self.assertEqual(latin[(0xBB,)], (ord("A"),))
        self.assertEqual(latin[(0x00,)], (0x20,))
        self.assertEqual(ja[(0x01,)], (ord("あ"),))
        self.assertEqual(ja[(0x51,)], (ord("ア"),))

    def test_earthbound(self):
        # ebsrc font table (not plain ASCII + 0x30: 0x52 is &).
        d = decode(GAME["game:earthbound-us"])
        self.assertEqual(len(d), 92)
        self.assertEqual(d[(0x50,)], (0x20,))
        self.assertEqual(d[(0x71,)], (ord("A"),))
        self.assertEqual(d[(0x52,)], (ord("&"),))
        jp = decode(GAME["game:mother2-jp"])
        self.assertEqual(jp[(0x60,)], (ord("あ"),))

    def test_ff6(self):
        en = decode(GAME["game:ff6-en"])
        self.assertEqual(en[(0x20,)], (ord("A"),))
        self.assertEqual(en[(0x80,)], tuple(ord(c) for c in "e "))  # DTE
        jp = decode(GAME["game:ff6-jp"])
        self.assertEqual(jp[(0x20,)], (ord("バ"),))
        self.assertEqual(jp[(0x1C, 0x00)], (ord("世"),))


class TestBraille(unittest.TestCase):
    def test_braille_ascii(self):
        d = decode(BRAILLE["braille:north-american-ascii"])
        self.assertEqual(len(d), 64)
        self.assertEqual(d[(0x20,)], (0x2800,))       # blank cell
        self.assertEqual(d[(ord("A"),)], (0x2801,))   # dot 1
        self.assertEqual(d[(ord("="),)], (0x283F,))   # dots 1-6
        self.assertEqual(d[(ord("#"),)], (0x283C,))   # dots 3-4-5-6

    def test_eurobraille_differs(self):
        us = decode(BRAILLE["braille:north-american-ascii"])
        de = decode(BRAILLE["braille:eurobraille-de"])
        self.assertEqual(len(de), 64)
        self.assertNotEqual(us, de)

    def test_nabcc_8dot(self):
        d = decode(BRAILLE["braille:nabcc"])
        self.assertEqual(len(d), 256)


class TestEmojiAndX68(unittest.TestCase):
    def test_willcom_airedge(self):
        spec = EMOJI["emoji:willcom-airedge-shift_jis"]
        self.assertGreater(len(spec["mappings"]), 8000)
        pua = [cps for bs, cps, f in spec["mappings"]
               if len(cps) == 1 and 0xE000 <= cps[0] <= 0xF8FF]
        self.assertTrue(pua)

    def test_x68000(self):
        d = decode(X68["x68000:ank-kanji"])
        self.assertGreater(len(d), 10000)
        self.assertEqual(d[(0xB1,)], (0xFF71,))        # ｱ halfwidth
        self.assertEqual(d[(0x88, 0x9F)], (0x4E9C,))   # 亜
        self.assertEqual(d[(0x81, 0x40)], (0x3000,))

    def test_ita2_wingdings_via_kreativekorp(self):
        ids = {s["id"] for s in P.parse_kreativekorp()}
        for eid in ["kreative:x-ita2", "kreative:x-ita2-us-tty",
                    "kreative:x-ms-wingdings", "kreative:x-ms-wingdings-2",
                    "kreative:x-ms-wingdings-3", "kreative:x-ms-webdings"]:
            self.assertIn(eid, ids)


if __name__ == "__main__":
    unittest.main()

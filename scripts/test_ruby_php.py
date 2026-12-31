#!/usr/bin/env python3
"""Known-vector tests for the Ruby / PHP probed-table parsers.

Sources: Ruby 4.1.0 Encoding and PHP 8.6.1 mbstring, probed both
directions from builds of the pinned release tarballs
(scripts/probe_ruby.py, scripts/probe_php.py).  The probed JSON lives
in .sources/{ruby,php}-probed/ (git-ignored); if probing has not been
run the parsers return [] and these tests skip.

Run: python3 scripts/test_ruby_php.py
"""

import sys
import unittest
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

RUBY = {s["id"]: s for s in P.parse_ruby_probed()}
PHP = {s["id"]: s for s in P.parse_php_probed()}


def entries(specs, eid, bs):
    return [(cps, flag) for b, cps, flag in specs[eid]["mappings"]
            if b == bs]


@unittest.skipUnless(RUBY, "ruby probing not run (.sources/ruby-probed)")
class TestRubyProbed(unittest.TestCase):
    def test_counts(self):
        # 81 of Encoding.list's 103; exclusions in scripts/ruby_probe.rb
        # (algorithmic/stateful std duplicates, dummy encodings, and
        # encodings without a Unicode transcoder in Ruby).
        self.assertEqual(len(RUBY), 81)
        self.assertEqual(Counter(s["uconv_class"] for s in RUBY.values()),
                         {"SBCS": 54, "MBCS": 27})
        for eid in ("ruby:emacs_mule", "ruby:euc_tw", "ruby:macjapanese",
                    "ruby:windows_1258", "ruby:gb1988",
                    "ruby:iso_2022_jp_kddi"):
            self.assertNotIn(eid, RUBY)

    def test_big5_uao(self):
        # UAO extension area starts at 0x8140.
        self.assertIn(((0x4E17,), 0),
                      entries(RUBY, "ruby:big5_uao", (0x81, 0x40)))
        self.assertEqual(len(RUBY["ruby:big5_uao"]["mappings"]), 19910)

    def test_cp951_extends_cp950(self):
        self.assertGreater(len(RUBY["ruby:cp951"]["mappings"]),
                           len(RUBY["ruby:cp950"]["mappings"]))
        self.assertIn(((0x0100,), 0),
                      entries(RUBY, "ruby:cp951", (0x88, 0x56)))

    def test_windows_31j(self):
        self.assertIn(((0x3042,), 0),
                      entries(RUBY, "ruby:windows_31j", (0x82, 0xA0)))
        flags = Counter(f for _, _, f in RUBY["ruby:windows_31j"]["mappings"])
        self.assertEqual(flags, {0: 9397, 3: 398})

    def test_emoji_sjis_docomo_asymmetry(self):
        # F89F round-trips to U+2600; F996 is emitted by the encoder
        # (for U+1F600 etc.) but has no decode mapping in Ruby.
        self.assertIn(((0x2600,), 0),
                      entries(RUBY, "ruby:sjis_docomo", (0xF8, 0x9F)))
        f996 = entries(RUBY, "ruby:sjis_docomo", (0xF9, 0x96))
        self.assertIn(((0x1F600,), 1), f996)
        self.assertTrue(all(flag == 1 for _, flag in f996))

    def test_utf8_mac_composition(self):
        # Decomposed bytes are the round-trip form; precomposed
        # UTF-8 bytes decode to the same code point, decode-only.
        self.assertIn(((0x00E9,), 0),
                      entries(RUBY, "ruby:utf8_mac", (0x65, 0xCC, 0x81)))
        self.assertIn(((0x00E9,), 3),
                      entries(RUBY, "ruby:utf8_mac", (0xC3, 0xA9)))

    def test_stateless_iso_2022_jp_markers(self):
        # Ruby-internal marker bytes: 0x92 round-trips, 0x90 is
        # decode-only (JIS X 0208:1978 designation).
        self.assertIn(((0x3042,), 0), entries(
            RUBY, "ruby:stateless_iso_2022_jp", (0x92, 0xA4, 0xA2)))
        self.assertIn(((0x3042,), 3), entries(
            RUBY, "ruby:stateless_iso_2022_jp", (0x90, 0xA4, 0xA2)))

    def test_ibm037_ebcdic(self):
        spec = RUBY["ruby:ibm037"]
        self.assertEqual(spec["charset_family"], "EBCDIC")
        self.assertIn(((0x41,), 0), entries(RUBY, "ruby:ibm037", (0xC1,)))
        self.assertIn(((0x20,), 0), entries(RUBY, "ruby:ibm037", (0x40,)))

    def test_gb12345_encode_only(self):
        self.assertIn(((0x30FB,), 1),
                      entries(RUBY, "ruby:gb12345", (0xA1, 0xA4)))


@unittest.skipUnless(PHP, "php probing not run (.sources/php-probed)")
class TestPhpProbed(unittest.TestCase):
    def test_counts(self):
        # 48 of mb_list_encodings()'s 79; exclusions in
        # scripts/php_probe.php (transfer encodings, algorithmic /
        # stateful std duplicates).
        self.assertEqual(len(PHP), 48)
        self.assertEqual(Counter(s["uconv_class"] for s in PHP.values()),
                         {"SBCS": 23, "MBCS": 25})
        for eid in ("php-mbstring:iso_2022_jp_ms",
                    "php-mbstring:iso_2022_jp_mobile_kddi",
                    "php-mbstring:base64"):
            self.assertNotIn(eid, PHP)

    def test_sjis_mac(self):
        # Apple extensions: 0x5C is the yen sign, 0x80 a backslash,
        # 0x8540 a circled digit -- none of these in plain SJIS.
        self.assertIn(((0x00A5,), 0),
                      entries(PHP, "php-mbstring:sjis_mac", (0x5C,)))
        self.assertIn(((0x005C,), 0),
                      entries(PHP, "php-mbstring:sjis_mac", (0x80,)))
        self.assertIn(((0x2460,), 0), entries(
            PHP, "php-mbstring:sjis_mac", (0x85, 0x40)))

    def test_armscii8(self):
        self.assertIn(((0x0587,), 0),
                      entries(PHP, "php-mbstring:armscii_8", (0xA2,)))
        self.assertEqual(entries(PHP, "php-mbstring:armscii_8", (0xA1,)),
                         [])

    def test_eucjp_win_vs_euc_jp(self):
        self.assertGreater(len(PHP["php-mbstring:eucjp_win"]["mappings"]),
                           len(PHP["php-mbstring:euc_jp"]["mappings"]))

    def test_gb18030_2022_differs(self):
        # The 2022 revision remaps a handful of code points; the two
        # tables must not be identical.
        self.assertNotEqual(PHP["php-mbstring:gb18030"]["mappings"],
                            PHP["php-mbstring:gb18030_2022"]["mappings"])
        self.assertEqual(len(PHP["php-mbstring:gb18030"]["mappings"]),
                         1112064)

    def test_utf8_mobile_docomo(self):
        self.assertIn(((0x2600,), 0), entries(
            PHP, "php-mbstring:utf_8_mobile_docomo", (0xEE, 0x98, 0xBE)))

    def test_ascii_no_spurious_decode_only(self):
        # Regression: PHP numeric-string array keys ("0".."9") must
        # not turn digits into decode-only entries.
        flags = Counter(f for _, _, f in PHP["php-mbstring:ascii"]["mappings"])
        self.assertEqual(flags, {0: 128})


if __name__ == "__main__":
    unittest.main()

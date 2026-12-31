#!/usr/bin/env python3
"""
Generate mapping tables for the GNU libiconv encodings that
parse_libiconv_sbcs() cannot read from the lib/*.h arrays, by probing a
locally built libiconv in both directions (scripts/libiconv_probe.c).

Why probing: the remaining libiconv encodings are implemented as code
(multi-byte state machines / algorithmic converters), not as plain
256-entry arrays, so there is no table file to parse.  Instead we build
the pinned libiconv 1.17 tarball (the same archive fetch_sources.py
pins by SHA-256, kept in .sources/.cache/) with
--enable-extra-encodings and exhaustively probe each encoding:

  * encode: every Unicode scalar value -> byte word
  * decode: breadth-first over byte prefixes (incomplete prefixes are
    extended, invalid ones pruned), plus a re-encode roundtrip check

Flags follow the UCM convention used across this project:
  |0  word decodes to the code points and re-encodes to the same word
  |3  word decodes but re-encodes differently (decode-only)
  |1  encoder emits the word for a code point it does not decode back to

Output: .sources/libiconv-probed/<stem>.json per encoding, consumed by
parse_all.parse_libiconv_probed().  The build tree lives in
.sources/libiconv-build/ (both git-ignored, like all of .sources/).

Version choice: libiconv stays at the pinned 1.17 rather than moving to
the latest 1.19.1.  The 112 SBCS tables already in the dataset come
from the 1.17 headers; probing a different version would mix two
releases in one source and silently change existing tables.  Bumping
the pin is a deliberate, separate step (fetch_sources.py --write-lock).

Coverage of the 199 DEFENCODING entries in libiconv 1.17:
  * 112 SBCS already parsed from lib/*.h arrays (parse_libiconv_sbcs)
  * 56 probed here (SBCS + MBCS + charset tables, see TARGETS)
  * 20 algorithmic excluded: UTF-8/16/32, UTF-7, UCS-2/4 (+internal/
    swapped variants) duplicate the std:* algorithmic models; C99 and
    JAVA are escape-syntax converters, not character encodings.
    (UCS-2/UCS-4 differ from UTF-16/32 only in surrogate handling.)
  * 9 stateful excluded: ISO-2022-JP/-1/-2/-3, ISO-2022-CN, HZ and
    ISO-2022-KR duplicate the std:* stateful models; ISO-2022-JP-MS
    and ISO-2022-CN-EXT have no std:* model yet and are left out
    rather than approximated.
  * 2 local excluded: CHAR / WCHAR_T are locale-dependent aliases.

Usage:
  python3 scripts/fetch_sources.py        # pins + caches the tarball
  python3 scripts/probe_libiconv.py       # build + probe all targets
  python3 scripts/probe_libiconv.py --only johab,big5_2003
  python3 scripts/probe_libiconv.py --skip-build   # reuse build tree
"""

import argparse
import hashlib
import json
import subprocess
import sys
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / ".sources"
CACHE_TARBALL = SOURCES / ".cache" / "libiconv-1.17.tar.gz"
# Must match the pin in fetch_sources.py / sources.lock.json.
TARBALL_SHA256 = "8f74213b56238c85a50a5329f77e06198771e70dd9a739779f4c02f65d971313"
BUILD_DIR = SOURCES / "libiconv-build"
SRC_DIR = BUILD_DIR / "libiconv-1.17"
OUT_DIR = SOURCES / "libiconv-probed"
PROBER_C = ROOT / "scripts" / "libiconv_probe.c"

# stem (DEFENCODING xxx name, as in libiconv:<stem> ids) -> libiconv name.
# These are exactly the DEFENCODING entries not covered by
# parse_libiconv_sbcs() and not excluded above.
TARGETS = {
    # SBCS that the header-array parser misses (identity-prefix tables,
    # 7-bit tables, platform encodings, ...)
    "ascii": "US-ASCII",
    "iso8859_1": "ISO-8859-1",
    "iso8859_8": "ISO-8859-8",
    "iso8859_9": "ISO-8859-9",
    "iso8859_11": "ISO-8859-11",
    "iso8859_14": "ISO-8859-14",
    "iso8859_15": "ISO-8859-15",
    "cp1254": "CP1254",
    "cp866": "CP866",
    "mac_cyrillic": "MacCyrillic",
    "mac_ukraine": "MacUkraine",
    "georgian_academy": "GEORGIAN-ACADEMY",
    "georgian_ps": "GEORGIAN-PS",
    "pt154": "PT154",
    "cp1133": "CP1133",
    "tis620": "TIS-620",
    "tcvn": "TCVN",
    "iso646_jp": "JIS_C6220-1969-RO",
    "jisx0201": "JIS_X0201",
    "iso646_cn": "GB_1988-80",
    "cp922": "CP922",
    "cp1162": "CP1162",
    "cp1163": "CP1163",
    "cp858": "CP858",
    "cp864": "CP864",
    "cp1125": "CP1125",
    "tds565": "TDS565",
    "riscos1": "RISCOS-LATIN1",
    # Charset tables (GL-plane tables without ASCII/control range)
    "jisx0208": "JIS_X0208",
    "jisx0212": "JIS_X0212",
    "gb2312": "GB_2312-80",
    # MBCS
    "isoir165": "ISO-IR-165",
    "ksc5601": "KSC_5601",
    "euc_jp": "EUC-JP",
    "sjis": "SHIFT_JIS",
    "cp932": "CP932",
    "cp943": "CP943",
    "euc_jisx0213": "EUC-JISX0213",
    "shift_jisx0213": "SHIFT_JISX0213",
    "euc_cn": "EUC-CN",
    "ces_gbk": "GBK",
    "cp936": "CP936",
    "gb18030": "GB18030",
    "euc_tw": "EUC-TW",
    "ces_big5": "BIG5",
    "cp950": "CP950",
    "big5_2003": "BIG5-2003",
    "big5hkscs1999": "BIG5-HKSCS:1999",
    "big5hkscs2001": "BIG5-HKSCS:2001",
    "big5hkscs2004": "BIG5-HKSCS:2004",
    "big5hkscs2008": "BIG5-HKSCS",
    "euc_kr": "EUC-KR",
    "cp949": "CP949",
    "johab": "JOHAB",
    "dec_kanji": "DEC-KANJI",
    "dec_hanyu": "DEC-HANYU",
}

EXCLUDED = {
    # algorithmic (std:* models / escape syntax)
    "utf8", "ucs2", "ucs2be", "ucs2le", "ucs4", "ucs4be", "ucs4le",
    "utf16", "utf16be", "utf16le", "utf32", "utf32be", "utf32le",
    "utf7", "ucs2internal", "ucs2swapped", "ucs4internal", "ucs4swapped",
    "c99", "java",
    # stateful (std:* models; jpms/cn_ext have no model yet)
    "iso2022_jp", "iso2022_jp1", "iso2022_jp2", "iso2022_jpms",
    "iso2022_jp3", "iso2022_cn", "iso2022_cn_ext", "hz", "iso2022_kr",
    # locale-dependent aliases
    "local_char", "local_wchar_t",
}


def build() -> Path:
    """Build pinned libiconv + the prober; return prober path."""
    if not CACHE_TARBALL.is_file():
        raise SystemExit(
            f"{CACHE_TARBALL} not found; run scripts/fetch_sources.py first")
    digest = hashlib.sha256(CACHE_TARBALL.read_bytes()).hexdigest()
    if digest != TARBALL_SHA256:
        raise SystemExit(
            f"libiconv tarball SHA-256 mismatch: {digest} != {TARBALL_SHA256}")
    BUILD_DIR.mkdir(parents=True, exist_ok=True)
    if not SRC_DIR.is_dir():
        with tarfile.open(CACHE_TARBALL) as tf:
            tf.extractall(BUILD_DIR, filter="data")
    prober = BUILD_DIR / "libiconv_probe"
    lib = SRC_DIR / "lib/.libs/libiconv.a"
    if not lib.is_file():
        subprocess.run(
            ["./configure", "--enable-extra-encodings", "--enable-static",
             "--disable-shared", f"--prefix={BUILD_DIR / 'install'}"],
            cwd=SRC_DIR, check=True,
            stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
        subprocess.run(["make", "-j4"], cwd=SRC_DIR, check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
    subprocess.run(
        ["cc", "-O2", f"-I{SRC_DIR / 'include'}", "-o", str(prober),
         str(PROBER_C), str(lib),
         str(SRC_DIR / "libcharset/lib/.libs/libcharset.a")],
        check=True)
    return prober


def probe_one(prober: Path, stem: str, name: str) -> dict:
    out = subprocess.run([str(prober), name], check=True,
                         capture_output=True, text=True).stdout
    enc = {}          # cp -> word (bytes)
    dec = {}          # word -> (cps tuple, reenc word or None)
    for line in out.splitlines():
        parts = line.split(" ")
        if parts[0] == "E":
            enc[int(parts[1], 16)] = bytes.fromhex(parts[2])
        elif parts[0] == "D":
            word = bytes.fromhex(parts[1])
            cps = tuple(int(x, 16) for x in parts[2].split(","))
            reenc = None if parts[3] == "-" else bytes.fromhex(parts[3])
            dec[word] = (cps, reenc)
    mappings = []
    for word, (cps, reenc) in dec.items():
        mappings.append((word, cps, 0 if reenc == word else 3))
    for cp, word in enc.items():
        if dec.get(word, (None,))[0] != (cp,):
            mappings.append((word, (cp,), 1))
    # |0 first (primary roundtrip word per cps), then |3, then |1;
    # stable order by word within each flag.
    mappings.sort(key=lambda m: (m[2], len(m[0]), m[0], m[1]))
    mb_cur_max = max((len(w) for w, _, _ in mappings), default=0)
    mb_cur_min = min((len(w) for w, _, f in mappings if f == 0), default=1)
    return {
        "stem": stem,
        "name": name,
        "libiconv_version": "1.17",
        "mb_cur_min": mb_cur_min,
        "mb_cur_max": mb_cur_max,
        # [word_hex, [cp, ...], flag]
        "mappings": [[w.hex(), list(cps), flag] for w, cps, flag in mappings],
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--only", help="comma-separated stems to probe")
    ap.add_argument("--skip-build", action="store_true",
                    help="reuse existing build tree / prober binary")
    args = ap.parse_args()

    targets = TARGETS
    if args.only:
        wanted = [s.strip() for s in args.only.split(",") if s.strip()]
        unknown = [s for s in wanted if s not in TARGETS]
        if unknown:
            raise SystemExit(f"unknown stems: {unknown}")
        targets = {s: TARGETS[s] for s in wanted}

    prober = BUILD_DIR / "libiconv_probe" if args.skip_build else build()
    if not prober.is_file():
        raise SystemExit(f"{prober} not found; run without --skip-build")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for stem, name in targets.items():
        table = probe_one(prober, stem, name)
        dest = OUT_DIR / f"{stem}.json"
        dest.write_text(json.dumps(table, ensure_ascii=False) + "\n",
                        encoding="utf-8")
        from collections import Counter
        flags = Counter(f for _, _, f in table["mappings"])
        print(f"{stem:16s} {name:18s} mappings={len(table['mappings']):7d} "
              f"|0={flags[0]} |3={flags[3]} |1={flags[1]} "
              f"mb_cur={table['mb_cur_min']}..{table['mb_cur_max']}")
    print(f"Wrote {len(targets)} tables to {OUT_DIR.relative_to(ROOT)}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())

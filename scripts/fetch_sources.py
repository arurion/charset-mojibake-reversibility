#!/usr/bin/env python3
"""
Fetch every external charset table this project parses into .sources/,
pinned to an exact version, and verify it against sources.lock.json.

Pinned inputs (see sources.lock.json / THIRD_PARTY_NOTICES.md):
  icu-data        unicode-org/icu-data @ commit (charset/data/ucm/*.ucm)
  unicode-mappings unicode.org/Public/MAPPINGS (explicit file list below)
  whatwg          whatwg/encoding @ commit (index-*.txt + encodings.json)
  emoji-sources   unicode.org/Public/UNIDATA/EmojiSources.txt (hash-pinned)
  x0213           x0213.org codetables (2 files used, hash-pinned)
  ariblib         youzaka/ariblib @ commit (ariblib/aribgaiji.py)
  libiconv        GNU libiconv 1.17 tarball (SHA-256 pinned, lib/*.h|*.def;
                  the cached tarball is also built by probe_libiconv.py.
                  Kept at 1.17, not latest 1.19.1, so probed tables and
                  the 112 header SBCS tables come from one release)
  js-codepage     SheetJS/js-codepage @ commit (bits/*.js)
  jef4j           hidekatsu-izuno/jef4j @ commit (src/test/resources/*_mapping.json)
  glibc           GNU glibc 2.39 tarball (SHA-256 pinned,
                  localedata/charmaps/* -> .sources/glibc-charmaps/*.gz)
  dotnet-runtime  dotnet/runtime @ commit (System.Text.Encoding.CodePages:
                  Data/codepages.nlp + name CSVs + encoding .cs sources)
  adobe-agl/pdfminer/pdf-reader  Adobe PDF encodings (AGL BSD-3 + MIT vectors)
  libcaption-cea608  CEA-608 charmap (MIT)
  zvbi-teletext   ETS 300 706 WST tables (LGPL-2.0-or-later)
  ghostpdl-pcl-symbol-sets  PCL symbol sets (AGPL-3.0, mapping facts)
  iana-amiga-1251/rfc1456-viqr  IANA-missing tables (hash-pinned)
  kreativekorp-charsets kreativekorp/charsets @ commit (tables/*.txt;
                  no license stated upstream -- see THIRD_PARTY_NOTICES.md)
  gnu-recode      rrthomas/recode @ commit (keld/*.def RFC 1345 strip
                  tables + src/{varia,african,vn,atarist}.c explode/strip
                  tables; surfaces/escapes excluded, see parse_all.py)
  kermit          C-Kermit 9.0.302 tarball (SHA-256 pinned, ckcuni.c
                  x_to_unicode tables)
  perl-encode     CPAN Encode 3.26 tarball (SHA-256 pinned, ucm/*.ucm
                  + lib/Encode/GSM0338.pm)
  perl-encode-jis2k CPAN Encode-JIS2K 0.05 tarball (ucm/*.ucm)
  perl-encode-hanextra CPAN Encode-HanExtra 0.23 tarball (ucm/*.ucm,
                  incl. CCCII)
  ruby            Ruby 4.1.0 tarball (SHA-256 pinned, enc/trans table
                  sources + enc/*.c; the cached tarball is also built
                  by probe_ruby.py)
  gnu-emacs       Emacs 30.2 tarball (etc/charsets/*.map + mule-conf.el)
  mariadb/mysql   MariaDB 11.4.9 / MySQL 8.4.9 (strings/ctype-* tables)
  postgresql      PostgreSQL 17.6 (Unicode/*.map radix trees)
  php             PHP 8.6.1 tarball (SHA-256 pinned, ext/mbstring/
                  libmbfl filter sources; the cached tarball is also
                  built by probe_php.py)
  pret-pokemon-charmaps / coilsnake-earthbound  game font tables
                  (curated titles only; mapping facts, attributed)
  liblouis-braille  Braille ASCII / Eurobraille / NABCC .dis tables
  encode-jp-mobile-airh  WILLCOM/AirEDGE pictogram UCM (PUA)
  stdkmd-x68000-charcode  X68000 ANK/kanji table (hash-pinned)
  openjdk         Temurin 25.0.5.1+2 JDK tarball (SHA-256 pinned,
                  license/release files; the cached tarball is also
                  probed by probe_openjdk.py)
  microsoft-codepages  Windows Supported Code Page Data Files.zip
                  (111 tables; no license stated, mapping facts only)

Behaviour:
  * Any download / extraction / hash failure aborts with a non-zero exit.
  * Cached archives and extracted trees are hash-checked against
    sources.lock.json; a mismatch triggers a refetch, and if the refetched
    content still differs from the lock the run fails (upstream changed).
  * If sources.lock.json is absent it is generated. Use --write-lock to
    deliberately regenerate it after bumping a pinned version below.
  * --check verifies the existing .sources/ against the lock, no network.
Python's own encodings tables are handled separately (not fetched here).
"""

import argparse
import gzip
import hashlib
import io
import json
import shutil
import sys
import tarfile
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / ".sources"
CACHE = SOURCES / ".cache"
LOCK_PATH = ROOT / "sources.lock.json"
HEADERS = {"User-Agent": "charset-mojibake-reversibility fetch_sources"}

# --------------------------------------------------------------------------
# Pinned source definitions
# --------------------------------------------------------------------------

def gh_archive(repo: str, sha: str) -> str:
    return f"https://codeload.github.com/{repo}/tar.gz/{sha}"


# kind "github": download codeload tarball at commit, extract `include`
#   (list of (archive-relative glob, destination dir under .sources/)).
# kind "tarball": download tarball, verify sha256, extract `include`;
#   an include entry may set "gzip": True to store members gzip-compressed
#   with a .gz suffix (glibc charmaps, matching /usr/share/i18n layout).
# kind "files": download each (url, dest-under-.sources) file individually;
#   content is pinned by the aggregate hash recorded in the lock.

UNICODE_MAPPINGS_FILES = ['ETSI/GSM0338.TXT',
    'ISO8859/8859-1.TXT',
    'ISO8859/8859-10.TXT',
    'ISO8859/8859-11.TXT',
    'ISO8859/8859-13.TXT',
    'ISO8859/8859-14.TXT',
    'ISO8859/8859-15.TXT',
    'ISO8859/8859-16.TXT',
    'ISO8859/8859-2.TXT',
    'ISO8859/8859-3.TXT',
    'ISO8859/8859-4.TXT',
    'ISO8859/8859-5.TXT',
    'ISO8859/8859-6.TXT',
    'ISO8859/8859-7.TXT',
    'ISO8859/8859-8.TXT',
    'ISO8859/8859-9.TXT',
    'ISO8859/DatedVersions/8859-1-1998.TXT',
    'ISO8859/DatedVersions/8859-1-1998v2.TXT',
    'ISO8859/DatedVersions/8859-10-1998.TXT',
    'ISO8859/DatedVersions/8859-10-1998v2.TXT',
    'ISO8859/DatedVersions/8859-11-2001.TXT',
    'ISO8859/DatedVersions/8859-11-2001v2.TXT',
    'ISO8859/DatedVersions/8859-13-1998.TXT',
    'ISO8859/DatedVersions/8859-13-1998v2.TXT',
    'ISO8859/DatedVersions/8859-14-1998.TXT',
    'ISO8859/DatedVersions/8859-14-1998v2.TXT',
    'ISO8859/DatedVersions/8859-15-1999.TXT',
    'ISO8859/DatedVersions/8859-15-1999v2.TXT',
    'ISO8859/DatedVersions/8859-16-2001.TXT',
    'ISO8859/DatedVersions/8859-16-2001v2.TXT',
    'ISO8859/DatedVersions/8859-2-1999.TXT',
    'ISO8859/DatedVersions/8859-2-1999v2.TXT',
    'ISO8859/DatedVersions/8859-3-1999.TXT',
    'ISO8859/DatedVersions/8859-3-1999v2.TXT',
    'ISO8859/DatedVersions/8859-4-1998.TXT',
    'ISO8859/DatedVersions/8859-4-1998v2.TXT',
    'ISO8859/DatedVersions/8859-5-1999.TXT',
    'ISO8859/DatedVersions/8859-5-1999v2.TXT',
    'ISO8859/DatedVersions/8859-6-1999.TXT',
    'ISO8859/DatedVersions/8859-6-1999v2.TXT',
    'ISO8859/DatedVersions/8859-7-1987a.TXT',
    'ISO8859/DatedVersions/8859-7-1987b.TXT',
    'ISO8859/DatedVersions/8859-7-2003.TXT',
    'ISO8859/DatedVersions/8859-7-2003v3.TXT',
    'ISO8859/DatedVersions/8859-8-1999.TXT',
    'ISO8859/DatedVersions/8859-8-1999v2.TXT',
    'ISO8859/DatedVersions/8859-9-1999.TXT',
    'ISO8859/DatedVersions/8859-9-1999v2.TXT',
    'OBSOLETE/EASTASIA/JIS/JIS0201.TXT',
    'OBSOLETE/EASTASIA/JIS/JIS0208.TXT',
    'OBSOLETE/EASTASIA/JIS/JIS0212.TXT',
    'OBSOLETE/EASTASIA/JIS/SHIFTJIS.TXT',
    'OBSOLETE/EASTASIA/KSC/JOHAB.TXT',
    'OBSOLETE/EASTASIA/KSC/KSC5601.TXT',
    'OBSOLETE/EASTASIA/KSC/KSX1001.TXT',
    'OBSOLETE/EASTASIA/KSC/OLD5601.TXT',
    'OBSOLETE/EASTASIA/OTHER/BIG5.TXT',
    'OBSOLETE/EASTASIA/OTHER/CNS11643.TXT',
    'VENDORS/APPLE/ARABIC.TXT',
    'VENDORS/APPLE/CELTIC.TXT',
    'VENDORS/APPLE/CENTEURO.TXT',
    'VENDORS/APPLE/CHINSIMP.TXT',
    'VENDORS/APPLE/CHINTRAD.TXT',
    'VENDORS/APPLE/CROATIAN.TXT',
    'VENDORS/APPLE/CYRILLIC.TXT',
    'VENDORS/APPLE/DEVANAGA.TXT',
    'VENDORS/APPLE/DINGBATS.TXT',
    'VENDORS/APPLE/FARSI.TXT',
    'VENDORS/APPLE/GAELIC.TXT',
    'VENDORS/APPLE/GREEK.TXT',
    'VENDORS/APPLE/GUJARATI.TXT',
    'VENDORS/APPLE/GURMUKHI.TXT',
    'VENDORS/APPLE/HEBREW.TXT',
    'VENDORS/APPLE/ICELAND.TXT',
    'VENDORS/APPLE/INUIT.TXT',
    'VENDORS/APPLE/JAPANESE.TXT',
    'VENDORS/APPLE/KEYBOARD.TXT',
    'VENDORS/APPLE/KOREAN.TXT',
    'VENDORS/APPLE/ROMAN.TXT',
    'VENDORS/APPLE/ROMANIAN.TXT',
    'VENDORS/APPLE/SYMBOL.TXT',
    'VENDORS/APPLE/THAI.TXT',
    'VENDORS/APPLE/TURKISH.TXT',
    'VENDORS/MICSFT/EBCDIC/CP037.TXT',
    'VENDORS/MICSFT/EBCDIC/CP1026.TXT',
    'VENDORS/MICSFT/EBCDIC/CP500.TXT',
    'VENDORS/MICSFT/EBCDIC/CP875.TXT',
    'VENDORS/MICSFT/MAC/CYRILLIC.TXT',
    'VENDORS/MICSFT/MAC/GREEK.TXT',
    'VENDORS/MICSFT/MAC/ICELAND.TXT',
    'VENDORS/MICSFT/MAC/LATIN2.TXT',
    'VENDORS/MICSFT/MAC/ROMAN.TXT',
    'VENDORS/MICSFT/MAC/TURKISH.TXT',
    'VENDORS/MICSFT/PC/CP437.TXT',
    'VENDORS/MICSFT/PC/CP737.TXT',
    'VENDORS/MICSFT/PC/CP775.TXT',
    'VENDORS/MICSFT/PC/CP850.TXT',
    'VENDORS/MICSFT/PC/CP852.TXT',
    'VENDORS/MICSFT/PC/CP855.TXT',
    'VENDORS/MICSFT/PC/CP857.TXT',
    'VENDORS/MICSFT/PC/CP860.TXT',
    'VENDORS/MICSFT/PC/CP861.TXT',
    'VENDORS/MICSFT/PC/CP862.TXT',
    'VENDORS/MICSFT/PC/CP863.TXT',
    'VENDORS/MICSFT/PC/CP864.TXT',
    'VENDORS/MICSFT/PC/CP865.TXT',
    'VENDORS/MICSFT/PC/CP866.TXT',
    'VENDORS/MICSFT/PC/CP869.TXT',
    'VENDORS/MICSFT/PC/CP874.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1250.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1251.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1252.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1253.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1254.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1255.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1256.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1257.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1258.TXT',
    'VENDORS/MICSFT/WINDOWS/CP874.TXT',
    'VENDORS/MICSFT/WINDOWS/CP932.TXT',
    'VENDORS/MICSFT/WINDOWS/CP936.TXT',
    'VENDORS/MICSFT/WINDOWS/CP949.TXT',
    'VENDORS/MICSFT/WINDOWS/CP950.TXT',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1250.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1251.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1252.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1253.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1254.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1255.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1256.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1257.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1258.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1361.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit874.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit932.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit936.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit949.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit950.txt',
    'VENDORS/MISC/APL-ISO-IR-68.TXT',
    'VENDORS/MISC/ATARIST.TXT',
    'VENDORS/MISC/CP1006.TXT',
    'VENDORS/MISC/CP424.TXT',
    'VENDORS/MISC/CP856.TXT',
    'VENDORS/MISC/DatedVersions/APL-ISO-IR-68-2004.TXT',
    'VENDORS/MISC/KOI8-R.TXT',
    'VENDORS/MISC/KOI8-U.TXT',
    'VENDORS/MISC/KPS9566.TXT',
    'VENDORS/MISC/KZ1048.TXT',
    'VENDORS/MISC/US-ASCII-QUOTES.TXT',
    'VENDORS/NEXT/NEXTSTEP.TXT']

SOURCE_DEFS = [
    {
        "name": "icu-data",
        "kind": "github",
        "repo": "unicode-org/icu-data",
        "version": "6eac2f4d349d9f4a0825103bb41845d8e5ab7add",
        "license": "Unicode-3.0 (ICU License; see THIRD_PARTY_NOTICES.md)",
        "include": [("charset/data/ucm/*.ucm", "icu-data/charset/data/ucm")],
    },
    {
        "name": "unicode-mappings",
        "kind": "files",
        "version": "unicode.org/Public/MAPPINGS (unversioned; hash-pinned in lock)",
        "license": "Unicode-3.0 (Unicode License v3)",
        "url": "https://www.unicode.org/Public/MAPPINGS/ (150 files; list in fetch_sources.py)",
        "files": [
            (f"https://www.unicode.org/Public/MAPPINGS/{rel}",
             f"unicode-mappings/{rel}")
            for rel in UNICODE_MAPPINGS_FILES
        ],
    },
    {
        "name": "whatwg-encoding",
        "kind": "github",
        "repo": "whatwg/encoding",
        "version": "12e5ae955f719d0cbb597547af9e1c68b28db923",
        "license": "CC-BY-4.0 (WHATWG IPR Policy; see THIRD_PARTY_NOTICES.md)",
        "include": [("index-*.txt", "whatwg"), ("encodings.json", "whatwg")],
    },
    {
        "name": "unicode-emoji-sources",
        "kind": "files",
        "version": "unicode.org/Public/UNIDATA/EmojiSources.txt (unversioned; hash-pinned in lock)",
        "license": "Unicode-3.0 (Unicode License v3)",
        "files": [
            ("https://www.unicode.org/Public/UNIDATA/EmojiSources.txt",
             "japanese/EmojiSources.txt"),
        ],
    },
    {
        "name": "x0213",
        "kind": "files",
        "version": "x0213.org codetable jisx0213-2004-std (hash-pinned in lock)",
        "license": "unknown (no license stated on x0213.org; see THIRD_PARTY_NOTICES.md)",
        "files": [
            ("https://x0213.org/codetable/sjis-0213-2004-std.txt",
             "japanese/sjis-0213-2004-std.txt"),
            ("https://x0213.org/codetable/euc-jis-2004-std.txt",
             "japanese/euc-jis-2004-std.txt"),
        ],
    },
    {
        "name": "ariblib",
        "kind": "github",
        "repo": "youzaka/ariblib",
        "version": "537f87ed37ae9b46055f2b69196a04c425aa7c75",
        "license": "MIT",
        "include": [("ariblib/aribgaiji.py", "japanese")],
    },
    {
        "name": "libiconv",
        "kind": "tarball",
        "version": "1.17",
        "url": "https://ftp.gnu.org/gnu/libiconv/libiconv-1.17.tar.gz",
        "sha256": "8f74213b56238c85a50a5329f77e06198771e70dd9a739779f4c02f65d971313",
        "license": "LGPL-2.1-or-later (library; some files GPL-3.0-or-later)",
        "archive_root": "libiconv-1.17",
        "include": [("lib/*.h", "libiconv/lib"), ("lib/*.def", "libiconv/lib")],
    },
    {
        "name": "js-codepage",
        "kind": "github",
        "repo": "SheetJS/js-codepage",
        "version": "d5f23335d5335ee7d241b6c9e7f2ea124a07f616",
        "license": "Apache-2.0",
        "include": [("bits/*.js", "js-codepage/bits")],
    },
    {
        "name": "jef4j",
        "kind": "github",
        "repo": "hidekatsu-izuno/jef4j",
        "version": "eee7afad4b7fd37aaa9bf9eab11549d680e0c59d",
        "license": "Apache-2.0",
        "include": [("src/test/resources/*_mapping.json",
                     "jef4j/src/test/resources")],
    },
    {
        "name": "dotnet-runtime",
        "kind": "files",
        "version": "ae010938842a91ed4496ccbf6a690a93393a8034",
        "license": "MIT",
        "url": "https://github.com/dotnet/runtime/tree/ae010938842a91ed4496ccbf6a690a93393a8034/src/libraries/System.Text.Encoding.CodePages/src (9 files; list in fetch_sources.py)",
        "files": [
            (f"https://raw.githubusercontent.com/dotnet/runtime/"
             f"ae010938842a91ed4496ccbf6a690a93393a8034/src/libraries/"
             f"System.Text.Encoding.CodePages/src/{rel}",
             f"dotnet/{rel.split('/')[-1]}")
            for rel in [
                "Data/codepages.nlp",
                "Data/CodePageNameMappings.csv",
                "Data/PreferredCodePageNames.csv",
                "System/Text/BaseCodePageEncoding.cs",
                "System/Text/SBCSCodePageEncoding.cs",
                "System/Text/DBCSCodePageEncoding.cs",
                "System/Text/CodePagesEncodingProvider.cs",
                "System/Text/ISCIIEncoding.cs",
                "System/Text/EUCJPEncoding.cs",
            ]
        ],
    },
    {
        "name": "glibc",
        "kind": "tarball",
        "version": "2.39",
        "url": "https://ftp.gnu.org/gnu/glibc/glibc-2.39.tar.xz",
        "sha256": "f77bd47cf8170c57365ae7bf86696c118adb3b120d3259c64c502d3dc1e2d926",
        "license": "LGPL-2.1-or-later / GPL-2.0-or-later (see THIRD_PARTY_NOTICES.md)",
        "archive_root": "glibc-2.39",
        "include": [("localedata/charmaps/*", "glibc-charmaps", {"gzip": True})],
    },
    {
        # KreativeKorp (Rebecca Bettencourt) legacy charset tables.
        # Upstream states no license; only the mapping facts are extracted
        # (with attribution), the table files themselves are not vendored
        # in this repository.  See THIRD_PARTY_NOTICES.md.
        "name": "kreativekorp-charsets",
        "kind": "github",
        "repo": "kreativekorp/charsets",
        "version": "0d9db295446e886f2f2f57cc1155cdca9330bca8",
        "license": "none stated upstream (mapping facts only, attributed to "
                   "KreativeKorp / Rebecca Bettencourt; "
                   "see THIRD_PARTY_NOTICES.md)",
        "include": [("tables/*.txt", "kreativekorp-charsets/tables")],
    },
    {
        # GNU recode: RFC 1345 strip tables (keld/charsets.def +
        # mnemonic files) and the byte-table modules varia/african/vn/
        # atarist.  Surfaces (base64/quoted/endline/permut/dump) and
        # escape fallbacks (html/LaTeX/BibTeX/Texinfo/rfc1345-mnemonic/
        # java/mule) are deliberately not fetched: they are not
        # byte<->Unicode tables.  ANSEL/ISO-5426/CDC-NOS/bang-bang are
        # variable-length escape schemes in recode's model and are
        # likewise excluded for now (see parse_all.py parse_recode).
        "name": "gnu-recode",
        "kind": "github",
        "repo": "rrthomas/recode",
        "version": "5a5177f5400e4d5e6012cafc5dc06380e91edbc7",
        "license": "GPL-3.0-or-later (program) / LGPL-3.0-or-later "
                   "(library tables; see THIRD_PARTY_NOTICES.md)",
        "include": [("keld/*.def", "recode/keld"),
                    ("keld/rfc1345.txt", "recode/keld"),
                    ("src/varia.c", "recode/src"),
                    ("src/african.c", "recode/src"),
                    ("src/vn.c", "recode/src"),
                    ("src/atarist.c", "recode/src")],
    },
    {
        # C-Kermit 9.0.302: ckcuni.c holds the x_to_unicode tables
        # (DEC NRC, DG, ELOT, Mazovia, Short-KOI, ...).  The tarball
        # has no top-level directory, hence archive_root "".
        "name": "kermit",
        "kind": "tarball",
        "version": "C-Kermit 9.0.302 (cku302.tar.gz; ckcuni.c 9.0.115)",
        "url": "http://ftp.columbia.edu/kermit/ftp/archives/cku302.tar.gz",
        "sha256": "0d5f2cd12bdab9401b4c836854ebbf241675051875557783c332a6a40dac0711",
        "license": "BSD-3-Clause (Revised; see THIRD_PARTY_NOTICES.md)",
        "archive_root": "",
        "include": [("ckcuni.c", "kermit")],
    },
    {
        "name": "perl-encode",
        "kind": "tarball",
        "version": "Encode 3.26 (CPAN)",
        "url": "https://www.cpan.org/authors/id/D/DA/DANKOGAI/Encode-3.26.tar.gz",
        "sha256": "e68452a5775f613f4c60f899822bf5231d4e81bc852ca6f38cae6ab318a0b6d4",
        "license": "Artistic-1.0-Perl or GPL-1.0-or-later (Perl terms; "
                   "see THIRD_PARTY_NOTICES.md)",
        "archive_root": "Encode-3.26",
        "include": [("ucm/*.ucm", "perl-encode/ucm"),
                    ("lib/Encode/GSM0338.pm", "perl-encode")],
    },
    {
        "name": "perl-encode-jis2k",
        "kind": "tarball",
        "version": "Encode-JIS2K 0.05 (CPAN)",
        "url": "https://www.cpan.org/authors/id/D/DA/DANKOGAI/Encode-JIS2K-0.05.tar.gz",
        "sha256": "022f1f3d6869742b3718c27bfcca6f7c96aceffac0a2267d140bbf653d7c0ac2",
        "license": "Artistic-1.0-Perl or GPL-1.0-or-later (Perl terms, "
                   "per README/JIS2K.pm; META.json says unknown)",
        "archive_root": "Encode-JIS2K-0.05",
        "include": [("ucm/*.ucm", "perl-encode-jis2k/ucm")],
    },
    {
        "name": "perl-encode-hanextra",
        "kind": "tarball",
        "version": "Encode-HanExtra 0.23 (CPAN)",
        "url": "https://www.cpan.org/authors/id/A/AU/AUDREYT/Encode-HanExtra-0.23.tar.gz",
        "sha256": "1fd4b06cada70858003af153f94c863b3b95f2e3d03ba18d0451a81d51db443a",
        "license": "MIT (see THIRD_PARTY_NOTICES.md)",
        "archive_root": "Encode-HanExtra-0.23",
        "include": [("ucm/*.ucm", "perl-encode-hanextra/ucm")],
    },
    {
        # Adobe Glyph List (glyph name -> Unicode) for the PDF Latin
        # encodings; encoding vectors come from pdfminer.six below and
        # Symbol/ZapfDingbats code tables from pdf-reader below.
        "name": "adobe-agl",
        "kind": "files",
        "version": "4036a9ca80a62f64f9de4f7321a9a045ad0ecfd6",
        "license": "BSD-3-Clause",
        "url": "https://github.com/adobe-type-tools/agl-aglfn/tree/4036a9ca80a62f64f9de4f7321a9a045ad0ecfd6 (3 files; list in fetch_sources.py)",
        "files": [
            (f"https://raw.githubusercontent.com/adobe-type-tools/agl-aglfn/"
             f"4036a9ca80a62f64f9de4f7321a9a045ad0ecfd6/{rel}",
             f"adobe-agl/{rel}")
            for rel in ["glyphlist.txt", "zapfdingbats.txt", "LICENSE.md"]
        ],
    },
    {
        "name": "pdfminer-latin-enc",
        "kind": "files",
        "version": "0bd92531dde2a51931503ddfacf26d8c529c0b63",
        "license": "MIT",
        "url": "https://github.com/pdfminer/pdfminer.six/tree/0bd92531dde2a51931503ddfacf26d8c529c0b63/pdfminer (latin_enc.py + LICENSE)",
        "files": [
            ("https://raw.githubusercontent.com/pdfminer/pdfminer.six/"
             "0bd92531dde2a51931503ddfacf26d8c529c0b63/pdfminer/latin_enc.py",
             "pdfminer/latin_enc.py"),
            ("https://raw.githubusercontent.com/pdfminer/pdfminer.six/"
             "0bd92531dde2a51931503ddfacf26d8c529c0b63/LICENSE",
             "pdfminer/LICENSE"),
        ],
    },
    {
        "name": "pdf-reader-encodings",
        "kind": "files",
        "version": "0b384198238531101ca8d0f7f9babb85e4178248",
        "license": "MIT",
        "url": "https://github.com/yob/pdf-reader/tree/0b384198238531101ca8d0f7f9babb85e4178248/lib/pdf/reader/encodings (symbol.txt, zapf_dingbats.txt)",
        "files": [
            (f"https://raw.githubusercontent.com/yob/pdf-reader/"
             f"0b384198238531101ca8d0f7f9babb85e4178248/lib/pdf/reader/"
             f"encodings/{rel}", f"pdf-reader-encodings/{rel}")
            for rel in ["symbol.txt", "zapf_dingbats.txt"]
        ],
    },
    {
        "name": "libcaption-cea608",
        "kind": "files",
        "version": "60bcd2f9d0876a728d8cffd00206e26b6cc033ad",
        "license": "MIT",
        "url": "https://github.com/soconnor-xumo/libcaption/tree/60bcd2f9d0876a728d8cffd00206e26b6cc033ad (eia608 charmap sources)",
        "files": [
            (f"https://raw.githubusercontent.com/soconnor-xumo/libcaption/"
             f"60bcd2f9d0876a728d8cffd00206e26b6cc033ad/{rel}",
             f"libcaption/{rel.split('/')[-1]}")
            for rel in ["caption/eia608_charmap.h", "src/eia608_charmap.c",
                        "src/eia608.c", "LICENSE.txt"]
        ],
    },
    {
        # zvbi lang.c/lang.h: ETS 300 706 teletext tables.  lang.c is
        # LGPL-2.0-or-later per its header (project COPYING.md: GPL-2+).
        "name": "zvbi-teletext",
        "kind": "files",
        "version": "41f4f79ca524a77e8b93033313e8be50c80500ed",
        "license": "LGPL-2.0-or-later (src/lang.c header; see THIRD_PARTY_NOTICES.md)",
        "url": "https://github.com/zapping-vbi/zvbi/tree/41f4f79ca524a77e8b93033313e8be50c80500ed/src (lang.c, lang.h)",
        "files": [
            (f"https://raw.githubusercontent.com/zapping-vbi/zvbi/"
             f"41f4f79ca524a77e8b93033313e8be50c80500ed/{rel}",
             f"zvbi/{rel.split('/')[-1]}")
            for rel in ["src/lang.c", "src/lang.h", "COPYING.md"]
        ],
    },
    {
        # GhostPDL built-in PCL symbol sets (Ventura/HP/Microsoft
        # Publishing/PC-8/Windows 3.x Latin).  AGPL-3.0; only the
        # byte<->Unicode mapping facts are extracted, with attribution.
        "name": "ghostpdl-pcl-symbol-sets",
        "kind": "files",
        "version": "08c174469786167ef285beaf72906a4a3b38abf8",
        "license": "AGPL-3.0-or-later (mapping facts only; see THIRD_PARTY_NOTICES.md)",
        "url": "https://github.com/ArtifexSoftware/ghostpdl/tree/08c174469786167ef285beaf72906a4a3b38abf8/pcl/pl (plsymbol.c)",
        "files": [
            ("https://raw.githubusercontent.com/ArtifexSoftware/ghostpdl/"
             "08c174469786167ef285beaf72906a4a3b38abf8/pcl/pl/plsymbol.c",
             "ghostpdl/plsymbol.c"),
            ("https://raw.githubusercontent.com/ArtifexSoftware/ghostpdl/"
             "08c174469786167ef285beaf72906a4a3b38abf8/LICENSE",
             "ghostpdl/LICENSE"),
        ],
    },
    {
        "name": "iana-amiga-1251",
        "kind": "files",
        "version": "IANA ietf-charsets archive msg01440 (2003-11-07; hash-pinned in lock)",
        "license": "unknown (IANA registration mail; mapping facts only, see THIRD_PARTY_NOTICES.md)",
        "files": [
            ("https://data.iana.org/archive/ietf-charsets/msg01440.html",
             "iana/amiga-1251-msg01440.html"),
        ],
    },
    {
        "name": "rfc1456-viqr",
        "kind": "files",
        "version": "RFC 1456 (1993-05; hash-pinned in lock)",
        "license": "RFC distribution terms (unlimited distribution for RFC 1456 era)",
        "files": [
            ("https://www.rfc-editor.org/rfc/rfc1456.txt",
             "iana/rfc1456.txt"),
        ],
    },
    {
        # Ruby Encoding repertoire.  The extracted enc/trans sources
        # are the provenance for the tables; the tables themselves are
        # probed from a build of the cached tarball (probe_ruby.py),
        # because variant encodings exist only as compositions of
        # these fragments.
        "name": "ruby",
        "kind": "tarball",
        "version": "4.1.0",
        "url": "https://cache.ruby-lang.org/pub/ruby/4.1/ruby-4.1.0.tar.gz",
        "sha256": "26d71377347b7d8c608b562684ebdcd052737586da1b0891c4766ec65a6be2d3",
        "license": "Ruby License (COPYING; alternative BSD-2-Clause in "
                   "BSDL); some enc/trans tables under Unicode terms "
                   "per LEGAL",
        "archive_root": "ruby-4.1.0",
        "include": [
            ("COPYING", "ruby"), ("BSDL", "ruby"), ("LEGAL", "ruby"),
            ("enc/*.c", "ruby/enc"),
            ("enc/trans/*.trans", "ruby/enc/trans"),
            ("enc/trans/*-tbl.rb", "ruby/enc/trans"),
            ("enc/trans/ucm/*.ucm", "ruby/enc/trans/ucm"),
            ("enc/trans/JIS/*.src", "ruby/enc/trans/JIS"),
            ("enc/trans/CP/*.src", "ruby/enc/trans/CP"),
            ("enc/trans/GB/*.src", "ruby/enc/trans/GB"),
            ("enc/trans/EMOJI/*.src", "ruby/enc/trans/EMOJI"),
        ],
    },
    {
        # PHP mbstring repertoire (libmbfl).  As with Ruby, the
        # extracted filter sources are provenance; tables are probed
        # from a build of the cached tarball (probe_php.py).
        "name": "php",
        "kind": "tarball",
        "version": "8.6.1",
        "url": "https://www.php.net/distributions/php-8.6.1.tar.gz",
        "sha256": "32684d9c10e9a412d7eec42697010f08eeef7fa225f28fef20fda95740c24018",
        "license": "PHP License (LICENSE); libmbfl filter tables partly "
                   "LGPL-2.0 (HappySize streamable kanji code filter "
                   "headers)",
        "archive_root": "php-8.6.1",
        "include": [
            ("LICENSE", "php"),
            ("ext/mbstring/libmbfl/filters/*.h", "php/libmbfl/filters"),
            ("ext/mbstring/libmbfl/filters/*.c", "php/libmbfl/filters"),
            ("ext/mbstring/libmbfl/mbfl/*.h", "php/libmbfl/mbfl"),
            ("ext/mbstring/libmbfl/mbfl/*.c", "php/libmbfl/mbfl"),
        ],
    },
    {
        # Game font tables (curated famous titles only; per-title font
        # tile order has no standard and all-titles coverage is
        # unbounded -- see THIRD_PARTY_NOTICES.md).  pret decompilation
        # charmaps: no license stated upstream, mapping facts only.
        "name": "pret-pokemon-charmaps",
        "kind": "files",
        "version": "pokered fb444ff0 / pokecrystal cd787f94 / "
                   "pokefirered ce6406d8 / pokeemerald d2e25d26",
        "license": "none stated upstream (pret decompilations; mapping "
                   "facts only, attributed; see THIRD_PARTY_NOTICES.md)",
        "url": "https://github.com/pret (pokered, pokecrystal, "
               "pokefirered, pokeemerald charmap files)",
        "files": [
            ("https://raw.githubusercontent.com/pret/pokered/"
             "fb444ff0ae97dd6f020243b053e8ac42eb5878a5/"
             "constants/charmap.asm", "game-pokemon/pokemon-gen1-en-charmap.asm"),
            ("https://raw.githubusercontent.com/pret/pokecrystal/"
             "cd787f948bdf0d9b3ecf63912e98511fe5c96d66/"
             "constants/charmap.asm", "game-pokemon/pokemon-gen2-en-charmap.asm"),
            ("https://raw.githubusercontent.com/pret/pokefirered/"
             "ce6406d8c2eaf46d543c8a2606de0c3cb1951982/charmap.txt",
             "game-pokemon/pokemon-gen3-firered-charmap.txt"),
            ("https://raw.githubusercontent.com/pret/pokeemerald/"
             "d2e25d26edb99e4341377c8c42af1c41e452a635/charmap.txt",
             "game-pokemon/pokemon-gen3-emerald-charmap.txt"),
        ],
    },
    {
        # Pokemon Gen I/II Japanese character maps (Bulbapedia
        # wikitext at pinned revision ids; mapping facts only).
        "name": "bulbapedia-pokemon-ja",
        "kind": "files",
        "version": "Gen I revid 4564128 / Gen II revid 4564127",
        "license": "CC BY-NC-SA (Bulbapedia); mapping facts only, "
                   "attributed; see THIRD_PARTY_NOTICES.md",
        "url": "https://bulbapedia.bulbagarden.net/wiki/"
               "Character_encoding_(Generation_I)",
        "files": [
            ("https://bulbapedia.bulbagarden.net/w/api.php?action=parse"
             "&oldid=4564128&prop=wikitext&format=json",
             "game-pokemon-ja/bulbapedia-gen1.json"),
            ("https://bulbapedia.bulbagarden.net/w/api.php?action=parse"
             "&oldid=4564127&prop=wikitext&format=json",
             "game-pokemon-ja/bulbapedia-gen2.json"),
        ],
    },
    {
        # EarthBound (USA) standard text: ASCII + 0x30, per CoilSnake
        # coilsnake/util/eb/text.py.  Game font table, curated.
        "name": "coilsnake-earthbound",
        "kind": "files",
        "version": "0f9668ca3dd87154e6bc63cc16b2f3b576a40554",
        "license": "GPL-3.0-or-later (CoilSnake; mapping facts only)",
        "url": "https://github.com/pk-hack/CoilSnake/tree/"
               "0f9668ca3dd87154e6bc63cc16b2f3b576a40554/coilsnake/util/eb",
        "files": [
            ("https://raw.githubusercontent.com/pk-hack/CoilSnake/"
             "0f9668ca3dd87154e6bc63cc16b2f3b576a40554/"
             "coilsnake/util/eb/text.py", "game-earthbound/earthbound-text.py"),
        ],
    },
    {
        # EarthBound (USA) + MOTHER2 (JP) character sets from the
        # ebsrc disassembly.  (CoilSnake standard text above is
        # ASCII + 0x30 for names; the actual font table differs in
        # punctuation order, so ebsrc is the registered table.)
        "name": "ebsrc-earthbound-mother2",
        "kind": "files",
        "version": "c51104fc80641c14a26983a6b0d5a45210c9481d",
        "license": "none stated upstream (disassembly; mapping facts "
                   "only, attributed; see THIRD_PARTY_NOTICES.md)",
        "url": "https://github.com/Herringway/ebsrc/tree/"
               "c51104fc80641c14a26983a6b0d5a45210c9481d",
        "files": [
            ("https://raw.githubusercontent.com/Herringway/ebsrc/"
             "c51104fc80641c14a26983a6b0d5a45210c9481d/charsets.yaml",
             "game-earthbound/charsets.yaml"),
        ],
    },
    {
        # Final Fantasy VI dialog character tables (EN incl. DTE
        # pairs, JP kana + 2-byte kanji).
        "name": "ff6-char-tables",
        "kind": "files",
        "version": "53d1bbba382a83a399ccedca6bbc1479eb32af67",
        "license": "GPL-3.0-or-later (everything8215/ff6 disassembly; "
                   "mapping facts only)",
        "url": "https://github.com/everything8215/ff6/tree/"
               "53d1bbba382a83a399ccedca6bbc1479eb32af67/tools/char_table",
        "files": [
            (f"https://raw.githubusercontent.com/everything8215/ff6/"
             f"53d1bbba382a83a399ccedca6bbc1479eb32af67/"
             f"tools/char_table/{rel}", f"game-ff6/{rel}")
            for rel in ["dialog_en.json", "dte.json", "kana.json",
                        "kanji.json"]
        ],
    },
    {
        # Braille ASCII / Eurobraille / NABCC display tables.
        "name": "liblouis-braille",
        "kind": "files",
        "version": "f1aacd88bcf434e3b218d7dcc955f843c652ad6d",
        "license": "LGPL-2.1-or-later (liblouis tables)",
        "url": "https://github.com/liblouis/liblouis/tree/"
               "f1aacd88bcf434e3b218d7dcc955f843c652ad6d/tables",
        "files": [
            (f"https://raw.githubusercontent.com/liblouis/liblouis/"
             f"f1aacd88bcf434e3b218d7dcc955f843c652ad6d/tables/{rel}",
             f"braille/{rel}")
            for rel in ["en-us-brf.dis", "de-eurobrl6.dis",
                        "de-eurobrl6u.dis", "text_nabcc.dis"]
        ],
    },
    {
        # WILLCOM/AirEDGE (AirH) pictograms: Shift_JIS + PUA UCM.
        # e-mobile/e-access, Disney Mobile, Astel etc. have no
        # machine-readable code table found (see THIRD_PARTY_NOTICES.md).
        "name": "encode-jp-mobile-airh",
        "kind": "files",
        "version": "6c014c5171a941da8a51c691b75b486c16c10833",
        "license": "same terms as Perl itself (GPL/Artistic dual)",
        "url": "https://github.com/miyagawa/Encode-JP-Mobile/tree/"
               "6c014c5171a941da8a51c691b75b486c16c10833/ucm",
        "files": [
            ("https://raw.githubusercontent.com/miyagawa/"
             "Encode-JP-Mobile/6c014c5171a941da8a51c691b75b486c16c10833/"
             "ucm/x-sjis-airh-raw.ucm", "emoji/x-sjis-airh-raw.ucm"),
        ],
    },
    {
        # X68000 ANK + kanji code table (XEiJ CGROM generation table;
        # Shift_JIS-2004 supplemented in blank codes, not a pure
        # hardware ROM table).  No license stated on the page.
        "name": "stdkmd-x68000-charcode",
        "kind": "files",
        "version": "stdkmd.net/charcode (unversioned; hash-pinned in lock)",
        "license": "none stated (mapping facts only, attributed to "
                   "STUDIO KAMADA; see THIRD_PARTY_NOTICES.md)",
        "files": [
            ("https://www.stdkmd.net/charcode/",
             "x68000/stdkmd-charcode.html"),
        ],
    },
    {
        # OpenJDK charset repertoire.  Only the license/release files
        # are extracted as provenance; the tables themselves are
        # probed from the cached JDK tarball (probe_openjdk.py),
        # because variant charsets exist only as compositions of
        # generated tables and algorithmic converters.  The pinned
        # tarball is the Linux x64 Temurin build; charset tables do
        # not depend on the platform build.
        "name": "openjdk",
        "kind": "tarball",
        "version": "Temurin 25.0.5.1+2 (OpenJDK 25.0.5.1 LTS, linux x64)",
        "url": "https://github.com/adoptium/temurin25-binaries/releases/"
               "download/jdk-25.0.5.1%2B2/"
               "OpenJDK25U-jdk_x64_linux_hotspot_25.0.5.1_2.tar.gz",
        "sha256": "760f91b22c3efc9bd1b64ff950598231be82928cc807e30691a0"
                  "e7a2995a62c0",
        "license": "GPL-2.0-only with Classpath Exception "
                   "(legal/java.base/LICENSE in the tarball)",
        "archive_root": "jdk-25.0.5.1+2",
        "include": [
            ("release", "openjdk"),
            ("legal/java.base/LICENSE", "openjdk"),
            ("legal/java.base/ADDITIONAL_LICENSE_INFO", "openjdk"),
            ("legal/java.base/ASSEMBLY_EXCEPTION", "openjdk"),
        ],
    },
    {
        # Microsoft official code page tables.  The zip states no
        # license; it is fetched into .sources/ and only the mapping
        # facts are extracted (parse_microsoft_codepages), with
        # attribution.  See THIRD_PARTY_NOTICES.md.
        "name": "microsoft-codepages",
        "kind": "files",
        "version": "Windows Supported Code Page Data Files.zip "
                   "(Microsoft Download Center id=10921, 2009; "
                   "hash-pinned in lock)",
        "license": "none stated (mapping facts only, attributed to "
                   "Microsoft; see THIRD_PARTY_NOTICES.md)",
        "files": [
            ("https://download.microsoft.com/download/C/F/7/"
             "CF713A5E-9FBC-4FD6-9246-275F65C0E498/"
             "Windows%20Supported%20Code%20Page%20Data%20Files.zip",
             "microsoft/windows-supported-code-page-data-files.zip"),
        ],
    },
    {
        # GNU Emacs 30.2 release tarball: generated etc/charsets/*.map
        # (131 charset tables incl. MULE-internal tibetan/ipa/sisheng/
        # ethiopic/is13194/viscii halves) + mule-conf.el definitions.
        # GB180304.map is fetched but not parsed (50M-entry 4-byte
        # range part of the composite gb18030 charset; see parse_all).
        "name": "gnu-emacs",
        "kind": "tarball",
        "version": "30.2",
        "url": "https://ftp.gnu.org/gnu/emacs/emacs-30.2.tar.xz",
        "sha256": "b3f36f18a6dd2715713370166257de2fae01f9d38cfe878ced9b1e6ded5befd9",
        "license": "GPL-3.0-or-later",
        "archive_root": "emacs-30.2",
        "include": [("etc/charsets/*.map", "emacs/charsets"),
                    ("lisp/international/mule-conf.el", "emacs"),
                    ("COPYING", "emacs")],
    },
    {
        # MariaDB 11.4.9 charset tables: strings/ctype-*.c to_uni /
        # *_to_unicode tables + charset index.  utf8mb3/utf8mb4/
        # utf16/utf16le/utf32/ucs2/binary are algorithmic or identity
        # and are not parsed as tables (see parse_all.py).
        "name": "mariadb",
        "kind": "files",
        "version": "mariadb-11.4.9 (aa6a2e6bf05d43c3bb44db50566937a5f97a6580)",
        "license": "GPL-2.0-only (MariaDB Server; see COPYING)",
        "url": "https://github.com/MariaDB/server/tree/"
               "aa6a2e6bf05d43c3bb44db50566937a5f97a6580/strings",
        "files": [
            (f"https://raw.githubusercontent.com/MariaDB/server/"
             f"aa6a2e6bf05d43c3bb44db50566937a5f97a6580/{rel}",
             f"mariadb/{rel.split('/')[-1]}")
            for rel in [
                "strings/ctype-big5.c", "strings/ctype-cp932.c",
                "strings/ctype-euc_kr.c", "strings/ctype-eucjpms.c",
                "strings/ctype-extra.c", "strings/ctype-gb2312.c",
                "strings/ctype-gbk.c", "strings/ctype-latin1.c",
                "strings/ctype-sjis.c", "strings/ctype-tis620.c",
                "strings/ctype-ujis.c",
                "sql/share/charsets/Index.xml", "COPYING",
            ]
        ],
    },
    {
        # MySQL 8.4.9 charset tables: strings/ctype-*.cc (same layout
        # as MariaDB, plus ctype-gb18030.cc).  utf8mb3/utf8mb4/utf16/
        # utf16le/utf32/ucs2/binary excluded as above.
        "name": "mysql",
        "kind": "files",
        "version": "mysql-8.4.9 (f9c88132a87a7d9e740e50bce2621999695bd3fe)",
        "license": "GPL-2.0-only (MySQL Server; see LICENSE)",
        "url": "https://github.com/mysql/mysql-server/tree/"
               "f9c88132a87a7d9e740e50bce2621999695bd3fe/strings",
        "files": [
            (f"https://raw.githubusercontent.com/mysql/mysql-server/"
             f"f9c88132a87a7d9e740e50bce2621999695bd3fe/{rel}",
             f"mysql/{rel.split('/')[-1]}")
            for rel in [
                "strings/ctype-big5.cc", "strings/ctype-cp932.cc",
                "strings/ctype-euc_kr.cc", "strings/ctype-eucjpms.cc",
                "strings/ctype-extra.cc", "strings/ctype-gb18030.cc",
                "strings/ctype-gb2312.cc", "strings/ctype-gbk.cc",
                "strings/ctype-latin1.cc", "strings/ctype-sjis.cc",
                "strings/ctype-tis620.cc", "strings/ctype-ujis.cc",
                "share/charsets/Index.xml", "LICENSE",
            ]
        ],
    },
    {
        # PostgreSQL 17.6 conversion maps: radix-tree .map files in
        # src/backend/utils/mb/Unicode (both directions, incl.
        # combined-character maps for EUC-JIS-2004/SHIFT-JIS-2004).
        # SQL_ASCII (no conversion), UTF8 and MULE_INTERNAL
        # (composite internal encoding, no single table) are not
        # parsed; LATIN1 is identity, see parse_all.py.
        "name": "postgresql",
        "kind": "files",
        "version": "REL_17_6 (7885b94dd81b98bbab9ed878680d156df7bf857f)",
        "license": "PostgreSQL License (BSD-like; see COPYRIGHT)",
        "url": "https://github.com/postgres/postgres/tree/"
               "7885b94dd81b98bbab9ed878680d156df7bf857f/"
               "src/backend/utils/mb/Unicode",
        "files": [
            (f"https://raw.githubusercontent.com/postgres/postgres/"
             f"7885b94dd81b98bbab9ed878680d156df7bf857f/{rel}",
             f"postgresql/{rel.split('/')[-1]}")
            for rel in [
                "src/backend/utils/mb/Unicode/big5_to_utf8.map",
                "src/backend/utils/mb/Unicode/euc_cn_to_utf8.map",
                "src/backend/utils/mb/Unicode/euc_jis_2004_to_utf8.map",
                "src/backend/utils/mb/Unicode/euc_jp_to_utf8.map",
                "src/backend/utils/mb/Unicode/euc_kr_to_utf8.map",
                "src/backend/utils/mb/Unicode/euc_tw_to_utf8.map",
                "src/backend/utils/mb/Unicode/gb18030_to_utf8.map",
                "src/backend/utils/mb/Unicode/gbk_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_10_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_13_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_14_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_15_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_16_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_2_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_3_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_4_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_5_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_6_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_7_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_8_to_utf8.map",
                "src/backend/utils/mb/Unicode/iso8859_9_to_utf8.map",
                "src/backend/utils/mb/Unicode/johab_to_utf8.map",
                "src/backend/utils/mb/Unicode/koi8r_to_utf8.map",
                "src/backend/utils/mb/Unicode/koi8u_to_utf8.map",
                "src/backend/utils/mb/Unicode/shift_jis_2004_to_utf8.map",
                "src/backend/utils/mb/Unicode/sjis_to_utf8.map",
                "src/backend/utils/mb/Unicode/uhc_to_utf8.map",
                "src/backend/utils/mb/Unicode/utf8_to_big5.map",
                "src/backend/utils/mb/Unicode/utf8_to_euc_cn.map",
                "src/backend/utils/mb/Unicode/utf8_to_euc_jis_2004.map",
                "src/backend/utils/mb/Unicode/utf8_to_euc_jp.map",
                "src/backend/utils/mb/Unicode/utf8_to_euc_kr.map",
                "src/backend/utils/mb/Unicode/utf8_to_euc_tw.map",
                "src/backend/utils/mb/Unicode/utf8_to_gb18030.map",
                "src/backend/utils/mb/Unicode/utf8_to_gbk.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_10.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_13.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_14.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_15.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_16.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_2.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_3.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_4.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_5.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_6.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_7.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_8.map",
                "src/backend/utils/mb/Unicode/utf8_to_iso8859_9.map",
                "src/backend/utils/mb/Unicode/utf8_to_johab.map",
                "src/backend/utils/mb/Unicode/utf8_to_koi8r.map",
                "src/backend/utils/mb/Unicode/utf8_to_koi8u.map",
                "src/backend/utils/mb/Unicode/utf8_to_shift_jis_2004.map",
                "src/backend/utils/mb/Unicode/utf8_to_sjis.map",
                "src/backend/utils/mb/Unicode/utf8_to_uhc.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1250.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1251.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1252.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1253.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1254.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1255.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1256.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1257.map",
                "src/backend/utils/mb/Unicode/utf8_to_win1258.map",
                "src/backend/utils/mb/Unicode/utf8_to_win866.map",
                "src/backend/utils/mb/Unicode/utf8_to_win874.map",
                "src/backend/utils/mb/Unicode/win1250_to_utf8.map",
                "src/backend/utils/mb/Unicode/win1251_to_utf8.map",
                "src/backend/utils/mb/Unicode/win1252_to_utf8.map",
                "src/backend/utils/mb/Unicode/win1253_to_utf8.map",
                "src/backend/utils/mb/Unicode/win1254_to_utf8.map",
                "src/backend/utils/mb/Unicode/win1255_to_utf8.map",
                "src/backend/utils/mb/Unicode/win1256_to_utf8.map",
                "src/backend/utils/mb/Unicode/win1257_to_utf8.map",
                "src/backend/utils/mb/Unicode/win1258_to_utf8.map",
                "src/backend/utils/mb/Unicode/win866_to_utf8.map",
                "src/backend/utils/mb/Unicode/win874_to_utf8.map",
                "src/backend/utils/mb/conversion_procs/"
                "utf8_and_gb18030/utf8_and_gb18030.c",
                "src/include/mb/pg_wchar.h",
                "COPYRIGHT",
            ]
        ],
    },
]


class FetchError(RuntimeError):
    pass


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def aggregate_hash(files: dict[str, bytes]) -> str:
    """Order-independent hash over {relative path: content}."""
    h = hashlib.sha256()
    for rel in sorted(files):
        h.update(rel.encode())
        h.update(b"\0")
        h.update(hashlib.sha256(files[rel]).digest())
    return h.hexdigest()


def download(url: str, timeout: int = 120) -> bytes:
    req = urllib.request.Request(url, headers=HEADERS)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.read()
    except Exception as e:
        raise FetchError(f"download failed: {url}: {e}") from e


# --------------------------------------------------------------------------
# Extraction helpers
# --------------------------------------------------------------------------

def _match(pattern: str, rel: str) -> bool:
    # Patterns are either an exact path or dir/*.ext style (single *).
    if "*" not in pattern:
        return pattern == rel
    pre, _, post = pattern.partition("*")
    return rel.startswith(pre) and rel.endswith(post) and "/" not in rel[len(pre):-len(post) or None]


def extract_archive(data: bytes, archive_root: str, include: list) -> dict[str, bytes]:
    """Return {dest-relative-to-.sources path: content} for included members."""
    out: dict[str, bytes] = {}
    try:
        tf = tarfile.open(fileobj=io.BytesIO(data), mode="r:*")
    except tarfile.TarError as e:
        raise FetchError(f"cannot open archive: {e}") from e
    with tf:
        for member in tf.getmembers():
            if not member.isfile():
                continue
            name = member.name
            if archive_root:
                prefix = archive_root + "/"
                if not name.startswith(prefix):
                    continue
                rel = name[len(prefix):]
            else:
                # Archive without a top-level directory (C-Kermit).
                rel = name[2:] if name.startswith("./") else name
            for entry in include:
                pattern, dest_dir = entry[0], entry[1]
                opts = entry[2] if len(entry) > 2 else {}
                if _match(pattern, rel):
                    f = tf.extractfile(member)
                    if f is None:
                        raise FetchError(f"cannot extract {name}")
                    content = f.read()
                    base = Path(rel).name
                    if opts.get("gzip"):
                        content = gzip.compress(content, mtime=0)
                        base += ".gz"
                    out[f"{dest_dir}/{base}"] = content
                    break
    if not out:
        raise FetchError(f"archive {archive_root} contained no included files")
    return out


def write_files(files: dict[str, bytes]) -> None:
    for rel, content in files.items():
        dest = SOURCES / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(content)


def read_existing(rels: list[str]) -> dict[str, bytes] | None:
    out = {}
    for rel in rels:
        p = SOURCES / rel
        if not p.is_file():
            return None
        out[rel] = p.read_bytes()
    return out


# --------------------------------------------------------------------------
# Per-source fetching
# --------------------------------------------------------------------------

def fetch_source(spec: dict, lock_entry: dict | None) -> tuple[dict[str, bytes], dict]:
    """Fetch one source; return ({dest: content}, lock entry)."""
    kind = spec["kind"]
    archive_sha = None
    url = None

    if kind == "files":
        urls = [u for u, _ in spec["files"]]
        url = spec.get("url") or (urls[0] if len(urls) == 1 else
              f"{len(urls)} files under " + urls[0].rsplit("/", 1)[0] +
              "/ (see fetch_sources.py)")
        # Reuse cache only if it already matches the lock.
        if lock_entry is not None:
            existing = read_existing([d for _, d in spec["files"]])
            if existing is not None and \
                    aggregate_hash(existing) == lock_entry["aggregate_sha256"]:
                return existing, lock_entry
        with ThreadPoolExecutor(max_workers=8) as ex:
            contents = list(ex.map(download, urls))
        files = {dest: data for (_, dest), data in zip(spec["files"], contents)}
    elif kind in ("github", "tarball"):
        if kind == "github":
            url = gh_archive(spec["repo"], spec["version"])
            archive_root = f"{spec['repo'].split('/')[1]}-{spec['version']}"
            cache_name = f"{spec['name']}-{spec['version']}.tar.gz"
            pinned_sha = None
        else:
            url = spec["url"]
            archive_root = spec["archive_root"]
            cache_name = Path(url).name
            pinned_sha = spec["sha256"]
        CACHE.mkdir(parents=True, exist_ok=True)
        cache_path = CACHE / cache_name
        data = None
        if cache_path.is_file():
            cached = cache_path.read_bytes()
            digest = sha256_bytes(cached)
            expected = pinned_sha or (lock_entry or {}).get("archive_sha256")
            if expected is None or digest == expected:
                data = cached
            else:
                print(f"  cache hash mismatch for {spec['name']}, refetching")
        if data is None:
            data = download(url)
            cache_path.write_bytes(data)
        archive_sha = sha256_bytes(data)
        if pinned_sha is not None and archive_sha != pinned_sha:
            raise FetchError(
                f"{spec['name']}: tarball SHA-256 mismatch\n"
                f"  expected {pinned_sha}\n  got      {archive_sha}\n  url {url}")
        files = extract_archive(data, archive_root, spec["include"])
    else:
        raise FetchError(f"unknown source kind {kind!r}")

    entry = {
        "name": spec["name"],
        "version": spec["version"],
        "url": url,
        "license": spec["license"],
        "file_count": len(files),
        "aggregate_sha256": aggregate_hash(files),
    }
    if archive_sha is not None:
        entry["archive_sha256"] = archive_sha
    return files, entry


def dest_dirs(spec: dict) -> list[str]:
    if spec["kind"] == "files":
        return sorted({str(Path(d).parent) for _, d in spec["files"]})
    return sorted({entry[1] for entry in spec["include"]})


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--write-lock", action="store_true",
                    help="regenerate sources.lock.json from fetched content")
    ap.add_argument("--check", action="store_true",
                    help="verify existing .sources/ against the lock (no network)")
    args = ap.parse_args()

    lock = None
    if LOCK_PATH.is_file():
        lock = json.loads(LOCK_PATH.read_text(encoding="utf-8"))
    lock_by_name = {e["name"]: e for e in (lock or {}).get("sources", [])}

    if args.check:
        if lock is None:
            print("ERROR: sources.lock.json not found", file=sys.stderr)
            return 1
        ok = True
        for spec in SOURCE_DEFS:
            entry = lock_by_name.get(spec["name"])
            if entry is None:
                print(f"ERROR: {spec['name']} missing from lock", file=sys.stderr)
                ok = False
                continue
            found = {}
            for d in dest_dirs(spec):
                base = SOURCES / d
                if base.is_dir():
                    for p in sorted(base.rglob("*")):
                        if p.is_file():
                            found[str(p.relative_to(SOURCES))] = p.read_bytes()
            # japanese/ is shared by three sources; restrict to lock count
            # by checking only files this source is known to own.
            if spec["kind"] == "files":
                found = {d: found[d] for _, d in spec["files"] if d in found}
            elif spec["name"] == "ariblib":
                found = {k: v for k, v in found.items()
                         if k == "japanese/aribgaiji.py"}
            digest = aggregate_hash(found) if found else None
            status = "OK " if digest == entry["aggregate_sha256"] else "NG "
            if digest != entry["aggregate_sha256"]:
                ok = False
            print(f"{status}{spec['name']}: {len(found)} files "
                  f"(lock: {entry['file_count']})")
        return 0 if ok else 1

    SOURCES.mkdir(parents=True, exist_ok=True)
    new_entries = []
    for spec in SOURCE_DEFS:
        print(f"=== {spec['name']} ({spec['version']}) ===")
        lock_entry = None if args.write_lock else lock_by_name.get(spec["name"])
        files, entry = fetch_source(spec, lock_entry)
        if lock_entry is not None and \
                entry["aggregate_sha256"] != lock_entry["aggregate_sha256"]:
            raise FetchError(
                f"{spec['name']}: content differs from sources.lock.json\n"
                f"  lock {lock_entry['aggregate_sha256']}\n"
                f"  got  {entry['aggregate_sha256']}\n"
                "Upstream changed or the pin was bumped; rerun with "
                "--write-lock only if that is intended.")
        # Clear managed dirs that belong solely to this source, then write.
        # (Shared dirs -- japanese/, iana/, ... -- are overwritten in
        # place; clearing them would delete other sources' files.)
        for d in dest_dirs(spec):
            if sum(d in dest_dirs(s) for s in SOURCE_DEFS) == 1:
                shutil.rmtree(SOURCES / d, ignore_errors=True)
        write_files(files)
        print(f"  {entry['file_count']} files -> .sources/")
        new_entries.append(entry)

    if lock is None or args.write_lock:
        LOCK_PATH.write_text(json.dumps(
            {"generated_by": "scripts/fetch_sources.py",
             "sources": new_entries},
            ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"Wrote {LOCK_PATH.name}")
    print("Done.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except FetchError as e:
        print(f"ERROR: {e}", file=sys.stderr)
        sys.exit(1)

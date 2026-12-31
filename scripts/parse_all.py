#!/usr/bin/env python3
"""
Unified parser for all collected charset specifications:
1. unicode-org/icu-data (.ucm)
2. Unicode Consortium MAPPINGS (.TXT, bestfit*.txt, GSM0338.TXT)
3. Linux glibc charmaps (/usr/share/i18n/charmaps/*.gz)
4. GNU libiconv (.sources/libiconv/lib/*.h SBCS arrays, plus
   .sources/libiconv-probed/*.json probed tables; see probe_libiconv.py)
5. SheetJS js-codepage (.sources/js-codepage-dump.json)
6. WHATWG Encoding Standard (.sources/whatwg/)
7. Python 3.11 built-in encodings
8. .NET System.Text.Encoding.CodePages (.sources/dotnet/codepages.nlp + ISCII)
9. Japanese & mainframe encodings (JIS X 0213, CP50220/50221/50222, ARIB STD-B24,
   DoCoMo/KDDI/SoftBank Emoji SJIS, Fujitsu JEF, Hitachi KEIS, NEC JIPS)
10. Adobe PDF encodings (AGL + pdfminer/pdf-reader vectors),
    CEA-608 (libcaption), WST Teletext ETS 300 706 (zvbi),
    PCL symbol sets (GhostPDL), IANA-missing extras
    (Amiga-1251, VIQR, RFC 1345 latin-lap/us-dk/dk-us;
    exclusions in IANA_MISSING_EXCLUDED)
11. KreativeKorp charsets (.sources/kreativekorp-charsets/tables/*.txt;
    legacy/retro tables by Rebecca Bettencourt, no license stated
    upstream -- mapping facts only, see THIRD_PARTY_NOTICES.md)
11. GNU recode (.sources/recode/: RFC 1345 strip tables + varia/african/
    vn/atarist; surfaces and escape schemes excluded, see parse_recode)
12. C-Kermit (.sources/kermit/ckcuni.c x_to_unicode tables)
13. Perl Encode + Encode::JIS2K + Encode::HanExtra (.sources/perl-*/ucm/
    *.ucm, incl. CCCII; plus Encode::GSM0338 %UNI2GSM)
15. GNU Emacs charsets (.sources/emacs/charsets/*.map, excl.
    GB180304 and internal-only charsets), MariaDB/MySQL charsets
    (.sources/{mariadb,mysql}/ctype-* tables), PostgreSQL encodings
    (.sources/postgresql/*.map radix trees; SQL_ASCII/UTF8/
    MULE_INTERNAL excluded, see section 15 comment)
14. Ruby Encoding (.sources/ruby-probed/*.json, probed from a build of
    the pinned Ruby 4.1.0; see probe_ruby.py / ruby_probe.rb) and
    PHP mbstring (.sources/php-probed/*.json, probed from a build of
    the pinned PHP 8.6.1; see probe_php.py / php_probe.php)
15. OpenJDK charsets (.sources/openjdk-probed/*.json, probed from
    the pinned Temurin 25.0.5.1+2 JDK; see probe_openjdk.py /
    openjdk_probe.java) and Microsoft official code page tables
    (.sources/microsoft/windows-supported-code-page-data-files.zip,
    111 CodpageFiles tables; no license stated, mapping facts only)
16. Game font tables (curated titles only, kind="game-font-table";
    pret Pokemon charmaps, Bulbapedia Gen I/II Japanese maps,
    CoilSnake EarthBound), Braille ASCII/Eurobraille/NABCC
    (liblouis .dis), WILLCOM/AirEDGE pictograms
    (Encode-JP-Mobile UCM), X68000 ANK/kanji (stdkmd.net table).
    ITA2/Baudot and Wingdings/Webdings are in item 11 (KreativeKorp).
"""

import codecs
import encodings
import gzip
import json
import pkgutil
import re
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / ".sources"


def ctrl_class_of_cp(cp: int | None) -> str:
    if cp is None or cp < 0:
        return "HOLE"
    if (0x00 <= cp <= 0x1F) or cp == 0x7F:
        return "C0"
    if 0x80 <= cp <= 0x9F:
        return "C1"
    if 0 <= cp <= 0x10FFFF and unicodedata.category(chr(cp)) == "Cc":
        return "CC_OTHER"
    return "GRAPHIC"


def parse_ucm_file(path: Path) -> dict | None:
    text = path.read_text(encoding="utf-8", errors="replace")
    meta = {
        "code_set_name": path.stem,
        "mb_cur_min": 1,
        "mb_cur_max": 1,
        "uconv_class": None,
        "charset_family": None,
        "subchar": None,
        "states": [],
    }
    in_charmap = False
    mappings = []
    re_meta = re.compile(r'^<([^>]+)>\s+(.*)$')
    re_map = re.compile(r'^((?:<U[0-9A-Fa-f]+>)+)\s+((?:\\x[0-9A-Fa-f]{2})+)\s*(?:\|(\d))?')

    for line in text.splitlines():
        s = line.strip()
        if not s or s.startswith("#"):
            continue
        if s == "CHARMAP":
            in_charmap = True
            continue
        if s == "END CHARMAP":
            break
        if not in_charmap:
            m = re_meta.match(s)
            if m:
                k, v = m.group(1), m.group(2).strip()
                if "#" in v and not v.startswith('"'):
                    v = v.split("#", 1)[0].strip()
                if v.startswith('"') and v.endswith('"'):
                    v = v[1:-1]
                if k == "code_set_name":
                    meta["code_set_name"] = v
                elif k == "mb_cur_min":
                    meta["mb_cur_min"] = int(v)
                elif k == "mb_cur_max":
                    meta["mb_cur_max"] = int(v)
                elif k == "uconv_class":
                    meta["uconv_class"] = v
                elif k == "icu:charsetFamily":
                    meta["charset_family"] = v
                elif k == "subchar":
                    meta["subchar"] = v
                elif k == "icu:state":
                    meta["states"].append(v)
        else:
            m = re_map.match(s)
            if m:
                u_str, b_str, flg = m.group(1), m.group(2), m.group(3)
                cps = tuple(int(x, 16) for x in re.findall(r'<U([0-9A-Fa-f]+)>', u_str))
                bs = tuple(int(x, 16) for x in re.findall(r'\\x([0-9A-Fa-f]{2})', b_str))
                flag = int(flg) if flg is not None else 0
                mappings.append((bs, cps, flag))

    if not mappings:
        return None

    actual_min = min(len(bs) for bs, _, _ in mappings)
    actual_max = max(len(bs) for bs, _, _ in mappings)
    mb_cur_max = max(meta["mb_cur_max"], actual_max)
    mb_cur_min = min(meta["mb_cur_min"], actual_min) if meta["mb_cur_min"] else actual_min

    uclass = meta["uconv_class"]
    if not uclass or (mb_cur_max > 1 and uclass == "SBCS"):
        uclass = "SBCS" if mb_cur_max == 1 else "MBCS"

    return {
        "id": f"ucm:{path.stem}",
        "name": meta["code_set_name"],
        "source": "icu-data",
        "source_file": path.relative_to(ROOT).as_posix(),
        "uconv_class": uclass,
        "charset_family": meta["charset_family"] or ("EBCDIC" if any(k in path.stem.lower() for k in ("ebcdic", "ibm-037", "ibm-1047", "ibm-500")) else "ASCII"),
        "mb_cur_min": mb_cur_min,
        "mb_cur_max": mb_cur_max,
        "subchar": meta["subchar"],
        "states": meta["states"],
        "mappings": mappings,
    }


def parse_glibc_charmap(path: Path) -> dict | None:
    try:
        if str(path).endswith(".gz"):
            text = gzip.open(path, "rt", encoding="utf-8", errors="replace").read()
        else:
            text = Path(path).read_text(encoding="utf-8", errors="replace")
    except Exception:
        return None
    name = path.name[:-3] if path.name.endswith(".gz") else path.name
    mb_min, mb_max = 1, 1
    in_charmap = False
    mappings = []
    escape_char = "/"

    seen_pairs = set()
    for line in text.splitlines():
        s = line.strip()
        if not s or s.startswith("%"):
            continue
        if s.startswith("<code_set_name>"):
            name = s.split(None, 1)[1].strip()
        elif s.startswith("<escape_char>"):
            escape_char = s.split(None, 1)[1].strip()
        elif s.startswith("<mb_cur_min>"):
            mb_min = int(s.split(None, 1)[1].strip())
        elif s.startswith("<mb_cur_max>"):
            mb_max = int(s.split(None, 1)[1].strip())
        elif s == "CHARMAP":
            in_charmap = True
        elif s == "END CHARMAP":
            break
        elif in_charmap or re.match(r'^<U[0-9A-Fa-f]{4,6}>', s):
            esc = re.escape(escape_char)
            m = re.match(rf'^<U([0-9A-Fa-f]{{4,6}})>\s+((?:{esc}x[0-9A-Fa-f]{{2}})+)', s)
            if m:
                cp = int(m.group(1), 16)
                bs = tuple(int(x, 16) for x in re.findall(rf'{esc}x([0-9A-Fa-f]{{2}})', m.group(2)))
                if (bs, (cp,)) not in seen_pairs:
                    seen_pairs.add((bs, (cp,)))
                    mappings.append((bs, (cp,), 0))
            else:
                mr = re.match(rf'^<U([0-9A-Fa-f]{{4,6}})>\.\.<U([0-9A-Fa-f]{{4,6}})>\s+((?:{esc}x[0-9A-Fa-f]{{2}})+)', s)
                if mr:
                    cp1, cp2 = int(mr.group(1), 16), int(mr.group(2), 16)
                    bs_start = [int(x, 16) for x in re.findall(rf'{esc}x([0-9A-Fa-f]{{2}})', mr.group(3))]
                    count = cp2 - cp1 + 1
                    if 0 < count <= 65536:
                        val = int.from_bytes(bytes(bs_start), "big")
                        blen = len(bs_start)
                        for i in range(count):
                            b_cur = tuple((val + i).to_bytes(blen, "big"))
                            if (b_cur, (cp1 + i,)) not in seen_pairs:
                                seen_pairs.add((b_cur, (cp1 + i,)))
                                mappings.append((b_cur, (cp1 + i,), 0))
                else:
                    # POSIX mnemonic format: <symname>  /xXX  <UXXXX> COMMENT (used in JIS_C6220-1969-JP, JIS_C6229-1984-*, NATS-*)
                    ms = re.match(rf'^<\S+>\s+((?:{esc}x[0-9A-Fa-f]{{2}})+)\s+<U([0-9A-Fa-f]{{4,6}})>', s)
                    if ms:
                        bs = tuple(int(x, 16) for x in re.findall(rf'{esc}x([0-9A-Fa-f]{{2}})', ms.group(1)))
                        cp = int(ms.group(2), 16)
                        # Ignore POSIX /x00 placeholder entries for unencoded non-NUL characters
                        if bs == (0,) and cp != 0:
                            continue
                        if (bs, (cp,)) not in seen_pairs:
                            seen_pairs.add((bs, (cp,)))
                            mappings.append((bs, (cp,), 0))

    if not mappings:
        return None
    max_len = max(len(bs) for bs, _, _ in mappings)
    mb_max = max(mb_max, max_len)
    uclass = "SBCS" if mb_max == 1 else "MBCS"
    is_ebcdic = any(k in name.upper() for k in ("EBCDIC", "IBM037", "IBM038", "IBM273", "IBM274", "IBM275", "IBM277", "IBM278", "IBM280", "IBM281", "IBM284", "IBM285", "IBM290", "IBM297", "IBM420", "IBM423", "IBM424", "IBM500", "IBM870", "IBM871", "IBM875", "IBM880", "IBM905", "IBM918", "IBM1026", "IBM1047", "IBM114"))
    return {
        "id": f"glibc:{path.name[:-3]}",
        "name": name,
        "source": "glibc",
        "source_file": str(path),
        "uconv_class": uclass,
        "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
        "mb_cur_min": mb_min,
        "mb_cur_max": mb_max,
        "subchar": None,
        "states": [],
        "mappings": mappings,
    }


def parse_unicode_mappings_file(path: Path) -> dict | None:
    rel = path.relative_to(SOURCES / "unicode-mappings").as_posix()
    if path.name.lower().startswith("readme") or path.name == "UNI2SGML.TXT":
        return None

    text = path.read_text(encoding="utf-8", errors="replace")
    mappings = []

    if "WindowsBestFit" in rel and path.name.startswith("bestfit"):
        mode = None
        lead = None
        for line in text.splitlines():
            s = line.split(";", 1)[0].strip()
            if not s:
                continue
            parts = s.split()
            if parts[0] == "MBTABLE":
                mode = "MB"
                lead = None
                continue
            elif parts[0] in ("DBCSLEAD", "DBCSRANGE"):
                mode = "DBCSRANGE"
                continue
            elif parts[0] == "DBCSTABLE":
                mode = "DBCSTABLE"
                m_lead = re.search(r';\s*LeadByte\s*=\s*0x([0-9A-Fa-f]+)', line, re.I)
                if m_lead:
                    lead = int(m_lead.group(1), 16)
                elif len(parts) >= 2 and int(parts[1], 16) <= 0xFF:
                    lead = int(parts[1], 16)
                else:
                    lead = None
                continue
            elif parts[0] == "WCTABLE":
                mode = "WC"
                continue
            elif parts[0] in ("CODEPAGE", "CPINFO", "ENDCODEPAGE"):
                continue

            if mode == "MB" and len(parts) >= 2 and parts[0].startswith("0x") and parts[1].startswith("0x"):
                b = int(parts[0], 16)
                cp = int(parts[1], 16)
                if b <= 0xFF:
                    mappings.append(((b,), (cp,), 0))
            elif mode == "DBCSTABLE" and lead is not None and 0 <= lead <= 0xFF and len(parts) >= 2 and parts[0].startswith("0x") and parts[1].startswith("0x"):
                b2 = int(parts[0], 16)
                cp = int(parts[1], 16)
                if b2 <= 0xFF:
                    mappings.append(((lead, b2), (cp,), 0))
            elif mode == "WC" and len(parts) >= 2 and parts[0].startswith("0x") and parts[1].startswith("0x"):
                cp = int(parts[0], 16)
                bval = int(parts[1], 16)
                bs = (bval,) if bval <= 0xFF else ((bval >> 8) & 0xFF, bval & 0xFF)
                mappings.append((bs, (cp,), 1))
        if not mappings:
            return None
        seen_0 = {(bs, cps) for bs, cps, f in mappings if f == 0}
        clean = [m for m in mappings if m[2] == 0 or (m[0], m[1]) not in seen_0]
        max_len = max(len(bs) for bs, _, _ in clean)
        return {
            "id": f"unicode:{rel[:-4]}",
            "name": path.stem,
            "source": "unicode-mappings",
            "source_file": path.relative_to(ROOT).as_posix(),
            "uconv_class": "SBCS" if max_len == 1 else "MBCS",
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": max_len,
            "subchar": None,
            "states": [],
            "mappings": clean,
        }

    for line in text.splitlines():
        s = line.split("#", 1)[0].strip()
        if not s:
            continue
        cols = s.split()
        if "CNS11643" in path.name and len(cols) >= 2:
            if cols[0].startswith("0x") and cols[1].startswith("0x"):
                val = int(cols[0], 16)
                cp = int(cols[1], 16)
                plane = (val >> 16) & 0xFF
                b1 = (val >> 8) & 0xFF
                b2 = val & 0xFF
                bs = (plane, b1, b2) if plane else (b1, b2)
                mappings.append((bs, (cp,), 0))
            continue
        if len(cols) >= 2 and cols[0].startswith("0x") and cols[1].startswith("0x"):
            try:
                bval = int(cols[0], 16)
                if "+" in cols[1]:
                    cps = tuple(int(x, 16) for x in cols[1].split("+"))
                else:
                    cps = (int(cols[1], 16),)
            except ValueError:
                continue
            if bval <= 0xFF and len(cols[0]) <= 4:
                bs = (bval,)
            elif bval <= 0xFFFF:
                bs = ((bval >> 8) & 0xFF, bval & 0xFF)
            else:
                bs = ((bval >> 16) & 0xFF, (bval >> 8) & 0xFF, bval & 0xFF)
            mappings.append((bs, cps, 0))

    if not mappings:
        return None
    max_len = max(len(bs) for bs, _, _ in mappings)
    is_ebcdic = "CP424" in path.name or "EBCDIC" in path.name.upper()
    return {
        "id": f"unicode:{rel[:-4]}",
        "name": path.stem,
        "source": "unicode-mappings",
        "source_file": path.relative_to(ROOT).as_posix(),
        "uconv_class": "SBCS" if max_len == 1 else "MBCS",
        "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
        "mb_cur_min": 1,
        "mb_cur_max": max_len,
        "subchar": None,
        "states": [],
        "mappings": mappings,
    }


def parse_jscodepage() -> list[dict]:
    dump_path = SOURCES / "js-codepage-dump.json"
    if not dump_path.exists():
        return []
    data = json.loads(dump_path.read_text(encoding="utf-8"))
    out = []
    for cp_id, info in sorted(data.items()):
        mappings = []
        if info["type"] == "SBCS":
            for b, cp in enumerate(info["slots"]):
                if cp is not None:
                    flag = 0 if info["roundtrip"][b] else 3
                    mappings.append(((b,), (cp,), flag))
            max_len = 1
        else:
            for code_val, cp, is_rt in info["mappings"]:
                bs = (code_val,) if code_val <= 0xFF else ((code_val >> 8) & 0xFF, code_val & 0xFF)
                flag = 0 if is_rt else 3
                mappings.append((bs, (cp,), flag))
            max_len = 2
        if not mappings:
            continue
        is_ebcdic = cp_id in ("37", "500", "870", "875", "1026", "1047", "1140", "1141", "1142", "1143", "1144", "1145", "1146", "1147", "1148", "1149", "20273", "20277", "20278", "20280", "20284", "20285", "20290", "20297", "20420", "20423", "20424", "20833", "20838", "20871", "20880", "20905", "20924", "21025")
        out.append({
            "id": f"jscodepage:CP{cp_id}",
            "name": f"CP{cp_id}",
            "source": "js-codepage",
            "source_file": f".sources/js-codepage/bits/{info['file']}",
            "uconv_class": "SBCS" if max_len == 1 else "MBCS",
            "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": max_len,
            "subchar": None,
            "states": [],
            "mappings": mappings,
        })
    return out


def parse_libiconv_sbcs() -> list[dict]:
    lib_dir = SOURCES / "libiconv/lib"
    if not lib_dir.exists():
        return []
    out = []
    enc_def = (lib_dir / "encodings.def").read_text(encoding="utf-8", errors="replace")
    stem_to_names = {}
    for m in re.finditer(r'DEFENCODING\(\(\s*(.*?)\s*\),\s*([a-zA-Z0-9_]+),', enc_def, re.S):
        names = re.findall(r'"([^"]+)"', m.group(1))
        stem = m.group(2)
        if names:
            stem_to_names[stem] = names

    for hfile in sorted(lib_dir.glob("*.h")):
        stem = hfile.stem
        if stem in ("aliases", "aliases2", "canonical", "converters", "encodings", "flags", "genflags", "gentranslit", "iconv_open1", "iconv_open2", "loops", "loop_unicode", "loop_wchar", "translit", "c99", "java", "ucs2", "ucs2be", "ucs2le", "ucs4", "ucs4be", "ucs4le", "utf16", "utf16be", "utf16le", "utf32", "utf32be", "utf32le", "utf7", "utf8", "cescapes"):
            continue
        if stem.startswith(("aliases_", "canonical_")):
            continue
        txt = hfile.read_text(encoding="utf-8", errors="replace")
        arrays = []
        for am in re.finditer(r'static const unsigned short\s+(\w+_2uni\w*)\s*\[(\d+)\]\s*=\s*\{(.*?)\};', txt, re.S):
            aname, alen, body = am.group(1), int(am.group(2)), am.group(3)
            body_clean = re.sub(r'/\*.*?\*/', '', body, flags=re.S)
            vals = [int(x, 16) for x in re.findall(r'0x[0-9A-Fa-f]+', body_clean)]
            if len(vals) == alen:
                arrays.append((aname, alen, vals))

        if not arrays:
            continue

        slots = [None] * 256
        if len(arrays) == 1 and arrays[0][1] == 256:
            for i, v in enumerate(arrays[0][2]):
                slots[i] = None if v == 0xFFFD else v
        elif len(arrays) == 1 and arrays[0][1] == 128 and "2uni" in arrays[0][0]:
            if "r[0] < 0x80" in txt or "c < 0x80" in txt or "*s < 0x80" in txt:
                for i in range(128):
                    slots[i] = i
                for i, v in enumerate(arrays[0][2]):
                    slots[128 + i] = None if v == 0xFFFD else v
        elif len(arrays) == 1 and arrays[0][1] == 96:
            if "c < 0xa0" in txt or "r[0] < 0xa0" in txt or "c < 0x80" in txt:
                limit = 160 if ("0xa0" in txt) else 128
                for i in range(limit):
                    slots[i] = i
                for i, v in enumerate(arrays[0][2]):
                    slots[160 + i] = None if v == 0xFFFD else v
        elif len(arrays) == 2 and arrays[0][1] == 32 and arrays[1][1] == 96:
            for i in range(128):
                slots[i] = i
            for i, v in enumerate(arrays[0][2]):
                slots[128 + i] = None if v == 0xFFFD else v
            for i, v in enumerate(arrays[1][2]):
                slots[160 + i] = None if v == 0xFFFD else v
        elif len(arrays) == 2 and arrays[0][1] == 32 and arrays[1][1] == 128 and "viscii" in stem:
            for i, v in enumerate(arrays[0][2]):
                slots[i] = None if v == 0xFFFD else v
            for i in range(32, 128):
                slots[i] = i
            for i, v in enumerate(arrays[1][2]):
                slots[128 + i] = None if v == 0xFFFD else v
        elif len(arrays) == 1 and arrays[0][1] == 32 and "cp125" in stem:
            for i in range(128):
                slots[i] = i
            for i, v in enumerate(arrays[0][2]):
                slots[128 + i] = None if v == 0xFFFD else v
            for i in range(160, 256):
                slots[i] = i
        else:
            continue

        if sum(1 for x in slots if x is not None) < 64:
            continue
        mappings = [((b,), (cp,), 0) for b, cp in enumerate(slots) if cp is not None]
        cname = stem_to_names.get(stem, [stem.upper()])[0]
        is_ebcdic = "ebcdic" in stem.lower()
        out.append({
            "id": f"libiconv:{stem}",
            "name": cname,
            "source": "libiconv",
            "source_file": hfile.relative_to(ROOT).as_posix(),
            "uconv_class": "SBCS",
            "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 1,
            "subchar": None,
            "states": [],
            "mappings": mappings,
        })
    return out


def iter_libiconv_probed():
    return _iter_probed_json(SOURCES / "libiconv-probed", "libiconv")


def parse_libiconv_probed() -> list[dict]:
    """libiconv encodings without plain header tables, probed both ways.

    Tables are generated by scripts/probe_libiconv.py (builds the pinned
    libiconv 1.17 with --enable-extra-encodings and exhaustively probes
    encode/decode) into .sources/libiconv-probed/<stem>.json.  Covers
    the SBCS/MBCS/charset-table DEFENCODING entries that
    parse_libiconv_sbcs() misses; algorithmic (UTF/UCS/C99/JAVA),
    stateful (ISO-2022/HZ) and locale-dependent (CHAR/WCHAR_T) entries
    are excluded there, with reasons.  Returns [] if probing has not
    been run, mirroring parse_jscodepage().
    """
    return list(iter_libiconv_probed())


def parse_python_sbcs() -> list[dict]:
    out = []
    mods = sorted(m.name for m in pkgutil.iter_modules(encodings.__path__))
    skip = {"aliases", "base64_codec", "bz2_codec", "charmap", "hex_codec", "idna", "mbcs", "oem", "palmos", "punycode", "quopri_codec", "raw_unicode_escape", "rot_13", "undefined", "unicode_escape", "uu_codec", "zlib_codec"}
    for mod in mods:
        if mod in skip:
            continue
        try:
            codecs.lookup(mod)
        except LookupError:
            continue
        if mod.startswith(("utf_", "utf", "iso2022", "shift_jis", "euc_", "cp932", "cp949", "cp950", "gb", "big5", "hz", "johab")):
            continue
        slots = [None] * 256
        rt = [False] * 256
        valid = 0
        is_sbcs = True
        for b in range(256):
            try:
                ch = bytes([b]).decode(mod)
                if len(ch) == 1:
                    cp = ord(ch)
                    if cp != 0xFFFD:
                        slots[b] = cp
                        valid += 1
                        try:
                            rt[b] = (ch.encode(mod) == bytes([b]))
                        except Exception:
                            rt[b] = False
                elif len(ch) > 1:
                    is_sbcs = False
                    break
            except UnicodeDecodeError:
                pass
            except Exception:
                is_sbcs = False
                break
        if not is_sbcs or valid < 64:
            continue
        mappings = [((b,), (cp,), 0 if rt[b] else 3) for b, cp in enumerate(slots) if cp is not None]
        is_ebcdic = mod in ("cp037", "cp273", "cp424", "cp500", "cp875", "cp1026", "cp1140")
        out.append({
            "id": f"python:{mod}",
            "name": f"python-{mod}",
            "source": "python-encodings",
            "source_file": f"python{sys.version_info.major}.{sys.version_info.minor}/encodings/{mod}.py",
            "uconv_class": "SBCS",
            "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 1,
            "subchar": None,
            "states": [],
            "mappings": mappings,
        })
    return out


# --- WHATWG multi-byte encodings -------------------------------------------
# Decoder/encoder algorithms and index definitions follow the WHATWG
# Encoding Standard (Living Standard), sections 5 (Indexes), 10 (GBK /
# gb18030), 11 (Big5), 12 (EUC-JP / ISO-2022-JP / Shift_JIS) and 13 (EUC-KR):
# https://encoding.spec.whatwg.org/
# Index files are the ones fetched into .sources/whatwg/ (index-big5.txt,
# index-euc-kr.txt, index-gb18030.txt, index-gb18030-ranges.txt,
# index-jis0208.txt, index-jis0212.txt, index-iso-2022-jp-katakana.txt).
#
# Flag convention (same as UCM precision flags used elsewhere):
#   |0  decoder maps these bytes to this code point AND the encoder emits
#       exactly these bytes for it (roundtrip).
#   |3  decoder-only: the bytes decode, but the encoder emits different
#       bytes (or errors) for the resulting code point.
#   |1  encoder-only fallback: the encoder emits these bytes for the code
#       point, but the decoder maps them to something else.
# The mappings are derived by constructing the full decode table and the
# full encode table from the spec algorithms and comparing them, so
# asymmetries (Big5 HKSCS, Shift_JIS PUA, GBK 0x80 = U+20AC, EUC-JP
# jis0212, U+00A5/U+203E/U+2212 substitutions, ...) fall out of the
# comparison rather than being hand-listed.


def _whatwg_index(wdir: Path, name: str) -> dict | None:
    """Read a WHATWG index file into {pointer: code_point}."""
    p = wdir / f"index-{name}.txt"
    if not p.exists():
        return None
    index = {}
    for line in p.read_text(encoding="utf-8").splitlines():
        cols = line.split("#", 1)[0].split()
        if len(cols) >= 2 and cols[0].isdigit() and cols[1].startswith("0x"):
            index[int(cols[0])] = int(cols[1], 16)
    return index


def _whatwg_finalize(decode: dict, encode: dict) -> list:
    """Turn decode {bytes: cps} + encode {cp: bytes} into flagged mappings."""
    mappings = []
    for bs in sorted(decode):
        cps = decode[bs]
        flag = 0 if len(cps) == 1 and encode.get(cps[0]) == bs else 3
        mappings.append((bs, cps, flag))
    for cp in sorted(encode):
        bs = encode[cp]
        if decode.get(bs) != (cp,):
            mappings.append((bs, (cp,), 1))
    return mappings


def _whatwg_first_pointer(index: dict, lo: int = 0, hi: int | None = None) -> dict:
    """Index pointer operation: first pointer for each code point."""
    first = {}
    for ptr in sorted(index):
        if ptr < lo or (hi is not None and ptr > hi):
            continue
        first.setdefault(index[ptr], ptr)
    return first


def _whatwg_spec(eid, name, source_file, uclass, mb_max, mappings, states=None, algo=None):
    spec = {
        "id": eid,
        "name": name,
        "source": "whatwg",
        "source_file": source_file,
        "uconv_class": uclass,
        "charset_family": "ASCII",
        "mb_cur_min": 1,
        "mb_cur_max": mb_max,
        "subchar": None,
        "states": states or [],
        "mappings": mappings,
    }
    if algo is not None:
        spec["algo"] = algo
    return spec


def _whatwg_big5(wdir: Path) -> dict | None:
    index = _whatwg_index(wdir, "big5")
    if index is None:
        return None
    # Decoder (11.1.1): ASCII, else lead 0x81-0xFE + trail 0x40-0x7E/0xA1-0xFE,
    # pointer = (lead - 0x81) * 157 + trail - (0x40 if trail < 0x7F else 0x62).
    decode = {(b,): (b,) for b in range(128)}
    for ptr, cp in index.items():
        lead = ptr // 157 + 0x81
        trail = ptr % 157
        trail += 0x40 if trail < 0x3F else 0x62
        decode[(lead, trail)] = (cp,)
    # Four pointers decode to two code points (decoder table in 11.1.1).
    for ptr, cps in [
        (1133, (0x00CA, 0x0304)),
        (1135, (0x00CA, 0x030C)),
        (1164, (0x00EA, 0x0304)),
        (1166, (0x00EA, 0x030C)),
    ]:
        lead = ptr // 157 + 0x81
        trail = ptr % 157
        trail += 0x40 if trail < 0x3F else 0x62
        decode[(lead, trail)] = cps
    # Encoder (11.1.2) uses the index Big5 pointer (section 5): entries with
    # pointer < (0xA1 - 0x81) * 157 are excluded, so HKSCS extensions decode
    # but are never emitted; six code points use their last pointer.
    encode = {(cp): (cp,) for cp in range(128)}
    last_six = {0x2550, 0x255E, 0x2561, 0x256A, 0x5341, 0x5345}
    pointers = {}
    for ptr in sorted(index):
        if ptr < (0xA1 - 0x81) * 157:
            continue
        cp = index[ptr]
        if cp in last_six or cp not in pointers:
            pointers[cp] = ptr
    for cp, ptr in pointers.items():
        if cp < 128:
            continue
        lead = ptr // 157 + 0x81
        trail = ptr % 157
        trail += 0x40 if trail < 0x3F else 0x62
        encode[cp] = (lead, trail)
    return _whatwg_spec("whatwg:big5", "Big5", ".sources/whatwg/index-big5.txt",
                         "MBCS", 2, _whatwg_finalize(decode, encode))


def _whatwg_euc_kr(wdir: Path) -> dict | None:
    index = _whatwg_index(wdir, "euc-kr")
    if index is None:
        return None
    # Decoder (13.1.1): ASCII, else lead 0x81-0xFE + trail 0x41-0xFE,
    # pointer = (lead - 0x81) * 190 + trail - 0x41. Encoder (13.1.2) is the
    # plain index pointer operation.
    decode = {(b,): (b,) for b in range(128)}
    for ptr, cp in index.items():
        decode[(ptr // 190 + 0x81, ptr % 190 + 0x41)] = (cp,)
    encode = {cp: (cp,) for cp in range(128)}
    for cp, ptr in _whatwg_first_pointer(index).items():
        if cp >= 128:
            encode[cp] = (ptr // 190 + 0x81, ptr % 190 + 0x41)
    return _whatwg_spec("whatwg:euc-kr", "EUC-KR", ".sources/whatwg/index-euc-kr.txt",
                         "MBCS", 2, _whatwg_finalize(decode, encode))


# gb18030 encoder side table (10.2.2 step 5): PUA code points that keep
# their GB18030-2005 two-byte sequences.
_GB18030_SIDE_TABLE = {
    0xE78D: (0xA6, 0xD9), 0xE78E: (0xA6, 0xDA), 0xE78F: (0xA6, 0xDB),
    0xE790: (0xA6, 0xDC), 0xE791: (0xA6, 0xDD), 0xE792: (0xA6, 0xDE),
    0xE793: (0xA6, 0xDF), 0xE794: (0xA6, 0xEC), 0xE795: (0xA6, 0xED),
    0xE796: (0xA6, 0xF3), 0xE81E: (0xFE, 0x59), 0xE826: (0xFE, 0x61),
    0xE82B: (0xFE, 0x66), 0xE82C: (0xFE, 0x67), 0xE832: (0xFE, 0x6D),
    0xE843: (0xFE, 0x7E), 0xE854: (0xFE, 0x90), 0xE864: (0xFE, 0xA0),
}


def _gb18030_ranges_cp(ptr: int, ranges: list) -> int | None:
    """Index gb18030 ranges code point algorithm (section 5)."""
    if 39419 < ptr < 189000 or ptr > 1237575:
        return None
    if ptr == 7457:
        return 0xE7C7
    import bisect
    i = bisect.bisect_right(ranges, (ptr, 0x110000)) - 1
    offset, cp_offset = ranges[i]
    return cp_offset + ptr - offset


def _gb18030_ranges_ptr(cp: int, ranges_by_cp: list) -> int:
    """Index gb18030 ranges pointer algorithm (section 5)."""
    if cp == 0xE7C7:
        return 7457
    import bisect
    i = bisect.bisect_right(ranges_by_cp, (cp, 1 << 30)) - 1
    cp_offset, ptr_offset = ranges_by_cp[i]
    return ptr_offset + cp - cp_offset


def _gb18030_ptr_bytes(ptr: int) -> tuple:
    return (ptr // 126000 + 0x81, (ptr % 126000) // 1260 + 0x30,
            (ptr % 1260) // 10 + 0x81, ptr % 10 + 0x30)


def _iter_whatwg_gb(wdir: Path):
    index = _whatwg_index(wdir, "gb18030")
    ranges_index = _whatwg_index(wdir, "gb18030-ranges")
    if index is None or ranges_index is None:
        return
    ranges = sorted(ranges_index.items())            # (pointer, code point)
    ranges_by_cp = sorted((cp, ptr) for ptr, cp in ranges)
    # Decoder (10.2.1), shared by GBK and gb18030: ASCII, 0x80 -> U+20AC,
    # two-byte via index gb18030 (lead 0x81-0xFE, trail 0x40-0x7E/0x80-0xFE,
    # pointer = (lead - 0x81) * 190 + trail - (0x40 if trail < 0x7F else
    # 0x41)), and four-byte via index gb18030 ranges. The four-byte space
    # is enumerated in full (~1.09M words) because the mappings model has
    # no range representation.
    decode = {(b,): (b,) for b in range(128)}
    decode[(0x80,)] = (0x20AC,)
    for ptr, cp in index.items():
        lead = ptr // 190 + 0x81
        trail = ptr % 190
        trail += 0x40 if trail < 0x3F else 0x41
        decode[(lead, trail)] = (cp,)
    for ptr in range(1237576):
        cp = _gb18030_ranges_cp(ptr, ranges)
        if cp is not None:
            decode[_gb18030_ptr_bytes(ptr)] = (cp,)
    first = _whatwg_first_pointer(index)

    def encode_table(is_gbk: bool) -> dict:
        # Encoder (10.2.2): ASCII; U+E5E5 errors; GBK emits 0x80 for
        # U+20AC; side table; index gb18030 pointer; GBK then errors,
        # gb18030 falls through to the four-byte ranges pointer.
        encode = {cp: (cp,) for cp in range(128)}
        if is_gbk:
            encode[0x20AC] = (0x80,)
        encode.update(_GB18030_SIDE_TABLE)
        for cp, ptr in first.items():
            if cp < 128 or cp in encode:
                continue
            lead = ptr // 190 + 0x81
            trail = ptr % 190
            trail += 0x40 if trail < 0x3F else 0x41
            encode[cp] = (lead, trail)
        if not is_gbk:
            for cp in range(128, 0x110000):
                if 0xD800 <= cp <= 0xDFFF or cp == 0xE5E5 or cp in encode:
                    continue
                encode[cp] = _gb18030_ptr_bytes(_gb18030_ranges_ptr(cp, ranges_by_cp))
        return encode

    yield _whatwg_spec("whatwg:gbk", "GBK", ".sources/whatwg/index-gb18030.txt",
                       "MBCS", 4, _whatwg_finalize(decode, encode_table(True)))
    yield _whatwg_spec("whatwg:gb18030", "gb18030", ".sources/whatwg/index-gb18030.txt",
                       "MBCS", 4, _whatwg_finalize(decode, encode_table(False)))


def _jis0208_first_pointer(index: dict) -> dict:
    # EUC-JP / ISO-2022-JP encoders use the index jis0208 pointer and assert
    # it is < 8836 (94*94); pointers >= 10716 exist only for Shift_JIS lead
    # bytes 0xFA-0xFC and duplicate earlier code points.
    return _whatwg_first_pointer(index, hi=8835)


def _whatwg_euc_jp(wdir: Path) -> dict | None:
    jis0208 = _whatwg_index(wdir, "jis0208")
    jis0212 = _whatwg_index(wdir, "jis0212")
    if jis0208 is None or jis0212 is None:
        return None
    # Decoder (12.1.1): ASCII; 0x8E + 0xA1-0xDF halfwidth katakana;
    # lead/trail 0xA1-0xFE via index jis0208; 0x8F + pair via index
    # jis0212 (decode-only: the encoder never emits it).
    decode = {(b,): (b,) for b in range(128)}
    for b in range(0xA1, 0xE0):
        decode[(0x8E, b)] = (0xFF61 - 0xA1 + b,)
    for ptr, cp in jis0208.items():
        if ptr < 8836:
            decode[(ptr // 94 + 0xA1, ptr % 94 + 0xA1)] = (cp,)
    for ptr, cp in jis0212.items():
        if ptr < 8836:
            decode[(0x8F, ptr // 94 + 0xA1, ptr % 94 + 0xA1)] = (cp,)
    # Encoder (12.1.2): ASCII; U+00A5 -> 0x5C, U+203E -> 0x7E; halfwidth
    # katakana via 0x8E; U+2212 is first replaced by U+FF0D; then index
    # jis0208 pointer.
    encode = {cp: (cp,) for cp in range(128)}
    encode[0x00A5] = (0x5C,)
    encode[0x203E] = (0x7E,)
    for cp in range(0xFF61, 0xFFA0):
        encode[cp] = (0x8E, cp - 0xFF61 + 0xA1)
    first = _jis0208_first_pointer(jis0208)
    for cp, ptr in first.items():
        if cp >= 128 and cp not in encode:
            encode[cp] = (ptr // 94 + 0xA1, ptr % 94 + 0xA1)
    if 0xFF0D in encode:
        encode[0x2212] = encode[0xFF0D]
    return _whatwg_spec("whatwg:euc-jp", "EUC-JP", ".sources/whatwg/index-jis0208.txt",
                         "MBCS", 3, _whatwg_finalize(decode, encode))


def _whatwg_shift_jis(wdir: Path) -> dict | None:
    jis0208 = _whatwg_index(wdir, "jis0208")
    if jis0208 is None:
        return None
    # Decoder (12.3.1): ASCII and 0x80 -> U+0080; 0xA1-0xDF halfwidth
    # katakana; lead 0x81-0x9F/0xE0-0xFC + trail 0x40-0x7E/0x80-0xFC with
    # pointer = (lead - leadingOffset) * 188 + trail - offset, where
    # leadingOffset is 0x81 below 0xA0 else 0xC1 and offset is 0x40 below
    # 0x7F else 0x41. Pointers 8836-10715 decode to PUA U+E000-... (EUDC)
    # before the index is consulted.
    decode = {(b,): (b,) for b in range(129)}
    for b in range(0xA1, 0xE0):
        decode[(b,)] = (0xFF61 - 0xA1 + b,)
    for lead in list(range(0x81, 0xA0)) + list(range(0xE0, 0xFD)):
        leading_offset = 0x81 if lead < 0xA0 else 0xC1
        for trail in list(range(0x40, 0x7F)) + list(range(0x80, 0xFD)):
            offset = 0x40 if trail < 0x7F else 0x41
            ptr = (lead - leading_offset) * 188 + trail - offset
            if 8836 <= ptr <= 10715:
                decode[(lead, trail)] = (0xE000 - 8836 + ptr,)
            elif ptr in jis0208:
                decode[(lead, trail)] = (jis0208[ptr],)
    # Encoder (12.3.2): ASCII and U+0080; U+00A5 -> 0x5C, U+203E -> 0x7E;
    # halfwidth katakana single byte; U+2212 replaced by U+FF0D; then the
    # index Shift_JIS pointer (section 5: index jis0208 excluding pointers
    # 8272-8835). PUA code points from the EUDC range are not in the index,
    # so they error on encode and their bytes are decode-only (|3).
    encode = {cp: (cp,) for cp in range(129)}
    encode[0x00A5] = (0x5C,)
    encode[0x203E] = (0x7E,)
    for cp in range(0xFF61, 0xFFA0):
        encode[cp] = (cp - 0xFF61 + 0xA1,)
    first = {}
    for ptr in sorted(jis0208):
        if 8272 <= ptr <= 8835:
            continue
        first.setdefault(jis0208[ptr], ptr)
    for cp, ptr in first.items():
        if cp < 128 or cp in encode:
            continue
        lead = ptr // 188
        leading_offset = 0x81 if lead < 0x1F else 0xC1
        trail = ptr % 188
        offset = 0x40 if trail < 0x3F else 0x41
        encode[cp] = (lead + leading_offset, trail + offset)
    if 0xFF0D in encode:
        encode[0x2212] = encode[0xFF0D]
    return _whatwg_spec("whatwg:shift_jis", "Shift_JIS", ".sources/whatwg/index-jis0208.txt",
                         "MBCS", 2, _whatwg_finalize(decode, encode))


def _whatwg_iso_2022_jp(wdir: Path) -> dict | None:
    jis0208 = _whatwg_index(wdir, "jis0208")
    katakana = _whatwg_index(wdir, "iso-2022-jp-katakana")
    if jis0208 is None or katakana is None:
        return None
    # ISO-2022-JP (12.2) is stateful: ASCII / Roman (ESC ( J) / katakana
    # (ESC ( I, decoder only) / jis0208 (ESC $ @ or ESC $ B; the encoder
    # emits only ESC $ B) states, returning to ASCII with ESC ( B. A flat
    # word table cannot represent state carry-over between characters, so
    # this follows the existing std:cp5022x / std:iso-2022-jp convention:
    # uconv_class ISO2022_STATEFUL plus an "algo" key, and analyze_all.py
    # builds the profile from the algo name, not from these mappings.
    # The mappings below record the contextual decode sequences and the
    # encoder's emitted forms (from the initial ASCII state) with flags:
    # ESC ( I halfwidth katakana and ESC $ @ pairs are decode-only (|3),
    # halfwidth katakana and U+2212 encode through their fullwidth /
    # U+FF0D forms (|1). U+000E/U+000F/U+001B neither decode as single
    # bytes nor encode. The trailing ESC ( B the encoder emits at
    # end-of-queue is not a per-character mapping and is not listed.
    first = _jis0208_first_pointer(jis0208)
    decode = {}
    encode = {}
    for b in range(128):
        if b in (0x0E, 0x0F, 0x1B):
            continue
        decode[(b,)] = (b,)
        encode[b] = (b,)
    # Roman state: ESC ( J then a byte; only U+00A5/U+203E are emitted.
    for b in range(128):
        if b in (0x0E, 0x0F, 0x1B):
            continue
        cp = 0x00A5 if b == 0x5C else 0x203E if b == 0x7E else b
        decode[(0x1B, 0x28, 0x4A, b)] = (cp,)
    encode[0x00A5] = (0x1B, 0x28, 0x4A, 0x5C)
    encode[0x203E] = (0x1B, 0x28, 0x4A, 0x7E)
    # Redundant ASCII designation: ESC ( B then a byte (decode-only form).
    for b in range(128):
        if b in (0x0E, 0x0F, 0x1B):
            continue
        decode[(0x1B, 0x28, 0x42, b)] = (b,)
    # Katakana state: ESC ( I then 0x21-0x5F (decoder only).
    for b in range(0x21, 0x60):
        decode[(0x1B, 0x28, 0x49, b)] = (0xFF61 - 0x21 + b,)
    # jis0208 state: ESC $ @ / ESC $ B then a 0x21-0x7E pair.
    for ptr, cp in jis0208.items():
        if ptr >= 8836:
            continue
        pair = (ptr // 94 + 0x21, ptr % 94 + 0x21)
        decode[(0x1B, 0x24, 0x40) + pair] = (cp,)
        decode[(0x1B, 0x24, 0x42) + pair] = (cp,)
    for cp, ptr in first.items():
        if cp < 128 or cp in encode:
            continue
        encode[cp] = (0x1B, 0x24, 0x42, ptr // 94 + 0x21, ptr % 94 + 0x21)
    # Encoder converts halfwidth katakana through index ISO-2022-JP
    # katakana to fullwidth, and U+2212 to U+FF0D, before the index lookup.
    for i in range(0xFF9F - 0xFF61 + 1):
        full = katakana.get(i)
        if full is not None and full in encode:
            encode[0xFF61 + i] = encode[full]
    if 0xFF0D in encode:
        encode[0x2212] = encode[0xFF0D]
    return _whatwg_spec(
        "whatwg:iso-2022-jp", "ISO-2022-JP", ".sources/whatwg/index-jis0208.txt",
        "ISO2022_STATEFUL", 8, _whatwg_finalize(decode, encode),
        states=["ASCII / Roman ESC ( J / katakana ESC ( I (decode only) / "
                "jis0208 ESC $ @, ESC $ B; encoder emits ESC $ B and ESC ( J "
                "only for U+00A5/U+203E"],
        algo="ISO-2022-JP")


def _iter_whatwg_multibyte(wdir: Path):
    # Same order the sorted list version returned, one spec at a time
    # (gbk/gb18030 each carry ~1.1M mappings).
    for builder in (_whatwg_big5, _whatwg_euc_jp, _whatwg_euc_kr):
        spec = builder(wdir)
        if spec is not None:
            yield spec
    yield from _iter_whatwg_gb(wdir)
    for builder in (_whatwg_iso_2022_jp, _whatwg_shift_jis):
        spec = builder(wdir)
        if spec is not None:
            yield spec


def _parse_whatwg_multibyte(wdir: Path) -> list[dict]:
    return list(_iter_whatwg_multibyte(wdir))


def iter_whatwg():
    wdir = SOURCES / "whatwg"
    if not wdir.exists():
        return
    sb_files = [
        ("ibm866", "IBM866"),
        ("iso-8859-2", "ISO-8859-2"),
        ("iso-8859-3", "ISO-8859-3"),
        ("iso-8859-4", "ISO-8859-4"),
        ("iso-8859-5", "ISO-8859-5"),
        ("iso-8859-6", "ISO-8859-6"),
        ("iso-8859-7", "ISO-8859-7"),
        ("iso-8859-8", "ISO-8859-8"),
        ("iso-8859-10", "ISO-8859-10"),
        ("iso-8859-13", "ISO-8859-13"),
        ("iso-8859-14", "ISO-8859-14"),
        ("iso-8859-15", "ISO-8859-15"),
        ("iso-8859-16", "ISO-8859-16"),
        ("koi8-r", "KOI8-R"),
        ("koi8-u", "KOI8-U"),
        ("macintosh", "macintosh"),
        ("windows-874", "windows-874"),
        ("windows-1250", "windows-1250"),
        ("windows-1251", "windows-1251"),
        ("windows-1252", "windows-1252"),
        ("windows-1253", "windows-1253"),
        ("windows-1254", "windows-1254"),
        ("windows-1255", "windows-1255"),
        ("windows-1256", "windows-1256"),
        ("windows-1257", "windows-1257"),
        ("windows-1258", "windows-1258"),
        ("x-mac-cyrillic", "x-mac-cyrillic"),
    ]
    for slug, cname in sb_files:
        p = wdir / f"index-{slug}.txt"
        if not p.exists():
            continue
        slots = [i if i < 128 else None for i in range(256)]
        for line in p.read_text(encoding="utf-8").splitlines():
            s = line.split("#", 1)[0].strip()
            if not s:
                continue
            cols = s.split()
            if len(cols) >= 2 and cols[0].isdigit() and cols[1].startswith("0x"):
                idx = int(cols[0])
                cp = int(cols[1], 16)
                if 0 <= idx < 128:
                    slots[128 + idx] = cp
        mappings = [((b,), (cp,), 0) for b, cp in enumerate(slots) if cp is not None]
        yield {
            "id": f"whatwg:{slug}",
            "name": cname,
            "source": "whatwg",
            "source_file": p.relative_to(ROOT).as_posix(),
            "uconv_class": "SBCS",
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 1,
            "subchar": None,
            "states": [],
            "mappings": mappings,
        }

    yield {
        "id": "whatwg:x-user-defined",
        "name": "x-user-defined",
        "source": "whatwg",
        "source_file": ".sources/whatwg/encodings.json",
        "uconv_class": "SBCS",
        "charset_family": "ASCII",
        "mb_cur_min": 1,
        "mb_cur_max": 1,
        "subchar": None,
        "states": [],
        "mappings": [((b,), (b if b < 128 else 0xF700 + b,), 0) for b in range(256)],
    }
    yield from _iter_whatwg_multibyte(wdir)


def parse_whatwg() -> list[dict]:
    return list(iter_whatwg())


# --- .NET System.Text.Encoding.CodePages -----------------------------------
# Source: dotnet/runtime, src/libraries/System.Text.Encoding.CodePages/src
# (MIT).  Data/codepages.nlp holds 109 tables (SBCS/DBCS); the provider
# supports 132 code pages in total.  Of the remaining 23, six reuse another
# table (10008->20936, 10003->20949, 51936->936, 50227->936, 51949->20949,
# 38598->28598), ten are ISCII (table-ized below from ISCIIEncoding.cs),
# and 51932 EUC-JP is derived from the 932 table by EUCJPEncoding's
# CleanUpBytes transform.  The last six (50220/50221/50222 ISO-2022-JP,
# 50225 ISO-2022-KR, 52936 HZ, 54936 GB18030) are stateful/algorithmic
# encodings already covered by the std:/whatwg: specs, so they are not
# emitted here.
#
# Roundtrip flags are decided from both directions, mirroring the .NET
# runtime: the decode map is the normal MB table plus the bytes->Unicode
# best-fit table (only where the normal table is unknown), and the encode
# map is the inverse of the normal table (later byte positions overwrite
# earlier ones, as in SBCS/DBCSCodePageEncoding.LoadManagedCodePage) plus
# the Unicode->bytes best-fit table (only for code points the normal
# encode map cannot represent, since best-fit is a fallback).  A pair in
# both maps is flag 0, decode-only is flag 3, encode-only is flag 1.

_DOTNET_EBCDIC_CPS = {
    37, 500, 870, 875, 1026, 1047, 1140, 1141, 1142, 1143, 1144, 1145,
    1146, 1147, 1148, 1149, 20273, 20277, 20278, 20280, 20284, 20285,
    20290, 20297, 20420, 20423, 20424, 20833, 20838, 20871, 20880, 20905,
    20924, 21025,
}


def _dotnet_mappings_from_maps(decode: dict, encode: dict) -> list:
    """decode: bytes_tuple -> cps_tuple; encode: cps_tuple -> bytes_tuple."""
    mappings = []
    for bs, cps in sorted(decode.items()):
        mappings.append((bs, cps, 0 if encode.get(cps) == bs else 3))
    for cps, bs in sorted(encode.items(), key=lambda kv: kv[1]):
        if decode.get(bs) != cps:
            mappings.append((bs, cps, 1))
    return mappings


def _dotnet_rle_table(words: tuple, i: int, pos: int) -> tuple[dict, int]:
    """Decode one RLE word table of codepages.nlp (DBCS sections).

    Values: 1 = next word is the new position, 2..0x1F = skip that many
    positions, anything else is the value at the current position.
    The table ends when the position reaches 0x10000.
    """
    out = {}
    while pos < 0x10000:
        v = words[i]
        i += 1
        if v == 1:
            pos = words[i]
            i += 1
        elif 0 < v < 0x20:
            pos += v
        else:
            out[pos] = v
            pos += 1
    return out, i


def _dotnet_nlp_tables(data: bytes) -> dict:
    """Parse codepages.nlp into {codepage: (name, byte_count, decode,
    best_fit_encode, best_fit_decode_positions)}; decode maps byte
    position -> cp (position < 0x100 is a single byte, otherwise a
    two-byte word) and includes best-fit decode entries."""
    import struct

    if len(data) < 44:
        raise ValueError("codepages.nlp too short")
    count = struct.unpack_from("<H", data, 40)[0]
    index = []
    for k in range(count):
        off = 44 + k * 40
        name = data[off:off + 32].decode("utf-16le").rstrip("\0")
        cp, byte_count, offset = struct.unpack_from("<HHI", data, off + 32)
        index.append((name, cp, byte_count, offset))
    index.sort(key=lambda e: e[3])

    tables = {}
    for j, (name, cp, byte_count, offset) in enumerate(index):
        end = index[j + 1][3] if j + 1 < len(index) else len(data)
        hdr_cp, hdr_bc = struct.unpack_from("<HH", data, offset + 40)
        if (hdr_cp, hdr_bc) != (cp, byte_count):
            raise ValueError(f"codepages.nlp header mismatch for {cp}")
        start = offset + 48
        if byte_count == 1:
            table = struct.unpack_from("<256H", data, start)
            # 0 = undefined (except byte 0), 0xFFFD = unknown/replacement.
            decode = {b: c for b, c in enumerate(table)
                      if (c != 0 or b == 0) and c != 0xFFFD}
            words = struct.unpack_from(
                f"<{(end - start - 512) // 2}H", data, start + 512)
            i = 0
            bf_dec_pos = set()
            while words[i] != 0:  # bytes->Unicode best fit pairs
                b, c = words[i], words[i + 1]
                i += 2
                if b not in decode:
                    decode[b] = c
                    bf_dec_pos.add(b)
            i += 1
            raw = data[start + 512 + i * 2:end]
            upos = struct.unpack_from("<H", raw, 0)[0]
            k = 2
            best_fit_enc = {}
            while upos < 0x10000:
                inp = raw[k]
                k += 1
                if inp == 1:
                    upos = struct.unpack_from("<H", raw, k)[0]
                    k += 2
                elif 0 < inp < 0x20 and inp != 0x1E:
                    upos += inp
                else:
                    if inp == 0x1E:  # escape: literal next byte
                        inp = raw[k]
                        k += 1
                    if inp > 0:
                        best_fit_enc[upos] = inp
                    upos += 1
            if start + 512 + i * 2 + k != end:
                raise ValueError(f"codepages.nlp SBCS {cp} size mismatch")
        elif byte_count == 2:
            words = struct.unpack_from(f"<{(end - start) // 2}H", data, start)
            raw_table, i = _dotnet_rle_table(words, 0, 0)
            # 0xFFFE = lead byte mark, 0xFFFD = unknown,
            # 0xFFFF = code point equals the byte position.
            decode = {p: (p if c == 0xFFFF else c)
                      for p, c in raw_table.items()
                      if c not in (0xFFFD, 0xFFFE)}
            bf_start = words[i]
            bf_dec, i = _dotnet_rle_table(words, i + 1, bf_start)
            bf_dec_pos = set()
            for p, c in bf_dec.items():
                if c != 0xFFFD and p not in decode:
                    decode[p] = c
                    bf_dec_pos.add(p)
            bf_start = words[i]
            bf_enc_raw, i = _dotnet_rle_table(words, i + 1, bf_start)
            best_fit_enc = {c: p for c, p in bf_enc_raw.items()
                            if p != 0xFFFD}
            if i != len(words):
                raise ValueError(f"codepages.nlp DBCS {cp} size mismatch")
        else:
            raise ValueError(f"codepages.nlp {cp}: byte_count {byte_count}")

        tables[cp] = (name, byte_count, decode, best_fit_enc, bf_dec_pos)
    return tables


def _dotnet_encode_map(decode: dict, best_fit_enc: dict,
                       best_fit_dec_positions: set) -> dict:
    encode = {}
    for pos in sorted(decode):
        if pos in best_fit_dec_positions:
            continue
        encode[decode[pos]] = pos
    for cp, pos in best_fit_enc.items():
        if cp not in encode:
            encode[cp] = pos
    return encode


def _dotnet_pos_to_bytes(pos: int) -> tuple:
    return (pos,) if pos < 0x100 else (pos >> 8, pos & 0xFF)


def _dotnet_spec(cp: int, name: str, source_file: str, mappings: list,
                 states: list | None = None) -> dict:
    max_len = max(len(m[0]) for m in mappings)
    return {
        "id": f"dotnet:cp{cp}",
        "name": name,
        "source": "dotnet-runtime",
        "source_file": source_file,
        "uconv_class": "SBCS" if max_len == 1 else "MBCS",
        "charset_family": "EBCDIC" if cp in _DOTNET_EBCDIC_CPS else "ASCII",
        "mb_cur_min": 1,
        "mb_cur_max": max_len,
        "subchar": None,
        "states": states or [],
        "mappings": mappings,
    }


def _dotnet_table_mappings(table: tuple) -> list:
    _name, _bc, decode, best_fit_enc, bf_dec_pos = table
    encode = _dotnet_encode_map(decode, best_fit_enc, bf_dec_pos)
    return _dotnet_mappings_from_maps(
        {_dotnet_pos_to_bytes(p): (c,) for p, c in decode.items()},
        {(c,): _dotnet_pos_to_bytes(p) for c, p in encode.items()})


def _dotnet_eucjp_mappings(table932: tuple) -> list:
    """51932 EUC-JP: 932 table through EUCJPEncoding.CleanUpBytes."""
    _name, _bc, decode, best_fit_enc, bf_dec_pos = table932

    def cleanup(pos: int) -> int | None:
        if pos >= 0x100:
            b = pos
            if 0xFA40 <= b <= 0xFC4B:
                if b <= 0xFA5B:
                    if b <= 0xFA49:
                        b -= 0x0B51
                    elif b <= 0xFA53:
                        b -= 0x72F6
                    elif b <= 0xFA57:
                        b -= 0x0B5B
                    else:
                        b = {0xFA58: 0x878A, 0xFA59: 0x8782,
                             0xFA5A: 0x8784, 0xFA5B: 0x879A}[b]
                else:
                    tc = b & 0xFF
                    if tc < 0x5C:
                        b -= 0x0D5F
                    elif 0x80 <= tc <= 0x9B:
                        b -= 0x0D1D
                    else:
                        b -= 0x0D1C
            lead, trail = b >> 8, b & 0xFF
            lead -= 0xB1 if lead > 0x9F else 0x71
            lead = ((lead << 1) + 1) & 0xFF
            if trail > 0x9E:
                trail -= 0x7E
                lead = (lead + 1) & 0xFF
            else:
                if trail > 0x7E:
                    trail -= 1
                trail -= 0x1F
            b = (lead << 8) | trail | 0x8080
            if not (0xA100 <= (b & 0xFF00) <= 0xFE00
                    and 0xA1 <= (b & 0xFF) <= 0xFE):
                return None
            return b
        if 0xA1 <= pos <= 0xDF:
            return 0x8E00 | pos
        if pos >= 0x81 and pos not in (0xA0, 0xFF):
            return None
        return pos

    dec: dict = {}
    enc: dict = {}
    for pos in sorted(decode):
        cleaned = cleanup(pos)
        if cleaned is None:
            continue
        dec[cleaned] = decode[pos]  # later positions overwrite
        if pos not in bf_dec_pos:
            enc[decode[pos]] = cleaned
    for cp, pos in best_fit_enc.items():
        if cp not in enc:
            cleaned = cleanup(pos)
            if cleaned is not None:
                enc[cp] = cleaned
    return _dotnet_mappings_from_maps(
        {_dotnet_pos_to_bytes(p): (c,) for p, c in dec.items()},
        {(c,): _dotnet_pos_to_bytes(p) for c, p in enc.items()})


def _dotnet_iscii_specs(ddir: Path, names: dict) -> list[dict]:
    """ISCII 57002-57011 table-ized from ISCIIEncoding.cs.

    Decode words: ASCII/Latin-1 range below 0xA0 is identity; the default
    script's bytes 0xA0-0xFF map through s_IndicMapping (with the nukta
    combination byte+E9 and the Devanagari F0 B8/BF specials); other
    scripts are reached with the ATR switch EF 40|script.  Encode words
    come from UnicodeToIndicChar.  The encoder's trailing ATR return to
    the default script and decoder state across words are not modeled;
    each word is taken in isolation from the default state.
    """
    text = (ddir / "ISCIIEncoding.cs").read_text(encoding="utf-8")

    def section_ints(marker: str) -> list[int]:
        seg = text.split(marker, 1)[1]
        seg = seg[seg.index("["):seg.index("];")]
        seg = re.sub(r"//[^\n]*", "", seg)
        return [int(x, 0) for x in re.findall(r"-?0x[0-9a-fA-F]+|-?\d+", seg)]

    unicode_to_indic = section_ints("UnicodeToIndicChar =>")
    second_byte = section_ints("SecondIndicByte =>")
    mapping_index = section_ints("IndicMappingIndex =>")
    seg = text.split("s_IndicMapping =", 1)[1]
    chars = [int(x, 16) for x in re.findall(r"'\\x([0-9a-fA-F]+)'", seg)]
    # 9 tables x 2 (default, alternate) x 0x60 bytes
    if len(chars) != 9 * 2 * 0x60:
        raise ValueError(f"ISCII s_IndicMapping: {len(chars)} chars")
    tables = []
    for t in range(9):
        base = t * 2 * 0x60
        tables.append((chars[base:base + 0x60],
                       chars[base + 0x60:base + 2 * 0x60]))

    out = []
    for cp in range(57002, 57012):
        default_script = cp - 57000
        decode: dict = {(b,): (b,) for b in range(0xA0)}
        encode: dict = {(b,): (b,) for b in range(0xA0)}

        # Decode side for every script reachable via ATR (and default).
        for script in range(2, 12):
            default_chars, alt_chars = tables[mapping_index[script]]
            prefix = () if script == default_script else (0xEF, 0x40 | script)
            for i in range(0x60):
                b = 0xA0 + i
                ch, alt = default_chars[i], alt_chars[i]
                if ch == 0:
                    continue
                decode[prefix + (b,)] = (ch,)
                if b == 0xE8:  # virama + virama/nukta -> ZWNJ/ZWJ
                    decode[prefix + (b, 0xE8)] = (ch, 0x200C)
                    decode[prefix + (b, 0xE9)] = (ch, 0x200D)
                elif alt and not (alt & 0xF000) and b != 0xE9:
                    decode[prefix + (b, 0xE9)] = (alt,)
                elif alt & 0xF000:  # Devanagari F0 specials
                    decode[prefix + (0xF0, 0xB8)] = (0x0952,)
                    decode[prefix + (0xF0, 0xBF)] = (0x0970,)

        # Encode side from UnicodeToIndicChar (U+0901..U+0D6F).
        for i, info in enumerate(unicode_to_indic):
            if info == 0:
                continue
            ucp = 0x0901 + i
            byte_indic = info & 0xFF
            script = (info >> 8) & 0xF
            two = (info >> 12) & 0xF
            bs = (byte_indic,) + ((second_byte[two],) if two else ())
            if script != default_script:
                bs = (0xEF, 0x40 | script) + bs
            encode[(ucp,)] = bs
        # Virama + ZWNJ/ZWJ sequences (default script virama).
        virama_cp = tables[mapping_index[default_script]][0][0xE8 - 0xA0]
        if virama_cp:
            encode[(virama_cp, 0x200C)] = (0xE8, 0xE8)
            encode[(virama_cp, 0x200D)] = (0xE8, 0xE9)

        mappings = _dotnet_mappings_from_maps(decode, encode)
        out.append(_dotnet_spec(
            cp, names.get(cp, f"ISCII {cp}"),
            (ddir / "ISCIIEncoding.cs").relative_to(ROOT).as_posix(),
            mappings,
            states=["ISCII ATR script switch (EF 40|script); "
                    "words taken from default state, trailing ATR "
                    "return not modeled"]))
    return out


def parse_dotnet_codepages() -> list[dict]:
    ddir = SOURCES / "dotnet"
    nlp = ddir / "codepages.nlp"
    if not nlp.exists():
        return []

    names: dict[int, str] = {}
    pref = ddir / "PreferredCodePageNames.csv"
    if pref.exists():
        for line in pref.read_text(encoding="utf-8-sig").splitlines():
            parts = line.strip().split(";")
            if len(parts) >= 3 and parts[0].isdigit():
                names[int(parts[0])] = f"{parts[1]} ({parts[2]})"

    tables = _dotnet_nlp_tables(nlp.read_bytes())
    source_file = nlp.relative_to(ROOT).as_posix()
    out = []
    by_cp: dict[int, dict] = {}
    for cp in sorted(tables):
        name, _bc, _dec, _bf, _bfpos = tables[cp]
        spec = _dotnet_spec(cp, names.get(cp, name), source_file,
                            _dotnet_table_mappings(tables[cp]))
        by_cp[cp] = spec
        out.append(spec)

    # Code pages that reuse another table (CodePagesEncodingProvider).
    for cp, data_cp in [(10008, 20936), (10003, 20949), (51936, 936),
                        (50227, 936), (51949, 20949), (38598, 28598)]:
        spec = dict(by_cp[data_cp])
        spec["id"] = f"dotnet:cp{cp}"
        spec["name"] = names.get(cp, f"cp{cp}")
        spec["mappings"] = list(by_cp[data_cp]["mappings"])
        by_cp[cp] = spec
        out.append(spec)

    # 51932 EUC-JP derived from the 932 table.
    out.append(_dotnet_spec(
        51932, names.get(51932, "euc-jp"),
        (ddir / "EUCJPEncoding.cs").relative_to(ROOT).as_posix(),
        _dotnet_eucjp_mappings(tables[932])))

    out.extend(_dotnet_iscii_specs(ddir, names))
    return out


def parse_japanese_and_mainframe() -> list[dict]:
    out = []
    jdir = SOURCES / "japanese"

    for fname, eid, ename in [
        ("sjis-0213-2004-std.txt", "jp:shift_jis-2004", "Shift_JIS-2004"),
        ("euc-jis-2004-std.txt", "jp:euc-jis-2004", "EUC-JIS-2004"),
    ]:
        p = jdir / fname
        if p.exists():
            mappings = []
            for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
                s = line.split("#", 1)[0].strip()
                if not s:
                    continue
                cols = s.split()
                if len(cols) >= 2 and cols[0].startswith("0x") and cols[1].startswith("U+"):
                    bval = int(cols[0], 16)
                    cps = tuple(int(x, 16) for x in cols[1].replace("U+", "").split("+"))
                    if bval <= 0xFF:
                        bs = (bval,)
                    elif bval <= 0xFFFF:
                        bs = ((bval >> 8) & 0xFF, bval & 0xFF)
                    else:
                        bs = ((bval >> 16) & 0xFF, (bval >> 8) & 0xFF, bval & 0xFF)
                    mappings.append((bs, cps, 0))
            if mappings:
                out.append({
                    "id": eid,
                    "name": ename,
                    "source": "x0213.org",
                    "source_file": p.relative_to(ROOT).as_posix(),
                    "uconv_class": "MBCS",
                    "charset_family": "ASCII",
                    "mb_cur_min": 1,
                    "mb_cur_max": max(len(m[0]) for m in mappings),
                    "subchar": None,
                    "states": [],
                    "mappings": mappings,
                })

    ep = jdir / "EmojiSources.txt"
    if ep.exists():
        base_cp932 = {}
        for b in range(256):
            try:
                ch = bytes([b]).decode("cp932")
                base_cp932[(b,)] = (ord(ch),)
            except UnicodeDecodeError:
                pass
        for b1 in list(range(0x81, 0xA0)) + list(range(0xE0, 0xFD)):
            for b2 in range(0x40, 0xFD):
                if b2 == 0x7F:
                    continue
                try:
                    ch = bytes([b1, b2]).decode("cp932")
                    base_cp932[(b1, b2)] = (ord(ch),)
                except UnicodeDecodeError:
                    pass

        carrier_maps = {"docomo": dict(base_cp932), "kddi": dict(base_cp932), "softbank": dict(base_cp932)}
        for line in ep.read_text(encoding="utf-8").splitlines():
            s = line.split("#", 1)[0].strip()
            if not s:
                continue
            parts = [x.strip() for x in s.split(";")]
            if len(parts) < 4:
                continue
            cps = tuple(int(x, 16) for x in parts[0].split())
            for idx, cname in [(1, "docomo"), (2, "kddi"), (3, "softbank")]:
                if parts[idx]:
                    val = int(parts[idx], 16)
                    bs = ((val >> 8) & 0xFF, val & 0xFF)
                    carrier_maps[cname][bs] = cps
        for cname, cmap in carrier_maps.items():
            mappings = [(bs, cps, 0) for bs, cps in sorted(cmap.items())]
            out.append({
                "id": f"emoji:{cname}-shift_jis",
                "name": f"{cname.capitalize()} Shift_JIS (EmojiSources)",
                "source": "unicode-emoji-sources",
                "source_file": ep.relative_to(ROOT).as_posix(),
                "uconv_class": "MBCS",
                "charset_family": "ASCII",
                "mb_cur_min": 1,
                "mb_cur_max": 2,
                "subchar": None,
                "states": [],
                "mappings": mappings,
            })

    jef_dir = SOURCES / "jef4j/src/test/resources"
    if jef_dir.exists():
        for jp in sorted(jef_dir.glob("*_mapping.json")):
            arr = json.loads(jp.read_text(encoding="utf-8"))
            mappings = []
            for row in arr:
                code_hex = row.get("code", "")
                uni_hex = row.get("unicode", "")
                if not code_hex or not uni_hex:
                    continue
                bs = tuple(bytes.fromhex(code_hex))
                cps = tuple(int(x, 16) for x in uni_hex.split("+") if x)
                mappings.append((bs, cps, 0))
            if mappings:
                max_len = max(len(m[0]) for m in mappings)
                min_len = min(len(m[0]) for m in mappings)
                is_ebcdic = "ebcdi" in jp.stem or "ibm_" in jp.stem or "jef" in jp.stem or "keis" in jp.stem or "jips" in jp.stem
                uclass = "SBCS" if max_len == 1 else ("DBCS" if min_len == 2 and max_len == 2 else "MBCS")
                out.append({
                    "id": f"jef4j:{jp.stem.replace('_mapping', '')}",
                    "name": jp.stem.replace("_mapping", "").upper(),
                    "source": "jef4j",
                    "source_file": jp.relative_to(ROOT).as_posix(),
                    "uconv_class": uclass,
                    "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
                    "mb_cur_min": min_len,
                    "mb_cur_max": max_len,
                    "subchar": None,
                    "states": [],
                    "mappings": mappings,
                })

    ap = jdir / "aribgaiji.py"
    if ap.exists():
        ns = {}
        exec(ap.read_text(encoding="utf-8"), ns)
        gaiji_map = ns.get("GAIJI_MAP", {})
        mappings = []
        for b in range(0x20):
            mappings.append(((b,), (b,), 0))
        mappings.append(((0x7F,), (0x7F,), 0))
        for b in range(0x20, 0x7F):
            mappings.append(((b,), (b,), 0))
        for r in range(0x21, 0x7F):
            for c in range(0x21, 0x7F):
                try:
                    ch = bytes([r + 0x80, c + 0x80]).decode("euc_jp")
                    mappings.append(((r, c), (ord(ch),), 0))
                except UnicodeDecodeError:
                    pass
        for code_val, txt in gaiji_map.items():
            b1, b2 = (code_val >> 8) & 0xFF, code_val & 0xFF
            cps = tuple(ord(ch) for ch in txt)
            mappings.append(((b1, b2), cps, 0 if len(cps) == 1 else 3))
        out.append({
            "id": "arib:std-b24",
            "name": "ARIB STD-B24 (8-bit Stateful + Additional Symbols)",
            "source": "ariblib",
            "source_file": ap.relative_to(ROOT).as_posix(),
            "uconv_class": "ISO2022_ARIB",
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 3,
            "subchar": None,
            "states": ["G0/G1/G2/G3 stateful invocation (ESC/LS/SS2/SS3)"],
            "mappings": mappings,
        })

    return out


# --- KreativeKorp charsets -------------------------------------------------
# Source: github.com/kreativekorp/charsets @ 0d9db295 (tables/*.txt),
# legacy/retro charset tables by Rebecca Bettencourt (KreativeKorp).
# Upstream states no license; only the mapping facts are extracted here,
# with attribution (see THIRD_PARTY_NOTICES.md).  The table files are
# fetched into .sources/ by fetch_sources.py and are not vendored.
#
# Format (tables/README.md upstream): each non-comment line is either
#   0x<hex bytes>  U+<cp>[+<cp>...]      (decode direction)
#   U+<cp>[+<cp>...]  0x<hex bytes>      (encode direction)
# with an optional "# comment".  Both directions are stated explicitly,
# so the roundtrip flag is derived from the pair of directions:
# in both -> |0, encode-only -> |1, decode-only -> |3.
# A file whose only line is "./<other>.txt" is an alias for that table
# (chains occur); it is emitted as its own raw spec sharing the target's
# mappings, so the alias name is preserved in the canonical alias list.
# Video-memory ("-video") and interchange variants are separate tables
# upstream and are kept separate here (distinguished by id/name).

_KREATIVE_DEC = re.compile(r"^0x((?:[0-9A-F]{2})+)\s+(U\+[0-9A-F]{4,6}(?:\+[0-9A-F]{4,6})*)$")
_KREATIVE_ENC = re.compile(r"^(U\+[0-9A-F]{4,6}(?:\+[0-9A-F]{4,6})*)\s+0x((?:[0-9A-F]{2})+)$")


def _kreative_bytes(hexstr: str) -> tuple:
    return tuple(int(hexstr[i:i + 2], 16) for i in range(0, len(hexstr), 2))


def _kreative_cps(ustr: str) -> tuple:
    return tuple(int(x, 16) for x in ustr[2:].split("+"))


def _parse_kreative_table(path: Path) -> dict | None:
    """Parse one real (non-alias) KreativeKorp table file into a spec."""
    name = path.stem
    decode: set = set()
    encode: set = set()
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        s = line.split("#", 1)[0].strip()
        if line.startswith("# Name:"):
            name = line.split(":", 1)[1].strip() or name
            continue
        if not s:
            continue
        m = _KREATIVE_DEC.match(s)
        if m:
            decode.add((_kreative_bytes(m.group(1)), _kreative_cps(m.group(2))))
            continue
        m = _KREATIVE_ENC.match(s)
        if m:
            encode.add((_kreative_bytes(m.group(2)), _kreative_cps(m.group(1))))
            continue
        # Unknown line shape: fail loudly rather than silently drop data.
        raise ValueError(f"{path}: unparseable line: {line!r}")
    if not decode and not encode:
        return None
    mappings = ([(bs, cps, 0) for bs, cps in sorted(decode & encode)]
                + [(bs, cps, 3) for bs, cps in sorted(decode - encode)]
                + [(bs, cps, 1) for bs, cps in sorted(encode - decode)])
    max_len = max(len(bs) for bs, _, _ in mappings)
    min_len = min(len(bs) for bs, _, _ in mappings)
    dec1 = {bs[0]: cps for bs, cps in decode if len(bs) == 1}
    # EBCDIC-family tables: space at 0x40 and 'A' at 0xC1 (ASCII-based
    # IBM tables such as IBM437/IBM932 do not match this).
    is_ebcdic = dec1.get(0x40) == (0x20,) and dec1.get(0xC1) == (0x41,)
    return {
        "id": f"kreative:{path.stem}",
        "name": name,
        "source": "kreativekorp-charsets",
        "source_file": path.relative_to(ROOT).as_posix(),
        "uconv_class": "SBCS" if max_len == 1 else "MBCS",
        "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
        "mb_cur_min": min_len,
        "mb_cur_max": max_len,
        "subchar": None,
        "states": [],
        "mappings": mappings,
    }


def parse_kreativekorp() -> list[dict]:
    """All KreativeKorp tables: real tables plus alias specs (849 files
    at the pinned commit = 632 real + 217 aliases)."""
    tdir = SOURCES / "kreativekorp-charsets" / "tables"
    if not tdir.is_dir():
        return []
    real: dict[str, dict] = {}
    alias_of: dict[str, str] = {}
    for p in sorted(tdir.glob("*.txt")):
        lines = [l.strip() for l in
                 p.read_text(encoding="utf-8", errors="replace").splitlines()
                 if l.strip()]
        if len(lines) == 1 and lines[0].startswith("./") \
                and lines[0].endswith(".txt"):
            alias_of[p.stem] = lines[0][2:-4]
        else:
            spec = _parse_kreative_table(p)
            if spec is not None:
                real[p.stem] = spec

    def resolve(stem: str, seen: tuple = ()) -> dict:
        if stem in real:
            return real[stem]
        if stem in alias_of and stem not in seen:
            return resolve(alias_of[stem], seen + (stem,))
        raise ValueError(f"kreativekorp alias {stem!r} does not resolve")

    out = list(real.values())
    for stem in sorted(alias_of):
        target = resolve(stem)
        out.append({
            **target,
            "id": f"kreative:{stem}",
            "source_file": (tdir / f"{stem}.txt").relative_to(ROOT).as_posix(),
            # mappings list is shared with the target; treat as read-only.
        })
    out.sort(key=lambda s: s["id"])
    return out


# --------------------------------------------------------------------------
# GNU recode / Kermit / Perl Encode (added 2026-12-31)
# --------------------------------------------------------------------------

def _spec_from_decode(eid, name, source, source_file, decode):
    """Build a spec from a decode-only table {byte-tuple: cp-tuple}.

    Roundtrip flags are derived the same way as for other one-direction
    sources: for each code point sequence the smallest byte is the
    primary (|0) and further bytes decoding to it are decode-only (|3).
    U+FFFD entries are dropped by callers (replacement, not a mapping).
    """
    if not decode:
        return None
    primary = {}
    for bs in sorted(decode):
        primary.setdefault(decode[bs], bs)
    mappings = [(bs, decode[bs], 0 if primary[decode[bs]] == bs else 3)
                for bs in sorted(decode)]
    dec1 = {bs[0]: cps for bs, cps in decode.items() if len(bs) == 1}
    is_ebcdic = dec1.get(0x40) == (0x20,) and dec1.get(0xC1) == (0x41,)
    max_len = max(len(bs) for bs in decode)
    return {
        "id": eid,
        "name": name,
        "source": source,
        "source_file": source_file,
        "uconv_class": "SBCS" if max_len == 1 else "MBCS",
        "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
        "mb_cur_min": min(len(bs) for bs in decode),
        "mb_cur_max": max_len,
        "subchar": None,
        "states": [],
        "mappings": mappings,
    }


def _recode_mnemonics(keld: Path) -> dict:
    """Port of recode tables.py Mnemonics.digest_iso10646_def + declare:
    row/cell state machine, mnemonics over 3 chars ignored, first
    declaration wins.  Read order iso10646 -> other -> control."""
    ucs2_map = {}

    def declare(mnemonic, ucs2):
        if len(mnemonic) <= 3 and mnemonic not in ucs2_map:
            ucs2_map[mnemonic] = ucs2

    for fname in ("iso10646.def", "other.def", "control.def"):
        row = cell = 0
        for line in (keld / fname).read_text(
                encoding="utf-8", errors="replace").splitlines(True):
            if line == "\n" or len(line) == 3:
                continue
            if line.startswith("   ..."):
                continue
            if line == "   Presentation forms\n":
                continue
            if line.startswith("   naming: first vertical "):
                continue
            m = re.match(r"   row ([0-9][0-9][0-9])$", line.rstrip("\n"))
            if m and int(m.group(1)) < 256:
                row, cell = int(m.group(1)), 0
                continue
            if line == "   cell 00\n":
                cell = 0
                continue
            m = re.match(r"   cell ([0-9][0-9][0-9])$", line.rstrip("\n"))
            if m and int(m.group(1)) < 256:
                cell = int(m.group(1))
                continue
            if re.match(r"   [^ ]+", line):
                if not re.match(r"   [A-Z][A-Z][A-Z]", line):
                    continue
            if re.match(r"   [^ ].*", line):
                cell += 1
                continue
            m = (re.match(r"([^ ])  [^ ].*", line)
                 or re.match(r"([^ ][^ ]+) [^ ].*", line))
            if m:
                declare(m.group(1), 256 * row + cell)
                cell += 1
    return ucs2_map


def _recode_strip_specs(keld: Path) -> list[dict]:
    """Port of recode tables.py Strips.digest_rfc1345 over
    keld/charsets.def.  Duplicate (hash) names, >8-bit charsets and
    unknown &-directives discard the charset, as upstream.  `??` is
    undefined and `__`/unknown mnemonics are U+FFFD upstream; both are
    omitted here (holes), not mappings to U+FFFD."""
    mnemonics = _recode_mnemonics(keld)
    specs = []
    used = {}
    charset = None
    table = None
    code = 0
    discard = True

    def finish():
        if charset is None or discard or table is None:
            return
        decode = {(b,): (cp,) for b, cp in enumerate(table)
                  if cp not in (0xFFFF, 0xFFFD)}
        spec = _spec_from_decode(
            f"recode:{charset}", charset, "gnu-recode",
            (keld / "charsets.def").relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)

    for raw in (keld / "charsets.def").read_text(
            encoding="utf-8", errors="replace").splitlines():
        if not raw.strip():
            continue
        line, n = re.subn(r"^  ?", "", raw)
        if not n:
            continue
        m = re.match(r"&charset (.*)$", line)
        if m:
            finish()
            charset = m.group(1).strip()
            hashname = re.sub(r"[^a-z0-9]", "", charset.lower())
            discard = hashname in used
            used.setdefault(hashname, charset)
            table = [0xFFFF] * 256
            code = 0
            continue
        if charset is None:
            continue
        m = re.match(r"(&rem )?&alias (.*)$", line)
        if m:
            alias = m.group(2).strip()
            hashname = re.sub(r"[^a-z0-9]", "", alias.lower())
            used.setdefault(hashname, charset)
            continue
        if line.startswith("&rem ") or re.match(r"&g[0-4]esc", line):
            continue
        m = re.match(r"&bits ([0-9]+)$", line)
        if m:
            if int(m.group(1)) > 8:
                discard = True
            continue
        m = re.match(r"&code (.*)$", line)
        if m:
            code = int(m.group(1))
            continue
        if re.match(r"&([^ ]+)", line):
            discard = True
            continue
        if discard:
            continue
        for token in line.split():
            if code > 255:
                discard = True
                break
            if token == "??":
                table[code] = 0xFFFF
            elif token == "__":
                table[code] = 0xFFFD
            elif token in mnemonics:
                table[code] = mnemonics[token]
            else:
                table[code] = 0xFFFD
            code += 1
    finish()
    return specs


def _recode_explode_table(text: str, array: str) -> dict:
    """Parse a recode explode array (`byte, cp..., DONE,` entries).
    Unlisted bytes decode as themselves (combine.c); an entry with no
    code points deletes the byte, represented here as a hole."""
    m = re.search(rf"\b{re.escape(array)}\[\] =\s*\{{(.*?)\n\s*\}};",
                  text, re.S)
    if not m:
        raise ValueError(f"recode explode array {array} not found")
    body = re.sub(r"/\*.*?\*/", "", m.group(1), flags=re.S)
    decode = {(b,): (b,) for b in range(256)}
    for entry in body.split("DONE"):
        nums = [int(x, 0) for x in re.findall(r"0x[0-9A-Fa-f]+|\d+", entry)]
        if not nums:
            continue
        byte, cps = nums[0], tuple(nums[1:])
        if cps:
            decode[(byte,)] = cps
        else:
            decode.pop((byte,), None)
    return decode


def _recode_pool_table(text: str, array: str) -> dict:
    """Parse a 256-entry UCS-2 pool array (0xFFFF = undefined)."""
    m = re.search(rf"\b{re.escape(array)}\[256\] =\s*\{{(.*?)\n\s*\}};",
                  text, re.S)
    if not m:
        raise ValueError(f"recode pool array {array} not found")
    body = re.sub(r"/\*.*?\*/", "", m.group(1), flags=re.S)
    values = [int(x, 16) for x in re.findall(r"0x[0-9A-Fa-f]+", body)]
    if len(values) != 256:
        raise ValueError(f"recode pool {array}: {len(values)} entries")
    return {(b,): (cp,) for b, cp in enumerate(values)
            if cp not in (0xFFFF, 0xFFFD)}


def parse_recode() -> list[dict]:
    """GNU recode byte tables: RFC 1345 strip charsets from
    keld/charsets.def plus varia/african/vn/atarist modules.

    Excluded, explicitly: surfaces (base64, quoted-printable, endline,
    permut, dump), escape fallbacks (HTML entities, LaTeX, BibTeX,
    Texinfo, RFC 1345 mnemonics, Java \\u, Mule), algorithmic UTF/UCS,
    iconv delegation, and the variable-length escape schemes
    ANSEL (Z39.47), ISO-5426, CDC-NOS and Bang-Bang, which recode
    models as byte-string <-> Latin-1/ASCII-string conversions rather
    than byte<->Unicode tables.  ibmpc/iconqnx/ebcdic modules duplicate
    strip tables (IBM437 etc.) and are not registered twice."""
    base = SOURCES / "recode"
    if not (base / "keld" / "charsets.def").is_file():
        return []
    specs = _recode_strip_specs(base / "keld")

    def add(name, fname, decode):
        spec = _spec_from_decode(
            f"recode:{name}", name, "gnu-recode",
            (base / "src" / fname).relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)

    varia = (base / "src" / "varia.c").read_text(errors="replace")
    for array, name in (("data_kamenicky", "KEYBCS2"),
                        ("data_cork", "CORK"),
                        ("data_koi8cs2", "KOI-8_CS2")):
        add(name, "varia.c", _recode_explode_table(varia, array))
    african = (base / "src" / "african.c").read_text(errors="replace")
    for array, name in (("ful_data", "AFRFUL-102-BPI_OCIL"),
                        ("lin_data", "AFRLIN-104-BPI_OCIL")):
        add(name, "african.c", _recode_explode_table(african, array))
    vn = (base / "src" / "vn.c").read_text(errors="replace")
    for array, name in (("tcvn_pool", "TCVN"), ("viscii_pool", "VISCII"),
                        ("vps_pool", "VPS")):
        add(name, "vn.c", _recode_pool_table(vn, array))
    atari = (base / "src" / "atarist.c").read_text(errors="replace")
    add("AtariST", "atarist.c", _recode_pool_table(atari, "pool"))
    specs.sort(key=lambda s: s["id"])
    return specs


def parse_kermit() -> list[dict]:
    """C-Kermit ckcuni.c x_to_unicode tables (DEC NRC, DG, ELOT 927,
    Mazovia, Short-KOI, APL, Wyse/Televideo/SNI graphics, ...).

    Byte base follows the wrapper functions: 94/33 tables cover
    0x21-0x7E, 96/32 GR tables cover 0xA0-0xFF, 128/0 tables cover
    0x80-0xFF (except display-controls, 0x00-0x7F), other tables start
    at their offset.  KERMITFONT/COMMENT #ifdef branches are dropped in
    favour of the #else branch.  U+FFFD entries are holes; tables left
    empty (c1-display-controls) are skipped."""
    path = SOURCES / "kermit" / "ckcuni.c"
    if not path.is_file():
        return []
    text = path.read_text(encoding="utf-8", errors="replace")
    # Keep only the #else branch of KERMITFONT/COMMENT conditionals
    # (the non-KERMITFONT tables); other conditionals pass through.
    kept, stack = [], []
    for line in text.splitlines(True):
        m = re.match(r"#ifdef (\w+)", line)
        if m:
            stack.append([m.group(1), False])
            continue
        if line.startswith("#else") and stack:
            stack[-1][1] = True
            continue
        if line.startswith("#endif") and stack:
            stack.pop()
            continue
        if all(name not in ("KERMITFONT", "COMMENT") or in_else
               for name, in_else in stack):
            kept.append(line)
    text = re.sub(r"/\*.*?\*/", "", "".join(kept), flags=re.S)
    specs = []
    pat = re.compile(
        r"struct x_to_unicode (u_\w+) = \{\s*"
        r"(\d+),\s*(\d+|X2U_CXG),\s*[^,]+,\s*[^,]+,\s*"
        r"\"([^\"]*)\",\s*\"([^\"]*)\",\s*\d+,\s*(?:\"[^\"]*\"|NULL),"
        r"(.*?)\n\};", re.S)
    for m in pat.finditer(text):
        _var, size, offset, desc, keyword, body = m.groups()
        size = int(size)
        body = re.sub(r"/\*.*?\*/", "", body, flags=re.S)
        values = [int(x, 16) for x in re.findall(r"0x[0-9A-Fa-f]+", body)]
        values = values[:size]
        if len(values) != size:
            raise ValueError(f"kermit {keyword}: {len(values)}/{size}")
        if offset == "X2U_CXG":
            base = 0
        else:
            offset = int(offset)
            if (size, offset) == (96, 32):
                base = 0xA0
            elif (size, offset) == (128, 0) and keyword != "display-controls":
                base = 0x80
            elif (size, offset) == (32, 0) and keyword == "c1-display-controls":
                base = 0x80
            else:
                base = offset
        decode = {(base + i,): (cp,) for i, cp in enumerate(values)
                  if cp != 0xFFFD and base + i <= 0xFF}
        spec = _spec_from_decode(
            f"kermit:{keyword}", desc or keyword, "kermit",
            path.relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)
    specs.sort(key=lambda s: s["id"])
    return specs


def parse_perl_encode() -> list[dict]:
    """Perl Encode (3.26) + Encode::JIS2K (0.05) + Encode::HanExtra
    (0.23, incl. CCCII) UCM tables, plus Encode::GSM0338's %UNI2GSM.

    Stateful Perl encodings (iso-2022-jp/-1, hz, iso-2022-kr, UTF-7,
    MIME-Header, 7bit-jis) have no UCM table and are not registered
    here; their raw charset tables (jis0208-raw etc.) are included."""
    specs = []
    for dirname, source in (("perl-encode", "perl-encode"),
                            ("perl-encode-jis2k", "perl-encode-jis2k"),
                            ("perl-encode-hanextra",
                             "perl-encode-hanextra")):
        udir = SOURCES / dirname / "ucm"
        if not udir.is_dir():
            continue
        for p in sorted(udir.glob("*.ucm")):
            spec = parse_ucm_file(p)
            if spec is None:
                continue  # null.ucm: zero entries
            spec["id"] = f"perl:{spec['name']}"
            spec["source"] = source
            specs.append(spec)
    gsm = SOURCES / "perl-encode" / "GSM0338.pm"
    if gsm.is_file():
        text = gsm.read_text(encoding="utf-8", errors="replace")
        decode = {}
        for cp, bs in re.findall(
                r'"\\x\{([0-9A-Fa-f]+)\}"\s*=>\s*"((?:\\x[0-9A-Fa-f]{2})+)"',
                text):
            decode[tuple(int(x, 16)
                         for x in re.findall(r"\\x([0-9A-Fa-f]{2})", bs))] = \
                (int(cp, 16),)
        spec = _spec_from_decode(
            "perl:gsm0338", "gsm0338", "perl-encode",
            gsm.relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)
    specs.sort(key=lambda s: s["id"])
    return specs


# --------------------------------------------------------------------------
# Adobe PDF encodings / CEA-608 / WST Teletext / PCL symbol sets /
# IANA-missing tables (added 2026-12-31)
# --------------------------------------------------------------------------

# IANA character-sets registry entries that are deliberately NOT added
# as new specs here, with the reason.  (Checked against the registry
# missing-list of 2026-12-31; entries already covered by other parsers
# are noted as such rather than re-registered.)
IANA_MISSING_EXCLUDED = {
    "IBM-Symbols": "PCL symbol set known only from the HP PCL 5 "
                   "Comparison Guide; no machine-readable table found",
    "IBM-Thai": "PCL symbol set known only from the HP PCL 5 "
                "Comparison Guide; no machine-readable table found",
    "JIS_X0212-1990": "already covered (kreative:x-jis-x-0212-generic, "
                      "libiconv-probed JIS_X0212); RFC 1345 table is "
                      "partial (non-kanji rows only, kanji via &codex)",
    "JIS_C6226-1978": "RFC 1345 table is partial (non-kanji rows only)",
    "NC_NC00-10:81": "already covered as recode:NC_NC00-10",
    "JIS_Encoding": "ISO-2022 stateful scheme, not a byte table",
    "Extended_UNIX_Code_Fixed_Width_for_Japanese":
        "fixed-width EUC scheme over JIS X 0208/0212 tables, "
        "not a standalone table",
    "ISO-10646-UTF-1": "algorithmic encoding, not a table",
    "UNICODE-1-1-UTF-7": "algorithmic encoding, not a table",
    "SCSU": "algorithmic compression encoding, not a table",
    "BOCU-1": "algorithmic encoding, not a table",
    "ISO-2022-CN-EXT": "ISO-2022 stateful scheme, not a byte table",
    "KOI7-switched": "SO/SI stateful scheme over KOI7 tables",
    "ISO-10646-UCS-2": "Unicode subset/range designation, not a table",
    "ISO-10646-UCS-4": "Unicode subset/range designation, not a table",
    "ISO-10646-UCS-Basic": "Unicode subset/range designation",
    "ISO-10646-Unicode-Latin1": "Unicode subset/range designation",
    "ISO-10646-J-1": "Unicode subset/range designation",
    "ISO-Unicode-IBM-1261": "Unicode subset/range designation",
    "ISO-Unicode-IBM-1264": "Unicode subset/range designation",
    "ISO-Unicode-IBM-1265": "Unicode subset/range designation",
    "ISO-Unicode-IBM-1268": "Unicode subset/range designation",
    "ISO-Unicode-IBM-1276": "Unicode subset/range designation",
    "UNICODE-1-1": "Unicode subset/range designation",
    "UNKNOWN-8BIT": "meta designation for unknown 8-bit data",
    "MNEMONIC": "RFC 1345 mnemonic surface (escape scheme), "
                "not a byte table",
    "MNEM": "RFC 1345 mnemonic surface (escape scheme), "
            "not a byte table",
    "ISO-8859-6-E": "explicit-direction alias; table is ISO-8859-6",
    "ISO-8859-6-I": "implicit-direction alias; table is ISO-8859-6",
    "ISO-8859-8-E": "explicit-direction alias; table is ISO-8859-8",
    "ISO-8859-8-I": "implicit-direction alias; table is ISO-8859-8",
    "UTF-16": "generic name; LE/BE registered separately",
    "UTF-32": "generic name; LE/BE registered separately",
    "ISO_646.basic:1983": "already covered (glibc:ISO_646.BASIC)",
    "ISO_646.irv:1983": "already covered (glibc:ISO_646.IRV)",
    "ISO_5427:1981": "already covered via UCM tables",
    "ISO_5428:1980": "already covered via UCM tables",
    "GB_2312-80": "already covered as EUC-CN charset table",
    "JIS_C6226-1983": "already covered (JIS X 0208 tables)",
    "IBM00858": "numbering alias of IBM858 (already covered)",
    "IBM00924": "numbering alias of IBM924 (already covered)",
    "IBM01140": "numbering alias of IBM1140 (already covered)",
    "IBM01141": "numbering alias of IBM1141 (already covered)",
    "IBM01142": "numbering alias of IBM1142 (already covered)",
    "IBM01143": "numbering alias of IBM1143 (already covered)",
    "IBM01144": "numbering alias of IBM1144 (already covered)",
    "IBM01145": "numbering alias of IBM1145 (already covered)",
    "IBM01146": "numbering alias of IBM1146 (already covered)",
    "IBM01147": "numbering alias of IBM1147 (already covered)",
    "IBM01148": "numbering alias of IBM1148 (already covered)",
    "IBM01149": "numbering alias of IBM1149 (already covered)",
}


def parse_adobe_pdf_encodings() -> list[dict]:
    """Adobe PDF simple-font encodings (6 tables).

    StandardEncoding / MacRomanEncoding / WinAnsiEncoding /
    PDFDocEncoding: code->glyph-name vectors from pdfminer.six
    latin_enc.py (MIT; extracted from PDF Reference D.1) joined with
    the Adobe Glyph List (adobe-type-tools/agl-aglfn, BSD-3-Clause).
    Symbol / ZapfDingbats: code->Unicode tables from pdf-reader
    (MIT); unlisted codes are holes.  Glyph names with no AGL entry
    are holes, not guesses.
    """
    agl_path = SOURCES / "adobe-agl" / "glyphlist.txt"
    latin_path = SOURCES / "pdfminer" / "latin_enc.py"
    if not agl_path.is_file() or not latin_path.is_file():
        return []
    glyph2cp = {}
    for line in agl_path.read_text(encoding="utf-8",
                                   errors="replace").splitlines():
        if not line or line.startswith("#") or ";" not in line:
            continue
        name, hexs = line.split(";", 1)
        glyph2cp[name.strip()] = tuple(
            int(h, 16) for h in hexs.strip().split())
    # ZapfDingbats glyph names live in their own AGL file.
    zapf_agl = SOURCES / "adobe-agl" / "zapfdingbats.txt"
    if zapf_agl.is_file():
        for line in zapf_agl.read_text(encoding="utf-8",
                                       errors="replace").splitlines():
            if not line or line.startswith("#") or ";" not in line:
                continue
            name, hexs = line.split(";", 1)
            glyph2cp.setdefault(name.strip(), tuple(
                int(h, 16) for h in hexs.strip().split()))

    rows = []
    for m in re.finditer(
            r'\(\s*"([^"]+)",\s*(None|\d+),\s*(None|\d+),\s*'
            r'(None|\d+),\s*(None|\d+)\s*\)',
            latin_path.read_text(encoding="utf-8", errors="replace")):
        rows.append((m.group(1),) + tuple(
            None if g == "None" else int(g) for g in m.groups()[1:]))
    if len(rows) < 200:
        raise ValueError(f"pdfminer latin_enc: only {len(rows)} rows")

    specs = []
    for col, eid, name in (
            (1, "adobe:StandardEncoding", "Adobe-Standard-Encoding"),
            (2, "adobe:MacRomanEncoding", "MacRomanEncoding"),
            (3, "adobe:WinAnsiEncoding", "WinAnsiEncoding"),
            (4, "adobe:PDFDocEncoding", "PDFDocEncoding")):
        decode = {}
        for row in rows:
            code, glyph = row[col], row[0]
            if code is None or glyph not in glyph2cp:
                continue
            # latin_enc lists both "space" and "nbspace" at the
            # no-break-space code (Mac 202, Win 160); first row
            # (nbspace) wins, matching the actual encoding.
            decode.setdefault((code,), glyph2cp[glyph])
        spec = _spec_from_decode(
            eid, name, "adobe-pdf-encodings",
            latin_path.relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)

    for fname, eid, name in (
            ("symbol.txt", "adobe:SymbolEncoding",
             "Adobe-Symbol-Encoding"),
            ("zapf_dingbats.txt", "adobe:ZapfDingbatsEncoding",
             "ZapfDingbatsEncoding")):
        path = SOURCES / "pdf-reader-encodings" / fname
        if not path.is_file():
            continue
        decode = {}
        for line in path.read_text(encoding="utf-8",
                                   errors="replace").splitlines():
            line = line.split("#", 1)[0].strip()
            if not line:
                continue
            code_s, cp_s = line.split(";", 1)
            decode[(int(code_s, 16),)] = (int(cp_s.strip(), 16),)
        spec = _spec_from_decode(
            eid, name, "adobe-pdf-encodings",
            path.relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)
    specs.sort(key=lambda s: s["id"])
    return specs


def parse_cea608() -> list[dict]:
    """CEA-608 (EIA-608) character sets from libcaption (MIT).

    Six sets, with the real on-wire byte words (parity bit excluded):
    Basic North American 0x20-0x7F (1 byte), Special North American
    0x11 0x30-0x3F, Extended Spanish/Misc + French 0x12 0x20-0x3F,
    Portuguese + German/Danish 0x13 0x20-0x3F (channel-1 forms;
    channel-2 first bytes 0x19/0x1A/0x1B are not registered twice).
    """
    header = SOURCES / "libcaption" / "eia608_charmap.h"
    source = SOURCES / "libcaption" / "eia608_charmap.c"
    if not header.is_file() or not source.is_file():
        return []
    macros = {}
    for m in re.finditer(r'#define\s+(EIA608_CHAR_\w+)\s+"((?:\\x[0-9A-Fa-f]{2}|[^"\\])*)"',
                         header.read_text(encoding="utf-8",
                                          errors="replace")):
        raw = re.sub(r"\\x([0-9A-Fa-f]{2})",
                     lambda mm: chr(int(mm.group(1), 16)), m.group(2))
        macros[m.group(1)] = tuple(
            ord(c) for c in raw.encode("latin-1").decode("utf-8"))
    order = re.findall(r"\b(EIA608_CHAR_\w+)\b",
                       source.read_text(encoding="utf-8",
                                        errors="replace").split(
                           "eia608_char_map[] = {", 1)[1])
    if len(order) != 176:
        raise ValueError(f"libcaption charmap: {len(order)} entries")
    chars = [macros[name] for name in order]

    sets = [
        ("cea608:basic-north-american", "CEA-608 Basic North American",
         [((0x20 + i,), chars[i]) for i in range(96)]),
        ("cea608:special-north-american",
         "CEA-608 Special North American",
         [((0x11, 0x30 + i), chars[96 + i]) for i in range(16)]),
        ("cea608:extended-spanish-misc",
         "CEA-608 Extended Spanish/Miscellaneous",
         [((0x12, 0x20 + i), chars[112 + i]) for i in range(16)]),
        ("cea608:extended-french", "CEA-608 Extended French",
         [((0x12, 0x30 + i), chars[128 + i]) for i in range(16)]),
        ("cea608:extended-portuguese", "CEA-608 Extended Portuguese",
         [((0x13, 0x20 + i), chars[144 + i]) for i in range(16)]),
        ("cea608:extended-german-danish",
         "CEA-608 Extended German/Danish",
         [((0x13, 0x30 + i), chars[160 + i]) for i in range(16)]),
    ]
    specs = []
    for eid, name, pairs in sets:
        decode = {bs: cps for bs, cps in pairs if cps}
        spec = _spec_from_decode(
            eid, name, "libcaption-cea608",
            source.relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)
    specs.sort(key=lambda s: s["id"])
    return specs


def _zvbi_array(text: str, name: str) -> list[int]:
    m = re.search(rf"\b{name}\[\d+\](?:\[\d+\])?\s*=\s*{{(.*?)\n}};",
                  text, re.S)
    if not m:
        raise ValueError(f"zvbi array {name} not found")
    body = re.sub(r"/\*.*?\*/", "", m.group(1), flags=re.S)
    return [int(x, 16) for x in re.findall(r"0[xX][0-9A-Fa-f]+", body)]


def parse_teletext_wst() -> list[dict]:
    """WST Teletext character sets (ETSI ETS 300 706) from zvbi
    src/lang.c (LGPL-2.0-or-later), following vbi_teletext_unicode.

    26 tables: Latin G0 primary + 13 national-option subsets, Latin
    G2, Cyrillic G0 options 1-3 + Cyrillic G2, Greek G0/G2, Arabic
    G0/G2, Hebrew G0, G1 block mosaic, G3 smooth mosaic.  Codes are
    0x20-0x7F (G1: 0x20-0x3F and 0x60-0x7F).  Arabic glyphs, the
    Turkish currency sign and the mosaics have no Unicode equivalent
    in zvbi and keep its private-use assignments (U+E6xx/U+E7xx,
    U+E800, U+EE00+code, U+EF00+code); they are registered as-is so
    the approximation is explicit, not silently dropped.
    """
    path = SOURCES / "zvbi" / "lang.c"
    if not path.is_file():
        return []
    text = path.read_text(encoding="utf-8", errors="replace")
    national = _zvbi_array(text, "national_subset")
    if len(national) != 14 * 13:
        raise ValueError(f"national_subset: {len(national)} entries")
    subsets = ["czech-slovak", "english", "estonian", "french",
               "german", "italian", "lettish-lithuanian", "polish",
               "portuguese-spanish", "romanian",
               "serbian-croatian-slovenian", "swedish-finnish-hungarian",
               "turkish"]
    subset_positions = [0x23, 0x24, 0x40, 0x5B, 0x5C, 0x5D, 0x5E,
                        0x5F, 0x60, 0x7B, 0x7C, 0x7D, 0x7E]

    def latin_g0(subset_idx):
        decode = {}
        for c in range(0x20, 0x80):
            cp = c
            if subset_idx and c in subset_positions:
                cp = national[subset_idx * 13
                              + subset_positions.index(c)]
            elif c == 0x24:
                cp = 0x00A4
            elif c == 0x7C:
                cp = 0x00A6
            elif c == 0x7F:
                cp = 0x25A0
            decode[(c,)] = (cp,)
        return decode

    tables = [("wst:latin-g0-primary", "Teletext Latin G0 (primary)",
               latin_g0(0))]
    for i, slug in enumerate(subsets, start=1):
        tables.append((f"wst:latin-g0-{slug}",
                       f"Teletext Latin G0 ({slug})", latin_g0(i)))

    def g2(array):
        values = _zvbi_array(text, array)
        if len(values) != 96:
            raise ValueError(f"{array}: {len(values)} entries")
        return {(0x20 + i,): (cp,) for i, cp in enumerate(values)}

    def g0_from_40(array, exceptions=None):
        values = _zvbi_array(text, array)
        if len(values) != 64:
            raise ValueError(f"{array}: {len(values)} entries")
        decode = {(c,): (c,) for c in range(0x20, 0x40)}
        decode.update({(0x40 + i,): (cp,)
                       for i, cp in enumerate(values)})
        for c, cp in (exceptions or {}).items():
            decode[(c,)] = (cp,)
        return decode

    tables += [
        ("wst:latin-g2", "Teletext Latin G2", g2("latin_g2")),
        ("wst:cyrillic-g0-option1",
         "Teletext Cyrillic G0 option 1 (Serbian/Croatian)",
         g0_from_40("cyrillic_1_g0")),
        ("wst:cyrillic-g0-option2",
         "Teletext Cyrillic G0 option 2 (Russian/Bulgarian)",
         g0_from_40("cyrillic_2_g0", {0x26: 0x044B})),
        ("wst:cyrillic-g0-option3",
         "Teletext Cyrillic G0 option 3 (Ukrainian)",
         g0_from_40("cyrillic_3_g0", {0x26: 0x00EF})),
        ("wst:cyrillic-g2", "Teletext Cyrillic G2", g2("cyrillic_g2")),
        ("wst:greek-g0", "Teletext Greek G0",
         g0_from_40("greek_g0", {0x3C: 0x00AB, 0x3E: 0x00BB})),
        ("wst:greek-g2", "Teletext Greek G2", g2("greek_g2")),
        ("wst:arabic-g0", "Teletext Arabic G0 (zvbi PUA)",
         g2("arabic_g0")),
        ("wst:arabic-g2", "Teletext Arabic G2 (zvbi PUA)",
         g2("arabic_g2")),
    ]
    hebrew = _zvbi_array(text, "hebrew_g0")
    if len(hebrew) != 37:
        raise ValueError(f"hebrew_g0: {len(hebrew)} entries")
    heb = {(c,): (c,) for c in range(0x20, 0x5B)}
    heb.update({(0x5B + i,): (cp,) for i, cp in enumerate(hebrew)})
    tables.append(("wst:hebrew-g0", "Teletext Hebrew G0", heb))
    tables.append(("wst:g1-block-mosaic",
                   "Teletext G1 block mosaic (zvbi PUA)",
                   {(c,): (0xEE00 + c,)
                    for c in list(range(0x20, 0x40))
                    + list(range(0x60, 0x80))}))
    tables.append(("wst:g3-smooth-mosaic",
                   "Teletext G3 smooth mosaic (zvbi PUA)",
                   {(c,): (0xEF00 + c,) for c in range(0x20, 0x80)}))

    specs = []
    for eid, name, decode in tables:
        spec = _spec_from_decode(
            eid, name, "zvbi-teletext",
            path.relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)
    specs.sort(key=lambda s: s["id"])
    return specs


# PCL symbol-set id -> IANA name, for the IANA-registered vendor sets
# present in GhostPDL plsymbol.c.
_PCL_SYMBOL_SETS = {
    "14J": "Ventura-US",
    "13J": "Ventura-International",
    "6M": "Ventura-Math",
    "1U": "HP-Legal",
    "15U": "HP-Pi-font",
    "8M": "HP-Math8",
    "7J": "HP-DeskTop",
    "6J": "Microsoft-Publishing",
    "11U": "PC8-Danish-Norwegian",
    "9T": "PC8-Turkish",
    "9U": "ISO-8859-1-Windows-3.0-Latin-1",
    "19U": "ISO-8859-1-Windows-3.1-Latin-1",
    "9E": "ISO-8859-2-Windows-Latin-2",
    "5T": "ISO-8859-9-Windows-Latin-5",
}


def parse_pcl_symbol_sets() -> list[dict]:
    """IANA-registered PCL symbol sets from GhostPDL plsymbol.c
    (AGPL-3.0-or-later; mapping facts only).  0xFFFF entries are
    holes.  IBM-Symbols / IBM-Thai are not in plsymbol.c and remain
    excluded (see IANA_MISSING_EXCLUDED)."""
    path = SOURCES / "ghostpdl" / "plsymbol.c"
    if not path.is_file():
        return []
    text = path.read_text(encoding="utf-8", errors="replace")
    specs = []
    for map_id, name in _PCL_SYMBOL_SETS.items():
        m = re.search(
            rf"\bmap_{re.escape(map_id)}_unicode\s*=\s*{{"
            rf".*?PLGV_U2M_MAPPING\)\s*,\s*{{(.*?)\n\s*}}",
            text, re.S)
        if not m:
            raise ValueError(f"plsymbol map_{map_id} not found")
        body = re.sub(r"/\*.*?\*/", "", m.group(1), flags=re.S)
        values = [int(x, 16)
                  for x in re.findall(r"0[xX][0-9A-Fa-f]+|ffff", body)]
        if len(values) != 256:
            raise ValueError(f"plsymbol {map_id}: {len(values)} entries")
        decode = {(b,): (cp,) for b, cp in enumerate(values)
                  if cp != 0xFFFF}
        spec = _spec_from_decode(
            f"pcl:{name}", name, "ghostpdl-pcl-symbol-sets",
            path.relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)
    specs.sort(key=lambda s: s["id"])
    return specs


def parse_iana_missing_extra() -> list[dict]:
    """Remaining IANA-missing tables with a machine-readable source:
    Amiga-1251 (IANA registration mail table), VIQR (RFC 1456 rules),
    and the RFC 1345 charsets latin-lap / us-dk / dk-us that the
    recode strip parser drops (&duplicate / not in charsets.def).
    Everything else from the missing list is in
    IANA_MISSING_EXCLUDED with its reason."""
    specs = []

    amiga = SOURCES / "iana" / "amiga-1251-msg01440.html"
    if amiga.is_file():
        decode = {}
        for code_s, cp_s in re.findall(
                r"0x([0-9A-Fa-f]{2})\s+0x([0-9A-Fa-f]{4})",
                amiga.read_text(encoding="utf-8", errors="replace")):
            decode[(int(code_s, 16),)] = (int(cp_s, 16),)
        if len(decode) != 256:
            raise ValueError(f"Amiga-1251: {len(decode)} entries")
        spec = _spec_from_decode(
            "iana:Amiga-1251", "Amiga-1251", "iana-amiga-1251",
            amiga.relative_to(ROOT).as_posix(), decode)
        if spec:
            specs.append(spec)

    if (SOURCES / "iana" / "rfc1456.txt").is_file():
        specs.append(_viqr_spec())

    rfc = SOURCES / "recode" / "keld" / "rfc1345.txt"
    if rfc.is_file():
        specs.extend(_rfc1345_targeted_specs(rfc))
    specs.sort(key=lambda s: s["id"])
    return specs


def _viqr_spec() -> dict:
    """VIQR (RFC 1456): ASCII plus vowel+diacritic sequences.

    Generated from the RFC 1456 diacritic rules: breve '(', circumflex
    '^', horn '+', tones ' ` ? ~ . (acute/grave/hook/tilde/dot), and
    DD/dd for D with stroke.  A sequence is registered only when the
    composed form is a single precomposed code point.  The \\V/\\M/\\L
    mode-switch escapes are stateful and not registered; plain ASCII
    identity entries are included, so e.g. 'A' and \"A'\" coexist as
    words (prefix ambiguity is inherent to VIQR)."""
    decode = {(b,): (b,) for b in range(0x20, 0x7F)}
    decode[(0x09,)] = (0x09,)
    decode[(0x0A,)] = (0x0A,)
    decode[(0x0D,)] = (0x0D,)
    modifiers = {"": "", "(": "\u0306", "^": "\u0302", "+": "\u031b"}
    tones = {"": "", "'": "\u0301", "`": "\u0300", "?": "\u0309",
             "~": "\u0303", ".": "\u0323"}
    # Which modifier each vowel takes in Vietnamese orthography.
    vowel_mods = {"a": ["", "(", "^"], "e": ["", "^"], "i": [""],
                  "o": ["", "^", "+"], "u": ["", "+"], "y": [""]}
    for vowel, mods in vowel_mods.items():
        for case in (str.lower, str.upper):
            base = case(vowel)
            for mod in mods:
                for tone in tones:
                    if not mod and not tone:
                        continue
                    composed = unicodedata.normalize(
                        "NFC", base + modifiers[mod] + tones[tone])
                    if len(composed) != 1:
                        continue
                    word = tuple((base + mod + tone).encode("ascii"))
                    decode[word] = (ord(composed),)
    decode[tuple(b"DD")] = (0x0110,)
    decode[tuple(b"dd")] = (0x0111,)
    spec = _spec_from_decode(
        "iana:VIQR", "VIQR", "rfc1456-viqr",
        (SOURCES / "iana" / "rfc1456.txt").relative_to(ROOT).as_posix(),
        decode)
    return spec


def _rfc1345_targeted_specs(rfc: Path) -> list[dict]:
    """latin-lap, us-dk, dk-us from RFC 1345 (recode keld copy).

    us-dk/dk-us use &duplicate: the primary table entry is |0 and
    each duplicate interpretation of the same byte is registered as
    decode-only (|3), since one byte cannot roundtrip to two
    different code points."""
    mnemonics = _recode_mnemonics(rfc.parent)
    targets = {"latin-lap", "us-dk", "dk-us"}
    specs = []
    charset = None
    table = {}
    duplicates = []
    code = 0

    def finish():
        if charset not in targets or not table:
            return
        decode = {(b,): (cp,) for b, cp in table.items()}
        spec = _spec_from_decode(
            f"rfc1345:{charset}", charset, "gnu-recode",
            rfc.relative_to(ROOT).as_posix(), decode)
        if spec is None:
            return
        for byte, cp in duplicates:
            if (cp,) != decode.get((byte,)):
                spec["mappings"].append(((byte,), (cp,), 3))
        spec["mappings"].sort()
        specs.append(spec)

    for raw in rfc.read_text(encoding="utf-8",
                             errors="replace").splitlines():
        line = raw.strip()
        m = re.match(r"&charset (\S+)$", line)
        if m:
            finish()
            charset = m.group(1)
            table, duplicates, code = {}, [], 0
            continue
        if charset not in targets:
            continue
        m = re.match(r"&code (\d+)$", line)
        if m:
            code = int(m.group(1))
            continue
        m = re.match(r"&duplicate (\d+) (\S+)$", line)
        if m and m.group(2) in mnemonics:
            duplicates.append((int(m.group(1)),
                               mnemonics[m.group(2)]))
            continue
        if line.startswith("&") or not line:
            continue
        if re.match(r"Simonsen|RFC 1345", line):
            continue
        for token in line.split():
            if code > 255:
                break
            if token != "??" and token in mnemonics:
                table[code] = mnemonics[token]
            code += 1
    finish()
    return specs


# --- Ruby Encoding / PHP mbstring (probed tables) --------------------------
# Variant encodings in both runtimes exist only as compositions of
# shared table fragments plus filter logic, so the tables are probed
# from builds of the pinned releases (scripts/probe_ruby.py,
# scripts/probe_php.py) into .sources/{ruby,php}-probed/<stem>.json,
# mirroring parse_libiconv_probed().  Excluded encodings (algorithmic /
# stateful duplicates of the std:* models, transfer encodings, Ruby
# encodings without a Unicode transcoder) are listed with reasons in
# scripts/ruby_probe.rb and scripts/php_probe.php.  Returns [] if
# probing has not been run.

def _iter_probed_json(probed_dir: Path, source: str,
                      ebcdic_stems: frozenset = frozenset()):
    """Yield probed specs one file at a time.

    Several probed tables are GB18030-grade (~1.1M mappings); building
    the whole list first held every such table's mappings in memory at
    once and was the peak-RSS driver of a full regeneration.
    """
    if not probed_dir.is_dir():
        return
    for path in sorted(probed_dir.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        mappings = [(tuple(bytes.fromhex(word)), tuple(cps), flag)
                    for word, cps, flag in data["mappings"]]
        if not mappings:
            continue
        yield {
            "id": f"{source}:{data['stem']}",
            "name": data["name"],
            "source": source,
            "source_file": path.relative_to(ROOT).as_posix(),
            "uconv_class": data.get(
                "uconv_class",
                "SBCS" if data["mb_cur_max"] == 1 else "MBCS"),
            "charset_family": data.get(
                "charset_family",
                "EBCDIC" if data["stem"] in ebcdic_stems else "ASCII"),
            "mb_cur_min": data["mb_cur_min"],
            "mb_cur_max": data["mb_cur_max"],
            "subchar": None,
            "states": [],
            "mappings": mappings,
        }


def _parse_probed_json(probed_dir: Path, source: str,
                       ebcdic_stems: frozenset = frozenset()) -> list[dict]:
    return list(_iter_probed_json(probed_dir, source, ebcdic_stems))


def iter_ruby_probed():
    return _iter_probed_json(SOURCES / "ruby-probed", "ruby",
                             ebcdic_stems=frozenset({"ibm037"}))


def parse_ruby_probed() -> list[dict]:
    """Ruby 4.1.0 Encoding tables (81 of 103 encodings; see
    scripts/ruby_probe.rb for exclusions).  IBM037 is the one
    EBCDIC-family table; stateless-ISO-2022-JP(-KDDI) words use
    Ruby's internal marker bytes 0x90/0x92, not wire escapes."""
    return list(iter_ruby_probed())


def iter_php_probed():
    return _iter_probed_json(SOURCES / "php-probed", "php-mbstring")


def parse_php_probed() -> list[dict]:
    """PHP 8.6.1 mbstring tables (48 of 79 encodings; see
    scripts/php_probe.php for exclusions)."""
    return list(iter_php_probed())


# --------------------------------------------------------------------------
# Game font tables / Braille ASCII / carrier emoji extension / X68000
# (added 2026-12-31)
#
# Game tables are per-title font tile orders, not standard encodings:
# there is no registry and all-titles coverage is unbounded, so only
# curated famous titles are registered, with kind="game-font-table"
# (see analyze_all.classify_kind) and "(game font table)" in the name.
# pret decompilation charmaps state no license upstream; only the
# byte<->character mapping facts are extracted, with attribution
# (see THIRD_PARTY_NOTICES.md).  Control tokens (<NEXT>, {PLAYER},
# FD xx placeholders, ...) are not characters and are excluded.
# --------------------------------------------------------------------------

def _game_spec(eid, name, source, source_file, decode):
    spec = _spec_from_decode(eid, name + " (game font table)", source,
                             source_file, decode)
    if spec is not None:
        spec["kind"] = "game-font-table"
    return spec


def _pret_asm_decode(text, stop_marker=None, start_marker=None):
    """charmap "str", $XX rows -> {(byte,): cps}; first row per byte
    wins, <...> control tokens and empty strings are skipped."""
    if start_marker is not None:
        i = text.find(start_marker)
        if i < 0:
            return {}
        text = text[i:]
    if stop_marker is not None:
        i = text.find(stop_marker)
        if i >= 0:
            text = text[:i]
    decode = {}
    for s, b in re.findall(r'charmap\s+"((?:[^"\\]|\\.)*)"\s*,\s*\$([0-9a-fA-F]+)',
                           text):
        if not s or (s.startswith("<") and s.endswith(">")):
            continue
        s = s.replace("\\t", "\t").replace("\\n", "\n").replace("\\r", "\r")
        decode.setdefault((int(b, 16),), tuple(ord(c) for c in s))
    return decode


def _pret_gen3_decode(text, japanese):
    """Gen III charmap.txt: Latin section precedes "@ Hiragana";
    Japanese mode (JPN = FC 15) reuses 0x01-0xA0 for kana."""
    lines = text.splitlines()
    decode = {}
    section = "latin"
    for line in lines:
        if line.startswith("@ Hiragana"):
            section = "japanese"
            continue
        if line.startswith("STRING ="):
            section = "control"
            continue
        if japanese and section != "japanese":
            continue
        if not japanese and section != "latin":
            continue
        m = re.match(r"^'(.+)'\s*=\s*([0-9A-Fa-f]{2})\s*(?:@.*)?$", line)
        if not m:
            continue
        s = m.group(1)
        if s.startswith("\\"):
            continue  # \l \p \n scroll/paragraph/newline controls
        decode.setdefault((int(m.group(2), 16),),
                          tuple(ord(c) for c in s))
    return decode


def _bulbapedia_japanese_decode(json_text):
    """Japanese 16x16 character map table in Bulbapedia wikitext
    (API JSON).  Cells are single characters (possibly with a
    combining dakuten), {{tt|..}}/{{j|..}} templates, or
    [[File:...|char|...]]; colspan cells are control ranges."""
    try:
        wikitext = json.loads(json_text)["parse"]["wikitext"]["*"]
    except (ValueError, KeyError, TypeError):
        return {}
    i = wikitext.find("|+ Japanese")
    if i < 0:
        return {}
    decode = {}
    row = None
    for line in wikitext[i:].splitlines():
        if line.startswith("|}"):
            break
        m = re.match(r"^! ([0-9A-F])-$", line.strip())
        if m:
            row = int(m.group(1), 16)
            continue
        if row is None or not line.startswith("|"):
            continue
        col = 0
        for cell in line[1:].split("||"):
            cell = cell.strip()
            span = 1
            m = re.search(r"colspan=(\d+)", cell)
            if m:
                span = int(m.group(1))
            if "|" in cell and ("style=" in cell or "colspan=" in cell):
                cell = cell.rsplit("|", 1)[-1].strip()
            m = re.match(r"\{\{tt\|([^|}]*)", cell)
            if m:
                cell = m.group(1)
            m = re.match(r"\{\{j\|([^}]*)\}\}", cell)
            if m:
                cell = m.group(1)
            m = re.match(r"\[\[File:[^|]*\|([^|\]]*)", cell)
            if m:
                cell = m.group(1)
            cell = cell.strip("' ")
            if cell and not cell.startswith("{") and col < 16:
                decode.setdefault((row * 16 + col,),
                                  tuple(ord(c) for c in cell))
            col += span
    return decode


def parse_game_font_tables() -> list[dict]:
    out = []
    gdir = SOURCES / "game-pokemon"
    for fname, eid, name, stop in [
        ("pokemon-gen1-en-charmap.asm", "game:pokemon-gen1-en",
         "Pokémon Generation I (English)", "; Japanese kana"),
        ("pokemon-gen2-en-charmap.asm", "game:pokemon-gen2-en",
         "Pokémon Generation II (English)", "; Japanese control"),
    ]:
        p = gdir / fname
        if p.exists():
            spec = _game_spec(eid, name, "pret-pokemon-charmaps",
                              p.relative_to(ROOT).as_posix(),
                              _pret_asm_decode(
                                  p.read_text(encoding="utf-8"), stop))
            if spec:
                out.append(spec)
    for fname, eid, name in [
        ("pokemon-gen3-firered-charmap.txt", "game:pokemon-gen3-firered",
         "Pokémon FireRed/LeafGreen (Gen III Latin)"),
        ("pokemon-gen3-emerald-charmap.txt", "game:pokemon-gen3-emerald",
         "Pokémon Emerald (Gen III Latin)"),
    ]:
        p = gdir / fname
        if p.exists():
            text = p.read_text(encoding="utf-8")
            spec = _game_spec(eid, name, "pret-pokemon-charmaps",
                              p.relative_to(ROOT).as_posix(),
                              _pret_gen3_decode(text, japanese=False))
            if spec:
                out.append(spec)
            spec = _game_spec(eid + "-ja", name.replace("Latin", "Japanese"),
                              "pret-pokemon-charmaps",
                              p.relative_to(ROOT).as_posix(),
                              _pret_gen3_decode(text, japanese=True))
            if spec:
                out.append(spec)
    # Gen I/II Japanese maps from Bulbapedia wikitext (pinned revids).
    for fname, eid, name in [
        ("bulbapedia-gen1.json", "game:pokemon-gen1-ja",
         "Pokémon Generation I (Japanese)"),
        ("bulbapedia-gen2.json", "game:pokemon-gen2-ja",
         "Pokémon Generation II (Japanese)"),
    ]:
        p = SOURCES / "game-pokemon-ja" / fname
        if p.exists():
            spec = _game_spec(eid, name, "bulbapedia-pokemon-ja",
                              p.relative_to(ROOT).as_posix(),
                              _bulbapedia_japanese_decode(
                                  p.read_text(encoding="utf-8")))
            if spec:
                out.append(spec)
    # EarthBound (USA) / MOTHER2 (JP) from ebsrc charsets.yaml
    # (actual font tables; CoilSnake name text is ASCII + 0x30 but
    # punctuation order in the font differs).
    p = SOURCES / "game-earthbound/charsets.yaml"
    if p.exists():
        sections = _ebsrc_charsets(p.read_text(encoding="utf-8"))
        for key, eid, name in [
            ("earthbound", "game:earthbound-us", "EarthBound (USA)"),
            ("mother2", "game:mother2-jp", "MOTHER2 (Japanese)"),
        ]:
            if key in sections:
                spec = _game_spec(eid, name, "ebsrc-earthbound-mother2",
                                  p.relative_to(ROOT).as_posix(),
                                  sections[key])
                if spec:
                    out.append(spec)
    # Final Fantasy VI dialog tables (EN: dialog + DTE pairs;
    # JP: kana + 2-byte kanji 0x1C00-0x1FFF).
    ff6 = SOURCES / "game-ff6"
    if ff6.exists():
        en = {}
        for fname in ("dialog_en.json", "dte.json"):
            en.update(_ff6_table(ff6 / fname))
        spec = _game_spec("game:ff6-en", "Final Fantasy VI (English dialog)",
                          "ff6-char-tables",
                          (ff6 / "dialog_en.json").relative_to(ROOT).as_posix(),
                          en)
        if spec:
            out.append(spec)
        jp = {}
        for fname in ("kana.json", "kanji.json"):
            jp.update(_ff6_table(ff6 / fname))
        spec = _game_spec("game:ff6-jp", "Final Fantasy VI (Japanese dialog)",
                          "ff6-char-tables",
                          (ff6 / "kana.json").relative_to(ROOT).as_posix(), jp)
        if spec:
            out.append(spec)
    return out


def _ebsrc_charsets(text):
    """charsets.yaml sections: `characters:` maps char -> 0xNN.
    Parsed line-wise (no YAML dependency); quoted keys unquoted."""
    sections = {}
    current = None
    in_chars = False
    for line in text.splitlines():
        m = re.match(r"^(\w+):\s*$", line)
        if m:
            current = m.group(1)
            sections.setdefault(current, {})
            in_chars = False
            continue
        if re.match(r"^\s+characters:", line):
            in_chars = True
            continue
        if in_chars and current:
            m = re.match(r"^\s+(.+?):\s*0x([0-9A-Fa-f]+)\s*$", line)
            if not m:
                continue
            key = m.group(1).strip()
            if len(key) >= 2 and key[0] == key[-1] and key[0] in "'\"":
                key = key[1:-1].replace("''", "'")
            if key:
                sections[current].setdefault(
                    (int(m.group(2), 16),), tuple(ord(c) for c in key))
    return {k: v for k, v in sections.items() if v}


def _ff6_table(path):
    if not path.exists():
        return {}
    decode = {}
    for code, val in json.loads(path.read_text(encoding="utf-8")).items():
        if isinstance(val, list):
            val = val[0] if val else ""
        if not val or (val.startswith("{") and val.endswith("}")):
            continue
        v = int(code, 16)
        bs = (v,) if v <= 0xFF else (v >> 8, v & 0xFF)
        decode.setdefault(bs, tuple(ord(c) for c in val))
    return decode


def parse_braille_ascii() -> list[dict]:
    """liblouis display tables: `display <char> <dots>` where the char
    is the byte in the braille-ASCII stream and dots 1-8 map to
    U+2800 + sum(1 << (dot-1)).  Only tables whose left side is a
    single byte (ASCII or \\x00XX <= 0xFF) are registered; es/nl/ru
    display tables key on Unicode text characters instead and are
    not byte encodings."""
    out = []
    bdir = SOURCES / "braille"
    for fname, eid, name in [
        ("en-us-brf.dis", "braille:north-american-ascii",
         "Braille ASCII (North American, BRF)"),
        ("de-eurobrl6.dis", "braille:eurobraille-de",
         "Eurobraille (German 6-dot)"),
        ("de-eurobrl6u.dis", "braille:eurobraille-de-upshifted",
         "Eurobraille (German 6-dot, upshifted)"),
        ("text_nabcc.dis", "braille:nabcc",
         "North American Braille Computer Code (8-dot)"),
    ]:
        p = bdir / fname
        if not p.exists():
            continue
        decode = {}
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
            m = re.match(r"^display\s+(\S+)\s+([0-8a-f]+)\s*(?:#.*)?$", line)
            if not m:
                continue
            tok, dots = m.groups()
            if tok == r"\s":
                byte = 0x20
            elif tok == r"\\":
                byte = 0x5C
            elif tok.startswith(r"\x"):
                byte = int(tok[2:], 16)
                if byte > 0xFF:
                    continue
            elif len(tok) == 1 and ord(tok) <= 0xFF:
                byte = ord(tok)
            else:
                continue
            if not all(c in "12345678" for c in dots) and dots != "0":
                continue  # liblouis virtual dots (9, a-f) are not cells
            bits = 0 if dots == "0" else sum(1 << (int(c) - 1) for c in dots)
            decode.setdefault((byte,), (0x2800 + bits,))
        spec = _spec_from_decode(eid, name, "liblouis-braille",
                                 p.relative_to(ROOT).as_posix(), decode)
        if spec:
            out.append(spec)
    return out


def parse_carrier_emoji_extension() -> list[dict]:
    """WILLCOM/AirEDGE pictograms (Encode-JP-Mobile UCM, Shift_JIS
    bytes <-> PUA).  e-mobile/e-access, Disney Mobile, Astel dot-i
    and Openwave have no machine-readable code table found; see
    THIRD_PARTY_NOTICES.md.  ITA2/Baudot and Wingdings/Webdings are
    already registered via KreativeKorp (kreative:x-ita2*,
    kreative:x-ms-wingdings*, kreative:x-ms-webdings)."""
    p = SOURCES / "emoji/x-sjis-airh-raw.ucm"
    if not p.exists():
        return []
    spec = parse_ucm_file(p)
    if spec is None:
        return []
    spec["id"] = "emoji:willcom-airedge-shift_jis"
    spec["name"] = "WILLCOM/AirEDGE Shift_JIS pictograms (PUA)"
    spec["source"] = "encode-jp-mobile-airh"
    return [spec]


def parse_x68000() -> list[dict]:
    """X68000 ANK (halfwidth) + kanji table from stdkmd.net/charcode
    (XEiJ CGROM generation table; blank codes are supplemented with
    Shift_JIS-2004, so this is not a pure hardware ROM table).
    ANK cells: title="U+XXXX ..." with the byte in the sjis span;
    kanji cells carry 面区点 / JIS / SJIS / UTF-16 lines."""
    p = SOURCES / "x68000/stdkmd-charcode.html"
    if not p.exists():
        return []
    text = p.read_text(encoding="utf-8", errors="replace")
    decode = {}
    ank = text.split('id="halfwidth"', 1)[-1].split('id="quartersquare"', 1)[0]
    for cp_hex, byte_hex in re.findall(
            r'<td[^>]*title="U\+([0-9A-Fa-f]{4,6})[^"]*">'
            r'<span class="sjis">([0-9A-Fa-f]{2})<br>', ank):
        decode.setdefault((int(byte_hex, 16),), (int(cp_hex, 16),))
    kanji = text.split('id="kanji81"', 1)[-1]
    for sjis_hex, cp_hex in re.findall(
            r'<span class="sjis">\d+-\d+-\d+<br>[^<]*<br>'
            r'([0-9A-Fa-f]{4})<br>([0-9A-Fa-f]{4,6})<br>', kanji):
        v = int(sjis_hex, 16)
        decode.setdefault((v >> 8, v & 0xFF), (int(cp_hex, 16),))
    spec = _spec_from_decode(
        "x68000:ank-kanji",
        "X68000 ANK + kanji (stdkmd/XEiJ table, SJIS-2004 supplemented)",
        "stdkmd-x68000-charcode", p.relative_to(ROOT).as_posix(), decode)
    return [spec] if spec else []


# --------------------------------------------------------------------------
# OpenJDK charsets (probed) / Microsoft official code page tables
# (added 2026-12-31)
# --------------------------------------------------------------------------

def iter_openjdk_probed():
    return _iter_probed_json(SOURCES / "openjdk-probed", "openjdk")


def parse_openjdk_probed() -> list[dict]:
    """OpenJDK (Temurin 25.0.5.1+2) charset tables, probed both ways.

    Tables are generated by scripts/probe_openjdk.py (extracts the
    pinned JDK tarball and runs scripts/openjdk_probe.java) into
    .sources/openjdk-probed/<stem>.json, mirroring
    parse_ruby_probed().  152 of 173 charsets; algorithmic UTF/CESU-8,
    stateful ISO-2022 and the JISAutoDetect detector are excluded in
    openjdk_probe.java with reasons.  Mixed SBCS/DBCS EBCDIC charsets
    (x-IBM930 family) are stored unwrapped with
    uconv_class EBCDIC_STATEFUL, matching the ICU UCM representation.
    Returns [] if probing has not been run.
    """
    return list(iter_openjdk_probed())


# Microsoft "Windows Supported Code Page Data Files.zip" (2009, via
# the Sorting Weight Tables download, id=10921): 111 CodpageFiles/
# <cp>.txt tables with MBTABLE (byte -> Unicode), DBCSTABLE sections
# per lead byte, and WCTABLE (Unicode -> byte, including best-fit
# encode-only entries).  No license is stated for the zip; it is
# fetched into .sources/ by fetch_sources.py and only the mapping
# facts are extracted here, with attribution (see
# THIRD_PARTY_NOTICES.md).  "Undefined -> Control/EUDC" decode entries
# appear in both tables, so they roundtrip (|0), matching Windows
# MultiByteToWideChar/WideCharToMultiByte behaviour.
# The EBCDIC code pages in the MS list (37, 500, 870, 875, 1026,
# 1047, 1140-1149, 20273-21025 series) are exactly the EBCDIC set
# already enumerated for .NET; 20261 T.61, 20269 ISO-6937, 20866
# KOI8-R, 21866 KOI8-U and 21027 Ext Alpha Lowercase are not EBCDIC.
_MICROSOFT_EBCDIC_CPS = _DOTNET_EBCDIC_CPS


def parse_microsoft_codepages() -> list[dict]:
    """Microsoft official code page tables (111 tables).

    Reads .sources/microsoft/windows-supported-code-page-data-files.zip
    as fetched by fetch_sources.py; returns [] if not fetched.
    """
    import zipfile

    zpath = (SOURCES / "microsoft"
             / "windows-supported-code-page-data-files.zip")
    if not zpath.exists():
        return []
    out = []
    with zipfile.ZipFile(zpath) as z:
        for member in sorted(z.namelist()):
            if not member.endswith(".txt"):
                continue
            text = z.read(member).decode("utf-8", errors="replace")
            cp = None
            name = None
            decode: dict = {}
            encode: dict = {}
            section = None
            lead = None
            for line in text.splitlines():
                s = line.strip()
                m = re.match(r"CODEPAGE\s+(\d+)\s*;(.*)", s)
                if m:
                    cp = int(m.group(1))
                    name = m.group(2).strip()
                    continue
                m = re.match(r"(MBTABLE|WCTABLE|DBCSTABLE|DBCSRANGE)\b", s)
                if m:
                    section = m.group(1)
                    if section == "DBCSTABLE":
                        lm = re.search(r"LeadByte\s*=\s*0x([0-9a-fA-F]+)", s)
                        lead = int(lm.group(1), 16) if lm else None
                    continue
                m = re.match(r"0x([0-9a-fA-F]+)\s+0x([0-9a-fA-F]+)", s)
                if not m or section is None:
                    continue
                a, b = int(m.group(1), 16), int(m.group(2), 16)
                if section == "MBTABLE":
                    decode[(a,)] = (b,)
                elif section == "DBCSTABLE" and lead is not None:
                    decode[(lead, a)] = (b,)
                elif section == "WCTABLE":
                    word = (b,) if b < 0x100 else (b >> 8, b & 0xFF)
                    encode[(a,)] = word
            if cp is None or not decode:
                continue
            mappings = _dotnet_mappings_from_maps(decode, encode)
            max_len = max(len(m[0]) for m in mappings)
            out.append({
                "id": f"microsoft:cp{cp}",
                "name": f"cp{cp} ({name})" if name else f"cp{cp}",
                "source": "microsoft-codepages",
                "source_file": zpath.relative_to(ROOT).as_posix()
                               + f"!{member}",
                "uconv_class": "SBCS" if max_len == 1 else "MBCS",
                "charset_family": ("EBCDIC"
                                   if cp in _MICROSOFT_EBCDIC_CPS
                                   else "ASCII"),
                "mb_cur_min": 1,
                "mb_cur_max": max_len,
                "subchar": None,
                "states": [],
                "mappings": mappings,
            })
    out.sort(key=lambda s: int(s["id"].split("cp")[1]))
    return out


# ---------------------------------------------------------------------------
# 15. GNU Emacs charsets, MariaDB/MySQL charsets, PostgreSQL encodings
# ---------------------------------------------------------------------------
# Exclusions (model mismatch, not missing data):
#  * Emacs GB180304.map: the 4-byte range part of the composite
#    gb18030 charset (50,401,486 code points by range expansion);
#    the full GB18030 encoding is already collected from WHATWG /
#    libiconv / PostgreSQL / MySQL.  Emacs charsets defined only by
#    an internal code-offset into Emacs' private character space
#    (arabic-1/2-column, indian-glyph/1/2-column, tibetan-1-column,
#    CDAC/AKRUTI glyph subsets, eight-bit-*) have no Unicode mapping
#    in Emacs and are not byte<->Unicode tables; they are listed in
#    EMACS_INTERNAL_EXCLUDED.  Coding systems (iso-2022-*, compound
#    text, emacs-mule) are stateful composites of these charsets.
#  * MariaDB/MySQL utf8mb3, utf8mb4, utf16, utf16le, utf32, ucs2 are
#    algorithmic UTF encodings (already collected as std:utf-*);
#    binary is the identity byte charset.  Collations do not change
#    the charset table and are not separate specs.
#  * PostgreSQL SQL_ASCII performs no conversion, UTF8 is std:utf-8,
#    and MULE_INTERNAL is a composite internal encoding (leading
#    byte identifies a constituent charset; several constituent
#    charsets are not supported by PostgreSQL itself), so none of
#    the three is a single byte<->Unicode table.

EMACS_INTERNAL_EXCLUDED = [
    "arabic-1-column", "arabic-2-column", "indian-glyph",
    "indian-1-column", "indian-2-column", "tibetan-1-column",
    "eight-bit", "eight-bit-control", "eight-bit-graphic",
    "control-1", "emacs", "unicode", "unicode-bmp", "unicode-smp",
    "unicode-sip", "unicode-ssp", "gb18030-4-byte-bmp (GB180304.map)",
]

# Emacs charsets with a Unicode mapping derivable from mule-conf.el
# but no .map file: (name, decode dict builder key).  Subsets of
# JISX0201 and offset-into-Unicode charsets.
def _emacs_extra_specs(charsets_dir: Path) -> list[dict]:
    out = []
    jisx0201 = _emacs_map_decode(charsets_dir / "JISX0201.map")
    extras = {}
    # latin-jisx0201: GL part 0x21-0x7E of JISX0201 (subset offset 0)
    extras["latin-jisx0201"] = {bs: cps for bs, cps in jisx0201.items()
                                if 0x21 <= bs[0] <= 0x7E}
    # katakana-jisx0201: GR part 0xA1-0xFE, as GL bytes 0x21-0x7E
    extras["katakana-jisx0201"] = {(bs[0] - 0x80,): cps
                                   for bs, cps in jisx0201.items()
                                   if 0xA1 <= bs[0] <= 0xFE}
    # katakana-sjis: same code points at their Shift_JIS bytes
    extras["katakana-sjis"] = {bs: cps for bs, cps in jisx0201.items()
                               if 0xA1 <= bs[0] <= 0xDF}
    # thai-tis620: code-space [32 127], code-offset #x0E00
    extras["thai-tis620"] = {(b,): (0x0E00 + b,) for b in range(32, 128)}
    # lao: code-space [33 126] mapped to U+0E81.. (mule-conf comment)
    extras["lao"] = {(b,): (0x0E81 + b - 33,) for b in range(33, 127)}
    # arabic-digit: code-space [34 57], code-offset #x0600
    extras["arabic-digit"] = {(b,): (0x0600 + b,) for b in range(34, 58)}
    # latin-iso8859-1: right-hand part, code-space [32 127] -> U+00A0..
    extras["latin-iso8859-1"] = {(b,): (0xA0 + b - 32,)
                                 for b in range(32, 128)}
    # mule-unicode subsets: 2-byte GL code-space, code-offset is the
    # first Unicode code point; index = (b1-min1)*width2 + (b2-min2)
    for name, offset, cs in [
            ("mule-unicode-0100-24ff", 0x0100, (0x20, 0x7F, 0x20, 0x7F)),
            ("mule-unicode-2500-33ff", 0x2500, (0x20, 0x7F, 0x20, 0x47)),
            ("mule-unicode-e000-ffff", 0xE000, (0x20, 0x7F, 0x20, 0x75))]:
        lo1, hi1, lo2, hi2 = cs
        width2 = hi2 - lo2 + 1
        dec = {}
        for b1 in range(lo1, hi1 + 1):
            for b2 in range(lo2, hi2 + 1):
                cp = offset + (b1 - lo1) * width2 + (b2 - lo2)
                if cp <= 0xFFFF:
                    dec[(b1, b2)] = (cp,)
        extras[name] = dec
    for name, dec in extras.items():
        spec = _spec_from_decode(f"emacs:{name}", name, "gnu-emacs",
                                 ".sources/emacs/mule-conf.el", dec)
        if spec:
            out.append(spec)
    return out


def _emacs_map_decode(path: Path) -> dict:
    entries = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.split("#")[0].strip()
        m = re.match(r"0x([0-9A-Fa-f]+)(?:-0x([0-9A-Fa-f]+))?\s+"
                     r"0x([0-9A-Fa-f]+)$", line)
        if m:
            a = int(m.group(1), 16)
            b = int(m.group(2), 16) if m.group(2) else a
            entries.append((a, b, int(m.group(3), 16)))
    if not entries:
        return {}
    width = max(1, (max(e[1] for e in entries).bit_length() + 7) // 8)
    dec = {}
    for a, b, cp in entries:
        for i in range(b - a + 1):
            if cp + i <= 0x10FFFF:
                dec[tuple((a + i).to_bytes(width, "big"))] = (cp + i,)
    return dec


def parse_emacs_charsets() -> list[dict]:
    edir = SOURCES / "emacs" / "charsets"
    if not edir.is_dir():
        return []
    out = []
    for p in sorted(edir.glob("*.map")):
        if p.stem == "GB180304":
            continue  # see exclusion note above
        dec = _emacs_map_decode(p)
        spec = _spec_from_decode(
            f"emacs:{p.stem}", p.stem, "gnu-emacs",
            p.relative_to(ROOT).as_posix(), dec)
        if spec:
            out.append(spec)
    out.extend(_emacs_extra_specs(edir))
    return out


def _c_array_values(text: str, name: str) -> list[int] | None:
    """Values of a C integer array definition `name[...] = { ... };`"""
    m = re.search(re.escape(name) + r"\s*\[[^\]]*\]\s*=\s*\{(.*?)\};",
                  text, re.S)
    if not m:
        return None
    body = re.sub(r"/\*.*?\*/", "", m.group(1), flags=re.S)
    body = re.sub(r"//[^\n]*", "", body)
    body = re.sub(r"MB2\((0[xX][0-9a-fA-F]+)\)", r"\1", body)
    return [int(x, 16) if x.lower().startswith("0x") else int(x)
            for x in re.findall(r"0[xX][0-9a-fA-F]+|\d+", body)]


# MariaDB/MySQL single-byte charsets: charset -> (file stem, array).
# latin1's table is the CP1252-like table (0x80 -> U+20AC etc.),
# which is the documented MySQL/MariaDB latin1 semantics.
_MYSQL_SBCS = {
    "armscii8": ("ctype-extra", "to_uni_armscii8_general_ci"),
    "ascii": ("ctype-extra", "to_uni_ascii_general_ci"),
    "cp1250": ("ctype-extra", "to_uni_cp1250_general_ci"),
    "cp1251": ("ctype-extra", "to_uni_cp1251_general_ci"),
    "cp1256": ("ctype-extra", "to_uni_cp1256_general_ci"),
    "cp1257": ("ctype-extra", "to_uni_cp1257_general_ci"),
    "cp850": ("ctype-extra", "to_uni_cp850_general_ci"),
    "cp852": ("ctype-extra", "to_uni_cp852_general_ci"),
    "cp866": ("ctype-extra", "to_uni_cp866_general_ci"),
    "dec8": ("ctype-extra", "to_uni_dec8_swedish_ci"),
    "geostd8": ("ctype-extra", "to_uni_geostd8_general_ci"),
    "greek": ("ctype-extra", "to_uni_greek_general_ci"),
    "hebrew": ("ctype-extra", "to_uni_hebrew_general_ci"),
    "hp8": ("ctype-extra", "to_uni_hp8_english_ci"),
    "keybcs2": ("ctype-extra", "to_uni_keybcs2_general_ci"),
    "koi8r": ("ctype-extra", "to_uni_koi8r_general_ci"),
    "koi8u": ("ctype-extra", "to_uni_koi8u_general_ci"),
    "latin1": ("ctype-latin1", "cs_to_uni"),
    "latin2": ("ctype-extra", "to_uni_latin2_general_ci"),
    "latin5": ("ctype-extra", "to_uni_latin5_turkish_ci"),
    "latin7": ("ctype-extra", "to_uni_latin7_general_ci"),
    "macce": ("ctype-extra", "to_uni_macce_general_ci"),
    "macroman": ("ctype-extra", "to_uni_macroman_general_ci"),
    "swe7": ("ctype-extra", "to_uni_swe7_swedish_ci"),
    "tis620": ("ctype-tis620", "cs_to_uni"),
}

# MariaDB/MySQL multibyte charsets decoded by a range-indexed table
# func_<x>_uni_onechar: charset -> file stem.  Ranges are read from
# the function body so the parser follows the pinned source.
_MYSQL_MBCS_RANGE = {
    "big5": "ctype-big5",
    "euckr": "ctype-euc_kr",
    "gb2312": "ctype-gb2312",
    "gbk": "ctype-gbk",
}


def _mysql_mbcs_range_decode(text: str) -> dict:
    dec = {(b,): (b,) for b in range(0x80)}
    fm = re.search(r"func_\w+_uni_onechar\(int code\)\s*\{(.*?)\n\}",
                   text, re.S)
    body = fm.group(1) if fm else ""
    for m in re.finditer(
            r"if\s*\(\s*\(code\s*>=\s*0x([0-9A-Fa-f]+)\)\s*&&\s*"
            r"\(code\s*<=\s*0x([0-9A-Fa-f]+)\)\)\s*"
            r"return\s*\((\w+)\[code\s*-\s*0x([0-9A-Fa-f]+)\]\)",
            body):
        lo, hi = int(m.group(1), 16), int(m.group(2), 16)
        base = int(m.group(4), 16)
        table = _c_array_values(text, m.group(3))
        if table is None:
            continue
        for code in range(lo, hi + 1):
            idx = code - base
            if 0 <= idx < len(table) and table[idx]:
                dec[(code >> 8, code & 0xFF)] = (table[idx],)
    return dec


def _mysql_japanese_decode(text: str, kind: str) -> tuple[dict, dict]:
    """sjis/cp932 (65536-entry tables) and ujis/eucjpms (JIS X 0208 +
    JIS X 0212 tables, SS2 halfwidth katakana).  Returns
    (decode, encode) following my_mb_wc_*/my_wc_mb_* in the source."""
    dec = {(b,): (b,) for b in range(0x80)}
    enc = {(b,): (b,) for b in range(0x80)}
    if kind in ("sjis", "cp932"):
        to_uni = _c_array_values(text, f"{kind}_to_unicode")
        to_code = _c_array_values(text, f"unicode_to_{kind}")
        for b in range(0xA1, 0xE0):  # halfwidth katakana, 1 byte
            if to_uni and to_uni[b]:
                dec[(b,)] = (to_uni[b],)
        for code in range(0x10000):
            if to_uni and to_uni[code] and code >= 0x100:
                dec[(code >> 8, code & 0xFF)] = (to_uni[code],)
        if to_code:
            for cp, code in enumerate(to_code):
                if not code or cp < 0x80:
                    continue
                enc[(cp,)] = ((code,) if code < 0x100
                              else (code >> 8, code & 0xFF))
        return dec, enc
    # ujis / eucjpms
    suffix = "eucjp" if kind == "ujis" else "eucjpms"
    t208 = _c_array_values(text, f"jisx0208_{suffix}_to_unicode")
    t212 = _c_array_values(text, f"jisx0212_{suffix}_to_unicode")
    e208 = _c_array_values(text, f"unicode_to_jisx0208_{suffix}")
    e212 = _c_array_values(text, f"unicode_to_jisx0212_{suffix}")
    for code in range(0x10000):
        hi, lo = code >> 8, code & 0xFF
        if t208 and t208[code] and 0xA1 <= hi <= 0xFE and 0xA1 <= lo <= 0xFE:
            dec[(hi, lo)] = (t208[code],)
        if t212 and t212[code] and 0xA1 <= hi <= 0xFE and 0xA1 <= lo <= 0xFE:
            dec[(0x8F, hi, lo)] = (t212[code],)
    for b in range(0xA1, 0xE0):
        dec[(0x8E, b)] = (0xFEC0 + b,)
    # Encode priority in my_wc_mb_*: JIS X 0208, then 0212, then SS2.
    if e212:
        for cp, code in enumerate(e212):
            if code and cp >= 0x80:
                enc[(cp,)] = (0x8F, code >> 8, code & 0xFF)
    for cp in range(0xFF61, 0xFFA0):
        enc[(cp,)] = (0x8E, cp - 0xFEC0)
    if e208:
        for cp, code in enumerate(e208):
            if code and cp >= 0x80:
                enc[(cp,)] = (code >> 8, code & 0xFF)
    return dec, enc


def _mysql_gb18030_decode(text: str) -> dict:
    """MySQL gb18030 (ctype-gb18030.cc my_mb_wc_gb18030).  The
    4-byte gap ranges decode to '?' in MySQL; those are replacement
    behaviour, not mappings, and are omitted here."""
    dec = {(b,): (b,) for b in range(0x80)}
    tab2 = _c_array_values(text, "tab_gb18030_2_uni") or []
    for hi in range(0x81, 0xFF):
        for lo in list(range(0x40, 0x7F)) + list(range(0x80, 0xFF)):
            idx = (hi - 0x81) * 192 + (lo - 0x40)
            if idx < len(tab2) and tab2[idx]:
                dec[(hi, lo)] = (tab2[idx],)
    tab4 = _c_array_values(text, "tab_gb18030_4_uni") or []

    def cp_of(idx: int) -> int | None:
        if idx < 0x334:
            return tab4[idx]
        if idx <= 0x1D20:
            return idx + 0x11E
        if idx < 0x2403:
            return tab4[idx - 6637]
        if idx <= 0x2C40:
            return idx + 0x240
        if idx < 0x4A63:
            return tab4[idx - 6637 - 2110]
        if idx <= 0x82BC:
            return idx + 0x5543
        if idx < 0x830E:
            return tab4[idx - 6637 - 2110 - 14426]
        if idx <= 0x93D4:
            return idx + 0x6557
        if idx < 0x94BE:
            return tab4[idx - 6637 - 2110 - 14426 - 4295]
        if idx <= 0x98C3:
            return idx + 0x656C
        if idx <= 0x99FB:
            return tab4[idx - 6637 - 2110 - 14426 - 4295 - 1030]
        if 0x2E248 <= idx <= 0x12E247:
            return idx - 0x1E248
        return None  # gap range: MySQL returns '?'

    for idx in range(0x183990):
        cp = cp_of(idx)
        if cp is None:
            continue
        d = idx
        b4 = d % 10 + 0x30; d //= 10
        b3 = d % 126 + 0x81; d //= 126
        b2 = d % 10 + 0x30
        b1 = d // 10 + 0x81
        dec[(b1, b2, b3, b4)] = (cp,)
    return dec


def _parse_mysql_family(dirname: str, source: str, ext: str) -> list[dict]:
    ddir = SOURCES / dirname
    if not ddir.is_dir():
        return []
    texts = {}
    def text_of(stem: str) -> str:
        if stem not in texts:
            p = ddir / f"{stem}.{ext}"
            texts[stem] = p.read_text(encoding="utf-8",
                                      errors="replace") if p.is_file() else ""
        return texts[stem]
    out = []
    for cs, (stem, array) in sorted(_MYSQL_SBCS.items()):
        table = _c_array_values(text_of(stem), array)
        if not table or len(table) < 256:
            continue
        dec = {(b,): (table[b],) for b in range(256)
               if table[b] or b == 0}
        spec = _spec_from_decode(f"{dirname}:{cs}", cs, source,
                                 f".sources/{dirname}/{stem}.{ext}", dec)
        if spec:
            out.append(spec)
    for cs, stem in sorted(_MYSQL_MBCS_RANGE.items()):
        dec = _mysql_mbcs_range_decode(text_of(stem))
        spec = _spec_from_decode(f"{dirname}:{cs}", cs, source,
                                 f".sources/{dirname}/{stem}.{ext}", dec)
        if spec:
            out.append(spec)
    for cs, stem in [("sjis", "ctype-sjis"), ("cp932", "ctype-cp932"),
                     ("ujis", "ctype-ujis"), ("eucjpms", "ctype-eucjpms")]:
        dec, enc = _mysql_japanese_decode(text_of(stem), cs)
        mappings = _dotnet_mappings_from_maps(dec, enc)
        out.append({
            "id": f"{dirname}:{cs}", "name": cs, "source": source,
            "source_file": f".sources/{dirname}/{stem}.{ext}",
            "uconv_class": "MBCS", "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": max(len(m[0]) for m in mappings),
            "subchar": None, "states": [], "mappings": mappings,
        })
    if dirname == "mysql":
        dec = _mysql_gb18030_decode(text_of("ctype-gb18030"))
        spec = _spec_from_decode("mysql:gb18030", "gb18030", source,
                                 ".sources/mysql/ctype-gb18030.cc", dec)
        if spec:
            out.append(spec)
    return out


def parse_mariadb_charsets() -> list[dict]:
    return _parse_mysql_family("mariadb", "mariadb", "c")


def parse_mysql_charsets() -> list[dict]:
    return _parse_mysql_family("mysql", "mysql", "cc")


def _pg_radix_tree(text: str) -> dict:
    """Walk a PostgreSQL pg_mb_radix_tree .map file; returns
    {input byte tuple: packed output value}."""
    m = re.search(r"pg_mb_radix_tree\s+\w+\s*=\s*\{(.*?)\};", text, re.S)
    if not m:
        return {}
    body = re.sub(r"/\*.*?\*/", "", m.group(1), flags=re.S)
    entries = [e.strip() for e in body.split(",") if e.strip()]
    nums = [int(e, 16) if e.lower().startswith("0x") else int(e)
            for e in entries[2:]]
    if len(nums) != 24:
        return {}
    groups = []
    i = 0
    for ln in (1, 2, 3, 4):
        groups.append((nums[i], [(nums[i + 1 + 2 * j], nums[i + 2 + 2 * j])
                                  for j in range(ln)]))
        i += 1 + 2 * ln
    tm = re.search(r"tree_table\[\d+\]\s*=\s*\{(.*?)\};", text, re.S)
    if not tm:
        return {}
    table = [int(x, 16) for x in re.findall(
        r"0x[0-9a-fA-F]+",
        re.sub(r"/\*.*?\*/", "", tm.group(1), flags=re.S))]
    out = {}

    def walk(root, bounds, prefix):
        lo, hi = bounds[0]
        for b in range(lo, hi + 1):
            v = table[root + (b - lo)]
            if not v:
                continue
            if len(bounds) == 1:
                out[prefix + (b,)] = v
            else:
                walk(v, bounds[1:], prefix + (b,))

    for root, bounds in groups:
        if root:
            walk(root, bounds, ())
    return out


def _pg_packed_bytes(v: int) -> tuple:
    return tuple(v.to_bytes((v.bit_length() + 7) // 8, "big"))


def _pg_packed_cps(v: int) -> tuple:
    return tuple(ord(c) for c in bytes(_pg_packed_bytes(v)).decode("utf-8"))


# PostgreSQL encoding name -> .map stem (pg_wchar.h pg_enc order).
_PG_ENCODINGS = {
    "EUC_JP": "euc_jp", "EUC_CN": "euc_cn", "EUC_KR": "euc_kr",
    "EUC_TW": "euc_tw", "EUC_JIS_2004": "euc_jis_2004",
    "LATIN2": "iso8859_2", "LATIN3": "iso8859_3", "LATIN4": "iso8859_4",
    "LATIN5": "iso8859_9", "LATIN6": "iso8859_10", "LATIN7": "iso8859_13",
    "LATIN8": "iso8859_14", "LATIN9": "iso8859_15", "LATIN10": "iso8859_16",
    "WIN1256": "win1256", "WIN1258": "win1258", "WIN866": "win866",
    "WIN874": "win874", "KOI8R": "koi8r", "WIN1251": "win1251",
    "WIN1252": "win1252", "ISO_8859_5": "iso8859_5",
    "ISO_8859_6": "iso8859_6", "ISO_8859_7": "iso8859_7",
    "ISO_8859_8": "iso8859_8", "WIN1250": "win1250",
    "WIN1253": "win1253", "WIN1254": "win1254", "WIN1255": "win1255",
    "WIN1257": "win1257", "KOI8U": "koi8u",
    "SJIS": "sjis", "BIG5": "big5", "GBK": "gbk", "UHC": "uhc",
    "GB18030": "gb18030", "JOHAB": "johab",
    "SHIFT_JIS_2004": "shift_jis_2004",
}


def parse_postgresql_encodings() -> list[dict]:
    pdir = SOURCES / "postgresql"
    if not pdir.is_dir():
        return []
    out = []
    # LATIN1: identity byte<->U+0000..U+00FF (utf8_and_iso8859_1.c)
    dec = {(b,): (b,) for b in range(256)}
    spec = _spec_from_decode("postgresql:LATIN1", "LATIN1", "postgresql",
                             ".sources/postgresql/pg_wchar.h", dec)
    if spec:
        out.append(spec)
    for name, stem in _PG_ENCODINGS.items():
        to_utf8 = pdir / f"{stem}_to_utf8.map"
        from_utf8 = pdir / f"utf8_to_{stem}.map"
        if not to_utf8.is_file() or not from_utf8.is_file():
            continue
        dec = {(b,): (b,) for b in range(0x80)}  # ASCII pass-through
        enc = {(b,): (b,) for b in range(0x80)}
        for bs, v in _pg_radix_tree(to_utf8.read_text(
                encoding="utf-8", errors="replace")).items():
            dec[bs] = _pg_packed_cps(v)
        for bs, v in _pg_radix_tree(from_utf8.read_text(
                encoding="utf-8", errors="replace")).items():
            cps = tuple(ord(c) for c in bytes(bs).decode("utf-8"))
            enc[cps] = _pg_packed_bytes(v)
        # Combined-character maps (EUC-JIS-2004 / SHIFT-JIS-2004):
        # local code <-> two Unicode code points.
        text = to_utf8.read_text(encoding="utf-8", errors="replace")
        for m in re.finditer(r"\{(0x[0-9a-fA-F]+),\s*(0x[0-9a-fA-F]+),"
                             r"\s*(0x[0-9a-fA-F]+)\}", text):
            code = int(m.group(1), 16)
            bs = _pg_packed_bytes(code)
            cps = (_pg_packed_cps(int(m.group(2), 16))
                   + _pg_packed_cps(int(m.group(3), 16)))
            dec[bs] = cps
            enc[cps] = bs
        if name == "GB18030":
            # 4-byte ranges are algorithmic in PostgreSQL
            # (conv_18030_to_utf8 / conv_utf8_to_18030 in
            # utf8_and_gb18030.c); expand them like other tables.
            def _lin(code):
                return (((code >> 24) * 12600 + ((code >> 16) & 0xFF) * 1260
                         + ((code >> 8) & 0xFF) * 10 + (code & 0xFF))
                        - (0x81 * 12600 + 0x30 * 1260 + 0x81 * 10 + 0x30))
            def _unlin(lin):
                return (0x81 + lin // 12600, 0x30 + (lin // 1260) % 10,
                        0x81 + (lin // 10) % 126, 0x30 + lin % 10)
            for minuni, mincode, maxcode in [
                    (0x0452, 0x8130D330, 0x8136A531),
                    (0x2643, 0x8137A839, 0x8138FD38),
                    (0x361B, 0x8230A633, 0x8230F237),
                    (0x3CE1, 0x8231D438, 0x8232AF32),
                    (0x4160, 0x8232C937, 0x8232F837),
                    (0x44D7, 0x8233A339, 0x8233C931),
                    (0x478E, 0x8233E838, 0x82349638),
                    (0x49B8, 0x8234A131, 0x8234E733),
                    (0x9FA6, 0x82358F33, 0x8336C738),
                    (0xE865, 0x8336D030, 0x84308534),
                    (0xFA2A, 0x84309C38, 0x84318537),
                    (0xFFE6, 0x8431A234, 0x8431A439),
                    (0x10000, 0x90308130, 0xE3329A35)]:
                base = _lin(mincode)
                for i in range(_lin(maxcode) - base + 1):
                    bs = _unlin(base + i)
                    dec.setdefault(bs, (minuni + i,))
                    enc.setdefault((minuni + i,), bs)
        mappings = _dotnet_mappings_from_maps(dec, enc)
        max_len = max(len(m[0]) for m in mappings)
        out.append({
            "id": f"postgresql:{name}", "name": name,
            "source": "postgresql",
            "source_file": f".sources/postgresql/{stem}_to_utf8.map",
            "uconv_class": "SBCS" if max_len == 1 else "MBCS",
            "charset_family": "ASCII",
            "mb_cur_min": 1, "mb_cur_max": max_len,
            "subchar": None, "states": [], "mappings": mappings,
        })
    return out

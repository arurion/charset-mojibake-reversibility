#!/usr/bin/env python3
"""
Unified parser for all collected charset specifications:
1. unicode-org/icu-data (.ucm)
2. Unicode Consortium MAPPINGS (.TXT, bestfit*.txt, GSM0338.TXT)
3. Linux glibc charmaps (/usr/share/i18n/charmaps/*.gz)
4. GNU libiconv (.sources/libiconv/lib/*.h)
5. SheetJS js-codepage (.sources/js-codepage-dump.json)
6. WHATWG Encoding Standard (.sources/whatwg/)
7. Python 3.11 built-in encodings
8. Japanese & mainframe encodings (JIS X 0213, CP50220/50221/50222, ARIB STD-B24,
   DoCoMo/KDDI/SoftBank Emoji SJIS, Fujitsu JEF, Hitachi KEIS, NEC JIPS)
"""

import codecs
import encodings
import gzip
import json
import pkgutil
import re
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
        "source_file": str(path.relative_to(ROOT)),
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
        text = gzip.open(path, "rt", encoding="utf-8", errors="replace").read()
    except Exception:
        return None
    name = path.name[:-3]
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
    rel = str(path.relative_to(SOURCES / "unicode-mappings"))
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
            "source_file": str(path.relative_to(ROOT)),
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
        "source_file": str(path.relative_to(ROOT)),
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
            "source_file": str(hfile.relative_to(ROOT)),
            "uconv_class": "SBCS",
            "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 1,
            "subchar": None,
            "states": [],
            "mappings": mappings,
        })
    return out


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
            "source_file": f"python3.11/encodings/{mod}.py",
            "uconv_class": "SBCS",
            "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 1,
            "subchar": None,
            "states": [],
            "mappings": mappings,
        })
    return out


def parse_whatwg() -> list[dict]:
    wdir = SOURCES / "whatwg"
    if not wdir.exists():
        return []
    out = []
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
        out.append({
            "id": f"whatwg:{slug}",
            "name": cname,
            "source": "whatwg",
            "source_file": str(p.relative_to(ROOT)),
            "uconv_class": "SBCS",
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 1,
            "subchar": None,
            "states": [],
            "mappings": mappings,
        })

    out.append({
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
    })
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
                    "source_file": str(p.relative_to(ROOT)),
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
                "source_file": str(ep.relative_to(ROOT)),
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
                    "source_file": str(jp.relative_to(ROOT)),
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
            "source_file": str(ap.relative_to(ROOT)),
            "uconv_class": "ISO2022_ARIB",
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 3,
            "subchar": None,
            "states": ["G0/G1/G2/G3 stateful invocation (ESC/LS/SS2/SS3)"],
            "mappings": mappings,
        })

    return out

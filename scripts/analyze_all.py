#!/usr/bin/env python3
"""
Comprehensive Charset Reversibility & Control-Character Verification Engine.
Imports parsers from parse_all.py, adds algorithmic UTF/ISO-2022/7-bit specs,
deduplicates exact tables into canonical groups, computes single-encoding
intrinsic properties, and verifies ALL pairwise A -> B mojibake safety
across Condition 1 (lossless), Condition 2 (no non-ctrl -> ctrl),
and Condition 3 (identical control positions & meanings / ctrl-zero).
"""

import csv
import hashlib
import json
import sqlite3
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import parse_all as P


def _cps0(v):
    """First code point of a word value (int for single-cp, else tuple)."""
    return v if isinstance(v, int) else v[0]


def _cps_ctrl_arg(v):
    """ctrl_class_of_cp argument: the cp for single-cp words, else -1."""
    return v if isinstance(v, int) else -1


def _cps_repr(v):
    """repr as the original cp-tuple, so exact_sig values are unchanged
    by the int packing of single-code-point word values."""
    return repr((v,)) if isinstance(v, int) else repr(v)


def glibc_charmap_files():
    """glibc charmaps: prefer pinned .sources/glibc-charmaps, else host."""
    pinned = ROOT / ".sources" / "glibc-charmaps"
    if pinned.is_dir():
        files = sorted(pinned.glob("*.gz")) + sorted(
            f for f in pinned.iterdir() if f.is_file() and not f.name.endswith(".gz"))
        if files:
            return files
    return sorted(Path("/usr/share/i18n/charmaps").glob("*.gz"))


def read_maybe_gzip(path):
    import gzip
    if str(path).endswith(".gz"):
        return gzip.open(path, "rt", encoding="utf-8", errors="replace").read()
    return Path(path).read_text(encoding="utf-8", errors="replace")


def classify_kind(spec, model_type):
    """encoding / charset-table / approx-model / game-font-table."""
    if spec.get("kind") == "game-font-table":
        return "game-font-table"
    sid = spec["id"].lower()
    if "gsm0338" in sid or spec["id"] == "arib:std-b24":
        return "approx-model"
    return "encoding"


def add_algorithmic_and_missing_specs(specs):
    """Add algorithmic/stateful/standard encodings and fix any missed glibc charmaps.

    Accepts either a list of specs (appended in place, returned) or a set
    of existing ids (only the newly added small specs are returned), so
    streaming callers need not retain every raw spec.
    """
    if isinstance(specs, (set, frozenset)):
        existing_ids = set(specs)
        specs = []
    else:
        existing_ids = {s["id"] for s in specs}

    # Fix glibc charmaps that omitted the CHARMAP line
    for gp in glibc_charmap_files():
        gid = f"glibc:{gp.name[:-3] if gp.name.endswith('.gz') else gp.name}"
        if gid in existing_ids:
            continue
        import gzip, re
        txt = read_maybe_gzip(gp)
        mappings = []
        for line in txt.splitlines():
            s = line.strip()
            if not s or s.startswith("%"):
                continue
            m = re.match(r'^<U([0-9A-Fa-f]{4,6})>\s+((?:/x[0-9A-Fa-f]{2})+)', s)
            if m:
                cp = int(m.group(1), 16)
                bs = tuple(int(x, 16) for x in re.findall(r'/x([0-9A-Fa-f]{2})', m.group(2)))
                mappings.append((bs, (cp,), 0))
        if mappings:
            max_len = max(len(m[0]) for m in mappings)
            is_ebcdic = "EBCDIC" in gp.name.upper()
            specs.append({
                "id": gid,
                "name": gp.name[:-3] if gp.name.endswith(".gz") else gp.name,
                "source": "glibc",
                "source_file": str(gp),
                "uconv_class": "SBCS" if max_len == 1 else "MBCS",
                "charset_family": "EBCDIC" if is_ebcdic else "ASCII",
                "mb_cur_min": 1,
                "mb_cur_max": max_len,
                "subchar": None,
                "states": [],
                "mappings": mappings,
            })

    # Add core algorithmic / stateful encodings (std:*)
    ascii_128 = [((b,), (b,), 0) for b in range(128)]
    latin1_256 = [((b,), (b,), 0) for b in range(256)]

    # US-ASCII
    specs.append({
        "id": "std:us-ascii",
        "name": "US-ASCII",
        "source": "standard-algorithmic",
        "source_file": "RFC 20 / ANSI X3.4",
        "uconv_class": "SBCS",
        "charset_family": "ASCII",
        "mb_cur_min": 1,
        "mb_cur_max": 1,
        "subchar": "\\x1A",
        "states": [],
        "mappings": ascii_128,
    })

    # Strict ISO-8859-1 (with C0 + C1)
    specs.append({
        "id": "std:iso-8859-1",
        "name": "ISO-8859-1",
        "source": "standard-algorithmic",
        "source_file": "ISO/IEC 8859-1",
        "uconv_class": "SBCS",
        "charset_family": "ASCII",
        "mb_cur_min": 1,
        "mb_cur_max": 1,
        "subchar": "\\x1A",
        "states": [],
        "mappings": latin1_256,
    })

    # UTF-8, CESU-8, MUTF-8
    for sid, sname, algo in [
        ("std:utf-8", "UTF-8", "UTF-8"),
        ("std:cesu-8", "CESU-8", "CESU-8"),
        ("std:mutf-8", "Modified UTF-8 (MUTF-8)", "MUTF-8"),
    ]:
        specs.append({
            "id": sid,
            "name": sname,
            "source": "standard-algorithmic",
            "source_file": f"Unicode Standard ({algo})",
            "uconv_class": "UTF",
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 4 if algo == "UTF-8" else 6,
            "subchar": "\\xEF\\xBF\\xBD",
            "states": [],
            "mappings": ascii_128,
            "algo": algo,
        })

    # UTF-16LE, UTF-16BE, UTF-32LE, UTF-32BE
    for sid, sname, algo, mbmin, mbmax in [
        ("std:utf-16le", "UTF-16LE", "UTF-16LE", 2, 4),
        ("std:utf-16be", "UTF-16BE", "UTF-16BE", 2, 4),
        ("std:utf-32le", "UTF-32LE", "UTF-32LE", 4, 4),
        ("std:utf-32be", "UTF-32BE", "UTF-32BE", 4, 4),
    ]:
        specs.append({
            "id": sid,
            "name": sname,
            "source": "standard-algorithmic",
            "source_file": f"Unicode Standard ({algo})",
            "uconv_class": "UTF",
            "charset_family": "OTHER",
            "mb_cur_min": mbmin,
            "mb_cur_max": mbmax,
            "subchar": None,
            "states": [],
            "mappings": [],
            "algo": algo,
        })

    # Stateful 7-bit encodings: UTF-7, UTF-7-IMAP, HZ-GB-2312, ISO-2022-JP, CP50220, CP50221, CP50222, ISO-2022-JP-2004, ISO-2022-KR, ISO-2022-CN
    stateful_defs = [
        ("std:utf-7", "UTF-7 (RFC 2152)", "UTF-7", "RFC 2152"),
        ("std:utf-7-imap", "UTF-7-IMAP (RFC 3501)", "UTF-7-IMAP", "RFC 3501"),
        ("std:hz-gb-2312", "HZ-GB-2312 (RFC 1843)", "HZ", "RFC 1843"),
        ("std:iso-2022-jp", "ISO-2022-JP (RFC 1468)", "ISO-2022-JP", "RFC 1468"),
        ("std:iso-2022-jp-1", "ISO-2022-JP-1 (RFC 2237)", "ISO-2022-JP-1", "RFC 2237"),
        ("std:iso-2022-jp-2", "ISO-2022-JP-2 (RFC 1554)", "ISO-2022-JP-2", "RFC 1554"),
        ("std:iso-2022-jp-3", "ISO-2022-JP-3 (JIS X 0213:2000)", "ISO-2022-JP-3", "JIS X 0213"),
        ("std:iso-2022-jp-2004", "ISO-2022-JP-2004 (JIS X 0213:2004)", "ISO-2022-JP-2004", "JIS X 0213:2004"),
        ("std:cp50220", "CP50220 (Windows ISO-2022-JP halfwidth->fullwidth)", "CP50220", "Microsoft CP50220"),
        ("std:cp50221", "CP50221 (Windows ISO-2022-JP ESC ( I)", "CP50221", "Microsoft CP50221"),
        ("std:cp50222", "CP50222 (Windows ISO-2022-JP SO/SI)", "CP50222", "Microsoft CP50222"),
        ("std:iso-2022-kr", "ISO-2022-KR (RFC 1557)", "ISO-2022-KR", "RFC 1557"),
        ("std:iso-2022-cn", "ISO-2022-CN (RFC 1922)", "ISO-2022-CN", "RFC 1922"),
    ]
    for sid, sname, algo, src_doc in stateful_defs:
        specs.append({
            "id": sid,
            "name": sname,
            "source": "standard-algorithmic",
            "source_file": src_doc,
            "uconv_class": "ISO2022_STATEFUL",
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 8,
            "subchar": None,
            "states": [algo],
            "mappings": ascii_128,
            "algo": algo,
        })

    return specs


def build_profile(spec: dict) -> dict:
    """
    Build normalized mathematical profile for a single spec:
    - For SBCS: 256-slot table, roundtrip flags, holes, C0/C1/EBCDIC classification, masks.
    - For MBCS/UTF/Stateful: valid word set / DFA byte profile, used-byte masks, standalone 1-byte mask, lead-byte mask.
    """
    uclass = spec["uconv_class"]
    algo = spec.get("algo")
    mappings = spec["mappings"]

    # Detect actual SBCS vs MBCS
    if (uclass == "SBCS" or (spec["mb_cur_max"] == 1 and uclass not in ("UTF", "ISO2022_STATEFUL", "ISO2022_ARIB", "EBCDIC_STATEFUL"))) and not algo:
        slots = [None] * 256
        slot_flags = [None] * 256  # 0=rt, 3=rev_fb
        fb_to_byte = defaultdict(int)  # |1 fallback count targeting byte
        dup_bytes = 0
        raw_decode_entries = 0

        # Prioritize |0 over |3 if both exist for the same byte
        for bs, cps, flag in mappings:
            if len(bs) != 1:
                continue
            b = bs[0]
            if flag in (1, 4):
                fb_to_byte[b] += 1
                continue
            if flag == 2:
                continue
            raw_decode_entries += 1
            cp = cps[0] if len(cps) == 1 else None
            if cp is None:
                # multi-codepoint single byte
                cp = cps
            if slots[b] is None:
                slots[b] = cp
                slot_flags[b] = flag
            elif slot_flags[b] != 0 and flag == 0:
                slots[b] = cp
                slot_flags[b] = flag
            elif slots[b] != cp:
                dup_bytes += 1

        # Detect many-to-one decode collisions (multiple bytes -> same Unicode scalar)
        uni_to_bytes = defaultdict(list)
        for b in range(256):
            if slots[b] is not None:
                uni_to_bytes[slots[b]].append(b)
        many_to_one_bytes = set()
        for cp, blist in uni_to_bytes.items():
            if len(blist) > 1:
                # If only one has |0 and others have |3, the |3 bytes lose identity on re-encode
                rt_bytes = [b for b in blist if slot_flags[b] == 0]
                for b in blist:
                    if len(rt_bytes) != 1 or b not in rt_bytes:
                        many_to_one_bytes.add(b)

        # Classify every slot
        holes = []
        c0_map = {}   # byte -> cp
        c1_map = {}   # byte -> cp
        c0_hijacked = []  # bytes in 0x00..0x1F,0x7F that map to GRAPHIC
        c1_graphic = []   # bytes in 0x80..0x9F that map to GRAPHIC
        ebcdic_ctrl = {}  # all Cc bytes if EBCDIC
        valid_out_mask = 0
        valid_dec_mask = 0
        nonctrl_mask = 0
        ctrl_mask = 0

        for b in range(256):
            cp = slots[b]
            if cp is None:
                holes.append(b)
                continue
            valid_dec_mask |= (1 << b)
            # Can this byte be output by canonical encoder (|0 and not |3)?
            is_rt = (slot_flags[b] == 0) and (b not in many_to_one_bytes)
            if slot_flags[b] == 0:
                valid_out_mask |= (1 << b)

            cc = P.ctrl_class_of_cp(cp if isinstance(cp, int) else cp[0])
            if cc == "C0":
                c0_map[b] = cp
                ctrl_mask |= (1 << b)
            elif cc == "C1":
                c1_map[b] = cp
                ctrl_mask |= (1 << b)
            else:
                nonctrl_mask |= (1 << b)
                if b <= 0x1F or b == 0x7F:
                    c0_hijacked.append(b)
                elif 0x80 <= b <= 0x9F:
                    c1_graphic.append(b)

        # Primary roundtrip bytes: when several |0 bytes decode to the same
        # code point, a canonical encoder can only emit one of them.  The
        # model designates the smallest such byte as primary (the same
        # convention as the Lean rt mask); the other duplicate bytes decode
        # but do not roundtrip through resave_B.
        rt_mask = 0
        seen_cp = set()
        for b in range(256):
            if slots[b] is not None and slot_flags[b] == 0:
                key = repr(slots[b])
                if key not in seen_cp:
                    seen_cp.add(key)
                    rt_mask |= (1 << b)

        # A-side output domain is primary |0 bytes only (REPORT §3):
        # |3 decode-only bytes and non-primary duplicate |0 bytes are
        # never emitted by the canonical encoder, so they must not
        # enter valid_out/nonctrl masks (they previously downgraded
        # pairs conservatively: L2->L1 and L0 false breaks).
        valid_out_mask = rt_mask
        nonctrl_mask &= rt_mask

        is_7bit = (valid_dec_mask >> 128) == 0
        ctrl_map_all = {**c0_map, **c1_map}
        self_rt_safe = (len(many_to_one_bytes) == 0) and all(
            slot_flags[b] == 0 for b in range(256) if slots[b] is not None
        )

        # Signatures
        dec_tuple = tuple(slots)
        exact_tuple = tuple((slots[b], slot_flags[b], fb_to_byte[b] > 0) for b in range(256))
        decode_sig = hashlib.sha256(repr(dec_tuple).encode()).hexdigest()[:16]
        exact_sig = hashlib.sha256(repr(exact_tuple).encode()).hexdigest()[:16]

        # Classify subtype
        if spec["charset_family"] == "EBCDIC":
            model_type = "EBCDIC_SBCS"
        elif is_7bit:
            model_type = "SBCS_7BIT"
        else:
            model_type = "SBCS_8BIT"

        return {
            "id": spec["id"],
            "name": spec["name"],
            "source": spec["source"],
            "source_file": spec["source_file"],
            "model_type": model_type,
            "charset_family": spec["charset_family"],
            "mb_cur_min": 1,
            "mb_cur_max": 1,
            "is_7bit": is_7bit,
            "decode_sig": decode_sig,
            "exact_sig": exact_sig,
            "defined_count": 256 - len(holes),
            "hole_count": len(holes),
            "holes": holes,
            "slots": slots,
            "slot_flags": slot_flags,
            "fallback_count": sum(fb_to_byte.values()),
            "rev_fallback_count": sum(1 for b in range(256) if slot_flags[b] == 3),
            "many_to_one_count": len(many_to_one_bytes),
            "self_roundtrip_safe": self_rt_safe,
            "c0_count": len(c0_map),
            "c1_count": len(c1_map),
            "c0_hijacked": c0_hijacked,
            "c1_graphic": c1_graphic,
            "ctrl_zero": (len(ctrl_map_all) == 0),
            "ctrl_map": ctrl_map_all,
            "valid_out_mask": valid_out_mask,
            "valid_dec_mask": valid_dec_mask,
            "rt_mask": rt_mask,
            "nonctrl_mask": nonctrl_mask,
            "ctrl_mask": ctrl_mask,
            "standalone_1byte_mask": valid_dec_mask,  # SBCS: every valid byte is standalone
            "lead_byte_mask": 0,
        }

    # --- MBCS / UTF / Stateful ---
    return build_mbcs_profile(spec)


def build_mbcs_profile(spec: dict, compute_sig: bool = True) -> dict:
    algo = spec.get("algo")
    uclass = spec["uconv_class"]
    mappings = spec["mappings"]

    # Algorithmic profiles for UTF / Stateful 7-bit
    if algo == "UTF-8":
        # Valid single bytes: 0x00..0x7F; multi-byte uses lead 0xC2..0xF4, trail 0x80..0xBF
        # Note: C1 controls U+0080..U+009F are 2-byte 0xC2 0x80..0x9F!
        # Non-control multi-byte uses 0xC2..0xF4 + 0x80..0xBF (including 0x80..0x9F!)
        standalone = (1 << 128) - 1
        lead = sum(1 << b for b in range(0xC2, 0xF5))
        bytes_used_nonctrl = ((1 << 128) - 1) ^ (sum(1 << b for b in range(0, 32)) | (1 << 127))
        bytes_used_nonctrl |= sum(1 << b for b in range(0x80, 0xC0)) | sum(1 << b for b in range(0xC2, 0xF5))
        bytes_used_ctrl = sum(1 << b for b in range(0, 32)) | (1 << 127)
        c0_map = {b: b for b in list(range(32)) + [127]}
        ctrl_seqs = {(b,): b for b in list(range(32)) + [127]}
        for b2 in range(0x80, 0xA0):
            ctrl_seqs[(0xC2, b2)] = b2
        return {
            "id": spec["id"],
            "name": spec["name"],
            "source": spec["source"],
            "source_file": spec["source_file"],
            "model_type": "UTF",
            "algo": "UTF-8",
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 4,
            "is_7bit": False,
            "decode_sig": "ALGO:UTF-8",
            "exact_sig": "ALGO:UTF-8",
            "defined_count": 1112064,
            "hole_count": 0,
            "holes": [],
            "fallback_count": 0,
            "rev_fallback_count": 0,
            "many_to_one_count": 0,
            "self_roundtrip_safe": True,
            "c0_count": 33,
            "c1_count": 32,
            "c0_hijacked": [],
            "c1_graphic": [],
            "ctrl_zero": False,
            "ctrl_map": c0_map,
            "ctrl_seqs": ctrl_seqs,
            "has_multibyte_c1": True,
            "valid_out_mask": bytes_used_nonctrl | bytes_used_ctrl,
            "bytes_used_nonctrl": bytes_used_nonctrl,
            "bytes_used_ctrl": bytes_used_ctrl,
            "standalone_1byte_mask": standalone,
            "lead_byte_mask": lead,
            "rt_words": None,  # symbolic
        }

    if algo in ("CESU-8", "MUTF-8"):
        standalone = ((1 << 128) - 1) ^ (1 if algo == "MUTF-8" else 0)
        lead = sum(1 << b for b in range(0xC0 if algo == "MUTF-8" else 0xC2, 0xF0))
        bytes_used_nonctrl = (((1 << 128) - 1) ^ (sum(1 << b for b in range(0, 32)) | (1 << 127)))
        bytes_used_nonctrl |= sum(1 << b for b in range(0x80, 0xC0)) | lead
        bytes_used_ctrl = (sum(1 << b for b in range(1 if algo == "MUTF-8" else 0, 32)) | (1 << 127))
        if algo == "MUTF-8":
            bytes_used_ctrl |= (1 << 0xC0) | (1 << 0x80)
        c0_map = {b: b for b in list(range(32)) + [127]}
        if algo == "MUTF-8":
            del c0_map[0]
        return {
            "id": spec["id"],
            "name": spec["name"],
            "source": spec["source"],
            "source_file": spec["source_file"],
            "model_type": "UTF",
            "algo": algo,
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": 6,
            "is_7bit": False,
            "decode_sig": f"ALGO:{algo}",
            "exact_sig": f"ALGO:{algo}",
            "defined_count": 1112064,
            "hole_count": 0,
            "holes": [],
            "fallback_count": 0,
            "rev_fallback_count": 0,
            "many_to_one_count": 0,
            "self_roundtrip_safe": True,
            "c0_count": 32 if algo == "MUTF-8" else 33,
            "c1_count": 32,
            "c0_hijacked": [],
            "c1_graphic": [],
            "ctrl_zero": False,
            "ctrl_map": c0_map,
            "has_multibyte_c1": True,
            "valid_out_mask": bytes_used_nonctrl | bytes_used_ctrl,
            "bytes_used_nonctrl": bytes_used_nonctrl,
            "bytes_used_ctrl": bytes_used_ctrl,
            "standalone_1byte_mask": standalone,
            "lead_byte_mask": lead,
            "rt_words": None,
        }

    if algo in ("UTF-16LE", "UTF-16BE", "UTF-32LE", "UTF-32BE"):
        # Every byte 0x00..0xFF can appear in non-control characters (e.g. U+0000..U+FFFF -> hi/lo can be any byte!)
        all_256 = (1 << 256) - 1
        return {
            "id": spec["id"],
            "name": spec["name"],
            "source": spec["source"],
            "source_file": spec["source_file"],
            "model_type": "UTF",
            "algo": algo,
            "charset_family": "OTHER",
            "mb_cur_min": spec["mb_cur_min"],
            "mb_cur_max": spec["mb_cur_max"],
            "is_7bit": False,
            "decode_sig": f"ALGO:{algo}",
            "exact_sig": f"ALGO:{algo}",
            "defined_count": 1112064,
            "hole_count": 0,
            "holes": [],
            "fallback_count": 0,
            "rev_fallback_count": 0,
            "many_to_one_count": 0,
            "self_roundtrip_safe": True,
            "c0_count": 33,
            "c1_count": 32,
            "c0_hijacked": [],
            "c1_graphic": [],
            "ctrl_zero": False,
            "ctrl_map": {},  # No 1-byte controls!
            "has_multibyte_c1": True,
            "valid_out_mask": all_256,
            "bytes_used_nonctrl": all_256,
            "bytes_used_ctrl": all_256,
            "standalone_1byte_mask": 0,  # Never 1-byte
            "lead_byte_mask": all_256,
            "rt_words": None,
        }

    if algo and (algo.startswith("ISO-2022") or algo.startswith("CP5022") or algo in ("UTF-7", "UTF-7-IMAP", "HZ")):
        # 7-bit stateful encodings!
        # Valid output bytes are strictly <= 0x7F.
        # In ISO-2022 / CP5022x: ESC (0x1B) + 0x20..0x7E + C0 controls (except maybe 0x0E/0x0F in CP50222)
        # In UTF-7 / UTF-7-IMAP: '+' or '&' triggers Base64 shift, ASCII 0x20..0x7E + C0
        # In HZ: '~' (0x7E) triggers GB shift, 0x21..0x7E + C0
        is_cp50220 = (algo == "CP50220")
        c0_all = {b: b for b in list(range(32)) + [127]}
        # Non-control bytes used in graphic payloads & escape sequences:
        # 0x1B (ESC) is C0 control, though used structurally in ISO-2022!
        # Payload bytes inside 2-byte JIS/GB/KSC mode are 0x21..0x7E (including 0x20..0x7E for ASCII/UTF-7).
        bytes_used_nonctrl = sum(1 << b for b in range(0x20, 0x7F))
        if algo.startswith(("ISO-2022", "CP5022")):
            # ESC (0x1B) appears even inside graphic text transitions, and SO/SI (0x0E/0x0F) in CP50222/KR/CN
            bytes_used_nonctrl |= (1 << 0x1B)
            if algo in ("CP50222", "ISO-2022-KR", "ISO-2022-CN"):
                bytes_used_nonctrl |= (1 << 0x0E) | (1 << 0x0F)
        bytes_used_ctrl = sum(1 << b for b in range(0, 32)) | (1 << 127)
        if algo == "UTF-7":
            # RFC 2152: direct + optional-direct + Base64 alphabet + '+-';
            # controls other than TAB/CR/LF are Base64-encoded, and
            # backslash, tilde and DEL are never emitted raw.
            out = {9, 10, 13} | (set(range(0x20, 0x7E)) - {0x5C})
            bytes_used_nonctrl = sum(1 << b for b in out if b >= 0x20)
            bytes_used_ctrl = sum(1 << b for b in (9, 10, 13))
        elif algo == "UTF-7-IMAP":
            # RFC 3501 modified UTF-7: printable ASCII except '&' direct,
            # '&' starts modified Base64, '&-' is a literal '&'.
            bytes_used_nonctrl = sum(1 << b for b in range(0x20, 0x7F))
            bytes_used_ctrl = 0
        c0_map = {b: b for b in list(range(32)) + [127]}
        ctrl_seqs = {(b,): b for b in list(range(32)) + [127]}
        # Standalone 1-byte mask (which ASCII bytes do NOT trigger state shift in B):
        shift_triggers = set()
        if algo.startswith(("ISO-2022", "CP5022")):
            shift_triggers.add(0x1B)
            if algo in ("CP50222", "ISO-2022-KR", "ISO-2022-CN", "ISO-2022-JP-2"):
                shift_triggers.update([0x0E, 0x0F])
        elif algo == "UTF-7":
            shift_triggers.add(ord("+"))
        elif algo == "UTF-7-IMAP":
            shift_triggers.add(ord("&"))
        elif algo == "HZ":
            shift_triggers.add(ord("~"))

        standalone = ((1 << 128) - 1)
        for st in shift_triggers:
            standalone &= ~(1 << st)

        return {
            "id": spec["id"],
            "name": spec["name"],
            "source": spec["source"],
            "source_file": spec["source_file"],
            "model_type": "STATEFUL_7BIT",
            "algo": algo,
            "charset_family": "ASCII",
            "mb_cur_min": 1,
            "mb_cur_max": spec["mb_cur_max"],
            "is_7bit": True,
            "decode_sig": f"ALGO:{algo}",
            "exact_sig": f"ALGO:{algo}",
            "defined_count": 7000 if "JP" in algo or "CP5022" in algo else 65536,
            "hole_count": 0,
            "holes": [],
            "fallback_count": 1 if is_cp50220 else 0,
            "rev_fallback_count": 0,
            "many_to_one_count": 0,
            "self_roundtrip_safe": not is_cp50220,  # CP50220 converts halfwidth katakana -> fullwidth!
            "c0_count": 33,
            "c1_count": 0,
            "c0_hijacked": [],
            "c1_graphic": [],
            "ctrl_zero": False,
            "ctrl_map": c0_all,
            "shift_triggers": sorted(shift_triggers),
            "valid_out_mask": bytes_used_nonctrl | bytes_used_ctrl,
            "bytes_used_nonctrl": bytes_used_nonctrl,
            "bytes_used_ctrl": bytes_used_ctrl,
            "standalone_1byte_mask": standalone,
            "lead_byte_mask": sum(1 << st for st in shift_triggers),
            "rt_words": None,
        }

    # --- Table-driven MBCS / DBCS / EBCDIC_STATEFUL / ARIB ---
    # Collect |0, |1, |3 mappings
    rt_words = {}      # bytes_tuple -> cps_tuple (|0)
    dec_words = {}     # bytes_tuple -> cps_tuple (|0 or |3)
    fb_count = 0
    rev_fb_count = 0
    for bs, cps, flag in mappings:
        if flag in (1, 4):
            fb_count += 1
            continue
        if flag == 2:
            continue
        # Word keys as bytes, not int-tuples: roughly halves the
        # retained size of million-word tables (GB18030-grade), which
        # is what makes holding every canonical profile feasible.
        # Words with out-of-byte values (broken tables) keep tuple form.
        if not isinstance(bs, bytes):
            bs = bytes(bs) if all(0 <= b <= 0xFF for b in bs) else tuple(bs)
        # Single-code-point values pack as a bare int (no tuple object);
        # multi-code-point values keep tuple form.
        cps = cps[0] if len(cps) == 1 else tuple(cps)
        if bs not in dec_words:
            dec_words[bs] = cps
        if flag == 0:
            rt_words[bs] = cps
        elif flag == 3:
            rev_fb_count += 1

    # Detect many-to-one decode collisions among dec_words.
    # Packed counts (total | rt<<32) instead of a list per code point
    # sequence: million-word tables would otherwise allocate a list
    # object per distinct character just for this check.
    _counts = {}
    for bs, cps in dec_words.items():
        _counts[cps] = _counts.get(cps, 0) + 1 + ((1 << 32) if bs in rt_words else 0)
    many_to_one_seqs = set()
    for bs, cps in dec_words.items():
        packed = _counts[cps]
        if (packed & 0xFFFFFFFF) > 1:
            rt_n = packed >> 32
            if rt_n != 1 or bs not in rt_words:
                many_to_one_seqs.add(bs)
    del _counts

    self_rt_safe = (rev_fb_count == 0) and (len(many_to_one_seqs) == 0)

    # Primary roundtrip words: first |0 word per code point sequence in
    # source order.  Duplicate |0 words beyond the primary decode but are
    # not what a canonical encoder emits, so they do not roundtrip.
    primary_rt_words = set()
    seen_cps = set()
    for bs, cps in rt_words.items():
        if cps not in seen_cps:
            seen_cps.add(cps)
            primary_rt_words.add(bs)

    # Compute byte usage masks from canonical output words (rt_words, or dec_words if no |0 distinction)
    out_words = rt_words if rt_words else dec_words
    bytes_used_nonctrl = 0
    bytes_used_ctrl = 0
    c0_map = {}
    c1_map = {}
    c0_hijacked = []
    c1_graphic = []
    standalone_1byte_mask = 0
    lead_byte_mask = 0

    for bs, cps in out_words.items():
        cc = P.ctrl_class_of_cp(_cps_ctrl_arg(cps))
        is_ctrl = cc in ("C0", "C1", "CC_OTHER")
        if len(bs) == 1:
            b = bs[0]
            if is_ctrl:
                bytes_used_ctrl |= (1 << b)
                if cc == "C0":
                    c0_map[b] = _cps0(cps)
                elif cc == "C1":
                    c1_map[b] = _cps0(cps)
            else:
                bytes_used_nonctrl |= (1 << b)
                if b <= 0x1F or b == 0x7F:
                    c0_hijacked.append(b)
                elif 0x80 <= b <= 0x9F:
                    c1_graphic.append(b)
            standalone_1byte_mask |= (1 << b)
        else:
            lead_byte_mask |= (1 << bs[0])
            for b in bs:
                if is_ctrl:
                    bytes_used_ctrl |= (1 << b)
                else:
                    bytes_used_nonctrl |= (1 << b)

    # A-side byte-usage masks come from primary words only (REPORT §3);
    # the loop above also derives decode-side data (ctrl_map, standalone,
    # lead bytes) from all |0 words, which stays as is.
    if rt_words:
        bytes_used_nonctrl = 0
        bytes_used_ctrl = 0
        for bs in primary_rt_words:
            cc = P.ctrl_class_of_cp(_cps_ctrl_arg(rt_words[bs]))
            if cc in ("C0", "C1", "CC_OTHER"):
                for b in bs:
                    bytes_used_ctrl |= (1 << b)
            else:
                for b in bs:
                    bytes_used_nonctrl |= (1 << b)

    # A 1-byte char is only truly safe as standalone in B if its byte is NOT ALSO a lead byte
    standalone_1byte_mask &= ~lead_byte_mask
    # For EBCDIC_STATEFUL, SO (0x0E) and SI (0x0F) are shift triggers!
    if uclass == "EBCDIC_STATEFUL":
        standalone_1byte_mask &= ~((1 << 0x0E) | (1 << 0x0F))
        lead_byte_mask |= (1 << 0x0E) | (1 << 0x0F)
        bytes_used_nonctrl |= (1 << 0x0E) | (1 << 0x0F)
    elif uclass == "ISO2022_ARIB":
        standalone_1byte_mask &= ~(1 << 0x1B)
        lead_byte_mask |= (1 << 0x1B)

    all_used = bytes_used_nonctrl | bytes_used_ctrl
    is_7bit = (all_used >> 128) == 0

    # Signatures
    if not compute_sig:
        dec_sig = exact_sig = ""
    else:
        _dh = hashlib.sha256()
        for _bs in sorted(dec_words):
            _dh.update(bytes(_bs)); _dh.update(b"="); _dh.update(_cps_repr(dec_words[_bs]).encode()); _dh.update(b";")
        dec_sig = _dh.hexdigest()[:16]
        _h = hashlib.sha256()
        _h.update(repr((uclass, spec["charset_family"], spec["mb_cur_max"], fb_count > 0)).encode())
        for _bs in sorted(rt_words):
            _h.update(bytes(_bs)); _h.update(b"="); _h.update(_cps_repr(rt_words[_bs]).encode()); _h.update(b";")
        _h.update(b"|dec|")
        for _bs in sorted(dec_words):
            _h.update(bytes(_bs)); _h.update(b"="); _h.update(_cps_repr(dec_words[_bs]).encode()); _h.update(b";")
        _h.update(b"|primary|")
        for _bs in sorted(primary_rt_words):
            _h.update(bytes(_bs)); _h.update(b";")
        exact_sig = _h.hexdigest()[:16]

    if uclass == "EBCDIC_STATEFUL":
        model_type = "EBCDIC_STATEFUL"
    elif uclass == "ISO2022_ARIB":
        model_type = "ISO2022_ARIB"
    elif spec["charset_family"] == "EBCDIC":
        model_type = "EBCDIC_DBCS"
    else:
        model_type = "MBCS"

    # Share storage when the tables coincide: a separate dec_words dict
    # and primary set for a million-word table cost ~100 MB of pure
    # container overhead.  Membership/iteration semantics are identical.
    if dec_words is not rt_words and rev_fb_count == 0 and dec_words == rt_words:
        dec_words = rt_words
    if len(primary_rt_words) == len(rt_words):
        primary_rt_words = rt_words

    b_prefixes = set()
    all_bytes_in_words_mask = 0
    for bs in dec_words:
        for b in bs:
            all_bytes_in_words_mask |= (1 << b)
        for k in range(1, len(bs)):
            b_prefixes.add(bs[:k])

    return {
        "id": spec["id"],
        "name": spec["name"],
        "source": spec["source"],
        "source_file": spec["source_file"],
        "model_type": model_type,
        "kind": (classify_kind(spec, model_type)
                 if classify_kind(spec, model_type) != "encoding"
                 else "charset-table" if (len(c0_map) == 0 and len(c1_map) == 0 and spec["mb_cur_min"] >= 2)
                 else "encoding"),
        "charset_family": spec["charset_family"],
        "mb_cur_min": spec["mb_cur_min"],
        "mb_cur_max": spec["mb_cur_max"],
        "is_7bit": is_7bit,
        "decode_sig": dec_sig,
        "exact_sig": exact_sig,
        "defined_count": len(dec_words),
        "hole_count": 0,
        "holes": [],
        "fallback_count": fb_count,
        "rev_fallback_count": rev_fb_count,
        "many_to_one_count": len(many_to_one_seqs),
        "self_roundtrip_safe": self_rt_safe,
        "c0_count": len(c0_map),
        "c1_count": len(c1_map),
        "c0_hijacked": sorted(c0_hijacked),
        "c1_graphic": sorted(c1_graphic),
        "ctrl_zero": (len(c0_map) == 0 and len(c1_map) == 0),
        "ctrl_map": {**c0_map, **c1_map},
        "valid_out_mask": all_used,
        "bytes_used_nonctrl": bytes_used_nonctrl,
        "bytes_used_ctrl": bytes_used_ctrl,
        "standalone_1byte_mask": standalone_1byte_mask,
        "lead_byte_mask": lead_byte_mask,
        "all_bytes_in_words_mask": all_bytes_in_words_mask,
        "prefixes": b_prefixes,
        "prefix_free": not any(w in b_prefixes for w in dec_words),
        "rt_words": out_words,
        "has_multibyte_c1": any(
            len(bs) > 1 and isinstance(rt_words.get(bs), int)
            and 0x80 <= rt_words[bs] <= 0x9F
            for bs in primary_rt_words) if rt_words else False,
        "primary_rt_words": primary_rt_words,
        "dec_words": dec_words,
        "many_to_one_seqs": many_to_one_seqs,
    }


def pick_primary_spec(group: list[dict]) -> dict:
    priority = {
        "standard-algorithmic": 0,
        "whatwg": 1,
        "unicode-mappings": 2,
        "x0213.org": 3,
        "unicode-emoji-sources": 4,
        "ariblib": 5,
        "jef4j": 6,
        "icu-data": 7,
        "glibc": 8,
        "libiconv": 9,
        "js-codepage": 10,
        "python-encodings": 11,
    }
    def key_fn(s):
        p = priority.get(s["source"], 99)
        is_dated = 1 if "DatedVersions" in s["source_file"] else 0
        return (p, is_dated, len(s["name"]), s["id"])
    return min(group, key=key_fn)


def _is_cont(b: int) -> bool:
    return 0x80 <= b <= 0xBF


def valid_utf8_word(bs: tuple) -> bool:
    """Strict RFC 3629 UTF-8 validity of one word (no surrogates/overlongs)."""
    try:
        bytes(bs).decode("utf-8")
        return True
    except UnicodeDecodeError:
        return False


def valid_cesu8_word(bs: tuple) -> bool:
    """CESU-8 validity (UTR #26): BMP as UTF-8, supplementary characters as
    two 3-byte surrogate sequences; 4-byte sequences are illegal and U+0000
    is the single byte 0x00."""
    i = 0
    while i < len(bs):
        b0 = bs[i]
        if b0 <= 0x7F:
            i += 1
        elif 0xC2 <= b0 <= 0xDF:
            if i + 1 >= len(bs) or not _is_cont(bs[i + 1]):
                return False
            i += 2
        elif 0xE0 <= b0 <= 0xEF:
            if i + 2 >= len(bs):
                return False
            b1, b2 = bs[i + 1], bs[i + 2]
            if b0 == 0xE0:
                if not (0xA0 <= b1 <= 0xBF):
                    return False
            elif not _is_cont(b1):
                return False
            if not _is_cont(b2):
                return False
            i += 3
        else:
            return False
    return True


def valid_mutf8_word(bs: tuple) -> bool:
    """Modified UTF-8 validity (JVMS 4.4.7): like CESU-8, but U+0000 is the
    overlong pair C0 80 and a raw 0x00 byte never occurs."""
    i = 0
    while i < len(bs):
        b0 = bs[i]
        if 0x01 <= b0 <= 0x7F:
            i += 1
        elif b0 == 0xC0:
            if i + 1 >= len(bs) or bs[i + 1] != 0x80:
                return False
            i += 2
        elif 0xC2 <= b0 <= 0xDF:
            if i + 1 >= len(bs) or not _is_cont(bs[i + 1]):
                return False
            i += 2
        elif 0xE0 <= b0 <= 0xEF:
            if i + 2 >= len(bs):
                return False
            b1, b2 = bs[i + 1], bs[i + 2]
            if b0 == 0xE0:
                if not (0xA0 <= b1 <= 0xBF):
                    return False
            elif not _is_cont(b1):
                return False
            if not _is_cont(b2):
                return False
            i += 3
        else:
            return False
    return True


UTF8LIKE_VALIDATORS = {
    "UTF-8": valid_utf8_word,
    "CESU-8": valid_cesu8_word,
    "MUTF-8": valid_mutf8_word,
}


def check_pair(A: dict, B: dict) -> tuple[int, str, str]:
    """
    Verify A -> B mojibake reversibility.
    Returns (level, reason_code, detail)
      level: 0=BROKEN, 1=COND1_ONLY, 2=COND1_2, 3=COND1_2_3
    """
    if A["id"] == B["id"]:
        if A["self_roundtrip_safe"]:
            return (3, "IDENTITY", "Same encoding, 100% self-roundtrip safe")
        return (0, "SELF_ROUNDTRIP_LOSS", f"Internal many-to-one ({A['many_to_one_count']}) or |3 reverse fallback ({A['rev_fallback_count']})")

    a_sbcs = A["model_type"] in ("SBCS_7BIT", "SBCS_8BIT", "EBCDIC_SBCS")
    b_sbcs = B["model_type"] in ("SBCS_7BIT", "SBCS_8BIT", "EBCDIC_SBCS")

    # --- Case 1: B is SBCS ---
    if b_sbcs:
        # Check every byte used by A is valid roundtrip in B
        req_mask = A["valid_out_mask"]
        # Cond1 holds iff every byte A can emit is a primary roundtrip byte
        # in B (decodes in B and B's canonical encoder emits that same byte).
        # This subsumes holes, |3 reverse fallbacks, and duplicate |0 bytes
        # beyond the primary (smallest byte per code point).
        bad = req_mask & ~B["rt_mask"]
        if bad:
            b0 = (bad & -bad).bit_length() - 1
            if B["slots"][b0] is None:
                return (0, "HOLE_IN_B", f"Byte 0x{b0:02X} is unmapped hole in {B['name']}")
            if B["slot_flags"][b0] != 0:
                return (0, "REV_FALLBACK_IN_B", f"Byte 0x{b0:02X} has |3 reverse fallback in {B['name']}")
            return (0, "COLLISION_IN_B", f"Byte 0x{b0:02X} is a non-primary duplicate in {B['name']} and re-encodes to a different byte")

        # Condition 1 holds! Now check Condition 2:
        # No non-control byte of A may land on a control byte of B
        a_nonctrl = A["nonctrl_mask"] if a_sbcs else A["bytes_used_nonctrl"]
        hit_ctrl = a_nonctrl & B["ctrl_mask"]
        if hit_ctrl:
            b0 = (hit_ctrl & -hit_ctrl).bit_length() - 1
            cu = B["ctrl_map"].get(b0)
            return (1, "NONCTRL_TO_CTRL", f"Non-ctrl byte 0x{b0:02X} becomes Cc control U+{cu:04X} in {B['name']}")

        # Condition 2 holds! Check Condition 3:
        # Control bytes & meanings must match completely (or both ctrl_zero)
        if A["ctrl_zero"] and B["ctrl_zero"]:
            return (3, "CTRL_ZERO_MATCH", "Both encodings have zero control characters")
        if not A.get("has_multibyte_c1") and A["ctrl_map"] == B["ctrl_map"]:
            return (3, "CTRL_EXACT_MATCH", "100% lossless and identical C0/C1/EBCDIC control map")
        return (2, "CTRL_MISMATCH", f"Lossless & non-ctrl safe, but control sets differ (A:{len(A['ctrl_map'])} vs B:{len(B['ctrl_map'])})")

    # --- Case 2: A is SBCS, B is MBCS/UTF/Stateful ---
    if a_sbcs:
        # Every byte in A's valid_out_mask must be a standalone 1-byte roundtrip char in B
        req_mask = A["valid_out_mask"]
        missing = req_mask & ~B["standalone_1byte_mask"]
        if missing:
            b0 = (missing & -missing).bit_length() - 1
            if (B["lead_byte_mask"] >> b0) & 1:
                return (0, "LEAD_OR_SHIFT_CLASH", f"Byte 0x{b0:02X} is a multi-byte lead/shift trigger in {B['name']}")
            return (0, "INVALID_OR_HOLE_IN_B", f"Byte 0x{b0:02X} is not a standalone 1-byte char in {B['name']}")

        # A required 1-byte word must be B's primary word for its code point;
        # a non-primary duplicate decodes but re-encodes to another word.
        if "primary_rt_words" in B:
            for b in range(256):
                if ((req_mask >> b) & 1) and bytes((b,)) not in B["primary_rt_words"]:
                    return (0, "COLLISION_IN_B", f"Byte 0x{b:02X} is not a primary roundtrip word in {B['name']}")

        a_nonctrl = A["nonctrl_mask"]
        b_ctrl_1byte = sum(1 << b for b in B["ctrl_map"].keys())
        hit_ctrl = a_nonctrl & b_ctrl_1byte
        if hit_ctrl:
            b0 = (hit_ctrl & -hit_ctrl).bit_length() - 1
            return (1, "NONCTRL_TO_CTRL", f"Non-ctrl byte 0x{b0:02X} becomes control in {B['name']}")

        if A["ctrl_zero"] and B["ctrl_zero"]:
            return (3, "CTRL_ZERO_MATCH", "Both encodings have zero control characters")
        if not B.get("has_multibyte_c1") and A["ctrl_map"] == B["ctrl_map"]:
            return (3, "CTRL_EXACT_MATCH", "100% lossless and identical control map")
        return (2, "CTRL_MISMATCH", f"Lossless & non-ctrl safe, control maps differ")

    # --- Case 3: Both A and B are MBCS / UTF / Stateful ---
    return check_mbcs_to_mbcs(A, B)



def _level_from_ctrl(A, B, pass_code, pass_detail):
    """Cond2/Cond3 grading once Cond1 (byte preservation) is established."""
    b_ctrl_1byte = sum(1 << b for b in B["ctrl_map"].keys())
    hit = A["bytes_used_nonctrl"] & b_ctrl_1byte
    if hit:
        b0 = (hit & -hit).bit_length() - 1
        return (1, "NONCTRL_TO_CTRL", f"Non-ctrl byte 0x{b0:02X} of {A['name']} becomes control in {B['name']}")
    if A["ctrl_zero"] and B["ctrl_zero"]:
        return (3, "CTRL_ZERO_MATCH", "Both encodings have zero control characters")
    if A["ctrl_map"] == B["ctrl_map"] and not B.get("has_multibyte_c1") and not A.get("has_multibyte_c1"):
        return (3, "CTRL_EXACT_MATCH", "Lossless & identical control map")
    return (2, pass_code, pass_detail)


def _standalone_pass(A, B):
    """Every byte A can emit is a standalone primary 1-byte word in B.

    Then B decodes byte-by-byte and re-encodes identically, whatever A's
    own structure (stateful, ARIB, EBCDIC shift, 7-bit table) is.
    Returns a level tuple or None if the mask test fails.
    """
    req = A["valid_out_mask"]
    if req & ~B["standalone_1byte_mask"]:
        return None
    prim = B.get("primary_rt_words")
    if prim is not None:
        for b in range(256):
            if ((req >> b) & 1) and bytes((b,)) not in prim:
                return None
    return _level_from_ctrl(A, B, "STANDALONE_SUBSET",
                             f"All bytes of {A['name']} are standalone primary 1-byte words in {B['name']}")


def _fixed_width_to_wide(A, B, b_algo):
    """Table A with fixed even word length -> UTF-16/32, checked per unit."""
    words = A.get("primary_rt_words") or set()
    if not words:
        return None
    unit = 2 if b_algo.startswith("UTF-16") else 4
    if any(len(w) % unit for w in words):
        return None
    le = b_algo.endswith("LE")
    for w in words:
        for i in range(0, len(w), unit):
            chunk = w[i:i + unit]
            val = int.from_bytes(bytes(chunk), "little" if le else "big")
            if unit == 2 and 0xD800 <= val <= 0xDFFF:
                return None
            if unit == 4 and (val > 0x10FFFF or 0xD800 <= val <= 0xDFFF):
                return None
    return _level_from_ctrl(A, B, "FIXED_WIDTH_UNITS_VALID",
                             f"All fixed-width words of {A['name']} are valid {b_algo} units")


def check_mbcs_to_mbcs(A: dict, B: dict) -> tuple[int, str, str]:
    """Exact verification for (MBCS/UTF/Stateful A) -> (MBCS/UTF/Stateful B)."""
    a_algo = A.get("algo")
    b_algo = B.get("algo")

    # Handle UTF-16LE / UTF-16BE / UTF-32LE / UTF-32BE
    if a_algo in ("UTF-16LE", "UTF-16BE") and b_algo in ("UTF-16LE", "UTF-16BE"):
        # Any valid LE word [D8, 00] is isolated high surrogate in BE!
        return (0, "ISOLATED_SURROGATE", f"Valid BMP char U+00D8 in {a_algo} becomes isolated high surrogate 0xD800 in {b_algo}")
    if a_algo in ("UTF-32LE", "UTF-32BE") and b_algo in ("UTF-32LE", "UTF-32BE"):
        # U+0041 (0x41,00,00,00 in LE) becomes 0x41000000 (> 0x10FFFF) in BE!
        return (0, "OUT_OF_UNICODE_RANGE", f"Valid char U+0041 in {a_algo} swaps to 0x41000000 (> U+10FFFF) in {b_algo}")
    if a_algo in ("UTF-16LE", "UTF-16BE", "UTF-32LE", "UTF-32BE") or b_algo in ("UTF-16LE", "UTF-16BE", "UTF-32LE", "UTF-32BE"):
        if a_algo == b_algo:
            return (3, "IDENTITY", "Identical")
        # UTF-16/32 emits 0x00 bytes and arbitrary high bytes -> fails UTF-8/MBCS/7-bit
        if a_algo in ("UTF-16LE", "UTF-16BE", "UTF-32LE", "UTF-32BE"):
            return (0, "INVALID_MB_SYNTAX", f"{a_algo} emits arbitrary byte pairs (e.g. 0x00, 0xFF) invalid/unaligned in {B['name']}")
        else:
            fixed = _fixed_width_to_wide(A, B, b_algo)
            if fixed:
                return fixed
            # Pair-specific witness: a word whose length breaks alignment,
            # or whose aligned unit is a lone surrogate / out of range.
            words = sorted(A.get("primary_rt_words") or A.get("rt_words") or [])
            unit = 2 if b_algo.startswith("UTF-16") else 4
            le = b_algo.endswith("LE")
            for w in words:
                if len(w) % unit:
                    hex_s = " ".join(f"{x:02X}" for x in w)
                    return (0, "ODD_BYTE_ALIGNMENT", f"Sequence [{hex_s}] from {A['name']} breaks {b_algo} unit alignment")
                for i in range(0, len(w), unit):
                    val = int.from_bytes(bytes(w[i:i + unit]), "little" if le else "big")
                    if 0xD800 <= val <= 0xDFFF or val > 0x10FFFF:
                        hex_s = " ".join(f"{x:02X}" for x in w)
                        return (0, "INVALID_WIDE_UNIT", f"Sequence [{hex_s}] from {A['name']} is a lone surrogate / out-of-range unit in {b_algo}")
            return (0, "ODD_BYTE_ALIGNMENT", f"Byte stream of {A['name']} fails alignment in {b_algo}")

    # Handle 7-bit stateful encodings as source A -> 8-bit MBCS/UTF B
    if A["model_type"] == "STATEFUL_7BIT":
        # Every valid byte of A is <= 0x7F.
        req_mask = A["valid_out_mask"]
        if b_algo in ("UTF-8", "CESU-8", "MUTF-8") or B["model_type"] == "MBCS":
            # Check if every 7-bit byte used by A is standalone 1-byte in B!
            if (req_mask & ~B["standalone_1byte_mask"]) == 0:
                b_ctrl_1byte = sum(1 << b for b in B["ctrl_map"].keys())
                hit_ctrl = A["bytes_used_nonctrl"] & b_ctrl_1byte
                if hit_ctrl:
                    b0 = (hit_ctrl & -hit_ctrl).bit_length() - 1
                    return (1, "NONCTRL_TO_CTRL", f"Structural/non-ctrl byte 0x{b0:02X} of {A['name']} becomes control in {B['name']}")
                if A["ctrl_zero"] and B["ctrl_zero"]:
                    return (3, "CTRL_ZERO_MATCH", "Both encodings have zero control characters")
                if A["ctrl_map"] == B["ctrl_map"] and not B.get("has_multibyte_c1"):
                    return (3, "CTRL_EXACT_MATCH", f"All 7-bit bytes of {A['name']} are standalone 1-byte ASCII in {B['name']}")
                return (2, "CTRL_MISMATCH", f"7-bit stream of {A['name']} preserved byte-for-byte in {B['name']} (C1 differs)")
        # What if B is ALSO stateful 7-bit?
        if B["model_type"] == "STATEFUL_7BIT":
            # Passes iff every byte A can emit is a standalone byte in B
            # (never a shift trigger there): e.g. UTF-7 output contains
            # no ESC/SO/SI/tilde, so ISO-2022 and HZ read it as plain
            # ASCII and re-emit it unchanged.
            if (req_mask & ~B["standalone_1byte_mask"]) == 0:
                b_ctrl_1byte = sum(1 << b for b in B["ctrl_map"].keys())
                if A["bytes_used_nonctrl"] & b_ctrl_1byte:
                    return (1, "NONCTRL_TO_CTRL", f"Structural/non-ctrl byte of {A['name']} becomes control in {B['name']}")
                if A["ctrl_map"] == B["ctrl_map"]:
                    return (3, "CTRL_EXACT_MATCH", f"Output bytes of {A['name']} are standalone in {B['name']}")
                return (2, "CTRL_MISMATCH", f"Output bytes of {A['name']} are standalone in {B['name']} (control sets differ)")
            return (0, "STATE_MACHINE_COLLISION", f"Shift/ESC sequences of {A['name']} conflict or fail in {B['name']}")
        return (0, "INVALID_MB_SYNTAX", f"7-bit stream of {A['name']} fails in {B['name']}")

    # Handle target B = 7-bit stateful or UTF-8/CESU-8/MUTF-8
    if B["model_type"] == "STATEFUL_7BIT":
        if not A["is_7bit"]:
            return (0, "HIGH_BIT_REJECTED", f"8-bit bytes in {A['name']} are rejected by 7-bit {B['name']}")
        sp = _standalone_pass(A, B)
        if sp:
            return sp
        return (0, "STATE_MACHINE_COLLISION", f"Shift sequences conflict in {B['name']}")

    if b_algo in ("UTF-8", "CESU-8", "MUTF-8"):
        if a_algo in ("UTF-8", "CESU-8", "MUTF-8"):
            if a_algo == "UTF-8" and b_algo in ("CESU-8", "MUTF-8"):
                return (0, "SUPPLEMENTARY_UTF8_REJECTED", f"4-byte UTF-8 supplementary char (U+1F600) is invalid in {b_algo}")
            if a_algo in ("CESU-8", "MUTF-8") and b_algo == "UTF-8":
                return (0, "SURROGATE_UTF8_REJECTED", f"6-byte surrogate sequence (ED A0 80) in {a_algo} is invalid in UTF-8")
            if a_algo == "MUTF-8" and b_algo == "CESU-8":
                return (0, "OVERLONG_NUL_REJECTED", "Overlong NUL (C0 80) in MUTF-8 is invalid in CESU-8")
            if a_algo == "CESU-8" and b_algo == "MUTF-8":
                # CESU-8 encodes U+0000 as 0x00 (UTR #26); MUTF-8 encodes it
                # as C0 80 and never emits a raw 0x00 (JVMS 4.4.7).
                return (0, "OVERLONG_NUL_EXPANSION", "CESU-8 NUL byte 0x00 re-encodes as C0 80 in MUTF-8, so bytes are not preserved")
        # Table MBCS -> UTF-8/CESU-8/MUTF-8: every canonical word of A must
        # be a valid sequence of the target variant, and Cond2 must hold.
        if A.get("rt_words"):
            validate = UTF8LIKE_VALIDATORS[b_algo]
            for bs in (A.get("primary_rt_words") or A["rt_words"]):
                if not validate(bs):
                    hex_s = " ".join(f"{x:02X}" for x in bs)
                    code = "INVALID_UTF8_SEQ" if b_algo == "UTF-8" else f"INVALID_{b_algo.replace('-', '')}_SEQ"
                    return (0, code, f"Sequence [{hex_s}] from {A['name']} is invalid {b_algo}")
            b_ctrl_1byte = sum(1 << b for b in B["ctrl_map"].keys())
            hit_ctrl = A["bytes_used_nonctrl"] & b_ctrl_1byte
            if hit_ctrl:
                b0 = (hit_ctrl & -hit_ctrl).bit_length() - 1
                return (1, "NONCTRL_TO_CTRL", f"Non-ctrl byte 0x{b0:02X} of {A['name']} becomes control in {B['name']}")
            return (2, "SUBSET_VALID_UTF8LIKE", f"All byte sequences are valid {b_algo}")
        return (0, "INVALID_UTF8_SEQ", f"High bytes in {A['name']} fail {b_algo} validation")

    if a_algo in ("UTF-8", "CESU-8", "MUTF-8"):
        # Pair-specific witnesses first; a table B that survives them gets
        # an exhaustive check over every sequence A can emit for one
        # character (all scalar values / surrogate units).
        b_primary = B.get("primary_rt_words", set())
        b_prefixes = B.get("prefixes", set())
        b_dec = B.get("dec_words", {})
        b_prefix_free = B.get("prefix_free",
                              not any(w in b_prefixes for w in b_dec))

        def segmentable(bs):
            reachable = {0}
            for pos in range(len(bs)):
                if pos not in reachable:
                    continue
                for step in range(1, B["mb_cur_max"] + 1):
                    sub = bs[pos:pos + step]
                    if len(sub) == step and sub in b_primary and (b_prefix_free or sub not in b_prefixes):
                        reachable.add(pos + step)
            return len(bs) in reachable

        def seqs():
            if a_algo == "UTF-8":
                for cp in range(0x110000):
                    if 0xD800 <= cp <= 0xDFFF:
                        continue
                    yield chr(cp).encode("utf-8")
            elif a_algo == "CESU-8":
                for cp in range(0x10000):
                    yield chr(cp).encode("utf-8", "surrogatepass") if cp < 0xD800 or cp > 0xDFFF else bytes([0xED, 0xA0 | ((cp >> 6) & 0xF), 0x80 | (cp & 0x3F)])
                for hi in range(0xD800, 0xDC00, 0x400):
                    yield bytes([0xED, 0xA0 | ((hi >> 6) & 0xF), 0x80 | (hi & 0x3F),
                                 0xED, 0xB0, 0x80])
            else:  # MUTF-8
                yield b"\xc0\x80"
                for cp in range(1, 0x10000):
                    if 0xD800 <= cp <= 0xDFFF:
                        yield bytes([0xED, 0xA0 | ((cp >> 6) & 0xF), 0x80 | (cp & 0x3F)])
                    else:
                        yield chr(cp).encode("utf-8")

        witnesses = [b"\x00", b"A", b"\x7f", b"\xc2\x80", b"\xc2\x81",
                     b"\xe3\x81\x82", b"\xf0\x9f\x98\x80",
                     b"\xed\xa0\xbd\xed\xb8\x80", b"\xc0\x80"]
        validate = UTF8LIKE_VALIDATORS[a_algo]
        for w in witnesses:
            if validate(w) and not segmentable(w):
                hex_s = " ".join(f"{x:02X}" for x in w)
                return (0, "INVALID_MB_SYNTAX", f"Valid {a_algo} sequence [{hex_s}] cannot be segmented into primary words of {B['name']}")
        for bs in seqs():
            if not segmentable(bs):
                hex_s = " ".join(f"{x:02X}" for x in bs)
                return (0, "INVALID_MB_SYNTAX", f"Valid {a_algo} sequence [{hex_s}] cannot be segmented into primary words of {B['name']}")
        return _level_from_ctrl(A, B, "UTF8LIKE_SUBSET",
                                 f"Every {a_algo} character sequence segments into primary words of {B['name']}")

    # --- Both A and B are Table-Driven MBCS / DBCS / EBCDIC_STATEFUL ---
    a_words = A.get("rt_words")
    b_dec = B.get("dec_words")
    if not a_words or not b_dec:
        return (0, "UNSUPPORTED_MODEL", "Missing word table")

    # Fast pre-check: every byte in A's output must exist in some B word or single-byte
    # Exact word-boundary verification:
    # 1. Check all 1-byte words in A are standalone 1-byte words in B (not lead bytes in B!)
    #    Wait: what if a 1-byte word in A is a lead byte in B, e.g. JIS X 0201 katakana 0xA1 in EUC-JP?
    #    Then [0xA1] alone fails at EOF in B!
    b_leads = B["lead_byte_mask"]
    b_m2o = B.get("many_to_one_seqs", set())
    b_rt = B.get("rt_words", {})

    # Note on EBCDIC_STATEFUL: 1-byte words are in SBCS state, 2-byte words are wrapped in SO (0x0E) ... SI (0x0F).
    # In EBCDIC_STATEFUL -> EBCDIC_STATEFUL, SO/SI states align 1-to-1 if 1-byte words stay 1-byte and 2-byte words stay 2-byte!
    if A["model_type"] in ("EBCDIC_STATEFUL", "ISO2022_ARIB") and B["model_type"] != A["model_type"]:
        sp = _standalone_pass(A, B)
        if sp:
            return sp
        return (0, "STATEFUL_MISMATCH", f"Shift model of {A['name']} incompatible with {B['name']}")
    if B["model_type"] in ("EBCDIC_STATEFUL", "ISO2022_ARIB") and A["model_type"] != B["model_type"]:
        sp = _standalone_pass(A, B)
        if sp:
            return sp
        return (0, "STATEFUL_MISMATCH", f"{A['name']} incompatible with shift model of {B['name']}")

    # Fast byte-mask pre-check
    missing_bytes = A["valid_out_mask"] & ~B["all_bytes_in_words_mask"]
    if missing_bytes:
        b0 = (missing_bytes & -missing_bytes).bit_length() - 1
        return (0, "UNMAPPED_BYTE", f"Byte 0x{b0:02X} used by {A['name']} never appears in {B['name']}")

    b_prefixes = B["prefixes"]
    b_primary = B.get("primary_rt_words", set(b_rt))
    # B is prefix-free when no decodable word is a proper prefix of another;
    # then segmentation of a concatenation is unique and per-word checks
    # compose exactly.  Otherwise a piece that is also a prefix could be
    # extended by the next byte under longest-match decoding, so such
    # pieces are not accepted as segment boundaries (conservative).
    b_prefix_free = B.get("prefix_free",
                          not any(w in b_prefixes for w in b_dec))
    # dec_words may be stored as rt_words + a small dec_delta (see
    # _slim_profile_for_matrix); resolve decode values through it.
    b_delta = B.get("dec_delta")
    if b_delta:
        def b_dec_get(bs, _dec=b_dec, _delta=b_delta):
            return _delta[bs] if bs in _delta else _dec.get(bs)
    else:
        b_dec_get = b_dec.get
    # A-side domain: canonical encoder output = primary words only.
    a_domain = A.get("_a_domain")
    if a_domain is None:
        a_domain = {bs: a_words[bs] for bs in A.get("primary_rt_words", a_words) if bs in a_words} or a_words
        A["_a_domain"] = a_domain

    nonctrl_to_ctrl_hit = None

    seg_cache = B.setdefault("_seg_cache", {})
    if len(seg_cache) > 20_000:
        # Bound cache growth: with thousands of B tables an unbounded
        # per-B cache of segmentations is itself an OOM risk.  Clearing
        # only costs recomputation.
        seg_cache.clear()
    # Short words first: failing pairs find a witness early (matters for
    # million-word tables such as WHATWG gb18030).  Cached on A as a
    # plain key list (references only, no per-item tuples).
    sorted_domain = A.get("_sorted_domain")
    if sorted_domain is None or len(sorted_domain) != len(a_domain):
        sorted_domain = sorted(a_domain, key=len)
        A["_sorted_domain"] = sorted_domain
    for bs in sorted_domain:
        a_cps = a_domain[bs]
        parse = seg_cache.get(bs, False)
        if parse is False:
            if bs in b_primary and (b_prefix_free or bs not in b_prefixes):
                parse = [b_dec_get(bs)]
            else:
                # Exact segmentation into primary B words (DP, not greedy).
                reachable = {0: []}
                for pos in range(len(bs)):
                    if pos not in reachable:
                        continue
                    for step in range(1, B["mb_cur_max"] + 1):
                        sub = bs[pos:pos + step]
                        if len(sub) != step or sub not in b_primary:
                            continue
                        if not b_prefix_free and sub in b_prefixes:
                            continue
                        if pos + step not in reachable:
                            reachable[pos + step] = reachable[pos] + [b_dec_get(sub)]
                parse = reachable.get(len(bs))
            seg_cache[bs] = parse
        if parse is None:
            hex_s = " ".join(f"{x:02X}" for x in bs)
            return (0, "UNMAPPED_OR_BOUNDARY_ERR", f"Sequence [{hex_s}] from {A['name']} cannot be segmented into primary words of {B['name']}")
        if nonctrl_to_ctrl_hit is None:
            a_cc = P.ctrl_class_of_cp(_cps_ctrl_arg(a_cps))
            if a_cc not in ("C0", "C1", "CC_OTHER"):
                for b_cps in parse:
                    b_cc = P.ctrl_class_of_cp(_cps_ctrl_arg(b_cps))
                    if b_cc in ("C0", "C1", "CC_OTHER"):
                        nonctrl_to_ctrl_hit = (bs, _cps0(b_cps))
                        break

    if nonctrl_to_ctrl_hit:
        bs, cp = nonctrl_to_ctrl_hit
        hex_s = " ".join(f"{x:02X}" for x in bs)
        return (1, "NONCTRL_TO_CTRL", f"Sequence [{hex_s}] becomes control U+{cp:04X} in {B['name']}")

    if A["ctrl_zero"] and B["ctrl_zero"]:
        return (3, "CTRL_ZERO_MATCH", "Both encodings have zero control characters")
    if A["ctrl_map"] == B["ctrl_map"] and not A.get("has_multibyte_c1") and not B.get("has_multibyte_c1"):
        return (3, "CTRL_EXACT_MATCH", "100% lossless and identical control map")
    return (2, "CTRL_MISMATCH", "100% lossless & non-ctrl safe, control maps differ")


def find_cliques_or_eq_clusters(ids: list[str], adj_bidir: dict[str, set[str]]) -> list[list[str]]:
    """
    Find maximal / connected complete-equivalence clusters for bidirectional safety.
    Note: Since pairwise Cond1/Cond2/Cond3 compatibility on SBCS is largely an equivalence/intersection relation,
    let's find connected components first and check if each component is a true clique (or split into exact cliques!).
    """
    visited = set()
    clusters = []
    for start in sorted(ids):
        if start in visited:
            continue
        # BFS component
        comp = []
        q = [start]
        visited.add(start)
        while q:
            u = q.pop(0)
            comp.append(u)
            for v in adj_bidir[u]:
                if v not in visited:
                    visited.add(v)
                    q.append(v)
        # Verify if comp is a complete clique; if not, partition greedily into cliques
        if len(comp) == 1:
            clusters.append(comp)
            continue
        is_clique = all(v in adj_bidir[u] for i, u in enumerate(comp) for v in comp[i + 1:])
        if is_clique:
            clusters.append(sorted(comp))
        else:
            # Greedy clique cover within component
            rem = set(comp)
            while rem:
                seed = max(rem, key=lambda x: len(adj_bidir[x] & rem))
                clique = {seed}
                candidates = sorted(adj_bidir[seed] & rem, key=lambda x: -len(adj_bidir[x] & rem))
                for c in candidates:
                    if all(c in adj_bidir[m] for m in clique):
                        clique.add(c)
                clusters.append(sorted(clique))
                rem -= clique
    clusters.sort(key=lambda c: (-len(c), c[0]))
    return clusters



def iter_raw_spec_batches():
    """Yield raw specs parser-batch by parser-batch.

    Each batch list is released by the caller after its specs are
    profiled, so peak memory is one parser's output plus the retained
    canonical profiles -- not every raw table at once (several
    GB18030-grade tables carry ~1.1M mappings each).
    """
    for p in sorted((P.SOURCES / "icu-data/charset/data/ucm").glob("*.ucm")):
        s = P.parse_ucm_file(p)
        if s:
            yield ("icu-ucm", [s])
    # Case-insensitive filesystems (Windows) match *.TXT and *.txt to the
    # same files; deduplicate by lowercased path.
    _um = sorted({str(p).lower(): p for p in
                  list((P.SOURCES / "unicode-mappings").rglob("*.TXT")) +
                  list((P.SOURCES / "unicode-mappings").rglob("*.txt"))}.values())
    for p in _um:
        s = P.parse_unicode_mappings_file(p)
        if s:
            yield ("unicode-mappings", [s])
    for p in glibc_charmap_files():
        s = P.parse_glibc_charmap(p)
        if s:
            yield ("glibc", [s])
    for parser in (
        P.parse_libiconv_sbcs, P.iter_libiconv_probed, P.parse_jscodepage,
        P.iter_whatwg, P.parse_python_sbcs, P.parse_dotnet_codepages,
        P.parse_japanese_and_mainframe, P.parse_kreativekorp, P.parse_recode,
        P.parse_kermit, P.parse_perl_encode, P.parse_adobe_pdf_encodings,
        P.parse_cea608, P.parse_teletext_wst, P.parse_pcl_symbol_sets,
        P.parse_iana_missing_extra, P.iter_ruby_probed, P.iter_php_probed,
        P.parse_game_font_tables, P.parse_braille_ascii,
        P.parse_carrier_emoji_extension, P.parse_x68000,
        P.iter_openjdk_probed, P.parse_emacs_charsets,
        P.parse_mariadb_charsets, P.parse_mysql_charsets,
        P.parse_postgresql_encodings, P.parse_microsoft_codepages,
    ):
        batch = parser()
        yield (parser.__name__, batch)
        del batch


def _slim_profile_for_matrix(prof):
    """Drop profile parts the matrix/export path never reads.

    many_to_one_seqs is only counted (many_to_one_count) here; prefixes
    are only consulted when B is not prefix-free, so a prefix-free
    table can drop the set entirely (empty prefixes reads back as
    prefix-free in check_mbcs_to_mbcs).
    """
    if prof.get("many_to_one_seqs"):
        prof["many_to_one_seqs"] = set()
    if prof.get("prefixes") and prof.get("prefix_free"):
        prof["prefixes"] = set()
    dec = prof.get("dec_words")
    rt = prof.get("rt_words")
    if dec and rt and dec is not rt:
        # Most MBCS tables decode almost exactly their roundtrip words;
        # storing a second million-entry dict for a handful of |3 /
        # differing entries is the single largest retained cost.
        # Keep only the delta (None = word absent from dec_words).
        delta = {bs: cps for bs, cps in dec.items() if rt.get(bs) != cps}
        delta.update({bs: None for bs in rt if bs not in dec})
        if len(delta) * 4 < len(dec):
            prof["dec_words"] = rt
            prof["dec_delta"] = delta
    return prof


def collect_canonical(raw_summary=None, progress=None):
    """Stream-parse every source, profile each spec on arrival, and
    deduplicate incrementally by exact_sig.

    Only the current primary candidate per exact_sig is retained;
    duplicate profiles are freed immediately instead of after a full
    in-memory pass over all raw specs.  Returns
    (canonical_list, exact_groups, decode_distinct_count, raw_total).
    """
    import gc
    by_exact = {}   # exact_sig -> [primary_profile, aliases_list]
    decode_sigs = set()
    existing_ids = set()
    raw_total = 0

    def ingest(spec):
        nonlocal raw_total
        raw_total += 1
        existing_ids.add(spec["id"])
        if raw_summary is not None:
            raw_summary.append({
                "id": spec["id"],
                "name": spec["name"],
                "source": spec["source"],
                "uconv_class": spec["uconv_class"],
                "charset_family": spec["charset_family"],
                "mb_cur_min": spec["mb_cur_min"],
                "mb_cur_max": spec["mb_cur_max"],
                "mapping_count": len(spec["mappings"]),
            })
        prof = build_profile(spec)
        prof.setdefault("kind", classify_kind(spec, prof.get("model_type")))
        # Free the raw mappings before retaining anything else.
        spec["mappings"] = []
        del spec
        _slim_profile_for_matrix(prof)
        decode_sigs.add(prof["decode_sig"])
        alias = {"id": prof["id"], "name": prof["name"],
                 "source": prof["source"], "source_file": prof["source_file"]}
        entry = by_exact.get(prof["exact_sig"])
        if entry is None:
            by_exact[prof["exact_sig"]] = [prof, [alias]]
        else:
            entry[1].append(alias)
            # Keep only the pick_primary_spec winner; identical key
            # ordering to min() over the whole group.
            if pick_primary_spec([entry[0], prof]) is prof:
                entry[0] = prof
            # else: prof (a duplicate table) is dropped here.
        del prof

    for batch_name, batch in iter_raw_spec_batches():
        for spec in batch:
            ingest(spec)
        del batch
        gc.collect()
        if progress is not None:
            progress(batch_name, raw_total, len(by_exact))
    for spec in add_algorithmic_and_missing_specs(existing_ids):
        ingest(spec)
    del existing_ids
    gc.collect()

    canonical_list = []
    exact_groups = []
    for esig, (prim, aliases) in by_exact.items():
        prim["aliases"] = sorted(aliases, key=lambda z: (z["source"], z["id"]))
        prim["alias_count"] = len(aliases)
        canonical_list.append(prim)
        if len(aliases) > 1:
            exact_groups.append({
                "exact_sig": esig,
                "primary_id": prim["id"],
                "primary_name": prim["name"],
                "model_type": prim["model_type"],
                "count": len(aliases),
                "members": prim["aliases"],
            })
    del by_exact
    gc.collect()
    canonical_list.sort(key=lambda x: (x["model_type"], x["name"], x["id"]))
    return canonical_list, exact_groups, len(decode_sigs), raw_total


def main():
    print("Step 1: Parsing all raw sources (streaming)...")
    raw_summary = []
    canonical_list, exact_groups, decode_distinct, raw_total = collect_canonical(raw_summary)
    print(f"Total raw specs collected: {raw_total}")
    data_dir = ROOT / "data"
    data_dir.mkdir(exist_ok=True)
    (data_dir / "raw_parse_summary.json").write_text(json.dumps(raw_summary, ensure_ascii=False, indent=2), encoding="utf-8")
    del raw_summary

    n = len(canonical_list)
    print(f"Deduplicated raw specs -> {n} canonical distinct encodings ({decode_distinct} decode-distinct).")

    print(f"Step 3: Verifying {n} x {n} = {n*n:,} directed pairs...")
    matrix_rows = []
    adj_bidir = {1: defaultdict(set), 2: defaultdict(set), 3: defaultdict(set)}
    counts_by_level = {0: 0, 1: 0, 2: 0, 3: 0}

    # Compact 1-byte-per-pair storage (~1.4 MB total)
    levels = [bytearray(n) for _ in range(n)]
    mbcs_pair_reasons = {}

    for i, A in enumerate(canonical_list):
        if i % 50 == 0:
            print(f"  row {i}/{n} {A['id']}", flush=True)
        row = levels[i]
        a_mb = A["mb_cur_max"] > 1
        for j, B in enumerate(canonical_list):
            lvl, code, detail = check_pair(A, B)
            row[j] = lvl
            if i != j:
                counts_by_level[lvl] += 1
                if a_mb and B["mb_cur_max"] > 1:
                    if lvl >= 1 or A["model_type"] in ("UTF", "STATEFUL_7BIT", "ISO2022_ARIB") or B["model_type"] in ("UTF", "STATEFUL_7BIT", "ISO2022_ARIB"):
                        mbcs_pair_reasons[f"{i}:{j}"] = [lvl, code, detail]
        matrix_rows.append("".join(chr(48 + b) for b in row))
        # Free per-row caches: retaining every A's domain/sorted list and
        # every B's segmentation cache across 2,249 rows OOMs the VM.
        A.pop("_a_domain", None)
        A.pop("_sorted_domain", None)
        if i % 25 == 24:
            for _b in canonical_list:
                _c = _b.get("_seg_cache")
                if _c:
                    _c.clear()

    data_dir = ROOT / "data"
    data_dir.mkdir(exist_ok=True)

    # Stream one_way_pairs.csv directly to disk without holding 387k dicts in RAM
    one_way_count = 0
    diverse_one_way_utf_mbcs = []
    diverse_one_way_sbcs = []

    with open(data_dir / "one_way_pairs.csv", "w", newline="", encoding="utf-8") as f_ow:
        w_ow = csv.writer(f_ow)
        w_ow.writerow(["from_id", "from_name", "to_id", "to_name", "level", "pass_code", "reverse_fail_code", "reverse_fail_detail"])

        for i, A in enumerate(canonical_list):
            row_i = levels[i]
            for j in range(i + 1, n):
                B = canonical_list[j]
                l_ab = row_i[j]
                l_ba = levels[j][i]
                for k in (1, 2, 3):
                    if l_ab >= k and l_ba >= k:
                        adj_bidir[k][A["id"]].add(B["id"])
                        adj_bidir[k][B["id"]].add(A["id"])

                if (l_ab >= 1 and l_ba == 0) or (l_ba >= 1 and l_ab == 0):
                    one_way_count += 1
                    src_e, dst_e, lvl_ok = (A, B, l_ab) if (l_ab >= 1 and l_ba == 0) else (B, A, l_ba)
                    _, pass_code, _ = check_pair(src_e, dst_e)
                    _, fail_code, fail_detail = check_pair(dst_e, src_e)
                    w_ow.writerow([src_e["id"], src_e["name"], dst_e["id"], dst_e["name"], lvl_ok, pass_code, fail_code, fail_detail])
                    is_rich = any(k in src_e["id"] for k in ("std:", "jp:", "emoji:", "jef4j:", "arib:", "shift_jis", "euc", "gb", "big5", "cp932", "cp949", "cp950"))
                    if is_rich and len(diverse_one_way_utf_mbcs) < 1000:
                        diverse_one_way_utf_mbcs.append({
                            "from_id": src_e["id"], "from_name": src_e["name"],
                            "to_id": dst_e["id"], "to_name": dst_e["name"],
                            "level": lvl_ok, "pass_code": pass_code,
                            "reverse_fail_code": fail_code, "reverse_fail_detail": fail_detail,
                        })
                    elif (not is_rich) and len(diverse_one_way_sbcs) < 500:
                        diverse_one_way_sbcs.append({
                            "from_id": src_e["id"], "from_name": src_e["name"],
                            "to_id": dst_e["id"], "to_name": dst_e["name"],
                            "level": lvl_ok, "pass_code": pass_code,
                            "reverse_fail_code": fail_code, "reverse_fail_detail": fail_detail,
                        })

    diverse_one_way = (diverse_one_way_utf_mbcs + diverse_one_way_sbcs)[:1500]

    ids_all = [c["id"] for c in canonical_list]
    bidir_clusters = {
        "level1": [cl for cl in find_cliques_or_eq_clusters(ids_all, adj_bidir[1]) if len(cl) > 1],
        "level2": [cl for cl in find_cliques_or_eq_clusters(ids_all, adj_bidir[2]) if len(cl) > 1],
        "level3": [cl for cl in find_cliques_or_eq_clusters(ids_all, adj_bidir[3]) if len(cl) > 1],
    }

    print(f"Directed pair counts (i != j): {counts_by_level}")
    print(f"One-way safe pairs (A->B safe, B->A broken): {one_way_count}")
    print(f"Bidirectional cliques (>1): L1={len(bidir_clusters['level1'])}, L2={len(bidir_clusters['level2'])}, L3={len(bidir_clusters['level3'])}")

    # --- Export datasets ---
    exclude_keys = {
        "rt_words", "dec_words", "many_to_one_seqs", "ctrl_seqs",
        "valid_out_mask", "valid_dec_mask", "nonctrl_mask", "ctrl_mask",
        "bytes_used_nonctrl", "bytes_used_ctrl", "standalone_1byte_mask",
        "lead_byte_mask", "prefixes", "prefix_free", "dec_delta", "all_bytes_in_words_mask", "primary_rt_words", "_seg_cache", "_sorted_domain", "_a_domain",
    }
    def _norm_source_file(sf):
        # Portable relative path: no host-specific absolute paths or
        # Windows separators in published data.
        sf = str(sf).replace("\\", "/")
        i = sf.find(".sources/")
        return sf[i:] if i >= 0 else sf

    clean_canonical = []
    for c in canonical_list:
        item = {k: v for k, v in c.items() if k not in exclude_keys}
        item["source_file"] = _norm_source_file(item.get("source_file", ""))
        for _al in item.get("aliases", []):
            _al["source_file"] = _norm_source_file(_al.get("source_file", ""))
        item["ctrl_map"] = {str(k): v for k, v in c["ctrl_map"].items()}
        item["has_multibyte_c1"] = bool(c.get("has_multibyte_c1", False))
        _rt = c.get("rt_words") or {}
        _prim = c.get("primary_rt_words") or _rt
        item["has_non_utf8_out"] = any(not valid_utf8_word(w) for w in _prim)
        item["has_non_cesu8_out"] = any(not valid_cesu8_word(w) for w in _prim)
        item["has_non_mutf8_out"] = any(not valid_mutf8_word(w) for w in _prim)
        item["masks"] = {
            "valid_out": hex(c["valid_out_mask"]),
            "nonctrl": hex(c.get("nonctrl_mask", c.get("bytes_used_nonctrl", 0))),
            "ctrl": hex(c.get("ctrl_mask", c.get("bytes_used_ctrl", 0))),
            "standalone_1byte": hex(c["standalone_1byte_mask"]),
            "primary_standalone_1byte": hex(
                sum(1 << w[0] for w in (c.get("primary_rt_words") or set())
                    if len(w) == 1) & c["standalone_1byte_mask"]
                if c.get("primary_rt_words") is not None
                else c["standalone_1byte_mask"]),
            "lead_byte": hex(c["lead_byte_mask"]),
        }
        clean_canonical.append(item)

    (data_dir / "charsets_canonical.json").write_text(json.dumps(clean_canonical, ensure_ascii=False), encoding="utf-8")
    (data_dir / "equivalence_groups.json").write_text(json.dumps(exact_groups, ensure_ascii=False, indent=2), encoding="utf-8")
    (data_dir / "bidirectional_clusters.json").write_text(json.dumps(bidir_clusters, ensure_ascii=False, indent=2), encoding="utf-8")
    (data_dir / "one_way_pairs_sample.json").write_text(json.dumps(diverse_one_way, ensure_ascii=False, indent=2), encoding="utf-8")

    with open(data_dir / "charsets_canonical.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["id", "name", "source", "model_type", "charset_family", "mb_cur_min", "mb_cur_max", "defined_count", "hole_count", "c0_count", "c1_count", "c0_hijacked_count", "c1_graphic_count", "ctrl_zero", "self_roundtrip_safe", "fallback_count", "rev_fallback_count", "many_to_one_count", "alias_count", "exact_sig"])
        for c in canonical_list:
            w.writerow([c["id"], c["name"], c["source"], c["model_type"], c["charset_family"], c["mb_cur_min"], c["mb_cur_max"], c["defined_count"], c["hole_count"], c["c0_count"], c["c1_count"], len(c["c0_hijacked"]), len(c["c1_graphic"]), c["ctrl_zero"], c["self_roundtrip_safe"], c["fallback_count"], c["rev_fallback_count"], c["many_to_one_count"], c["alias_count"], c["exact_sig"]])

    # Fast SQLite database export (matrix rows + safe pairs + charsets + aliases)
    db_path = data_dir / "charset_reversibility.sqlite"
    if db_path.exists():
        db_path.unlink()
    conn = sqlite3.connect(db_path)
    cur = conn.cursor()
    cur.execute("PRAGMA synchronous = OFF")
    cur.execute("PRAGMA journal_mode = MEMORY")
    cur.execute("CREATE TABLE charsets (idx INTEGER PRIMARY KEY, id TEXT UNIQUE, name TEXT, source TEXT, model_type TEXT, charset_family TEXT, mb_cur_min INTEGER, mb_cur_max INTEGER, defined_count INTEGER, hole_count INTEGER, c0_count INTEGER, c1_count INTEGER, c0_hijacked_count INTEGER, c1_graphic_count INTEGER, ctrl_zero INTEGER, self_roundtrip_safe INTEGER, exact_sig TEXT, alias_count INTEGER)")
    cur.execute("CREATE TABLE aliases (canonical_id TEXT, raw_id TEXT, name TEXT, source TEXT, source_file TEXT)")
    cur.execute("CREATE TABLE matrix_rows (from_idx INTEGER PRIMARY KEY, row_levels TEXT)")
    cur.execute("CREATE TABLE safe_pairs (from_idx INTEGER, to_idx INTEGER, level INTEGER, PRIMARY KEY (from_idx, to_idx))")
    cur.execute("CREATE TABLE mbcs_diagnostics (pair_key TEXT PRIMARY KEY, level INTEGER, reason_code TEXT, detail TEXT)")

    for i, c in enumerate(canonical_list):
        cur.execute("INSERT INTO charsets VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)", (
            i, c["id"], c["name"], c["source"], c["model_type"], c["charset_family"],
            c["mb_cur_min"], c["mb_cur_max"], c["defined_count"], c["hole_count"],
            c["c0_count"], c["c1_count"], len(c["c0_hijacked"]), len(c["c1_graphic"]),
            int(c["ctrl_zero"]), int(c["self_roundtrip_safe"]), c["exact_sig"], c["alias_count"]
        ))
        cur.executemany("INSERT INTO aliases VALUES (?,?,?,?,?)", [
            (c["id"], al["id"], al["name"], al["source"], al["source_file"]) for al in c["aliases"]
        ])
        cur.execute("INSERT INTO matrix_rows VALUES (?,?)", (i, matrix_rows[i]))

    batch = []
    for i in range(n):
        row_i = levels[i]
        for j in range(n):
            if i != j and row_i[j] >= 1:
                batch.append((i, j, row_i[j]))
                if len(batch) >= 20000:
                    cur.executemany("INSERT INTO safe_pairs VALUES (?,?,?)", batch)
                    batch.clear()
    if batch:
        cur.executemany("INSERT INTO safe_pairs VALUES (?,?,?)", batch)
    cur.executemany("INSERT INTO mbcs_diagnostics VALUES (?,?,?,?)", [
        (k, v[0], v[1], v[2]) for k, v in mbcs_pair_reasons.items()
    ])
    conn.commit()
    conn.close()

    bundle = {
        "stats": {
            "raw_total": sum(c["alias_count"] for c in canonical_list),
            "canonical_total": n,
            "decode_distinct_total": decode_distinct,
            "exact_merged_groups": len(exact_groups),
            "source_counts": {},
            "model_counts": {mt: sum(1 for c in canonical_list if c["model_type"] == mt) for mt in sorted({c["model_type"] for c in canonical_list})},
            "pair_counts_directed": counts_by_level,
            "one_way_count": one_way_count,
            "bidir_cliques": {k: len(v) for k, v in bidir_clusters.items()},
        },
        "charsets": clean_canonical,
        "matrix_rows": matrix_rows,
        "bidir_clusters": bidir_clusters,
        "one_way_pairs_summary": diverse_one_way,
        "mbcs_pair_reasons": mbcs_pair_reasons,
    }
    # Recompute exact source_counts across all aliases
    sc = defaultdict(int)
    for c in canonical_list:
        for al in c["aliases"]:
            sc[al["source"]] += 1
    bundle["stats"]["source_counts"] = dict(sorted(sc.items()))

    pub_data = ROOT / "public/data"
    pub_data.mkdir(parents=True, exist_ok=True)
    (pub_data / "explorer_bundle.json").write_text(json.dumps(bundle, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    (data_dir / "analysis_stats.json").write_text(json.dumps(bundle["stats"], ensure_ascii=False, indent=2), encoding="utf-8")
    print("Exported all datasets successfully!")
    print("public/data/explorer_bundle.json size:", round((pub_data / "explorer_bundle.json").stat().st_size / 1024, 1), "KB")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""
Export per-canonical-charset converter tables for the web UI.

Reads data/charsets_canonical.json (produced by analyze_all.py), re-parses
the raw specs with the same parser list/order as analyze_all.main(), and
writes lazy-loadable table files under public/converter/:

  public/converter/index.json          one entry per canonical charset,
                                        in canonical (matrix) order
  public/converter/t/<idx>.json.gz     decode/encode table for entry idx
  public/converter/aux.json.gz         sub-charset tables (JIS X 0208 etc.)
                                        used by the stateful drivers

Matching: a spec is exported when its id equals a canonical id; its
exact_sig (via analyze_all.build_profile) is verified against the
canonical exact_sig and mismatches are warned/counted (a stale canonical
file shows up here).  Canonical entries not found by id fall back to a
second streaming pass matching by exact_sig (full runs only, or with
--fallback).  Specs are streamed group by group and dropped after use so
the GB18030-class tables (1.1M words) are never all resident at once;
profiles are built only for specs that match a wanted canonical id.

Table formats (v1):
  sbcs : {"v":1,"id":...,"format":"sbcs",
          "slots":[cp|[cp,...]|null x256], "flags":[0|3|null x256],
          "e":[[byte, cp|[cp,...]], ...]}          # encode-only |1/|4
          Encode is derived: smallest flag-0 byte per slot value, plus "e".
  words: {"v":1,"id":...,"format":"words","maxLen":n,
          "d":[[bytesInt, len, cp|[cp,...], flag], ...],
          "e":[[cp|[cp,...], bytesInt, len], ...]} # encode-only / conflicts
          flag: 0=primary roundtrip (encode derivable from "d"),
                4=roundtrip duplicate (decode only for the converter),
                3=decode-only (|3), 5=primary but decode value differs
                (its encode entry is in "e").
          Decode is longest-match over "d"; encode is longest
          codepoint-sequence match over primary "d" entries plus "e".

Algorithmic canonical entries (exact_sig "ALGO:<name>": UTF-8/16/32,
CESU-8, MUTF-8, UTF-7/-IMAP, HZ, ISO-2022 family, CP50220/21/22) get no
table file; the index records "driver": "<name>" and the frontend
implements the driver (stateful ones use aux.json.gz sub-tables).

Aux tables are probed from the running Python's codecs (the same
python-encodings source family already in the dataset) and documented
in the index; they only serve the ISO-2022/HZ drivers.

Usage:
  python3 scripts/export_converter_data.py            # full export
  python3 scripts/export_converter_data.py --limit 5 --out /tmp/conv
  python3 scripts/export_converter_data.py --only std:utf-8,whatwg:big5
"""
import argparse
import gzip
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import parse_all as P
import analyze_all as A


# ---------------------------------------------------------------- specs

def iter_specs():
    """Yield raw specs in the same order as analyze_all.main().

    Keep this list in sync with analyze_all.main(); file-based sources
    are yielded one at a time, list parsers are drained and dropped.
    """
    for p in sorted((P.SOURCES / "icu-data/charset/data/ucm").glob("*.ucm")):
        s = P.parse_ucm_file(p)
        if s:
            yield s
    _um = sorted({str(p).lower(): p for p in
                  list((P.SOURCES / "unicode-mappings").rglob("*.TXT")) +
                  list((P.SOURCES / "unicode-mappings").rglob("*.txt"))}.values())
    for p in _um:
        s = P.parse_unicode_mappings_file(p)
        if s:
            yield s
    for p in A.glibc_charmap_files():
        s = P.parse_glibc_charmap(p)
        if s:
            yield s
    list_parsers = [
        P.parse_libiconv_sbcs,
        P.parse_libiconv_probed,
        P.parse_jscodepage,
        P.parse_whatwg,
        P.parse_python_sbcs,
        P.parse_dotnet_codepages,
        P.parse_japanese_and_mainframe,
        P.parse_kreativekorp,
        P.parse_recode,
        P.parse_kermit,
        P.parse_perl_encode,
        P.parse_adobe_pdf_encodings,
        P.parse_cea608,
        P.parse_teletext_wst,
        P.parse_pcl_symbol_sets,
        P.parse_iana_missing_extra,
        P.parse_ruby_probed,
        P.parse_php_probed,
        P.parse_game_font_tables,
        P.parse_braille_ascii,
        P.parse_carrier_emoji_extension,
        P.parse_x68000,
        P.parse_openjdk_probed,
        P.parse_emacs_charsets,
        P.parse_mariadb_charsets,
        P.parse_mysql_charsets,
        P.parse_postgresql_encodings,
        P.parse_microsoft_codepages,
    ]
    for fn in list_parsers:
        specs = fn()
        for s in specs:
            yield s
        del specs
    # Algorithmic / missing specs are appended to an empty list; the
    # glibc-fixup part re-checks existing ids, so pass the ids it would
    # otherwise duplicate by giving it a list seeded with glibc ids is
    # unnecessary: fixup specs get glibc:* ids that either already
    # matched a canonical entry above (duplicate yield, skipped by the
    # exporter) or are genuinely missing charmaps.
    for s in A.add_algorithmic_and_missing_specs([]):
        yield s


# ---------------------------------------------------------------- tables

def _cps_json(cps):
    return cps[0] if len(cps) == 1 else list(cps)


def _bytes_int(bs):
    v = 0
    for b in bs:
        v = (v << 8) | b
    return v


def build_sbcs_table(spec):
    """Mirror analyze_all.build_profile's SBCS slot construction."""
    slots = [None] * 256
    flags = [None] * 256
    encode_only = []          # (byte, cps) in source order, flag 1/4
    ignored_multibyte = 0
    for bs, cps, flag in spec["mappings"]:
        if len(bs) != 1:
            ignored_multibyte += 1
            continue
        b = bs[0]
        if flag in (1, 4):
            encode_only.append((b, tuple(cps)))
            continue
        if flag == 2:
            continue
        cp = cps[0] if len(cps) == 1 else tuple(cps)
        if slots[b] is None:
            slots[b] = cp
            flags[b] = flag
        elif flags[b] != 0 and flag == 0:
            slots[b] = cp
            flags[b] = flag
    # Primary encode targets: smallest flag-0 byte per slot value.
    primary_cps = set()
    for b in range(256):
        if slots[b] is not None and flags[b] == 0:
            v = slots[b]
            primary_cps.add((v,) if isinstance(v, int) else v)
    e = []
    seen = set()
    for b, cps in encode_only:
        if cps in primary_cps or cps in seen:
            continue
        seen.add(cps)
        e.append([b, _cps_json(cps)])
    table = {
        "v": 1,
        "id": spec["id"],
        "format": "sbcs",
        "slots": [list(s) if isinstance(s, tuple) else s for s in slots],
        "flags": flags,
        "e": e,
    }
    stats = {"words": sum(1 for s in slots if s is not None),
             "encode_only": len(e),
             "ignored_multibyte": ignored_multibyte}
    return table, stats


def build_words_table(spec):
    """Mirror analyze_all.build_mbcs_profile's dec/rt word construction."""
    rt_words = {}     # bytes -> cps (|0), insertion order = source order
    dec_words = {}    # bytes -> cps (|0 or |3), first wins
    encode_only = []  # (bytes, cps) flag 1/4 in source order
    for bs, cps, flag in spec["mappings"]:
        bs = tuple(bs)
        cps = tuple(cps)
        if flag in (1, 4):
            encode_only.append((bs, cps))
            continue
        if flag == 2:
            continue
        if bs not in dec_words:
            dec_words[bs] = cps
        if flag == 0:
            rt_words[bs] = cps
    no_rt = not rt_words
    if no_rt:
        # analyze treats dec_words as the output vocabulary here.
        primary = {}
        seen = set()
        for bs, cps in dec_words.items():
            if cps not in seen:
                seen.add(cps)
                primary[bs] = cps
    else:
        primary = {}
        seen = set()
        for bs, cps in rt_words.items():
            if cps not in seen:
                seen.add(cps)
                primary[bs] = cps
    primary_cps = set(primary.values())
    d = []
    e = []
    for bs, cps in dec_words.items():
        if bs in primary:
            if primary[bs] == cps:
                flag = 0
            else:
                flag = 5
                e.append([_cps_json(primary[bs]), _bytes_int(bs), len(bs)])
        elif bs in rt_words:
            flag = 4
        elif no_rt:
            flag = 4
        else:
            flag = 3
        d.append([_bytes_int(bs), len(bs), _cps_json(cps), flag])
    seen_e = set()
    for bs, cps in encode_only:
        if cps in primary_cps or cps in seen_e:
            continue
        seen_e.add(cps)
        e.append([_cps_json(cps), _bytes_int(bs), len(bs)])
    d.sort(key=lambda row: (row[1], row[0]))
    table = {
        "v": 1,
        "id": spec["id"],
        "format": "words",
        "maxLen": max((len(bs) for bs in dec_words), default=0),
        "d": d,
        "e": e,
    }
    stats = {"words": len(d), "encode_only": len(e), "no_rt": no_rt}
    return table, stats


SBCS_MODELS = {"SBCS_7BIT", "SBCS_8BIT", "EBCDIC_SBCS"}


def build_table(spec, canonical):
    if canonical["model_type"] in SBCS_MODELS:
        return build_sbcs_table(spec)
    return build_words_table(spec)


# ---------------------------------------------------------------- aux

def _probe_pair_table(codec, prefix=b"", offset=0x80):
    """2-byte ku/ten table: decode prefix+(b1+off)(b2+off) via codec."""
    d = []
    for b1 in range(0x21, 0x7F):
        for b2 in range(0x21, 0x7F):
            raw = prefix + bytes([b1 + offset, b2 + offset])
            try:
                txt = raw.decode(codec)
            except (UnicodeDecodeError, LookupError):
                continue
            cps = tuple(ord(ch) for ch in txt)
            if not cps:
                continue
            d.append([(b1 << 8) | b2, 2, _cps_json(cps), 0])
    return {"v": 1, "format": "words", "maxLen": 2, "d": d, "e": []}


def _probe_sbcs_gl(codec):
    """Single-byte GL table: byte 0x20..0x7F -> cp (codec byte = +0x80)."""
    slots = [None] * 256
    flags = [None] * 256
    for b in range(0x20, 0x80):
        try:
            txt = bytes([b + 0x80]).decode(codec)
        except (UnicodeDecodeError, LookupError):
            continue
        if len(txt) == 1:
            slots[b] = ord(txt)
            flags[b] = 0
    return {"v": 1, "format": "sbcs", "slots": slots, "flags": flags, "e": []}


def _aux_from_ucm(filename):
    path = P.SOURCES / "icu-data/charset/data/ucm" / filename
    spec = P.parse_ucm_file(path) if path.exists() else None
    if not spec:
        print(f"warning: aux UCM not found: {path}")
        return {"v": 1, "format": "words", "maxLen": 2, "d": [], "e": []}
    table, _ = build_words_table(spec)
    table.pop("id", None)
    return table


def build_aux():
    """Sub-charset tables for the ISO-2022 / HZ drivers.

    Probed from the running Python's codecs; ku/ten byte pairs are the
    0x21..0x7E form used inside ISO-2022 escape sequences.
    """
    aux = {
        "jis0208": _probe_pair_table("euc_jp"),
        "jis0212": _probe_pair_table("euc_jp", prefix=b"\x8f"),
        "jis0213_1": _probe_pair_table("euc_jis_2004"),
        "jis0213_2": _probe_pair_table("euc_jis_2004", prefix=b"\x8f"),
        "gb2312": _probe_pair_table("gb2312"),
        "ksc5601": _probe_pair_table("euc_kr"),
        # Python has no euc_tw codec; CNS 11643 planes come from the
        # icu-data UCM tables (already ku/ten 0x21..0x7E form).
        "cns11643_1": _aux_from_ucm("aix-CNS11643.1986_1-4.3.6.ucm"),
        "cns11643_2": _aux_from_ucm("aix-CNS11643.1986_2-4.3.6.ucm"),
        "iso8859_1_gl": _probe_sbcs_gl("iso8859_1"),
        "iso8859_7_gl": _probe_sbcs_gl("iso8859_7"),
    }
    # JIS X 0201 katakana (ESC ( I): byte 0x21..0x5F = U+FF61..U+FF9F.
    slots = [None] * 256
    flags = [None] * 256
    for b in range(0x21, 0x60):
        slots[b] = 0xFF61 + (b - 0x21)
        flags[b] = 0
    aux["jis0201_katakana"] = {"v": 1, "format": "sbcs",
                               "slots": slots, "flags": flags, "e": []}
    return aux


# ---------------------------------------------------------------- export

def write_json(path, obj, gzip_out=True):
    raw = json.dumps(obj, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    if gzip_out:
        level = 6 if len(raw) > 4_000_000 else 9
        data = gzip.compress(raw, compresslevel=level, mtime=0)
    else:
        data = raw
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return len(data), len(raw)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--canonical", default=str(ROOT / "data/charsets_canonical.json"))
    ap.add_argument("--out", default=str(ROOT / "public/converter"))
    ap.add_argument("--limit", type=int, default=None,
                    help="stop after exporting N canonical entries (partial index)")
    ap.add_argument("--only", default=None,
                    help="comma-separated canonical ids to export (partial index)")
    ap.add_argument("--no-gzip", action="store_true")
    ap.add_argument("--no-aux", action="store_true")
    ap.add_argument("--fallback", action="store_true",
                    help="exact_sig fallback pass even for partial runs")
    ap.add_argument("--no-verify-sig", action="store_true",
                    help="skip exact_sig verification (faster; not recommended)")
    args = ap.parse_args(argv)

    canonical = json.loads(Path(args.canonical).read_text(encoding="utf-8"))
    if isinstance(canonical, dict):
        canonical = canonical["charsets"]
    out_dir = Path(args.out)
    gzip_out = not args.no_gzip
    ext = ".json.gz" if gzip_out else ".json"
    partial = args.limit is not None or args.only is not None

    only = set(args.only.split(",")) if args.only else None
    wanted = {}   # id -> (idx, canonical entry)
    for idx, c in enumerate(canonical):
        if only is not None and c["id"] not in only:
            continue
        wanted[c["id"]] = (idx, c)
    if only is not None:
        unknown = only - set(wanted)
        if unknown:
            print(f"warning: --only ids not in canonical: {sorted(unknown)}")

    entries = {}  # idx -> index entry
    warnings = {"sig_mismatch": [], "duplicate_spec_id": 0,
                "ignored_multibyte": 0, "no_rt": [], "fallback_used": []}
    exported_ids = set()
    total_bytes = 0
    total_raw = 0

    def export_spec(spec, idx, c, via_fallback=False):
        nonlocal total_bytes, total_raw
        entry = {
            "idx": idx,
            "id": c["id"],
            "name": c["name"],
            "source": c["source"],
            "model_type": c["model_type"],
            "kind": c.get("kind", "encoding"),
            "mb_cur_min": c["mb_cur_min"],
            "mb_cur_max": c["mb_cur_max"],
            "defined_count": c["defined_count"],
            "aliases": [a["id"] for a in c.get("aliases", [])],
        }
        if str(c["exact_sig"]).startswith("ALGO:"):
            entry["driver"] = str(c["exact_sig"])[5:]
            entries[idx] = entry
            exported_ids.add(c["id"])
            return
        if not args.no_verify_sig and not via_fallback:
            prof = A.build_profile(spec)
            if prof["exact_sig"] != c["exact_sig"]:
                warnings["sig_mismatch"].append(
                    (c["id"], c["exact_sig"], prof["exact_sig"]))
            del prof
        table, stats = build_table(spec, c)
        warnings["ignored_multibyte"] += stats.get("ignored_multibyte", 0)
        if stats.get("no_rt"):
            warnings["no_rt"].append(c["id"])
        rel = f"t/{idx:04d}{ext}"
        size, raw = write_json(out_dir / rel, table, gzip_out)
        total_bytes += size
        total_raw += raw
        entry["file"] = rel
        entry["format"] = table["format"]
        entry["words"] = stats["words"]
        entry["bytes"] = size
        entry["raw_bytes"] = raw
        if via_fallback:
            entry["via_exact_sig_fallback"] = True
            warnings["fallback_used"].append(c["id"])
        entries[idx] = entry
        exported_ids.add(c["id"])

    # Pass 1: match by canonical id, streaming.
    seen_spec_ids = set()
    for spec in iter_specs():
        sid = spec["id"]
        if sid in seen_spec_ids:
            warnings["duplicate_spec_id"] += 1
            continue
        seen_spec_ids.add(sid)
        hit = wanted.get(sid)
        if hit is None or sid in exported_ids:
            continue
        idx, c = hit
        export_spec(spec, idx, c)
        del spec
        if args.limit is not None and len(entries) >= args.limit:
            break
        if len(exported_ids) >= len(wanted):
            break

    missing = [c for cid, (idx, c) in wanted.items() if cid not in exported_ids]

    # Pass 2 (fallback): match missing canonical entries by exact_sig.
    if missing and (not partial or args.fallback):
        by_sig = {c["exact_sig"]: (idx, c) for idx, c in
                  ((wanted[c["id"]][0], c) for c in missing)}
        print(f"fallback pass: {len(missing)} canonical entries not found by id")
        for spec in iter_specs():
            if not by_sig:
                break
            if spec["id"] in exported_ids:
                continue
            prof = A.build_profile(spec)
            hit = by_sig.pop(prof["exact_sig"], None)
            del prof
            if hit is None:
                continue
            idx, c = hit
            export_spec(spec, idx, c, via_fallback=True)
            del spec
        missing = [c for c in missing if c["id"] not in exported_ids]

    # Aux sub-tables for stateful drivers.
    aux_info = None
    if not args.no_aux:
        aux = build_aux()
        size, raw = write_json(out_dir / f"aux{ext}", aux, gzip_out)
        total_bytes += size
        total_raw += raw
        aux_info = {
            "file": f"aux{ext}",
            "bytes": size,
            "raw_bytes": raw,
            "tables": {k: (len(v["d"]) if v["format"] == "words"
                           else sum(1 for s in v["slots"] if s is not None))
                       for k, v in aux.items()},
            "provenance": "probed from Python codecs (euc_jp/euc_jis_2004/"
                          "gb2312/euc_kr/iso8859_1/iso8859_7); cns11643_1/2 "
                          "from icu-data UCM; jis0201_katakana by formula",
        }

    index = {
        "v": 1,
        "partial": partial,
        "canonical_total": len(canonical),
        "exported": len(entries),
        "missing": [] if partial else [c["id"] for c in missing],
        "missing_count": len(missing),
        "aux": aux_info,
        "entries": [entries[i] for i in sorted(entries)],
    }
    size, raw = write_json(out_dir / "index.json", index, gzip_out=False)
    total_bytes += size
    total_raw += raw

    # Full run: drop stale table files from a previous canonical set.
    if not partial:
        keep = {e["file"] for e in entries.values() if "file" in e}
        tdir = out_dir / "t"
        if tdir.is_dir():
            for f in tdir.iterdir():
                if f.is_file() and f"t/{f.name}" not in keep:
                    f.unlink()
                    print(f"removed stale {f}")

    print(f"canonical: {len(canonical)}  wanted: {len(wanted)}  "
          f"exported: {len(entries)}  missing: {len(missing)}")
    drivers = sum(1 for e in entries.values() if "driver" in e)
    print(f"drivers (no table): {drivers}  tables: {len(entries) - drivers}")
    print(f"output: {total_bytes:,} bytes ({total_raw:,} raw) -> {out_dir}")
    if missing:
        print(f"missing ids (first 20): {[c['id'] for c in missing[:20]]}")
    if warnings["sig_mismatch"]:
        print(f"exact_sig mismatches: {len(warnings['sig_mismatch'])} "
              f"(first 10: {warnings['sig_mismatch'][:10]})")
    if warnings["duplicate_spec_id"]:
        print(f"duplicate spec ids skipped: {warnings['duplicate_spec_id']}")
    if warnings["ignored_multibyte"]:
        print(f"multibyte mappings ignored in SBCS tables: "
              f"{warnings['ignored_multibyte']}")
    if warnings["no_rt"]:
        print(f"words tables with no |0 mappings (decode vocab used for "
              f"encode): {len(warnings['no_rt'])} {warnings['no_rt'][:10]}")
    if warnings["fallback_used"]:
        print(f"exported via exact_sig fallback: {warnings['fallback_used']}")
    return 0 if not missing or partial else 1


if __name__ == "__main__":
    raise SystemExit(main())

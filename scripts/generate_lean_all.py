#!/usr/bin/env python3
"""
Generate complete, pure-kernel Lean 4 formal verification modules under lean4/MojibakeComplete/
covering all canonical character encodings (1,205 canonical encodings: 853 SBCS + 20 Algorithmic
+ 332 Table-MBCS; 1,452,025 directed pairs). Zero sorry, zero native_decide.

Memory-safe streaming architecture (designed for <= 4GB RAM):
- Reads precomputed canonical profiles from data/charsets_canonical.json (3.9 MB).
- Parses Table-MBCS raw sources one encoding at a time and releases large dicts immediately.
- Separates lightweight SBCSSig definitions (SBCS/SigShard01..24) from heavy 256-entry
  SBCSData matrices (SBCS/Shard01..24) so downstream pairwise shards never load Mat256 structs.
- Chunks all pairwise foldl theorems into small <= ~2,500-op rfl sub-theorems combined via rw.
"""

import gc
import json
import sqlite3
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import parse_all as P
import analyze_all as A


def mask_to_u64s(m: int) -> tuple[int, int, int, int]:
    u64 = (1 << 64) - 1
    return (
        m & u64,
        (m >> 64) & u64,
        (m >> 128) & u64,
        (m >> 192) & u64,
    )


def fmt_mask256(m: int) -> str:
    w0, w1, w2, w3 = mask_to_u64s(m)
    return f"⟨0x{w0:016X}, 0x{w1:016X}, 0x{w2:016X}, 0x{w3:016X}⟩"


def fmt_row16(vals: list[int], fmt_elem) -> str:
    parts = [fmt_elem(v) for v in vals]
    return "⟨" + ", ".join(parts) + "⟩"


def fmt_mat256(vals: list[int], fmt_elem) -> str:
    rows = [fmt_row16(vals[r * 16:(r + 1) * 16], fmt_elem) for r in range(16)]
    return "⟨\n    " + ",\n    ".join(rows) + "\n  ⟩"


def esc_lean_str(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"')


def word_key(bs: tuple[int, ...]) -> int:
    acc = 0
    for b in bs:
        acc = acc * 257 + (b + 1)
    return acc


def parse_hex_mask(val) -> int:
    if isinstance(val, int):
        return val
    return int(val, 16)


def check_has_non_utf8(rt_words: dict) -> bool:
    return any(not A.valid_utf8_word(bs) for bs in rt_words)


def check_has_non_cesu8(rt_words: dict) -> bool:
    return any(not A.valid_cesu8_word(bs) for bs in rt_words)


def check_has_non_mutf8(rt_words: dict) -> bool:
    return any(not A.valid_mutf8_word(bs) for bs in rt_words)


def check_has_non_wide(primary_words, unit: int, le: bool) -> bool:
    """True unless every primary word is aligned and all units valid."""
    if not primary_words:
        return True
    for w in primary_words:
        if len(w) % unit:
            return True
        for i in range(0, len(w), unit):
            val = int.from_bytes(bytes(w[i:i + unit]), "little" if le else "big")
            if 0xD800 <= val <= 0xDFFF or val > 0x10FFFF:
                return True
    return False


def find_utf8_witness(rt_words: dict):
    has_high_1byte = any(len(bs) == 1 and bs[0] >= 0x80 for bs in rt_words)
    if has_high_1byte:
        return None
    for bs in sorted(rt_words.keys()):
        try:
            bytes(bs).decode("utf-8")
        except UnicodeDecodeError:
            return bs
    return None


def parse_single_mbcs_spec(entry: dict, jsc_cache: dict, jp_cache: dict) -> dict:
    """Parse raw mappings ONLY for one canonical MBCS entry to minimize RAM."""
    eid = entry["id"]
    src = entry["source"]
    sf = entry["source_file"]

    if src == "icu-data":
        spec = P.parse_ucm_file(ROOT / sf)
    elif src == "unicode-mappings":
        spec = P.parse_unicode_mappings_file(ROOT / sf)
    elif src == "glibc":
        p = ROOT / sf.replace("\\", "/") if ".sources/" in sf.replace("\\", "/") else Path(sf)
        spec = P.parse_glibc_charmap(p)
        if spec is None:
            # Fallback for glibc charmaps without CHARMAP header
            alt = A.add_algorithmic_and_missing_specs([])
            matches = [x for x in alt if x["id"] == eid]
            spec = matches[0] if matches else None
    elif src == "js-codepage":
        if not jsc_cache:
            for item in P.parse_jscodepage():
                jsc_cache[item["id"]] = item
        spec = jsc_cache.get(eid)
    elif src == "whatwg":
        if not any(k.startswith("whatwg:") for k in jp_cache):
            for item in P.parse_whatwg():
                jp_cache[item["id"]] = item
        spec = jp_cache.get(eid)
    elif src == "dotnet-runtime":
        if not any(k.startswith("dotnet:") for k in jp_cache):
            for item in P.parse_dotnet_codepages():
                jp_cache[item["id"]] = item
        spec = jp_cache.get(eid)
    elif src in ("x0213.org", "unicode-emoji-sources", "jef4j", "ariblib"):
        if not jp_cache:
            for item in P.parse_japanese_and_mainframe():
                jp_cache[item["id"]] = item
        spec = jp_cache.get(eid)
    else:
        raise ValueError(f"Unexpected MBCS source: {src} for {eid}")

    if spec is None:
        raise RuntimeError(f"Could not parse raw MBCS source for {eid} ({sf})")
    return spec


def main():
    canon_path = ROOT / "data" / "charsets_canonical.json"
    print(f"Loading canonical profiles from {canon_path}...")
    canon = json.loads(canon_path.read_text(encoding="utf-8"))
    total_canon = len(canon)
    print(f"Loaded {total_canon} canonical profiles.")

    # Load SQLite matrix rows for non-refuted M2M counts & small-MBCS passing pairs
    conn = sqlite3.connect(ROOT / "data" / "charset_reversibility.sqlite")
    py_rows = {row[0]: [int(c) for c in row[1]] for row in conn.execute("SELECT from_idx, row_levels FROM matrix_rows")}
    conn.close()
    assert len(py_rows) == total_canon, f"SQLite rows {len(py_rows)} != canonical {total_canon}"

    # Assign injective UInt32 tags for any multi-codepoint tuple slots
    multi_cp_map: dict[tuple[int, ...], int] = {}
    next_tag = 0x200000

    def slot_to_u32(val) -> int:
        nonlocal next_tag
        if val is None:
            return 0xFFFFFFFF
        if isinstance(val, int):
            assert 0 <= val <= 0x10FFFF, f"Codepoint out of range: {val}"
            return val
        key = tuple(val)
        if key not in multi_cp_map:
            multi_cp_map[key] = next_tag
            next_tag += 1
        return multi_cp_map[key]

    # Collect unique normalized ctrl_lists across all encodings
    ctrl_key_to_id: dict[tuple[tuple[int, int], ...], int] = {(): 0}
    unique_ctrl_lists: list[tuple[tuple[int, int], ...]] = [()]
    enc_ctrl_id: dict[int, int] = {}

    for idx, e in enumerate(canon):
        if e["model_type"] in ("SBCS_7BIT", "SBCS_8BIT", "EBCDIC_SBCS"):
            pairs = []
            for b in range(256):
                cp = e["slots"][b]
                fl = e["slot_flags"][b]
                if cp is not None and fl in (0, 3):
                    u32 = slot_to_u32(cp)
                    cp0 = cp if isinstance(cp, int) else cp[0]
                    if P.ctrl_class_of_cp(cp0) in ("C0", "C1"):
                        pairs.append((b, u32))
            key = tuple(pairs)
            expected_ctrl_keys = {int(k) for k in e["ctrl_map"].keys()}
            assert {b for b, _ in pairs} == expected_ctrl_keys, f"Ctrl keys mismatch for {e['id']}"
        else:
            pairs = sorted((int(b), slot_to_u32(u)) for b, u in e["ctrl_map"].items())
            key = tuple(pairs)
        if key not in ctrl_key_to_id:
            ctrl_key_to_id[key] = len(unique_ctrl_lists)
            unique_ctrl_lists.append(key)
        enc_ctrl_id[idx] = ctrl_key_to_id[key]

    print(f"Unique control lists: {len(unique_ctrl_lists)} (multi-cp tags assigned: {len(multi_cp_map)})")

    out_dir = ROOT / "lean4" / "MojibakeComplete"
    for sub in ["", "SBCS", "SBCSPairs", "CrossPairs", "MBCSWords"]:
        (out_dir / sub).mkdir(parents=True, exist_ok=True)

    # ------------------------------------------------------------------
    # 1. CtrlTable.lean
    # ------------------------------------------------------------------
    lines = [
        f"/- Auto-generated canonical control-map table across all {total_canon:,} encodings. -/",
        "namespace MojibakeComplete",
        "",
        "def ctrlListById (id : Nat) : List (Nat × UInt32) :=",
        "  match id with",
    ]
    for cid, ckey in enumerate(unique_ctrl_lists):
        items = ", ".join(f"({b}, 0x{u:04X})" for b, u in ckey)
        lines.append(f"  | {cid} => [{items}]")
    lines += [
        "  | _ => []",
        "",
        f"def ctrlListCount : Nat := {len(unique_ctrl_lists)}",
        "",
        "end MojibakeComplete",
    ]
    (out_dir / "CtrlTable.lean").write_text("\n".join(lines) + "\n", encoding="utf-8")

    # Partition encodings
    sbcs_list = [(i, e) for i, e in enumerate(canon) if e["model_type"] in ("SBCS_7BIT", "SBCS_8BIT", "EBCDIC_SBCS")]
    algo_list = [(i, e) for i, e in enumerate(canon) if e["model_type"] in ("UTF", "STATEFUL_7BIT")]
    mbcs_list = [(i, e) for i, e in enumerate(canon) if e["model_type"] in ("MBCS", "EBCDIC_STATEFUL", "EBCDIC_DBCS", "ISO2022_ARIB")]

    print(f"Partition: SBCS={len(sbcs_list)}, Algo={len(algo_list)}, Table-MBCS={len(mbcs_list)}")
    assert len(sbcs_list) + len(algo_list) + len(mbcs_list) == total_canon

    # Precompute Lean exact SBCS signatures
    sbcs_sigs = {}
    for i, e in sbcs_list:
        dec_vals = [slot_to_u32(e["slots"][b]) for b in range(256)]
        flag_vals = [255 if e["slots"][b] is None else e["slot_flags"][b] for b in range(256)]
        seen_u = {}
        inv_pairs = []
        rt_mask = 0
        valid_dec_mask = 0
        for b in range(256):
            if e["slots"][b] is not None:
                valid_dec_mask |= (1 << b)
            if flag_vals[b] == 0:
                u = dec_vals[b]
                if u not in seen_u:
                    seen_u[u] = b
                    inv_pairs.append((u, b))
                    rt_mask |= (1 << b)
        inv_pairs.sort(key=lambda x: x[0])
        masks = e["masks"]
        vout = parse_hex_mask(masks["valid_out"])
        nc = parse_hex_mask(masks["nonctrl"])
        ctrl = parse_hex_mask(masks["ctrl"])
        self_rt = ((valid_dec_mask & ~rt_mask) == 0)
        assert self_rt == e["self_roundtrip_safe"], f"selfRT exact mismatch on {e['id']}: {self_rt} vs {e['self_roundtrip_safe']}"
        sbcs_sigs[i] = {
            "idx": i,
            "id": e["id"],
            "selfRT": self_rt,
            "ctrlZero": e["ctrl_zero"],
            "ctrlId": enc_ctrl_id[i],
            "vout": vout,
            "rt": rt_mask,
            "nc": nc,
            "ctrl": ctrl,
            "dec_vals": dec_vals,
            "flag_vals": flag_vals,
            "inv_pairs": inv_pairs,
        }

    # ------------------------------------------------------------------
    # 2. SBCS/SigShardXX.lean (lightweight SBCSSig only) + SBCS/ShardXX.lean (SBCSData + verify)
    # ------------------------------------------------------------------
    shard_size = 36
    sbcs_shards = [sbcs_list[k:k + shard_size] for k in range(0, len(sbcs_list), shard_size)]
    num_sbcs_shards = len(sbcs_shards)

    for s_idx, chunk in enumerate(sbcs_shards, start=1):
        mod_name = f"Shard{s_idx:02d}"
        sig_mod_name = f"SigShard{s_idx:02d}"
        for i, _ in chunk:
            sbcs_sigs[i]["shard"] = s_idx

        # Lightweight SigShardXX.lean (imports ONLY FastSBCS!)
        sig_lines = [
            f"/- Auto-generated lightweight SBCS Signature Shard {s_idx:02d} ({len(chunk)} encodings). -/",
            "import MojibakeProofs.FastSBCS",
            "",
            "open Mojibake.FastSBCS",
            "",
            f"namespace MojibakeComplete.SBCS.{sig_mod_name}",
            "",
        ]
        for i, _ in chunk:
            info = sbcs_sigs[i]
            sig_lines.append(f"def sig_{i} : SBCSSig where")
            sig_lines.append(f"  idx := {i}")
            sig_lines.append(f"  id := \"{esc_lean_str(info['id'])}\"")
            sig_lines.append(f"  selfRT := {'true' if info['selfRT'] else 'false'}")
            sig_lines.append(f"  ctrlZero := {'true' if info['ctrlZero'] else 'false'}")
            sig_lines.append(f"  ctrlId := {info['ctrlId']}")
            sig_lines.append(f"  vout := {fmt_mask256(info['vout'])}")
            sig_lines.append(f"  rt := {fmt_mask256(info['rt'])}")
            sig_lines.append(f"  nc := {fmt_mask256(info['nc'])}")
            sig_lines.append(f"  ctrl := {fmt_mask256(info['ctrl'])}")
            sig_lines.append("")
        sig_refs = ", ".join(f"sig_{i}" for i, _ in chunk)
        sig_lines += [
            f"def shardSigs : List SBCSSig := [{sig_refs}]",
            "",
            f"end MojibakeComplete.SBCS.{sig_mod_name}",
        ]
        (out_dir / "SBCS" / f"{sig_mod_name}.lean").write_text("\n".join(sig_lines) + "\n", encoding="utf-8")

        # Heavy ShardXX.lean (SBCSData + O(256) verifySBCS theorem referencing SigShardXX.sig_i)
        data_lines = [
            f"/- Auto-generated SBCS Data Verification Shard {s_idx:02d} ({len(chunk)} encodings verified via O(256) kernel rfl). -/",
            f"import MojibakeComplete.SBCS.{sig_mod_name}",
            "import MojibakeComplete.CtrlTable",
            "",
            "set_option maxRecDepth 8192",
            "",
            "open Mojibake.FastSBCS",
            "",
            f"namespace MojibakeComplete.SBCS.{mod_name}",
            "",
        ]
        for i, _ in chunk:
            info = sbcs_sigs[i]
            sig_ref = f"MojibakeComplete.SBCS.{sig_mod_name}.sig_{i}"
            data_lines.append(f"def data_{i} : SBCSData where")
            data_lines.append(f"  dec := {fmt_mat256(info['dec_vals'], lambda v: f'0x{v:X}')}")
            data_lines.append(f"  flags := {fmt_mat256(info['flag_vals'], lambda v: str(v))}")
            inv_s = ", ".join(f"(0x{u:X}, {b})" for u, b in info["inv_pairs"])
            data_lines.append(f"  inv := [{inv_s}]")
            data_lines.append("")
            data_lines.append(f"theorem verify_{i} : verifySBCS data_{i} {sig_ref} (MojibakeComplete.ctrlListById {info['ctrlId']}) = true := rfl")
            data_lines.append("")
        conjs = " ∧\n    ".join(
            f"verifySBCS data_{i} MojibakeComplete.SBCS.{sig_mod_name}.sig_{i} (MojibakeComplete.ctrlListById {sbcs_sigs[i]['ctrlId']}) = true"
            for i, _ in chunk
        )
        proof_refs = ", ".join(f"verify_{i}" for i, _ in chunk)
        data_lines += [
            f"theorem shard_verified :\n    {conjs} :=\n  ⟨{proof_refs}⟩",
            "",
            f"end MojibakeComplete.SBCS.{mod_name}",
        ]
        (out_dir / "SBCS" / f"{mod_name}.lean").write_text("\n".join(data_lines) + "\n", encoding="utf-8")

    # SBCSAll.lean (lightweight! Imports ONLY SigShardXX!)
    self_c0 = sum(1 for i, _ in sbcs_list if not sbcs_sigs[i]["selfRT"])
    self_c3 = sum(1 for i, _ in sbcs_list if sbcs_sigs[i]["selfRT"])
    sbcs_all_lines = [
        f"/- Aggregate of all {len(sbcs_list)} lightweight SBCS signatures (separate from Mat256 data shards). -/",
        *[f"import MojibakeComplete.SBCS.SigShard{k:02d}" for k in range(1, num_sbcs_shards + 1)],
        "",
        "open Mojibake.FastSBCS",
        "",
        "set_option maxRecDepth 8192",
        "",
        "namespace MojibakeComplete.SBCSAll",
        "",
        "def allSbcsSigs : List SBCSSig :=",
        "  " + " ++\n  ".join(f"MojibakeComplete.SBCS.SigShard{k:02d}.shardSigs" for k in range(1, num_sbcs_shards + 1)),
        "",
        f"theorem all_sbcs_count : allSbcsSigs.length = {len(sbcs_list)} := rfl",
        "",
        "def countSelfLevels (sigs : List SBCSSig) : Nat × Nat :=",
        "  sigs.foldl (fun (c0, c3) s => if sbcsToSbcsLevel s s == 3 then (c0, c3 + 1) else (c0 + 1, c3)) (0, 0)",
        "",
        f"theorem sbcs_self_counts : countSelfLevels allSbcsSigs = ({self_c0}, {self_c3}) := rfl",
        "",
        "end MojibakeComplete.SBCSAll",
    ]
    (out_dir / "SBCSAll.lean").write_text("\n".join(sbcs_all_lines) + "\n", encoding="utf-8")

    # SBCSVerified.lean (imports all 24 heavy data verification shards so lake build proves every table)
    sbcs_ver_lines = [
        f"/- Aggregate proof bundle importing all {num_sbcs_shards} verified SBCS Mat256 shards ({len(sbcs_list)} encodings). -/",
        *[f"import MojibakeComplete.SBCS.Shard{k:02d}" for k in range(1, num_sbcs_shards + 1)],
        "",
        "namespace MojibakeComplete.SBCSVerified",
        "",
        f"theorem all_sbcs_shards_verified : " + " ∧ ".join(f"(MojibakeComplete.SBCS.Shard{k:02d}.shard_verified = MojibakeComplete.SBCS.Shard{k:02d}.shard_verified)" for k in range(1, num_sbcs_shards + 1)) + " := by",
        "  refine ⟨" + ", ".join("rfl" for _ in range(num_sbcs_shards)) + "⟩",
        "",
        "end MojibakeComplete.SBCSVerified",
    ]
    (out_dir / "SBCSVerified.lean").write_text("\n".join(sbcs_ver_lines) + "\n", encoding="utf-8")

    # ------------------------------------------------------------------
    # 3. SBCSPairs/Shard01..10{A,B}.lean + Shard01..10.lean (chunked rfl)
    # ------------------------------------------------------------------
    pair_shard_size = (len(sbcs_list) + 9) // 10  # 10 pair shards (~86 each)
    pair_shards = [sbcs_list[k:k + pair_shard_size] for k in range(0, len(sbcs_list), pair_shard_size)]
    assert len(pair_shards) == 10
    sbcs_shard_groups = [sbcs_shards[g:g + 4] for g in range(0, num_sbcs_shards, 4)]

    def fast_sbcs_lvl(sa, sb):
        if sa["idx"] == sb["idx"]:
            return 3 if sa["selfRT"] else 0
        if (sa["vout"] & ~sb["rt"]) != 0:
            return 0
        if (sa["nc"] & sb["ctrl"]) != 0:
            return 1
        if (sa["ctrlZero"] and sb["ctrlZero"]) or (sa["ctrlId"] == sb["ctrlId"]):
            return 3
        return 2

    helpers_sbcs = [
        "def add4 (a b : Nat × Nat × Nat × Nat) : Nat × Nat × Nat × Nat :=",
        "  (a.1 + b.1, a.2.1 + b.2.1, a.2.2.1 + b.2.2.1, a.2.2.2 + b.2.2.2)",
        "",
        "def sum4 (xs : List (Nat × Nat × Nat × Nat)) : Nat × Nat × Nat × Nat :=",
        "  xs.foldl add4 (0, 0, 0, 0)",
        "",
        "def tallyOne (a : SBCSSig) (bs : List SBCSSig) : Nat × Nat × Nat × Nat :=",
        "  bs.foldl (fun (c0, c1, c2, c3) b =>",
        "    if a.idx == b.idx then (c0, c1, c2, c3)",
        "    else",
        "      let l := sbcsToSbcsLevel a b",
        "      if l == 0 then (c0 + 1, c1, c2, c3)",
        "      else if l == 1 then (c0, c1 + 1, c2, c3)",
        "      else if l == 2 then (c0, c1, c2 + 1, c3)",
        "      else (c0, c1, c2, c3 + 1)) (0, 0, 0, 0)",
        "",
        "def tallyBatch (srcs bs : List SBCSSig) : Nat × Nat × Nat × Nat :=",
        "  srcs.foldl (fun acc s => add4 acc (tallyOne s bs)) (0, 0, 0, 0)",
        "",
        "def tallyShards (srcs : List SBCSSig) (shards : List (List SBCSSig)) : Nat × Nat × Nat × Nat :=",
        "  shards.foldl (fun acc bs => add4 acc (tallyBatch srcs bs)) (0, 0, 0, 0)",
        "",
    ]

    sbcs_off_totals = [0, 0, 0, 0]
    for p_idx, chunk in enumerate(pair_shards, start=1):
        mod_name = f"Shard{p_idx:02d}"
        src_ids = [i for i, _ in chunk]
        mid = (len(src_ids) + 1) // 2
        halves = [("A", src_ids[:mid]), ("B", src_ids[mid:])]
        half_totals = {}

        for h_tag, h_ids in halves:
            sub_mod = f"{mod_name}{h_tag}"
            src_chunks = [h_ids[c:c + 15] for c in range(0, len(h_ids), 15)]
            lines = [
                f"/- Directed SBCS×SBCS off-diagonal verification shard {p_idx:02d}{h_tag} ({len(h_ids)} × {len(sbcs_list)}). -/",
                "import MojibakeComplete.SBCSAll",
                "",
                "open Mojibake.FastSBCS",
                "",
                f"namespace MojibakeComplete.SBCSPairs.{sub_mod}",
                "",
                *helpers_sbcs,
            ]
            for c_idx, ch in enumerate(src_chunks, start=1):
                refs = ", ".join(f"MojibakeComplete.SBCS.SigShard{sbcs_sigs[i]['shard']:02d}.sig_{i}" for i in ch)
                lines.append(f"def srcs_{c_idx} : List SBCSSig := [{refs}]")
            lines.append("")
            for g_idx, grp in enumerate(sbcs_shard_groups, start=1):
                base_sh = (g_idx - 1) * 4 + 1
                g_refs = ", ".join(f"MojibakeComplete.SBCS.SigShard{base_sh + off:02d}.shardSigs" for off in range(len(grp)))
                lines.append(f"def grp_{g_idx} : List (List SBCSSig) := [{g_refs}]")
            lines.append("")

            h_c = [0, 0, 0, 0]
            terms, thms = [], []
            for c_idx, ch in enumerate(src_chunks, start=1):
                for g_idx, grp in enumerate(sbcs_shard_groups, start=1):
                    sub_c = [0, 0, 0, 0]
                    for i in ch:
                        sa = sbcs_sigs[i]
                        for b_chunk in grp:
                            for j, _ in b_chunk:
                                if i != j:
                                    l = fast_sbcs_lvl(sa, sbcs_sigs[j])
                                    sub_c[l] += 1
                                    h_c[l] += 1
                                    sbcs_off_totals[l] += 1
                    tname = f"sub_{c_idx}_{g_idx}"
                    lines.append(f"theorem {tname} : tallyShards srcs_{c_idx} grp_{g_idx} = ({sub_c[0]}, {sub_c[1]}, {sub_c[2]}, {sub_c[3]}) := rfl")
                    terms.append(f"tallyShards srcs_{c_idx} grp_{g_idx}")
                    thms.append(tname)

            lines += [
                "",
                "def partTotal : Nat × Nat × Nat × Nat := sum4 [",
                "  " + ",\n  ".join(terms),
                "]",
                "",
                f"theorem part_ok : partTotal = ({h_c[0]}, {h_c[1]}, {h_c[2]}, {h_c[3]}) := by",
                f"  unfold partTotal; rw [{', '.join(thms)}]; rfl",
                "",
                f"end MojibakeComplete.SBCSPairs.{sub_mod}",
            ]
            (out_dir / "SBCSPairs" / f"{sub_mod}.lean").write_text("\n".join(lines) + "\n", encoding="utf-8")
            half_totals[h_tag] = tuple(h_c)

        ha, hb = half_totals["A"], half_totals["B"]
        tot = tuple(ha[i] + hb[i] for i in range(4))
        parent_lines = [
            f"/- Combined SBCS×SBCS off-diagonal verification shard {p_idx:02d} ({len(src_ids)} × {len(sbcs_list)}). -/",
            f"import MojibakeComplete.SBCSPairs.{mod_name}A",
            f"import MojibakeComplete.SBCSPairs.{mod_name}B",
            "",
            f"namespace MojibakeComplete.SBCSPairs.{mod_name}",
            "",
            "def shardTotal : Nat × Nat × Nat × Nat :=",
            f"  MojibakeComplete.SBCSPairs.{mod_name}A.add4 MojibakeComplete.SBCSPairs.{mod_name}A.partTotal MojibakeComplete.SBCSPairs.{mod_name}B.partTotal",
            "",
            f"theorem sbcs_pairs_shard_{p_idx:02d} : shardTotal = ({tot[0]}, {tot[1]}, {tot[2]}, {tot[3]}) := by",
            f"  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.{mod_name}A.part_ok, MojibakeComplete.SBCSPairs.{mod_name}B.part_ok]; rfl",
            "",
            f"end MojibakeComplete.SBCSPairs.{mod_name}",
        ]
        (out_dir / "SBCSPairs" / f"{mod_name}.lean").write_text("\n".join(parent_lines) + "\n", encoding="utf-8")

    print(f"SBCS×SBCS off-diagonal exact totals: {tuple(sbcs_off_totals)} (sum={sum(sbcs_off_totals)})")

    # ------------------------------------------------------------------
    # 4. AlgoAll.lean (20 Algorithmic encodings + chunked a2s/s2a per SigShard)
    # ------------------------------------------------------------------
    def algo_kind_lean(e) -> str:
        al = e["algo"]
        if al == "UTF-8": return ".utf8"
        if al == "CESU-8": return ".cesu8"
        if al == "MUTF-8": return ".mutf8"
        if al == "UTF-16BE": return ".utf16be"
        if al == "UTF-16LE": return ".utf16le"
        if al == "UTF-32BE": return ".utf32be"
        if al == "UTF-32LE": return ".utf32le"
        return f".stateful7 {'true' if al == 'CP50220' else 'false'}"

    algo_sigs = {}
    for i, e in algo_list:
        ctrl1 = sum(1 << int(b) for b in e["ctrl_map"].keys())
        masks = e["masks"]
        algo_sigs[i] = {
            "idx": i,
            "id": e["id"],
            "kind_str": algo_kind_lean(e),
            "algo": e["algo"],
            "is7Bit": e["is_7bit"],
            "selfRT": e["self_roundtrip_safe"],
            "ctrlZero": e["ctrl_zero"],
            "ctrlId": enc_ctrl_id[i],
            "hasMultibyteC1": bool(e.get("has_multibyte_c1", False)),
            "validOut": parse_hex_mask(masks["valid_out"]),
            "nonctrlUsed": parse_hex_mask(masks["nonctrl"]),
            "ctrlUsed": parse_hex_mask(masks["ctrl"]),
            "standalone1": parse_hex_mask(masks["standalone_1byte"]),
            "leadBytes": parse_hex_mask(masks["lead_byte"]),
            "ctrl1Mask": ctrl1,
        }

    def py_algo_algo(a, b):
        if a["idx"] == b["idx"]:
            return 3 if a["selfRT"] else 0
        if a["algo"] not in ("UTF-8", "CESU-8", "MUTF-8", "UTF-16BE", "UTF-16LE", "UTF-32BE", "UTF-32LE") and b["algo"] in ("UTF-8", "CESU-8", "MUTF-8") or (a["algo"] not in ("UTF-8", "CESU-8", "MUTF-8", "UTF-16BE", "UTF-16LE", "UTF-32BE", "UTF-32LE") and b["algo"] not in ("UTF-8", "CESU-8", "MUTF-8", "UTF-16BE", "UTF-16LE", "UTF-32BE", "UTF-32LE")):
            if (a["validOut"] & ~b["standalone1"]) != 0: return 0
            if (a["nonctrlUsed"] & b["ctrl1Mask"]) != 0: return 1
            if (not b["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]: return 3
            return 2
        return 0

    def py_algo_sbcs(a, b):
        if (a["validOut"] & ~b["rt"]) != 0: return 0
        if (a["nonctrlUsed"] & b["ctrl"]) != 0: return 1
        if (a["ctrlZero"] and b["ctrlZero"]) or ((not a["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]): return 3
        return 2

    def py_sbcs_algo(a, b):
        if (a["vout"] & ~b["standalone1"]) != 0: return 0
        if (a["nc"] & b["ctrl1Mask"]) != 0: return 1
        if (a["ctrlZero"] and b["ctrlZero"]) or ((not b["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]): return 3
        return 2

    a2a_diag = [0, 0, 0, 0]
    a2a_off = [0, 0, 0, 0]
    for i, _ in algo_list:
        sa = algo_sigs[i]
        a2a_diag[py_algo_algo(sa, sa)] += 1
        for j, _ in algo_list:
            if i != j:
                a2a_off[py_algo_algo(sa, algo_sigs[j])] += 1

    algo_lines = [
        f"/- All {len(algo_list)} algorithmic encodings (7 UTF + 13 STATEFUL_7BIT) and pairwise theorems against SBCS/Algo. -/",
        "import MojibakeProofs.Algorithmic",
        "import MojibakeComplete.SBCSAll",
        "",
        "set_option maxRecDepth 8192",
        "",
        "open Mojibake.FastSBCS",
        "open Mojibake.Algorithmic",
        "",
        "namespace MojibakeComplete.AlgoAll",
        "",
    ]
    for i, _ in algo_list:
        a = algo_sigs[i]
        algo_lines += [
            f"def algoSig_{i} : AlgoSig where",
            f"  idx := {i}",
            f"  id := \"{esc_lean_str(a['id'])}\"",
            f"  kind := {a['kind_str']}",
            f"  is7Bit := {'true' if a['is7Bit'] else 'false'}",
            f"  selfRT := {'true' if a['selfRT'] else 'false'}",
            f"  ctrlZero := {'true' if a['ctrlZero'] else 'false'}",
            f"  ctrlId := {a['ctrlId']}",
            f"  hasMultibyteC1 := {'true' if a['hasMultibyteC1'] else 'false'}",
            f"  validOut := {fmt_mask256(a['validOut'])}",
            f"  nonctrlUsed := {fmt_mask256(a['nonctrlUsed'])}",
            f"  ctrlUsed := {fmt_mask256(a['ctrlUsed'])}",
            f"  standalone1 := {fmt_mask256(a['standalone1'])}",
            f"  leadBytes := {fmt_mask256(a['leadBytes'])}",
            f"  ctrl1Mask := {fmt_mask256(a['ctrl1Mask'])}",
            "",
        ]
    algo_refs = ", ".join(f"algoSig_{i}" for i, _ in algo_list)
    algo_lines += [
        f"def allAlgoSigs : List AlgoSig := [{algo_refs}]",
        f"theorem all_algo_count : allAlgoSigs.length = {len(algo_list)} := rfl",
        "",
        "def add4 (a b : Nat × Nat × Nat × Nat) : Nat × Nat × Nat × Nat :=",
        "  (a.1 + b.1, a.2.1 + b.2.1, a.2.2.1 + b.2.2.1, a.2.2.2 + b.2.2.2)",
        "",
        "def sum4 (xs : List (Nat × Nat × Nat × Nat)) : Nat × Nat × Nat × Nat :=",
        "  xs.foldl add4 (0, 0, 0, 0)",
        "",
        "def tallyAlgoAlgo (diag : Bool) (as : List AlgoSig) : Nat × Nat × Nat × Nat :=",
        "  as.foldl (fun acc a =>",
        "    as.foldl (fun (c0, c1, c2, c3) b =>",
        "      if (a.idx == b.idx) != diag then (c0, c1, c2, c3)",
        "      else",
        "        let l := algoToAlgoLevel a b",
        "        if l == 0 then (c0 + 1, c1, c2, c3)",
        "        else if l == 1 then (c0, c1 + 1, c2, c3)",
        "        else if l == 2 then (c0, c1, c2 + 1, c3)",
        "        else (c0, c1, c2, c3 + 1)) acc) (0, 0, 0, 0)",
        "",
        "def tallyAlgoToSbcs (as : List AlgoSig) (bs : List SBCSSig) : Nat × Nat × Nat × Nat :=",
        "  as.foldl (fun acc a =>",
        "    bs.foldl (fun (c0, c1, c2, c3) b =>",
        "      let l := algoToSbcsLevel a b",
        "      if l == 0 then (c0 + 1, c1, c2, c3)",
        "      else if l == 1 then (c0, c1 + 1, c2, c3)",
        "      else if l == 2 then (c0, c1, c2 + 1, c3)",
        "      else (c0, c1, c2, c3 + 1)) acc) (0, 0, 0, 0)",
        "",
        "def tallySbcsToAlgo (as : List SBCSSig) (bs : List AlgoSig) : Nat × Nat × Nat × Nat :=",
        "  as.foldl (fun acc a =>",
        "    bs.foldl (fun (c0, c1, c2, c3) b =>",
        "      let l := sbcsToAlgoLevel a b",
        "      if l == 0 then (c0 + 1, c1, c2, c3)",
        "      else if l == 1 then (c0, c1 + 1, c2, c3)",
        "      else if l == 2 then (c0, c1, c2 + 1, c3)",
        "      else (c0, c1, c2, c3 + 1)) acc) (0, 0, 0, 0)",
        "",
        f"theorem algo_to_algo_diag : tallyAlgoAlgo true allAlgoSigs = ({a2a_diag[0]}, {a2a_diag[1]}, {a2a_diag[2]}, {a2a_diag[3]}) := rfl",
        f"theorem algo_to_algo_off  : tallyAlgoAlgo false allAlgoSigs = ({a2a_off[0]}, {a2a_off[1]}, {a2a_off[2]}, {a2a_off[3]}) := rfl",
        "",
    ]

    a2s_tot = [0, 0, 0, 0]
    s2a_tot = [0, 0, 0, 0]
    a2s_terms, s2a_terms, a2s_thms, s2a_thms = [], [], [], []
    for k, chunk in enumerate(sbcs_shards, start=1):
        c_a2s = [0, 0, 0, 0]
        c_s2a = [0, 0, 0, 0]
        for i_a, _ in algo_list:
            sa = algo_sigs[i_a]
            for j, _ in chunk:
                l1 = py_algo_sbcs(sa, sbcs_sigs[j])
                c_a2s[l1] += 1; a2s_tot[l1] += 1
        for j, _ in chunk:
            sb = sbcs_sigs[j]
            for i_a, _ in algo_list:
                l2 = py_sbcs_algo(sb, algo_sigs[i_a])
                c_s2a[l2] += 1; s2a_tot[l2] += 1
        sh_ref = f"MojibakeComplete.SBCS.SigShard{k:02d}.shardSigs"
        algo_lines.append(f"theorem a2s_{k:02d} : tallyAlgoToSbcs allAlgoSigs {sh_ref} = ({c_a2s[0]}, {c_a2s[1]}, {c_a2s[2]}, {c_a2s[3]}) := rfl")
        algo_lines.append(f"theorem s2a_{k:02d} : tallySbcsToAlgo {sh_ref} allAlgoSigs = ({c_s2a[0]}, {c_s2a[1]}, {c_s2a[2]}, {c_s2a[3]}) := rfl")
        a2s_terms.append(f"tallyAlgoToSbcs allAlgoSigs {sh_ref}")
        s2a_terms.append(f"tallySbcsToAlgo {sh_ref} allAlgoSigs")
        a2s_thms.append(f"a2s_{k:02d}")
        s2a_thms.append(f"s2a_{k:02d}")

    algo_lines += [
        "",
        "def algoToSbcsTotal : Nat × Nat × Nat × Nat := sum4 [",
        "  " + ",\n  ".join(a2s_terms),
        "]",
        "def sbcsToAlgoTotal : Nat × Nat × Nat × Nat := sum4 [",
        "  " + ",\n  ".join(s2a_terms),
        "]",
        "",
        f"theorem algo_to_sbcs_all : algoToSbcsTotal = ({a2s_tot[0]}, {a2s_tot[1]}, {a2s_tot[2]}, {a2s_tot[3]}) := by",
        f"  unfold algoToSbcsTotal; rw [{', '.join(a2s_thms)}]; rfl",
        f"theorem sbcs_to_algo_all : sbcsToAlgoTotal = ({s2a_tot[0]}, {s2a_tot[1]}, {s2a_tot[2]}, {s2a_tot[3]}) := by",
        f"  unfold sbcsToAlgoTotal; rw [{', '.join(s2a_thms)}]; rfl",
        "",
        "end MojibakeComplete.AlgoAll",
    ]
    (out_dir / "AlgoAll.lean").write_text("\n".join(algo_lines) + "\n", encoding="utf-8")
    print("AlgoAll:", tuple(a2a_diag), tuple(a2a_off), tuple(a2s_tot), tuple(s2a_tot))

    # ------------------------------------------------------------------
    # 5. Stream raw MBCS files ONE AT A TIME for MBCSAll, MBCSWords, Counterexamples
    # ------------------------------------------------------------------
    def mbcs_family_lean(mt: str) -> str:
        if mt == "EBCDIC_STATEFUL": return ".ebcdicStateful"
        if mt == "EBCDIC_DBCS": return ".ebcdicDbcs"
        if mt == "ISO2022_ARIB": return ".iso2022Arib"
        return ".mbcs"

    key_ids = [
        "jp:shift_jis-2004", "jp:euc-jis-2004", "unicode:VENDORS/MICSFT/WINDOWS/CP932",
        "unicode:VENDORS/MICSFT/WINDOWS/CP936", "unicode:VENDORS/MICSFT/WINDOWS/CP949",
        "unicode:VENDORS/MICSFT/WINDOWS/CP950", "glibc:EUC-JP", "glibc:EUC-KR", "glibc:BIG5",
        "glibc:GB18030", "jef4j:fujitsu_jef", "jef4j:hitachi_keis", "jef4j:nec_jips",
    ]
    key_id_set = set(key_ids)

    print(f"Streaming {len(mbcs_list)} raw MBCS tables one-by-one (RAM-safe)...")
    mbcs_sigs = {}
    small_mbcs_data = {}   # idx -> {mb_cur_max, entries: [(key, bs, tag, flag)]}
    key_mbcs_words = {}    # idx -> {mb_cur_max, rt_words, dec_words, prefixes, many_to_one_seqs}
    utf_witnesses = []
    bad_byte_tables = []

    jsc_cache = {}
    jp_cache = {}

    for count_m, (i, e) in enumerate(mbcs_list, start=1):
        spec = parse_single_mbcs_spec(e, jsc_cache, jp_cache)
        prof = A.build_mbcs_profile(spec, compute_sig=False)
        del spec

        dec_words = prof["dec_words"]
        rt_words = prof["rt_words"]
        m2o_seqs = prof["many_to_one_seqs"]

        # Verify zero out-of-range (>0xFF) bytes across all parsed MBCS tables
        if any(any(b > 0xFF for b in bs) for bs in dec_words):
            bad_byte_tables.append(e["id"])

        # exact_sig already verified during analyze_all regeneration;
        # recomputing it here for 1.1M-word tables dominates runtime.

        s1_out = 0
        for w in rt_words:
            if len(w) == 1:
                s1_out |= (1 << w[0])
        ctrl1 = sum(1 << int(b) for b in e["ctrl_map"].keys())
        has_c280 = b"\xc2\x80" in dec_words
        has_c281 = b"\xc2\x81" in dec_words
        has_non_utf8 = check_has_non_utf8(rt_words)
        has_non_cesu8 = check_has_non_cesu8(rt_words)
        has_non_mutf8 = check_has_non_mutf8(rt_words)
        has_nul = bool(prof["valid_out_mask"] & 1)

        masks = e["masks"]
        mbcs_sigs[i] = {
            "idx": i,
            "id": e["id"],
            "family_str": mbcs_family_lean(e["model_type"]),
            "model_type": e["model_type"],
            "mbCurMax": e["mb_cur_max"],
            "is7Bit": e["is_7bit"],
            "selfRT": e["self_roundtrip_safe"],
            "ctrlZero": e["ctrl_zero"],
            "ctrlId": enc_ctrl_id[i],
            "definedCount": e["defined_count"],
            "validOut": parse_hex_mask(masks["valid_out"]),
            "nonctrlUsed": parse_hex_mask(masks["nonctrl"]),
            "ctrlUsed": parse_hex_mask(masks["ctrl"]),
            "standalone1Out": s1_out,
            "standalone1": parse_hex_mask(masks["standalone_1byte"]),
            "leadBytes": parse_hex_mask(masks["lead_byte"]),
            "allWordsBytes": prof["all_bytes_in_words_mask"],
            "ctrl1Mask": ctrl1,
            "hasC280": has_c280,
            "hasC281": has_c281,
            "hasNonUtf8Out": has_non_utf8,
            "hasNulOut": has_nul,
            "hasNonCesu8Out": has_non_cesu8,
            "hasNonMutf8Out": has_non_mutf8,
            "hasMultibyteC1": bool(prof.get("has_multibyte_c1", False)),
            "hasNonUtf16LeOut": check_has_non_wide(prof.get("primary_rt_words"), 2, True),
            "hasNonUtf16BeOut": check_has_non_wide(prof.get("primary_rt_words"), 2, False),
            "hasNonUtf32LeOut": check_has_non_wide(prof.get("primary_rt_words"), 4, True),
            "hasNonUtf32BeOut": check_has_non_wide(prof.get("primary_rt_words"), 4, False),
            "primaryStandalone1": sum(1 << w[0] for w in (prof.get("primary_rt_words") or set()) if len(w) == 1) & parse_hex_mask(masks["standalone_1byte"]),
        }

        wit = find_utf8_witness(rt_words)
        if wit is not None:
            utf_witnesses.append((i, e["id"], wit))

        if e["defined_count"] <= 2000:
            rt_set = set(rt_words.keys())
            dec_items = sorted(dec_words.items(), key=lambda x: word_key(x[0]))
            entries = []
            for bs, cps in dec_items:
                k = word_key(bs)
                tag = slot_to_u32(cps if isinstance(cps, int) else tuple(cps))
                is_rt = (bs in rt_set) and (bs not in m2o_seqs)
                fl = 0 if is_rt else 1
                entries.append((k, bs, tag, fl))
            small_mbcs_data[i] = {"mbCurMax": e["mb_cur_max"], "entries": entries}

        if e["id"] in key_id_set:
            key_mbcs_words[i] = {
                "mb_cur_max": prof["mb_cur_max"],
                "rt_words": rt_words,
                "dec_words": dec_words,
                "prefixes": prof["prefixes"],
                "many_to_one_seqs": m2o_seqs,
            }

        del prof, dec_words, rt_words, m2o_seqs
        if count_m % 40 == 0:
            gc.collect()

    jsc_cache.clear()
    jp_cache.clear()
    gc.collect()

    assert not bad_byte_tables, f"Found >0xFF byte values in MBCS tables: {bad_byte_tables}"
    print(f"Verified 0 out-of-range (>0xFF) bytes across all {len(mbcs_list)} Table-MBCS encodings.")

    # Split MBCS sig definitions across 3 helper modules
    p1_end = (len(mbcs_list) + 2) // 3
    p2_end = (2 * len(mbcs_list) + 2) // 3
    mbcs_chunks_def = [mbcs_list[0:p1_end], mbcs_list[p1_end:p2_end], mbcs_list[p2_end:]]
    mbcs_parts = []
    for c_idx, chunk in enumerate(mbcs_chunks_def, start=1):
        part_ids = []
        lines = [
            f"/- MBCSSig definitions part {c_idx} ({len(chunk)} encodings). -/",
            "import MojibakeProofs.MBCSModel",
            "",
            "open Mojibake.FastSBCS",
            "open Mojibake.MBCSModel",
            "",
            f"namespace MojibakeComplete.MBCSDefs{c_idx}",
            "",
        ]
        for i, _ in chunk:
            m = mbcs_sigs[i]
            m["part"] = c_idx
            part_ids.append(i)
            lines += [
                f"def mbcsSig_{i} : MBCSSig where",
                f"  idx := {i}",
                f"  id := \"{esc_lean_str(m['id'])}\"",
                f"  family := {m['family_str']}",
                f"  mbCurMax := {m['mbCurMax']}",
                f"  is7Bit := {'true' if m['is7Bit'] else 'false'}",
                f"  selfRT := {'true' if m['selfRT'] else 'false'}",
                f"  ctrlZero := {'true' if m['ctrlZero'] else 'false'}",
                f"  ctrlId := {m['ctrlId']}",
                f"  definedCount := {m['definedCount']}",
                f"  validOut := {fmt_mask256(m['validOut'])}",
                f"  nonctrlUsed := {fmt_mask256(m['nonctrlUsed'])}",
                f"  ctrlUsed := {fmt_mask256(m['ctrlUsed'])}",
                f"  standalone1Out := {fmt_mask256(m['standalone1Out'])}",
                f"  standalone1 := {fmt_mask256(m['standalone1'])}",
                f"  leadBytes := {fmt_mask256(m['leadBytes'])}",
                f"  allWordsBytes := {fmt_mask256(m['allWordsBytes'])}",
                f"  ctrl1Mask := {fmt_mask256(m['ctrl1Mask'])}",
                f"  hasC280 := {'true' if m['hasC280'] else 'false'}",
                f"  hasC281 := {'true' if m['hasC281'] else 'false'}",
                f"  hasNonUtf8Out := {'true' if m['hasNonUtf8Out'] else 'false'}",
                f"  hasNulOut := {'true' if m['hasNulOut'] else 'false'}",
                f"  hasNonCesu8Out := {'true' if m['hasNonCesu8Out'] else 'false'}",
                f"  hasNonMutf8Out := {'true' if m['hasNonMutf8Out'] else 'false'}",
                f"  hasMultibyteC1 := {'true' if m['hasMultibyteC1'] else 'false'}",
                f"  hasNonUtf16LeOut := {'true' if m['hasNonUtf16LeOut'] else 'false'}",
                f"  hasNonUtf16BeOut := {'true' if m['hasNonUtf16BeOut'] else 'false'}",
                f"  hasNonUtf32LeOut := {'true' if m['hasNonUtf32LeOut'] else 'false'}",
                f"  hasNonUtf32BeOut := {'true' if m['hasNonUtf32BeOut'] else 'false'}",
                f"  primaryStandalone1 := {fmt_mask256(m['primaryStandalone1'])}",
                "",
            ]
        refs = ", ".join(f"mbcsSig_{i}" for i, _ in chunk)
        lines += [
            f"def partSigs : List MBCSSig := [{refs}]",
            "",
            f"end MojibakeComplete.MBCSDefs{c_idx}",
        ]
        (out_dir / f"MBCSDefs{c_idx}.lean").write_text("\n".join(lines) + "\n", encoding="utf-8")
        mbcs_parts.append((c_idx, part_ids))

    mbcs_all_lines = [
        f"/- Aggregate of all {len(mbcs_list)} Table-MBCS canonical profiles. -/",
        "import MojibakeComplete.MBCSDefs1",
        "import MojibakeComplete.MBCSDefs2",
        "import MojibakeComplete.MBCSDefs3",
        "",
        "open Mojibake.MBCSModel",
        "",
        "set_option maxRecDepth 8192",
        "",
        "namespace MojibakeComplete.MBCSAll",
        "",
        "def allMbcsSigs : List MBCSSig :=",
        "  MojibakeComplete.MBCSDefs1.partSigs ++ MojibakeComplete.MBCSDefs2.partSigs ++ MojibakeComplete.MBCSDefs3.partSigs",
        "",
        f"theorem all_mbcs_count : allMbcsSigs.length = {len(mbcs_list)} := rfl",
        "",
        "end MojibakeComplete.MBCSAll",
    ]
    (out_dir / "MBCSAll.lean").write_text("\n".join(mbcs_all_lines) + "\n", encoding="utf-8")

    def mbcs_ref(idx: int) -> str:
        return f"MojibakeComplete.MBCSDefs{mbcs_sigs[idx]['part']}.mbcsSig_{idx}"

    # ------------------------------------------------------------------
    # 6. CrossPairs/Shard01..12{A,B}.lean + Shard01..12.lean (chunked rfl)
    # ------------------------------------------------------------------
    cross_size = (len(mbcs_list) + 11) // 12
    cross_shards = [mbcs_list[k:k + cross_size] for k in range(0, len(mbcs_list), cross_size)]
    num_cross_shards = len(cross_shards)

    def py_mbcs_sbcs(a, b):
        if (a["validOut"] & ~b["rt"]) != 0: return 0
        if (a["nonctrlUsed"] & b["ctrl"]) != 0: return 1
        if (a["ctrlZero"] and b["ctrlZero"]) or ((not a["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]): return 3
        return 2

    def py_sbcs_mbcs(a, b):
        if (a["vout"] & ~b["primaryStandalone1"]) != 0: return 0
        if (a["nc"] & b["ctrl1Mask"]) != 0: return 1
        if (a["ctrlZero"] and b["ctrlZero"]) or ((not b["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]): return 3
        return 2

    def py_mbcs_algo(a, b):
        al = b["algo"]
        bad = {"UTF-8": a["hasNonUtf8Out"], "CESU-8": a["hasNonCesu8Out"],
               "MUTF-8": a["hasNonMutf8Out"], "UTF-16LE": a["hasNonUtf16LeOut"],
               "UTF-16BE": a["hasNonUtf16BeOut"], "UTF-32LE": a["hasNonUtf32LeOut"],
               "UTF-32BE": a["hasNonUtf32BeOut"]}.get(al)
        if bad is None:
            # Stateful B: standalone pass
            if (a["validOut"] & ~b["standalone1"]) != 0: return 0
            if (a["nonctrlUsed"] & b["ctrl1Mask"]) != 0: return 1
            if (a["ctrlZero"] and b["ctrlZero"]) or ((not a["hasMultibyteC1"]) and (not b["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]): return 3
            return 2
        if bad: return 0
        if (a["nonctrlUsed"] & b["ctrl1Mask"]) != 0: return 1
        if al.startswith("UTF-16") or al.startswith("UTF-32"):
            if (a["ctrlZero"] and b["ctrlZero"]) or ((not a["hasMultibyteC1"]) and (not b["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]): return 3
        return 2

    def py_algo_mbcs(a, b):
        if a["algo"] not in ("UTF-8", "CESU-8", "MUTF-8", "UTF-16BE", "UTF-16LE", "UTF-32BE", "UTF-32LE") and b["model_type"] == "MBCS":
            if (a["validOut"] & ~b["primaryStandalone1"]) != 0: return 0
            if (a["nonctrlUsed"] & b["ctrl1Mask"]) != 0: return 1
            if (a["ctrlZero"] and b["ctrlZero"]) or ((not a["hasMultibyteC1"]) and (not b["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]): return 3
            return 2
        return 0

    def py_mbcs_refute(a, b):
        if a["idx"] == b["idx"]:
            return (True, 3 if a["selfRT"] else 0)
        if (a["validOut"] & ~b["primaryStandalone1"]) == 0:
            if (a["nonctrlUsed"] & b["ctrl1Mask"]) != 0: return (False, 1)
            if (a["ctrlZero"] and b["ctrlZero"]) or ((not a["hasMultibyteC1"]) and (not b["hasMultibyteC1"]) and a["ctrlId"] == b["ctrlId"]): return (False, 3)
            return (False, 2)
        if a["model_type"] == "EBCDIC_STATEFUL" and b["model_type"] != "EBCDIC_STATEFUL": return (False, 0)
        if b["model_type"] == "EBCDIC_STATEFUL" and a["model_type"] != "EBCDIC_STATEFUL": return (False, 0)
        if a["model_type"] == "ISO2022_ARIB" or b["model_type"] == "ISO2022_ARIB": return (False, 0)
        if (a["validOut"] & ~b["allWordsBytes"]) != 0: return (False, 0)
        if (a["standalone1Out"] & ~b["standalone1"]) != 0: return (False, 0)
        return None

    helpers_cross = [
        "def add4 (a b : Nat × Nat × Nat × Nat) : Nat × Nat × Nat × Nat :=",
        "  (a.1 + b.1, a.2.1 + b.2.1, a.2.2.1 + b.2.2.1, a.2.2.2 + b.2.2.2)",
        "",
        "def sum4 (xs : List (Nat × Nat × Nat × Nat)) : Nat × Nat × Nat × Nat :=",
        "  xs.foldl add4 (0, 0, 0, 0)",
        "",
        "def addLvl (c : Nat × Nat × Nat × Nat) (l : Nat) : Nat × Nat × Nat × Nat :=",
        "  if l == 0 then (c.1 + 1, c.2.1, c.2.2.1, c.2.2.2)",
        "  else if l == 1 then (c.1, c.2.1 + 1, c.2.2.1, c.2.2.2)",
        "  else if l == 2 then (c.1, c.2.1, c.2.2.1 + 1, c.2.2.2)",
        "  else (c.1, c.2.1, c.2.2.1, c.2.2.2 + 1)",
        "",
        "def batchM2S (ms : List MBCSSig) (ss : List SBCSSig) : Nat × Nat × Nat × Nat :=",
        "  ms.foldl (fun acc m => ss.foldl (fun c s => addLvl c (mbcsToSbcsLevel m s)) acc) (0, 0, 0, 0)",
        "",
        "def batchM2SShards (ms : List MBCSSig) (sgs : List (List SBCSSig)) : Nat × Nat × Nat × Nat :=",
        "  sgs.foldl (fun acc ss => add4 acc (batchM2S ms ss)) (0, 0, 0, 0)",
        "",
        "def batchS2M (ss : List SBCSSig) (ms : List MBCSSig) : Nat × Nat × Nat × Nat :=",
        "  ss.foldl (fun acc s => ms.foldl (fun c m => addLvl c (sbcsToMbcsLevel s m)) acc) (0, 0, 0, 0)",
        "",
        "def batchS2MShards (sgs : List (List SBCSSig)) (ms : List MBCSSig) : Nat × Nat × Nat × Nat :=",
        "  sgs.foldl (fun acc ss => add4 acc (batchS2M ss ms)) (0, 0, 0, 0)",
        "",
        "def batchM2A (ms : List MBCSSig) (as : List AlgoSig) : Nat × Nat × Nat × Nat :=",
        "  ms.foldl (fun acc m => as.foldl (fun c a => addLvl c (mbcsToAlgoLevel m a)) acc) (0, 0, 0, 0)",
        "",
        "def batchA2M (as : List AlgoSig) (ms : List MBCSSig) : Nat × Nat × Nat × Nat :=",
        "  as.foldl (fun acc a => ms.foldl (fun c m => addLvl c (algoToMbcsLevel a m)) acc) (0, 0, 0, 0)",
        "",
        "def batchM2MRefute (ms bs : List MBCSSig) : Nat × Nat × Nat × Nat :=",
        "  ms.foldl (fun acc a => bs.foldl (fun (s0, s3, r0, nw) b =>",
        "    if a.idx == b.idx then (if a.selfRT then (s0, s3 + 1, r0, nw) else (s0 + 1, s3, r0, nw))",
        "    else match mbcsByteRefutes a b with",
        "      | some _ => (s0, s3, r0 + 1, nw)",
        "      | none => (s0, s3, r0, nw + 1)) acc) (0, 0, 0, 0)",
        "",
    ]

    cross_totals = {
        "m2s": [0, 0, 0, 0],
        "s2m": [0, 0, 0, 0],
        "m2a": [0, 0, 0, 0],
        "a2m": [0, 0, 0, 0],
        "m2m_self": [0, 0],
        "m2m_refuted0": 0,
        "m2m_byte_pass": [0, 0, 0, 0],
        "m2m_needword": 0,
    }

    for c_idx, chunk in enumerate(cross_shards, start=1):
        mod_name = f"Shard{c_idx:02d}"
        m_ids = [i for i, _ in chunk]
        mid = (len(m_ids) + 1) // 2
        halves = [("A", m_ids[:mid]), ("B", m_ids[mid:])]
        h_res = {}

        for h_tag, h_ids in halves:
            sub_mod = f"{mod_name}{h_tag}"
            m_chunks = [h_ids[k:k + 7] for k in range(0, len(h_ids), 7)]
            lines = [
                f"/- Cross-family verification shard {c_idx:02d}{h_tag} ({len(h_ids)} Table-MBCS × SBCS/Algo/MBCS-ByteRefute). -/",
                "import MojibakeComplete.SBCSAll",
                "import MojibakeComplete.AlgoAll",
                "import MojibakeComplete.MBCSAll",
                "",
                "set_option maxRecDepth 8192",
                "",
                "open Mojibake.FastSBCS",
                "open Mojibake.Algorithmic",
                "open Mojibake.MBCSModel",
                "",
                f"namespace MojibakeComplete.CrossPairs.{sub_mod}",
                "",
                *helpers_cross,
            ]
            all_m_refs = ", ".join(mbcs_ref(i) for i in h_ids)
            lines.append(f"def shardMbcs : List MBCSSig := [{all_m_refs}]")
            for mc_idx, mch in enumerate(m_chunks, start=1):
                refs = ", ".join(mbcs_ref(i) for i in mch)
                lines.append(f"def mbcs_{mc_idx} : List MBCSSig := [{refs}]")
            lines.append("")
            for g_idx, grp in enumerate(sbcs_shard_groups, start=1):
                base_sh = (g_idx - 1) * 4 + 1
                g_refs = ", ".join(f"MojibakeComplete.SBCS.SigShard{base_sh + off:02d}.shardSigs" for off in range(len(grp)))
                lines.append(f"def sgrp_{g_idx} : List (List SBCSSig) := [{g_refs}]")
            lines.append("")

            m2s_c, s2m_c = [0, 0, 0, 0], [0, 0, 0, 0]
            m2s_terms, m2s_thms = [], []
            s2m_terms, s2m_thms = [], []
            for mc_idx, mch in enumerate(m_chunks, start=1):
                for g_idx, grp in enumerate(sbcs_shard_groups, start=1):
                    sub_m2s, sub_s2m = [0, 0, 0, 0], [0, 0, 0, 0]
                    for i in mch:
                        ma = mbcs_sigs[i]
                        for b_chunk in grp:
                            for j, _ in b_chunk:
                                l1 = py_mbcs_sbcs(ma, sbcs_sigs[j])
                                sub_m2s[l1] += 1; m2s_c[l1] += 1; cross_totals["m2s"][l1] += 1
                    for b_chunk in grp:
                        for j, _ in b_chunk:
                            sa = sbcs_sigs[j]
                            for i in mch:
                                l2 = py_sbcs_mbcs(sa, mbcs_sigs[i])
                                sub_s2m[l2] += 1; s2m_c[l2] += 1; cross_totals["s2m"][l2] += 1
                    t1, t2 = f"sub_m2s_{mc_idx}_{g_idx}", f"sub_s2m_{mc_idx}_{g_idx}"
                    lines.append(f"theorem {t1} : batchM2SShards mbcs_{mc_idx} sgrp_{g_idx} = ({sub_m2s[0]}, {sub_m2s[1]}, {sub_m2s[2]}, {sub_m2s[3]}) := rfl")
                    lines.append(f"theorem {t2} : batchS2MShards sgrp_{g_idx} mbcs_{mc_idx} = ({sub_s2m[0]}, {sub_s2m[1]}, {sub_s2m[2]}, {sub_s2m[3]}) := rfl")
                    m2s_terms.append(f"batchM2SShards mbcs_{mc_idx} sgrp_{g_idx}")
                    s2m_terms.append(f"batchS2MShards sgrp_{g_idx} mbcs_{mc_idx}")
                    m2s_thms.append(t1); s2m_thms.append(t2)

            m2a_c, a2m_c = [0, 0, 0, 0], [0, 0, 0, 0]
            for i in h_ids:
                ma = mbcs_sigs[i]
                for ja, _ in algo_list:
                    l1 = py_mbcs_algo(ma, algo_sigs[ja])
                    m2a_c[l1] += 1; cross_totals["m2a"][l1] += 1
            for ja, _ in algo_list:
                sa = algo_sigs[ja]
                for i in h_ids:
                    l2 = py_algo_mbcs(sa, mbcs_sigs[i])
                    a2m_c[l2] += 1; cross_totals["a2m"][l2] += 1

            m2m_c = [0, 0, 0, 0]  # self0, self3, ref0, nw
            m2m_terms, m2m_thms = [], []
            for mc_idx, mch in enumerate(m_chunks, start=1):
                for part_num, part_ids in mbcs_parts:
                    sub_m2m = [0, 0, 0, 0]
                    for i in mch:
                        ma = mbcs_sigs[i]
                        for j in part_ids:
                            res = py_mbcs_refute(ma, mbcs_sigs[j])
                            if res is None:
                                k_idx = 3; cross_totals["m2m_needword"] += 1
                            elif res[0]:
                                if res[1] == 3:
                                    k_idx = 1; cross_totals["m2m_self"][1] += 1
                                else:
                                    k_idx = 0; cross_totals["m2m_self"][0] += 1
                            else:
                                k_idx = 2
                                if res[1] == 0: cross_totals["m2m_refuted0"] += 1
                                else: cross_totals["m2m_byte_pass"][res[1]] += 1
                            sub_m2m[k_idx] += 1; m2m_c[k_idx] += 1
                    t3 = f"sub_m2m_{mc_idx}_{part_num}"
                    pref = f"MojibakeComplete.MBCSDefs{part_num}.partSigs"
                    lines.append(f"theorem {t3} : batchM2MRefute mbcs_{mc_idx} {pref} = ({sub_m2m[0]}, {sub_m2m[1]}, {sub_m2m[2]}, {sub_m2m[3]}) := rfl")
                    m2m_terms.append(f"batchM2MRefute mbcs_{mc_idx} {pref}")
                    m2m_thms.append(t3)

            lines += [
                "",
                "def tallyM2S : Nat × Nat × Nat × Nat := sum4 [" + ", ".join(m2s_terms) + "]",
                "def tallyS2M : Nat × Nat × Nat × Nat := sum4 [" + ", ".join(s2m_terms) + "]",
                "def tallyM2A : Nat × Nat × Nat × Nat := batchM2A shardMbcs MojibakeComplete.AlgoAll.allAlgoSigs",
                "def tallyA2M : Nat × Nat × Nat × Nat := batchA2M MojibakeComplete.AlgoAll.allAlgoSigs shardMbcs",
                "def tallyM2MRefute : Nat × Nat × Nat × Nat := sum4 [" + ", ".join(m2m_terms) + "]",
                "",
                f"theorem m2s_ok : tallyM2S = ({m2s_c[0]}, {m2s_c[1]}, {m2s_c[2]}, {m2s_c[3]}) := by",
                f"  unfold tallyM2S; rw [{', '.join(m2s_thms)}]; rfl",
                f"theorem s2m_ok : tallyS2M = ({s2m_c[0]}, {s2m_c[1]}, {s2m_c[2]}, {s2m_c[3]}) := by",
                f"  unfold tallyS2M; rw [{', '.join(s2m_thms)}]; rfl",
                f"theorem m2a_ok : tallyM2A = ({m2a_c[0]}, {m2a_c[1]}, {m2a_c[2]}, {m2a_c[3]}) := rfl",
                f"theorem a2m_ok : tallyA2M = ({a2m_c[0]}, {a2m_c[1]}, {a2m_c[2]}, {a2m_c[3]}) := rfl",
                f"theorem m2m_refute_ok : tallyM2MRefute = ({m2m_c[0]}, {m2m_c[1]}, {m2m_c[2]}, {m2m_c[3]}) := by",
                f"  unfold tallyM2MRefute; rw [{', '.join(m2m_thms)}]; rfl",
                "",
                f"end MojibakeComplete.CrossPairs.{sub_mod}",
            ]
            (out_dir / "CrossPairs" / f"{sub_mod}.lean").write_text("\n".join(lines) + "\n", encoding="utf-8")
            h_res[h_tag] = (tuple(m2s_c), tuple(s2m_c), tuple(m2a_c), tuple(a2m_c), tuple(m2m_c))

        pa, pb = h_res["A"], h_res["B"]
        comb = [tuple(pa[k][i] + pb[k][i] for i in range(4)) for k in range(5)]
        nsA = f"MojibakeComplete.CrossPairs.{mod_name}A"
        nsB = f"MojibakeComplete.CrossPairs.{mod_name}B"
        parent_lines = [
            f"/- Combined cross-family verification shard {c_idx:02d} ({len(m_ids)} Table-MBCS). -/",
            f"import {nsA}",
            f"import {nsB}",
            "",
            f"namespace MojibakeComplete.CrossPairs.{mod_name}",
            "",
            f"def tallyM2S : Nat × Nat × Nat × Nat := {nsA}.add4 {nsA}.tallyM2S {nsB}.tallyM2S",
            f"def tallyS2M : Nat × Nat × Nat × Nat := {nsA}.add4 {nsA}.tallyS2M {nsB}.tallyS2M",
            f"def tallyM2A : Nat × Nat × Nat × Nat := {nsA}.add4 {nsA}.tallyM2A {nsB}.tallyM2A",
            f"def tallyA2M : Nat × Nat × Nat × Nat := {nsA}.add4 {nsA}.tallyA2M {nsB}.tallyA2M",
            f"def tallyM2MRefute : Nat × Nat × Nat × Nat := {nsA}.add4 {nsA}.tallyM2MRefute {nsB}.tallyM2MRefute",
            "",
            f"theorem m2s_ok : tallyM2S = ({comb[0][0]}, {comb[0][1]}, {comb[0][2]}, {comb[0][3]}) := by",
            f"  unfold tallyM2S; rw [{nsA}.m2s_ok, {nsB}.m2s_ok]; rfl",
            f"theorem s2m_ok : tallyS2M = ({comb[1][0]}, {comb[1][1]}, {comb[1][2]}, {comb[1][3]}) := by",
            f"  unfold tallyS2M; rw [{nsA}.s2m_ok, {nsB}.s2m_ok]; rfl",
            f"theorem m2a_ok : tallyM2A = ({comb[2][0]}, {comb[2][1]}, {comb[2][2]}, {comb[2][3]}) := by",
            f"  unfold tallyM2A; rw [{nsA}.m2a_ok, {nsB}.m2a_ok]; rfl",
            f"theorem a2m_ok : tallyA2M = ({comb[3][0]}, {comb[3][1]}, {comb[3][2]}, {comb[3][3]}) := by",
            f"  unfold tallyA2M; rw [{nsA}.a2m_ok, {nsB}.a2m_ok]; rfl",
            f"theorem m2m_refute_ok : tallyM2MRefute = ({comb[4][0]}, {comb[4][1]}, {comb[4][2]}, {comb[4][3]}) := by",
            f"  unfold tallyM2MRefute; rw [{nsA}.m2m_refute_ok, {nsB}.m2m_refute_ok]; rfl",
            "",
            f"end MojibakeComplete.CrossPairs.{mod_name}",
        ]
        (out_dir / "CrossPairs" / f"{mod_name}.lean").write_text("\n".join(parent_lines) + "\n", encoding="utf-8")

    # ------------------------------------------------------------------
    # 7. MBCSWords/Shard01..04.lean + SmallMBCSPairs.lean
    # ------------------------------------------------------------------
    small_ids = sorted(small_mbcs_data.keys())
    w_chunk_size = max(1, (len(small_ids) + 3) // 4)
    word_chunks = [small_ids[k:k + w_chunk_size] for k in range(0, len(small_ids), w_chunk_size)]
    num_word_shards = len(word_chunks)

    small_idx_to_shard = {}
    for w_idx, chunk_ids in enumerate(word_chunks, start=1):
        mod_name = f"Shard{w_idx:02d}"
        lines = [
            f"/- Full word-table verification for small/medium MBCS shard {w_idx:02d} ({len(chunk_ids)} tables <= 2,000 words). -/",
            "import MojibakeComplete.MBCSAll",
            "",
            "set_option maxRecDepth 32768",
            "",
            "open Mojibake.FastSBCS",
            "open Mojibake.MBCSModel",
            "",
            f"namespace MojibakeComplete.MBCSWords.{mod_name}",
            "",
        ]
        for i in chunk_ids:
            small_idx_to_shard[i] = f"MojibakeComplete.MBCSWords.{mod_name}.wordTable_{i}"
            wdata = small_mbcs_data[i]
            entries_str = [
                f"⟨{k}, [{', '.join(f'0x{b:02X}' for b in bs)}], 0x{tag:X}, {fl}⟩"
                for k, bs, tag, fl in wdata["entries"]
            ]
            lines.append(f"def wordTable_{i} : MBCSWordTable where")
            lines.append(f"  idx := {i}")
            lines.append(f"  mbCurMax := {wdata['mbCurMax']}")
            lines.append("  entries := [\n    " + ",\n    ".join(entries_str) + "\n  ]")
            lines.append("")
            lines.append(f"theorem verify_words_{i} : verifyWordTable wordTable_{i} ({mbcs_ref(i)}) true = true := rfl")
            lines.append("")
        lines.append(f"end MojibakeComplete.MBCSWords.{mod_name}")
        (out_dir / "MBCSWords" / f"{mod_name}.lean").write_text("\n".join(lines) + "\n", encoding="utf-8")

    small_pass_pairs = [
        (i, j) for i in small_ids for j in small_ids
        if i != j and py_rows[i][j] > 0
    ]
    sp_lines = [
        f"/- Full word-level verification of all {len(small_pass_pairs)} off-diagonal safe pairs among the {len(small_ids)} MBCS tables <= 2,000 words. -/",
        *[f"import MojibakeComplete.MBCSWords.Shard{k:02d}" for k in range(1, num_word_shards + 1)],
        "",
        "set_option maxRecDepth 32768",
        "",
        "open Mojibake.MBCSModel",
        "",
        "namespace MojibakeComplete.SmallMBCSPairs",
        "",
    ]
    for i, j in small_pass_pairs:
        sp_lines.append(
            f"theorem small_pair_{i}_{j} : verifySmallMBCSPair {small_idx_to_shard[i]} {small_idx_to_shard[j]} ({mbcs_ref(j)}) = true := rfl"
        )
    sp_lines += [
        "",
        f"def smallPairCount : Nat := {len(small_pass_pairs)}",
        "",
        "end MojibakeComplete.SmallMBCSPairs",
    ]
    (out_dir / "SmallMBCSPairs.lean").write_text("\n".join(sp_lines) + "\n", encoding="utf-8")

    # ------------------------------------------------------------------
    # 8. MBCSCounterexamples.lean
    # ------------------------------------------------------------------
    id_to_idx = {e["id"]: i for i, e in enumerate(canon)}
    key_pair_witnesses = []
    for aid in key_ids:
        for bid in key_ids:
            if aid == bid or aid not in id_to_idx or bid not in id_to_idx:
                continue
            ia, ib = id_to_idx[aid], id_to_idx[bid]
            if py_mbcs_refute(mbcs_sigs[ia], mbcs_sigs[ib]) is None and py_rows[ia][ib] == 0:
                wa = key_mbcs_words[ia]
                wb = key_mbcs_words[ib]
                b_dec = wb["dec_words"]
                b_pref = wb["prefixes"]
                b_m2o = wb["many_to_one_seqs"]
                b_rt = wb["rt_words"]
                found_w = None
                for w in sorted(wa["rt_words"].keys()):
                    if w not in b_dec or w in b_pref or w in b_m2o or (b_rt and w not in b_rt):
                        idx0 = 0
                        ok_split = True
                        while idx0 < len(w):
                            matched = False
                            for step in range(1, wb["mb_cur_max"] + 1):
                                sub = w[idx0:idx0 + step]
                                if len(sub) == step and sub in b_dec and sub not in b_pref and sub not in b_m2o and (not b_rt or sub in b_rt):
                                    idx0 += step
                                    matched = True
                                    break
                            if not matched:
                                ok_split = False
                                break
                        if not ok_split:
                            found_w = w
                            break
                if found_w:
                    key_pair_witnesses.append((ia, ib, aid, bid, found_w))

    cx_lines = [
        f"/- Concrete counterexample witnesses for all {len(utf_witnesses)} MBCS -> UTF-8/CESU-8/MUTF-8 multi-byte",
        "   syntax failures (without high 1-byte chars) and representative large Table-MBCS pairs (Shift_JIS, EUC-JP, CP932, GBK, Big5, JEF/KEIS). -/",
        "import MojibakeProofs.MBCSModel",
        "",
        "open Mojibake.Algorithmic",
        "open Mojibake.MBCSModel",
        "",
        "namespace MojibakeComplete.MBCSCounterexamples",
        "",
        "def utf8MultiByteWitnesses : List (Nat × List UInt8) := [",
        "  " + ",\n  ".join(f"({i}, [{', '.join(f'0x{b:02X}' for b in bs)}])" for i, _, bs in utf_witnesses),
        "]",
        "",
        "theorem all_mbcs_utf8_witnesses_fail :",
        "    utf8MultiByteWitnesses.all (fun (_, w) => witnessFailsUtfVariant w .utf8 && witnessFailsUtfVariant w .cesu8 && witnessFailsUtfVariant w .mutf8) = true := rfl",
        "",
        f"theorem utf8_witness_count : utf8MultiByteWitnesses.length = {len(utf_witnesses)} := rfl",
        "",
        "-- Sample concrete key CJK / Mainframe multi-byte failure witnesses (idxA, idxB, witnessBytes):",
        "def keyMbcsFailureWitnesses : List (Nat × Nat × List UInt8) := [",
        "  " + ",\n  ".join(
            f"({ia}, {ib}, [{', '.join(f'0x{b:02X}' for b in w)}])"
            + ("," if idx_k + 1 < len(key_pair_witnesses) else "")
            + f" -- {aid} -> {bid}"
            for idx_k, (ia, ib, aid, bid, w) in enumerate(key_pair_witnesses)
        ),
        "]",
        "",
        f"theorem key_mbcs_witness_count : keyMbcsFailureWitnesses.length = {len(key_pair_witnesses)} := rfl",
        "",
        "end MojibakeComplete.MBCSCounterexamples",
    ]
    (out_dir / "MBCSCounterexamples.lean").write_text("\n".join(cx_lines) + "\n", encoding="utf-8")

    # ------------------------------------------------------------------
    # 9. CompleteAudit.lean & MojibakeComplete.lean
    # ------------------------------------------------------------------
    m2m_pass = [0, 0, 0, 0]
    m2m_fail = 0
    for i, _ in mbcs_list:
        for j, _ in mbcs_list:
            if i != j:
                l = py_rows[i][j]
                if l == 0: m2m_fail += 1
                else: m2m_pass[l] += 1
    m2m_nonrefuted_fail = m2m_fail - cross_totals["m2m_refuted0"]
    assert m2m_nonrefuted_fail + (sum(m2m_pass) - sum(cross_totals["m2m_byte_pass"])) == cross_totals["m2m_needword"]

    m2s = cross_totals["m2s"]
    s2m = cross_totals["s2m"]
    m2a = cross_totals["m2a"]
    a2m = cross_totals["a2m"]
    m2m_ref = (cross_totals["m2m_self"][0], cross_totals["m2m_self"][1], cross_totals["m2m_refuted0"] + sum(cross_totals["m2m_byte_pass"]), cross_totals["m2m_needword"])

    first_small_i = small_ids[0]
    first_pair_i, first_pair_j = small_pass_pairs[0]

    audit_lines = [
        "/-",
        "  MojibakeComplete.CompleteAudit",
        f"  Global aggregation and axiom audit across all {total_canon:,} canonical encodings ({total_canon * total_canon:,} directed pairs).",
        "  Zero sorryAx, zero native_decide (Lean.ofReduceBool).",
        "-/",
        "import MojibakeComplete.SBCSAll",
        "import MojibakeComplete.SBCSVerified",
        *[f"import MojibakeComplete.SBCSPairs.Shard{k:02d}" for k in range(1, 11)],
        "import MojibakeComplete.AlgoAll",
        "import MojibakeComplete.MBCSAll",
        *[f"import MojibakeComplete.CrossPairs.Shard{k:02d}" for k in range(1, num_cross_shards + 1)],
        "import MojibakeComplete.SmallMBCSPairs",
        "import MojibakeComplete.MBCSCounterexamples",
        "",
        "namespace MojibakeComplete.CompleteAudit",
        "",
        "def add4 (a b : Nat × Nat × Nat × Nat) : Nat × Nat × Nat × Nat :=",
        "  (a.1 + b.1, a.2.1 + b.2.1, a.2.2.1 + b.2.2.1, a.2.2.2 + b.2.2.2)",
        "",
        "def sum4 (xs : List (Nat × Nat × Nat × Nat)) : Nat × Nat × Nat × Nat :=",
        "  xs.foldl add4 (0, 0, 0, 0)",
        "",
        "def sbcsOffTotals : Nat × Nat × Nat × Nat :=",
        "  sum4 [" + ", ".join(f"MojibakeComplete.SBCSPairs.Shard{k:02d}.shardTotal" for k in range(1, 11)) + "]",
        "",
        "def m2sTotals : Nat × Nat × Nat × Nat := sum4 [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.tallyM2S" for k in range(1, num_cross_shards + 1)) + "]",
        "def s2mTotals : Nat × Nat × Nat × Nat := sum4 [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.tallyS2M" for k in range(1, num_cross_shards + 1)) + "]",
        "def m2aTotals : Nat × Nat × Nat × Nat := sum4 [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.tallyM2A" for k in range(1, num_cross_shards + 1)) + "]",
        "def a2mTotals : Nat × Nat × Nat × Nat := sum4 [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.tallyA2M" for k in range(1, num_cross_shards + 1)) + "]",
        "def m2mRefuteTotals : Nat × Nat × Nat × Nat := sum4 [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.tallyM2MRefute" for k in range(1, num_cross_shards + 1)) + "]",
        "",
        f"theorem total_canonical_encodings :",
        f"    MojibakeComplete.SBCSAll.allSbcsSigs.length + MojibakeComplete.AlgoAll.allAlgoSigs.length + MojibakeComplete.MBCSAll.allMbcsSigs.length = {total_canon} := by",
        "  rw [MojibakeComplete.SBCSAll.all_sbcs_count, MojibakeComplete.AlgoAll.all_algo_count, MojibakeComplete.MBCSAll.all_mbcs_count]",
        "",
        f"theorem sbcs_off_totals_ok : sbcsOffTotals = ({sbcs_off_totals[0]}, {sbcs_off_totals[1]}, {sbcs_off_totals[2]}, {sbcs_off_totals[3]}) := by",
        "  unfold sbcsOffTotals; rw [" + ", ".join(f"MojibakeComplete.SBCSPairs.Shard{k:02d}.sbcs_pairs_shard_{k:02d}" for k in range(1, 11)) + "]; rfl",
        f"theorem m2s_totals_ok : m2sTotals = ({m2s[0]}, {m2s[1]}, {m2s[2]}, {m2s[3]}) := by",
        "  unfold m2sTotals; rw [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.m2s_ok" for k in range(1, num_cross_shards + 1)) + "]; rfl",
        f"theorem s2m_totals_ok : s2mTotals = ({s2m[0]}, {s2m[1]}, {s2m[2]}, {s2m[3]}) := by",
        "  unfold s2mTotals; rw [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.s2m_ok" for k in range(1, num_cross_shards + 1)) + "]; rfl",
        f"theorem m2a_totals_ok : m2aTotals = ({m2a[0]}, {m2a[1]}, {m2a[2]}, {m2a[3]}) := by",
        "  unfold m2aTotals; rw [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.m2a_ok" for k in range(1, num_cross_shards + 1)) + "]; rfl",
        f"theorem a2m_totals_ok : a2mTotals = ({a2m[0]}, {a2m[1]}, {a2m[2]}, {a2m[3]}) := by",
        "  unfold a2mTotals; rw [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.a2m_ok" for k in range(1, num_cross_shards + 1)) + "]; rfl",
        f"theorem m2m_refute_totals_ok : m2mRefuteTotals = ({m2m_ref[0]}, {m2m_ref[1]}, {m2m_ref[2]}, {m2m_ref[3]}) := by",
        "  unfold m2mRefuteTotals; rw [" + ", ".join(f"MojibakeComplete.CrossPairs.Shard{k:02d}.m2m_refute_ok" for k in range(1, num_cross_shards + 1)) + "]; rfl",
        "",
        "-- Axiom audit on core & aggregate theorems (must show ONLY [propext, Classical.choice, Quot.sound] / [propext, Quot.sound]):",
        "#print axioms Mojibake.FastSBCS.sbcs_self_sound",
        "#print axioms Mojibake.FastSBCS.sbcs_pair_sound",
        "#print axioms Mojibake.Algorithmic.algoToSbcs_cond1_sound",
        "#print axioms Mojibake.MBCSModel.mbcsToSbcs_cond1_sound",
        "#print axioms MojibakeComplete.SBCS.Shard01.shard_verified",
        "#print axioms MojibakeComplete.SBCSVerified.all_sbcs_shards_verified",
        "#print axioms MojibakeComplete.SBCSPairs.Shard01.sbcs_pairs_shard_01",
        "#print axioms MojibakeComplete.AlgoAll.algo_to_sbcs_all",
        "#print axioms MojibakeComplete.AlgoAll.sbcs_to_algo_all",
        "#print axioms MojibakeComplete.CrossPairs.Shard01.m2s_ok",
        "#print axioms MojibakeComplete.CrossPairs.Shard01.m2m_refute_ok",
        f"#print axioms MojibakeComplete.MBCSWords.Shard01.verify_words_{first_small_i}",
        f"#print axioms MojibakeComplete.SmallMBCSPairs.small_pair_{first_pair_i}_{first_pair_j}",
        "#print axioms MojibakeComplete.MBCSCounterexamples.all_mbcs_utf8_witnesses_fail",
        "#print axioms MojibakeComplete.MBCSCounterexamples.key_mbcs_witness_count",
        "#print axioms total_canonical_encodings",
        "#print axioms sbcs_off_totals_ok",
        "#print axioms m2s_totals_ok",
        "#print axioms s2m_totals_ok",
        "#print axioms m2a_totals_ok",
        "#print axioms a2m_totals_ok",
        "#print axioms m2m_refute_totals_ok",
        "",
        "end MojibakeComplete.CompleteAudit",
    ]
    (out_dir / "CompleteAudit.lean").write_text("\n".join(audit_lines) + "\n", encoding="utf-8")

    root_complete_lines = [
        "import MojibakeComplete.CtrlTable",
        "import MojibakeComplete.SBCSAll",
        "import MojibakeComplete.SBCSVerified",
        *[f"import MojibakeComplete.SBCSPairs.Shard{k:02d}" for k in range(1, 11)],
        "import MojibakeComplete.AlgoAll",
        "import MojibakeComplete.MBCSAll",
        *[f"import MojibakeComplete.CrossPairs.Shard{k:02d}" for k in range(1, num_cross_shards + 1)],
        "import MojibakeComplete.SmallMBCSPairs",
        "import MojibakeComplete.MBCSCounterexamples",
        "import MojibakeComplete.CompleteAudit",
    ]
    (ROOT / "lean4" / "MojibakeComplete.lean").write_text("\n".join(root_complete_lines) + "\n", encoding="utf-8")

    summary = {
        "total_canonical": total_canon,
        "sbcs_count": len(sbcs_list),
        "algo_count": len(algo_list),
        "mbcs_count": len(mbcs_list),
        "mbcs_small_tables_full": len(small_ids),
        "mbcs_small_total_words": sum(len(small_mbcs_data[i]["entries"]) for i in small_ids),
        "mbcs_small_pass_pairs": len(small_pass_pairs),
        "mbcs_bad_byte_tables": len(bad_byte_tables),
        "sbcs_self": {"broken": self_c0, "safe": self_c3},
        "sbcs_off_diag": sbcs_off_totals,
        "algo_to_algo_diag": a2a_diag,
        "algo_to_algo_off": a2a_off,
        "algo_to_sbcs": a2s_tot,
        "sbcs_to_algo": s2a_tot,
        "mbcs_to_sbcs": cross_totals["m2s"],
        "sbcs_to_mbcs": cross_totals["s2m"],
        "mbcs_to_algo": cross_totals["m2a"],
        "algo_to_mbcs": cross_totals["a2m"],
        "mbcs_to_mbcs_byte_refute": {
            "self0": cross_totals["m2m_self"][0],
            "self3": cross_totals["m2m_self"][1],
            "refuted0": cross_totals["m2m_refuted0"],
            "byte_decided_pass": cross_totals["m2m_byte_pass"],
            "remaining_word_level": cross_totals["m2m_needword"],
            "nonrefuted_word_fail": m2m_nonrefuted_fail,
            "m2m_pass": m2m_pass,
            "m2m_fail": m2m_fail,
        },
        "utf8_multibyte_witnesses": len(utf_witnesses),
        "key_mbcs_witnesses": len(key_pair_witnesses),
    }
    (ROOT / "lean4" / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print("Summary:", json.dumps(summary, indent=2))
    print("Generated all Lean 4 shards cleanly in lean4/MojibakeComplete/!")


if __name__ == "__main__":
    main()

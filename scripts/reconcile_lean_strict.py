#!/usr/bin/env python3
"""
Reconcile the published pair matrix with the strict Lean model.

The original Python matrix and the Lean tallies disagreed on 1,963 directed
pairs (duplicate |0 primary bytes, ESC/SO/SI control contamination, and
CESU-8/MUTF-8 NUL/supplementary boundaries).  analyze_all.py now implements
the strict definitions, but regenerating the whole matrix needs the raw
.sources/ tables.  This script recomputes every category that can be derived
from the published canonical profiles (masks, slots, control maps) and
asserts that the category totals match lean4/summary.json exactly.
MBCS -> MBCS word-level pairs are left untouched: Lean only refutes a subset
of them by byte masks, and the remaining classification is Python word-level
work (see REPORT.md section 6.2).

Usage:
    python3 scripts/reconcile_lean_strict.py          # report differences
    python3 scripts/reconcile_lean_strict.py --write  # update data artifacts
"""

import csv
import gzip
import json
import sqlite3
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
from analyze_all import find_cliques_or_eq_clusters  # noqa: E402

SBCS_TYPES = ("SBCS_7BIT", "SBCS_8BIT", "EBCDIC_SBCS")
ALGO_TYPES = ("UTF", "STATEFUL_7BIT")
MBCS_TYPES = ("MBCS", "EBCDIC_STATEFUL", "EBCDIC_DBCS", "ISO2022_ARIB")
C0_MASK = sum(1 << b for b in list(range(32)) + [127])
MULTIBYTE_C1_IDS = {
    "std:utf-8", "std:cesu-8", "std:mutf-8",
    "std:utf-16be", "std:utf-16le", "std:utf-32be", "std:utf-32le",
}


def cat(c):
    if c["model_type"] in SBCS_TYPES:
        return "SBCS"
    if c["model_type"] in ALGO_TYPES:
        return "ALGO"
    return "MBCS"


def mask(c, key):
    return int(c["masks"][key], 16)


def ctrl_map(c):
    return tuple(sorted((int(k), v) for k, v in c["ctrl_map"].items()))


def ctrl1_mask(c):
    return sum(1 << int(b) for b in c["ctrl_map"].keys())


def rt_mask(c):
    """Primary roundtrip bytes of an SBCS: smallest |0 byte per code point."""
    seen = set()
    rt = 0
    for b, (cp, f) in enumerate(zip(c["slots"], c["slot_flags"])):
        if cp is not None and f == 0 and repr(cp) not in seen:
            seen.add(repr(cp))
            rt |= 1 << b
    return rt


def level_from_masks(req, rt, a_nonctrl, b_ctrl, a, b, b_multibyte_c1=False, a_multibyte_c1=False):
    if req & ~rt:
        return 0
    if a_nonctrl & b_ctrl:
        return 1
    if (a["ctrl_zero"] and b["ctrl_zero"]) or (
        not a_multibyte_c1 and not b_multibyte_c1
        and ctrl_map(a) == ctrl_map(b)
    ):
        return 3
    return 2


def recompute(canon, rows):
    n = len(canon)
    id2 = {c["id"]: i for i, c in enumerate(canon)}
    cats = [cat(c) for c in canon]
    rts = {i: rt_mask(c) for i, c in enumerate(canon) if cats[i] == "SBCS"}
    # MBCS encodings whose every canonical word is valid UTF-8 are exactly
    # the published MBCS -> std:utf-8 passes; CESU-8 additionally rejects
    # supplementary 4-byte words (only glibc:UTF-8 among them has any) and
    # MUTF-8 additionally rejects a raw NUL byte in the output.
    utf8_pass = {
        i for i, c in enumerate(canon)
        if cats[i] == "MBCS" and rows[i][id2["std:utf-8"]] != "0"
    }
    new = [list(r) for r in rows]
    changed = []
    for i, a in enumerate(canon):
        for j, b in enumerate(canon):
            if i == j:
                continue
            ca, cb = cats[i], cats[j]
            lvl = None
            if ca == "SBCS" and cb == "SBCS":
                lvl = level_from_masks(
                    mask(a, "valid_out"), rts[j], mask(a, "nonctrl"),
                    mask(b, "ctrl"), a, b)
            elif ca == "ALGO" and cb == "SBCS":
                lvl = level_from_masks(
                    mask(a, "valid_out"), rts[j], mask(a, "nonctrl"),
                    mask(b, "ctrl"), a, b,
                    b_multibyte_c1=a["id"] in MULTIBYTE_C1_IDS)
                # algoToSbcsLevel: Level 3 needs ctrl match and no
                # multibyte C1 in A; level_from_masks checks B's flag, so
                # redo the Level 3 condition for this direction.
                if lvl == 3 and a["id"] in MULTIBYTE_C1_IDS:
                    lvl = 2
            elif ca == "SBCS" and cb == "ALGO":
                lvl = level_from_masks(
                    mask(a, "valid_out"), mask(b, "standalone_1byte"),
                    mask(a, "nonctrl"), ctrl1_mask(b), a, b,
                    b_multibyte_c1=b["id"] in MULTIBYTE_C1_IDS)
            elif ca == "SBCS" and cb == "MBCS":
                lvl = level_from_masks(
                    mask(a, "valid_out"), mask(b, "primary_standalone_1byte"),
                    mask(a, "nonctrl"), ctrl1_mask(b), a, b,
                    b_multibyte_c1=b.get("has_multibyte_c1", False))
            elif ca == "MBCS" and cb == "SBCS":
                lvl = level_from_masks(
                    mask(a, "valid_out"), rts[j], mask(a, "nonctrl"),
                    mask(b, "ctrl"), a, b,
                    a_multibyte_c1=a.get("has_multibyte_c1", False))
            elif ca == "ALGO" and cb == "MBCS":
                if a["model_type"] == "STATEFUL_7BIT" and b["model_type"] == "MBCS":
                    lvl = level_from_masks(
                        mask(a, "valid_out"), mask(b, "primary_standalone_1byte"),
                        mask(a, "nonctrl"), ctrl1_mask(b), a, b,
                        b_multibyte_c1=b.get("has_multibyte_c1", False))
                else:
                    lvl = 0
            elif ca == "ALGO" and cb == "ALGO":
                if a["model_type"] == "STATEFUL_7BIT" and (
                        b["id"] in ("std:utf-8", "std:cesu-8", "std:mutf-8")
                        or b["model_type"] == "STATEFUL_7BIT"):
                    lvl = level_from_masks(
                        mask(a, "valid_out"), mask(b, "standalone_1byte"),
                        mask(a, "nonctrl"), ctrl1_mask(b), a, b,
                        b_multibyte_c1=b["id"] in MULTIBYTE_C1_IDS)
                else:
                    lvl = 0
            elif ca == "MBCS" and cb == "ALGO":
                if b["model_type"] == "STATEFUL_7BIT":
                    lvl = level_from_masks(
                        mask(a, "valid_out"), mask(b, "standalone_1byte"),
                        mask(a, "nonctrl"), ctrl1_mask(b), a, b,
                        a_multibyte_c1=a.get("has_multibyte_c1", False))
                else:
                    if b["id"] == "std:utf-8":
                        ok = not a.get("has_non_utf8_out", True)
                    elif b["id"] == "std:cesu-8":
                        ok = not a.get("has_non_cesu8_out", True)
                    elif b["id"] == "std:mutf-8":
                        ok = not a.get("has_non_mutf8_out", True)
                    elif b["id"] in ("std:utf-16le", "std:utf-16be",
                                     "std:utf-32le", "std:utf-32be"):
                        # Fixed-width unit validity is word-level; the
                        # published pass set is the Lean flag source.
                        ok = rows[i][j] != "0"
                    else:
                        ok = False
                    if not ok:
                        lvl = 0
                    elif mask(a, "nonctrl") & ctrl1_mask(b):
                        lvl = 1
                    elif (a["ctrl_zero"] and b["ctrl_zero"]) or (
                            not a.get("has_multibyte_c1", False)
                            and b["id"] not in MULTIBYTE_C1_IDS
                            and ctrl_map(a) == ctrl_map(b)):
                        lvl = 3
                    else:
                        lvl = 2
            # MBCS -> MBCS: keep the published word-level classification.
            if lvl is not None and str(lvl) != rows[i][j]:
                changed.append((i, j, int(rows[i][j]), lvl))
                new[i][j] = str(lvl)
    return ["".join(r) for r in new], changed


def category_totals(canon, rows):
    cats = [cat(c) for c in canon]
    tot = {}
    for i in range(len(canon)):
        for j in range(len(canon)):
            if i == j:
                continue
            key = (cats[i], cats[j])
            tot.setdefault(key, [0, 0, 0, 0])
            tot[key][int(rows[i][j])] += 1
    return tot


def assert_lean_totals(canon, rows):
    lean = json.loads((ROOT / "lean4/summary.json").read_text())
    tot = category_totals(canon, rows)
    expected = {
        ("SBCS", "SBCS"): lean["sbcs_off_diag"],
        ("ALGO", "ALGO"): lean["algo_to_algo_off"],
        ("ALGO", "SBCS"): lean["algo_to_sbcs"],
        ("SBCS", "ALGO"): lean["sbcs_to_algo"],
        ("MBCS", "SBCS"): lean["mbcs_to_sbcs"],
        ("SBCS", "MBCS"): lean["sbcs_to_mbcs"],
        ("MBCS", "ALGO"): lean["mbcs_to_algo"],
        ("ALGO", "MBCS"): lean["algo_to_mbcs"],
    }
    for key, exp in expected.items():
        assert tot[key] == exp, f"{key}: matrix {tot[key]} != Lean {exp}"
    m2m = tot[("MBCS", "MBCS")]
    exp_m2m = ([lean["mbcs_to_mbcs_byte_refute"]["m2m_fail"]]
               + lean["mbcs_to_mbcs_byte_refute"]["m2m_pass"][1:])
    assert m2m == exp_m2m, (m2m, exp_m2m)
    return tot


def build_clusters(canon, rows):
    ids = [c["id"] for c in canon]
    adj = {1: defaultdict(set), 2: defaultdict(set), 3: defaultdict(set)}
    n = len(canon)
    for i in range(n):
        for j in range(i + 1, n):
            a, b = int(rows[i][j]), int(rows[j][i])
            for k in (1, 2, 3):
                if a >= k and b >= k:
                    adj[k][ids[i]].add(ids[j])
                    adj[k][ids[j]].add(ids[i])
    return {
        f"level{k}": [cl for cl in find_cliques_or_eq_clusters(ids, adj[k])
                      if len(cl) > 1]
        for k in (1, 2, 3)
    }


def one_way_count(rows):
    n = len(rows)
    return sum(
        1 for i in range(n) for j in range(i + 1, n)
        if (rows[i][j] != "0") != (rows[j][i] != "0"))


def main():
    write = "--write" in sys.argv
    canon = json.loads((ROOT / "data/charsets_canonical.json").read_text())
    bundle_path = ROOT / "public/data/explorer_bundle.json"
    bundle = json.loads(bundle_path.read_text())
    rows = bundle["matrix_rows"]
    new_rows, changed = recompute(canon, rows)
    print(f"changed pairs: {len(changed)}")
    print("transitions:", dict(Counter((o, n) for _, _, o, n in changed)))
    lean = json.loads((ROOT / "lean4/summary.json").read_text())
    if len(canon) == lean["total_canonical"] or "--lean-check" in sys.argv:
        tot = assert_lean_totals(canon, new_rows)
    else:
        print(f"SKIP Lean totals: current set has {len(canon)} canonical tables; "
              f"Lean proof covers the old {lean['total_canonical']}-table set only "
              f"(use --lean-check to compare anyway).")
        tot = category_totals(canon, new_rows)
    for key in sorted(tot):
        print(key, tot[key])
    offdiag = [0, 0, 0, 0]
    for v in tot.values():
        for k in range(4):
            offdiag[k] += v[k]
    print("off-diagonal totals:", offdiag, "sum", sum(offdiag))
    print("one-way pairs:", one_way_count(new_rows))
    clusters = build_clusters(canon, new_rows)
    print("clusters:", {k: len(v) for k, v in clusters.items()},
          "max sizes:", {k: max(len(c) for c in v) for k, v in clusters.items()})
    if not write:
        return 1 if changed else 0

    stats = json.loads((ROOT / "data/analysis_stats.json").read_text())
    stats["pair_counts_directed"] = {str(k): offdiag[k] for k in range(4)}
    stats["one_way_count"] = one_way_count(new_rows)
    stats["bidir_cliques"] = {k: len(v) for k, v in clusters.items()}
    (ROOT / "data/analysis_stats.json").write_text(
        json.dumps(stats, ensure_ascii=False, indent=2) + "\n")
    (ROOT / "data/bidirectional_clusters.json").write_text(
        json.dumps(clusters, ensure_ascii=False, indent=2) + "\n")

    # Drop sample entries that are no longer one-way; refresh levels.
    id2 = {c["id"]: i for i, c in enumerate(canon)}
    sample_path = ROOT / "data/one_way_pairs_sample.json"
    sample = json.loads(sample_path.read_text())
    kept = []
    for e in sample:
        i, j = id2[e["from_id"]], id2[e["to_id"]]
        if new_rows[i][j] != "0" and new_rows[j][i] == "0":
            e = dict(e, level=int(new_rows[i][j]))
            kept.append(e)
    sample_path.write_text(json.dumps(kept, ensure_ascii=False, indent=2) + "\n")
    print(f"one-way sample: {len(sample)} -> {len(kept)}")

    bundle["matrix_rows"] = new_rows
    bundle["stats"] = stats
    bundle["bidir_clusters"] = clusters
    bundle["one_way_pairs_summary"] = kept
    bundle_path.write_text(json.dumps(bundle, ensure_ascii=False,
                                       separators=(",", ":")))
    (ROOT / "docs/data/explorer_bundle.json").write_text(
        json.dumps(bundle, ensure_ascii=False, separators=(",", ":")))

    # SQLite: sync matrix rows and safe pairs from the reconciled matrix,
    # and record diagnostics for the pairs changed in this run.
    con = sqlite3.connect(ROOT / "data/charset_reversibility.sqlite")
    cur = con.cursor()
    for i, row in enumerate(new_rows):
        cur.execute("UPDATE matrix_rows SET row_levels=? WHERE from_idx=?",
                    (row, i))
    cur.execute("DELETE FROM safe_pairs")
    cur.executemany(
        "INSERT INTO safe_pairs VALUES (?,?,?)",
        [(i, j, int(new_rows[i][j]))
         for i in range(len(canon)) for j in range(len(canon))
         if i != j and new_rows[i][j] != "0"])
    for i, j, old, new in changed:
        cur.execute(
            "INSERT OR REPLACE INTO mbcs_diagnostics VALUES (?,?,?,?)",
            (f"{i}:{j}", new, "LEAN_STRICT_RECONCILE",
             f"Level {old} -> {new} under the strict Lean model "
             "(see scripts/reconcile_lean_strict.py)"))
    con.commit()
    con.close()

    # One-way CSV export (same format as build_frontend_extras.py).
    count = 0
    with gzip.open(ROOT / "data/one_way_pairs.csv.gz", "wt",
                   encoding="utf-8", newline="") as gz:
        w = csv.writer(gz)
        w.writerow(["from_id", "from_name", "to_id", "to_name",
                    "forward_level", "from_model", "to_model"])
        for i, a in enumerate(canon):
            for j, b in enumerate(canon):
                if i != j and new_rows[i][j] != "0" and new_rows[j][i] == "0":
                    w.writerow([a["id"], a["name"], b["id"], b["name"],
                                new_rows[i][j], a["model_type"],
                                b["model_type"]])
                    count += 1
    print(f"one-way csv.gz rows: {count}")
    assert count == stats["one_way_count"]
    return 0


if __name__ == "__main__":
    sys.exit(main())

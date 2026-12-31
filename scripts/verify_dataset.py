#!/usr/bin/env python3
"""
Independent consistency checks for the published dataset.

Verifies, without needing the raw .sources/ tables:
  * canonical / raw / alias / equivalence-group counts
  * matrix shape, diagonal, off-diagonal level totals vs analysis_stats.json
  * category totals vs lean4/summary.json (the Lean tallies) -- only when
    the canonical set is the 1,210-table set the Lean proof covers; for
    the expanded 2,249-table set this is reported as out of scope and
    only the Lean summary's internal consistency is checked
  * one-way pair count and the gzipped CSV export
  * bidirectional clusters are cliques, disjoint, and not extendable
  * SQLite matrix / safe_pairs agree with the explorer bundle
  * public/data and docs/data bundles are identical
  * no executable sorry / native_decide / axiom declarations in lean4/

Exit code 0 means every check passed.
"""

import csv
import gzip
import json
import re
import sqlite3
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
from reconcile_lean_strict import assert_lean_totals, cat  # noqa: E402

failures = []


def check(name, cond, detail=""):
    print(f"{'OK  ' if cond else 'FAIL'} {name}" + (f"  {detail}" if detail else ""))
    if not cond:
        failures.append(name)


def load(p):
    return json.loads((ROOT / p).read_text())


def main():
    canon = load("data/charsets_canonical.json")
    raw = load("data/raw_parse_summary.json")
    stats = load("data/analysis_stats.json")
    equiv = load("data/equivalence_groups.json")
    clusters = load("data/bidirectional_clusters.json")
    bundle = load("public/data/explorer_bundle.json")
    docs_bundle = load("docs/data/explorer_bundle.json")
    rows = bundle["matrix_rows"]
    n = len(canon)
    id2 = {c["id"]: i for i, c in enumerate(canon)}

    check("canonical count", n == stats["canonical_total"] == 2249, str(n))
    check("raw count", len(raw) == stats["raw_total"] == 3961, str(len(raw)))
    check("alias sum", sum(c["alias_count"] for c in canon) == len(raw))
    check("source counts",
          Counter(r["source"] for r in raw) == Counter(stats["source_counts"]))
    check("model counts",
          Counter(c["model_type"] for c in canon) == Counter(stats["model_counts"]))
    check("equivalence groups", len(equiv) == stats["exact_merged_groups"] == 589)
    check("exact signatures distinct",
          len({c["exact_sig"] for c in canon}) == n)
    check("decode signatures", len({c["decode_sig"] for c in canon})
          == stats["decode_distinct_total"])
    check("bundle stats match", bundle["stats"] == stats)
    check("docs bundle identical", docs_bundle == bundle)
    check("matrix shape", len(rows) == n and all(len(r) == n for r in rows))

    diag = Counter(rows[i][i] for i in range(n))
    check("diagonal is 0/3 only", set(diag) <= {"0", "3"}, str(dict(diag)))
    check("diagonal matches self_roundtrip_safe",
          all((rows[i][i] == "3") == bool(canon[i]["self_roundtrip_safe"])
              for i in range(n)))
    offdiag = Counter(rows[i][j] for i in range(n) for j in range(n) if i != j)
    check("off-diagonal totals vs stats",
          {k: offdiag[k] for k in "0123"}
          == {k: stats["pair_counts_directed"][k] for k in "0123"},
          str(dict(sorted(offdiag.items()))))
    check("off-diagonal sum", sum(offdiag.values()) == n * (n - 1))

    # Lean scope separation: lean4/ (MojibakeComplete + summary.json) proves
    # tallies for the previous 1,210 canonical tables only.  The expanded
    # 2,249-table matrix is a Python result and is NOT covered by the Lean
    # proof, so comparing its category totals against the Lean summary
    # would be meaningless.  Keep the check for the 1,210 set, and for any
    # other set say so explicitly and verify only that the Lean summary is
    # internally consistent (its counts describe the old set).
    lean_summary = load("lean4/summary.json")
    if n == lean_summary["total_canonical"]:
        try:
            assert_lean_totals(canon, rows)
            check("category totals vs Lean summary", True)
        except AssertionError as e:
            check("category totals vs Lean summary", False, str(e))
    else:
        print(f"SKIP category totals vs Lean summary  "
              f"Lean proof covers the old {lean_summary['total_canonical']} "
              f"canonical tables; current set has {n} (out of Lean scope)")
        check("Lean summary internal consistency (old 1,210 set)",
              lean_summary["sbcs_count"] + lean_summary["algo_count"]
              + lean_summary["mbcs_count"]
              == lean_summary["total_canonical"] == 1210
              and sum(lean_summary["sbcs_off_diag"])
              == lean_summary["sbcs_count"] * (lean_summary["sbcs_count"] - 1))

    one_way = sum(1 for i in range(n) for j in range(i + 1, n)
                  if (rows[i][j] != "0") != (rows[j][i] != "0"))
    check("one-way count", one_way == stats["one_way_count"], str(one_way))
    with gzip.open(ROOT / "data/one_way_pairs.csv.gz", "rt",
                   encoding="utf-8") as f:
        ow_rows = list(csv.DictReader(f))
    check("one-way csv.gz rows", len(ow_rows) == one_way, str(len(ow_rows)))
    check("one-way csv.gz levels match matrix",
          all(rows[id2[r["from_id"]]][id2[r["to_id"]]] == r["forward_level"]
              and rows[id2[r["to_id"]]][id2[r["from_id"]]] == "0"
              for r in ow_rows))

    for key, k in (("level1", 1), ("level2", 2), ("level3", 3)):
        cls = clusters[key]
        members = [x for c in cls for x in c]
        is_clique = all(
            int(rows[id2[a]][id2[b]]) >= k and int(rows[id2[b]][id2[a]]) >= k
            for c in cls for a in c for b in c if a != b)
        extendable = 0
        for c in cls:
            inset = set(c)
            for cand in range(n):
                if canon[cand]["id"] in inset:
                    continue
                if all(int(rows[cand][id2[m]]) >= k
                       and int(rows[id2[m]][cand]) >= k for m in c):
                    extendable += 1
                    break
        check(f"{key} clusters are disjoint cliques",
              is_clique and len(members) == len(set(members)),
              f"{len(cls)} clusters, max {max(len(c) for c in cls)}")
        check(f"{key} clusters not extendable", extendable == 0,
              f"extendable={extendable}")
        check(f"{key} cluster count vs stats",
              len(cls) == stats["bidir_cliques"][key])

    con = sqlite3.connect(f"file:{ROOT / 'data/charset_reversibility.sqlite'}?mode=ro",
                          uri=True)
    cur = con.cursor()
    check("sqlite charsets", cur.execute(
        "SELECT COUNT(*) FROM charsets").fetchone()[0] == n)
    check("sqlite aliases", cur.execute(
        "SELECT COUNT(*) FROM aliases").fetchone()[0] == len(raw))
    check("sqlite matrix matches bundle",
          [r[0] for r in cur.execute(
              "SELECT row_levels FROM matrix_rows ORDER BY from_idx")] == rows)
    safe = dict(cur.execute(
        "SELECT level, COUNT(*) FROM safe_pairs GROUP BY level").fetchall())
    check("sqlite safe_pairs vs matrix",
          safe == {int(k): offdiag[k] for k in "123"}, str(safe))
    con.close()

    bad = []
    for p in (ROOT / "lean4").rglob("*.lean"):
        text = p.read_text(errors="replace")
        # Strip (possibly nested) block comments so mentions of sorry in
        # documentation do not count as executable sorry.
        out, depth, i = [], 0, 0
        while i < len(text):
            if text.startswith("/-", i):
                depth += 1
                i += 2
            elif text.startswith("-/", i) and depth:
                depth -= 1
                i += 2
            else:
                if depth == 0:
                    out.append(text[i])
                elif text[i] == "\n":
                    out.append("\n")
                i += 1
        for ln, line in enumerate("".join(out).splitlines(), 1):
            code = line.split("--", 1)[0]
            if re.search(r"\b(sorry|native_decide|admit)\b", code) \
                    or re.match(r"\s*axiom\b", code):
                bad.append(f"{p.relative_to(ROOT)}:{ln}")
    check("no sorry/native_decide/admit/axiom in Lean sources", not bad,
          ", ".join(bad[:5]))

    print(f"\n{len(failures)} failure(s)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())

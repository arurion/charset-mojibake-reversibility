#!/usr/bin/env python3
"""Kind submatrix + diagonal-L0 cause breakdowns from published data.

Reads data/charsets_canonical.json and public/data/explorer_bundle.json
(matrix_rows) only; no re-parsing of sources.  Writes
data/audit_breakdowns.json and prints a summary.

Cluster counts replicate analyze_all.find_cliques_or_eq_clusters
(connected components of the bidirectional adjacency, greedy clique
partition) restricted to the kind subset, counting clusters of size > 1
(the same convention as analysis_stats.json bidir_cliques).
"""
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
from analyze_all import find_cliques_or_eq_clusters  # noqa: E402


def submatrix(charsets, matrix, idxs):
    levels = Counter()
    diag = Counter()
    one_way = 0
    for a in idxs:
        row = matrix[a]
        for b in idxs:
            lvl = ord(row[b]) - 48
            if a == b:
                diag[lvl] += 1
            else:
                levels[lvl] += 1
        for b in idxs:
            if a < b:
                ab = ord(row[b]) - 48
                ba = ord(matrix[b][a]) - 48
                if (ab >= 1) != (ba >= 1):
                    one_way += 1
    clusters = {}
    for min_level in (1, 2, 3):
        adj = {charsets[i]["id"]: set() for i in idxs}
        for a in idxs:
            for b in idxs:
                if a != b and ord(matrix[a][b]) - 48 >= min_level \
                        and ord(matrix[b][a]) - 48 >= min_level:
                    adj[charsets[a]["id"]].add(charsets[b]["id"])
        cl = [c for c in find_cliques_or_eq_clusters(
            [charsets[i]["id"] for i in idxs], adj) if len(c) > 1]
        clusters[f"level{min_level}"] = {
            "count": len(cl),
            "max_size": max((len(c) for c in cl), default=0),
        }
    n = len(idxs)
    return {
        "tables": n,
        "directed_pairs": n * n,
        "off_diagonal_pairs": n * (n - 1),
        "level_counts_off_diagonal": {str(k): levels[k] for k in range(4)},
        "level_shares_off_diagonal_pct": {
            str(k): round(100 * levels[k] / (n * (n - 1)), 2) if n > 1 else 0
            for k in range(4)},
        "diagonal": {str(k): diag[k] for k in range(4) if diag[k]},
        "one_way_pairs": one_way,
        "bidir_clusters": clusters,
    }


def diagonal_causes(charsets):
    """Classify self-roundtrip-unsafe (diagonal L0) tables.

    self_roundtrip_safe is False iff many_to_one_count > 0 or some defined
    slot/word is not |0 (rev_fallback_count = |3 decode-only count), plus
    the CP50220 halfwidth->fullwidth normalization special case.
    Categories are non-exclusive flags plus a primary partition.
    """
    unsafe = [c for c in charsets if not c["self_roundtrip_safe"]]
    flags = Counter()
    primary = Counter()
    by_kind = Counter()
    by_model = Counter()
    by_source = Counter()
    suspicious = []
    for c in unsafe:
        m2o = c["many_to_one_count"] > 0
        rev = c["rev_fallback_count"] > 0
        fwd = c["fallback_count"] > 0
        if m2o:
            flags["many_to_one_duplicate_mapping"] += 1
        if rev:
            flags["decode_only_|3_present"] += 1
        if fwd:
            flags["encode_only_fallback_present"] += 1
        if c["hole_count"] > 0:
            flags["has_holes"] += 1
        if c["ctrl_zero"]:
            flags["ctrl_zero_charset_table_like"] += 1
        if m2o and rev:
            primary["both_many_to_one_and_decode_only"] += 1
        elif m2o:
            primary["many_to_one_only"] += 1
        elif rev:
            primary["decode_only_only"] += 1
        else:
            primary["neither_flag_special_case"] += 1
            suspicious.append(c["id"])
        by_kind[c["kind"]] += 1
        by_model[c["model_type"]] += 1
        by_source[c["source"]] += 1
    # Parser-suspicion heuristics (not proof of a bug): tiny defined_count,
    # or decode-only dominating the table.
    tiny = [c["id"] for c in unsafe if c["defined_count"] < 32]
    rev_dominant = [c["id"] for c in unsafe
                    if c["defined_count"] and
                    c["rev_fallback_count"] > c["defined_count"] // 2]
    return {
        "diagonal_l0_total": len(unsafe),
        "primary_partition": dict(primary),
        "non_exclusive_flags": dict(flags),
        "by_kind": dict(by_kind),
        "by_model_type": dict(by_model),
        "by_source_top": dict(by_source.most_common(15)),
        "neither_flag_ids": suspicious,
        "parser_suspicion_heuristics": {
            "defined_count_lt_32": tiny,
            "decode_only_majority": rev_dominant,
        },
    }


def main():
    charsets = json.loads((ROOT / "data/charsets_canonical.json").read_text())
    bundle = json.loads((ROOT / "public/data/explorer_bundle.json").read_text())
    matrix = bundle["matrix_rows"]
    assert len(charsets) == len(matrix)
    # bundle order must match canonical order for matrix indexing
    assert [c["id"] for c in bundle["charsets"]] == [c["id"] for c in charsets]

    out = {"kind_submatrices": {}, "diagonal_l0_causes": diagonal_causes(charsets)}
    for kind in sorted({c["kind"] for c in charsets}):
        idxs = [i for i, c in enumerate(charsets) if c["kind"] == kind]
        out["kind_submatrices"][kind] = submatrix(charsets, matrix, idxs)
    out["kind_submatrices"]["ALL"] = submatrix(
        charsets, matrix, list(range(len(charsets))))

    dest = ROOT / "data/audit_breakdowns.json"
    dest.write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n")
    print(json.dumps(out, ensure_ascii=False, indent=2))
    print(f"wrote {dest}")


if __name__ == "__main__":
    main()

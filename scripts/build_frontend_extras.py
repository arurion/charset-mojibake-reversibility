#!/usr/bin/env python3
"""
Generate:
1. public/data/simulator_cjk_tables.json - Compact real multi-byte/CJK/mainframe tables for browser simulator
2. public/data/anomalies_and_proofs.json - Curated anomaly cases + Lean 4 source files & verified PROOF_LOG.txt
3. data/one_way_pairs.csv.gz - Complete gzipped CSV export of all strictly one-way safe pairs
"""
import csv
import gzip
import json
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / ".sources"
DATA = ROOT / "data"
PUB = ROOT / "public" / "data"
LEAN = ROOT / "lean4"

PUB.mkdir(parents=True, exist_ok=True)


def parse_unicode_txt_pairs(path: Path):
    """Parse Unicode Consortium CP932/CP936/CP949/CP950/JIS0208 .TXT into compact [[byteHex, unicodeHex], ...]."""
    pairs = []
    if not path.exists():
        return pairs
    with path.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.split("#", 1)[0].strip()
            if not line:
                continue
            parts = line.split()
            if len(parts) < 2:
                continue
            try:
                bval = int(parts[0], 16)
                uval = int(parts[1], 16)
            except ValueError:
                continue
            if bval >= 0x80:
                pairs.append([f"{bval:X}", uval])
    return pairs


def parse_x0213_pairs(path: Path):
    """Parse x0213.org sjis-0213-2004-std.txt or euc-jis-2004-std.txt."""
    pairs = []
    if not path.exists():
        return pairs
    with path.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.split("#", 1)[0].strip()
            if not line:
                continue
            parts = line.split()
            if len(parts) < 2:
                continue
            bh = parts[0].replace("0x", "").upper()
            uh = parts[1]
            if not uh.startswith("U+"):
                continue
            cps = [int(x, 16) for x in uh[2:].split("+") if x]
            if len(cps) == 1 and int(bh, 16) >= 0x80:
                pairs.append([bh, cps[0]])
    return pairs


def parse_jis0208_gl(path: Path):
    """Parse JIS0208.TXT -> pairs of [4-hex-JIS-GL, uval]."""
    pairs = []
    if not path.exists():
        return pairs
    with path.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.split("#", 1)[0].strip()
            if not line:
                continue
            parts = line.split()
            if len(parts) < 3:
                continue
            try:
                # Format: shift_jis  jis_gl  unicode
                jis_gl = int(parts[1], 16)
                uval = int(parts[2], 16)
                pairs.append([f"{jis_gl:04X}", uval])
            except ValueError:
                continue
    return pairs


def parse_jef_sample(path: Path, limit=2500):
    pairs = []
    if not path.exists():
        return pairs
    data = json.loads(path.read_text(encoding="utf-8"))
    if isinstance(data, list):
        for item in data:
            code = str(item.get("code", "")).upper()
            text = item.get("text", "")
            if code and len(text) == 1:
                pairs.append([code, ord(text)])
            if len(pairs) >= limit:
                break
    return pairs


def build_cjk_tables():
    u_ms = SRC / "unicode-mappings" / "VENDORS" / "MICSFT" / "WINDOWS"
    u_jis = SRC / "unicode-mappings" / "OBSOLETE" / "EASTASIA" / "JIS"
    jp = SRC / "japanese"
    jef4j = SRC / "jef4j" / "src" / "test" / "resources"

    tables = {
        "cp932": {
            "label": "Shift_JIS (CP932 / Windows-31J)",
            "kind": "sjis",
            "pairs": parse_unicode_txt_pairs(u_ms / "CP932.TXT"),
        },
        "sjis_2004": {
            "label": "Shift_JIS-2004 (JIS X 0213:2004)",
            "kind": "sjis",
            "pairs": parse_x0213_pairs(jp / "sjis-0213-2004-std.txt"),
        },
        "jis0208": {
            "label": "JIS X 0208 (ISO-2022-JP / EUC-JP GL)",
            "kind": "jis_gl",
            "pairs": parse_jis0208_gl(u_jis / "JIS0208.TXT"),
        },
        "euc_jis_2004": {
            "label": "EUC-JIS-2004 (JIS X 0213:2004)",
            "kind": "euc",
            "pairs": parse_x0213_pairs(jp / "euc-jis-2004-std.txt"),
        },
        "gbk": {
            "label": "GBK (CP936)",
            "kind": "dbcs",
            "pairs": parse_unicode_txt_pairs(u_ms / "CP936.TXT"),
        },
        "big5": {
            "label": "Big5 (CP950)",
            "kind": "dbcs",
            "pairs": parse_unicode_txt_pairs(u_ms / "CP950.TXT"),
        },
        "euc_kr": {
            "label": "EUC-KR / Unified Hangul (CP949)",
            "kind": "dbcs",
            "pairs": parse_unicode_txt_pairs(u_ms / "CP949.TXT"),
        },
        "fujitsu_jef": {
            "label": "Fujitsu JEF (representative 2,500 chars)",
            "kind": "ebcdic_dbcs",
            "pairs": parse_jef_sample(jef4j / "fujitsu_jef_mapping.json", 2500),
        },
    }
    out_path = PUB / "simulator_cjk_tables.json"
    out_path.write_text(json.dumps(tables, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Wrote {out_path} ({out_path.stat().st_size / 1024:.1f} KB)")
    for k, v in tables.items():
        print(f"  {k}: {len(v['pairs'])} pairs")


def build_anomalies_and_proofs():
    with open(PUB / "explorer_bundle.json", encoding="utf-8") as f:
        bundle = json.load(f)
    charsets = bundle["charsets"]

    c0_hijackers = []
    ctrl_zeros = []
    hybrid_c1 = []
    self_unsafe = []
    many_holes = []

    for c in charsets:
        if c.get("c0_hijacked"):
            c0_hijackers.append({
                "id": c["id"], "name": c["name"], "source": c["source"],
                "count": len(c["c0_hijacked"]),
                "sample": c["c0_hijacked"][:12],
                "c0_count": c["c0_count"], "c1_count": c["c1_count"],
            })
        if c.get("ctrl_zero"):
            ctrl_zeros.append({
                "id": c["id"], "name": c["name"], "source": c["source"],
                "model_type": c["model_type"], "defined_count": c["defined_count"],
                "hole_count": c["hole_count"],
            })
        if c.get("c1_graphic") and c.get("c1_count", 0) > 0:
            hybrid_c1.append({
                "id": c["id"], "name": c["name"], "source": c["source"],
                "c1_count": c["c1_count"], "c1_graphic_count": len(c["c1_graphic"]),
                "hole_count": c["hole_count"],
                "sample_graphic": c["c1_graphic"][:8],
            })
        if not c.get("self_roundtrip_safe", True):
            self_unsafe.append({
                "id": c["id"], "name": c["name"], "source": c["source"],
                "model_type": c["model_type"],
                "fallback_count": c.get("fallback_count", 0),
                "rev_fallback_count": c.get("rev_fallback_count", 0),
                "many_to_one_count": c.get("many_to_one_count", 0),
            })
        if c.get("model_type") in ("SBCS_8BIT", "EBCDIC_SBCS") and c.get("hole_count", 0) > 0:
            many_holes.append({
                "id": c["id"], "name": c["name"], "source": c["source"],
                "hole_count": c["hole_count"], "holes": c.get("holes", [])[:16],
            })

    c0_hijackers.sort(key=lambda x: -x["count"])
    hybrid_c1.sort(key=lambda x: -x["c1_graphic_count"])
    self_unsafe.sort(key=lambda x: -(x["fallback_count"] + x["many_to_one_count"] + x["rev_fallback_count"]))
    many_holes.sort(key=lambda x: -x["hole_count"])

    # Read Lean 4 sources & verification log
    lean_files = []
    for fname in [
        "MojibakeProofs/Model.lean",
        "MojibakeProofs/Universal.lean",
        "MojibakeProofs/BidirectionalGroups.lean",
        "MojibakeProofs/OneWaySafe.lean",
        "MojibakeProofs/FailureCounterexamples.lean",
        "MojibakeProofs/AxiomAudit.lean",
        "MojibakeProofs/FastSBCS.lean",
        "MojibakeProofs/Algorithmic.lean",
        "MojibakeProofs/MBCSModel.lean",
        "MojibakeComplete/CompleteAudit.lean",
        "Main.lean",
    ]:
        p = LEAN / fname
        if p.exists():
            txt = p.read_text(encoding="utf-8")
            lean_files.append({
                "path": fname,
                "content": txt,
                "lines": len(txt.splitlines()),
            })
    # Tables.lean is 2351 lines - include header excerpt
    tables_p = LEAN / "MojibakeProofs/Tables.lean"
    if tables_p.exists():
        tlines = tables_p.read_text(encoding="utf-8").splitlines()
        lean_files.append({
            "path": "MojibakeProofs/Tables.lean (excerpt: first 100 lines + GSM0338)",
            "content": "\n".join(tlines[:100] + ["", "-- ... (2,200+ lines of 16x16 nibble-dispatched encoding tables) ...", ""] + tlines[-30:]),
            "lines": len(tlines),
        })

    proof_log = (LEAN / "PROOF_LOG.txt").read_text(encoding="utf-8") if (LEAN / "PROOF_LOG.txt").exists() else ""

    theorems = [
        {"name": "MojibakeComplete.CompleteAudit.total_canonical_encodings", "category": "Full Census (旧1,210)", "summary": "旧1,210正規化エンコーディング（SBCS 853＋アルゴリズム型 20＋多バイト表 337）の網羅登録をカーネル検証（現行2,249表は対象外）"},
        {"name": "MojibakeComplete.SBCSVerified.all_sbcs_shards_verified", "category": "Full SBCS (853)", "summary": "全853 SBCSシャードの検証定理を集約（各シャードで256バイト行列とシグネチャの整合を rfl 検証。集約定理自体の主張は自明な等式であり、実質はシャード側にある）"},
        {"name": "MojibakeComplete.CompleteAudit.sbcs_off_totals_ok", "category": "Full SBCS Pairs (727,609)", "summary": "全SBCS非対角 853×852 = 726,756 ペアの L0/L1/L2/L3 厳密集計 (375,366 / 181,313 / 85,315 / 84,762) をカーネル証明"},
        {"name": "MojibakeComplete.AlgoAll.algo_to_sbcs_all", "category": "Algo ↔ SBCS (34,120)", "summary": "全20アルゴリズム型（UTF/ISO-2022/UTF-7/HZ）と全853 SBCS間の双方向 34,120 ペアを厳密評価証明"},
        {"name": "MojibakeComplete.CompleteAudit.m2s_totals_ok", "category": "MBCS → SBCS (287,461)", "summary": "全337多バイト表から全853 SBCSへの 287,461 ペア集計 (149,619 / 73,261 / 50,369 / 14,212) を証明（重複|0の9テーブル精密補正含む）"},
        {"name": "MojibakeComplete.CompleteAudit.s2m_totals_ok", "category": "SBCS → MBCS (287,461)", "summary": "全853 SBCSから全337多バイト表への 287,461 ペア集計 (268,460 / 712 / 11,508 / 6,781) を証明（MUTF-8 NUL除外含む）"},
        {"name": "MojibakeComplete.CompleteAudit.m2a_totals_ok", "category": "MBCS ↔ Algo (13,480)", "summary": "全337多バイト表と全20アルゴリズム型間の双方向 13,480 ペア（MBCS→Algo 6,740: 6,511 / 42 / 187 / 0、Algo→MBCS 6,740: 4,296 / 1,870 / 339 / 235）をカーネル証明（STATEFUL_7BITのESC/SO/SI境界精密化含む）"},
        {"name": "MojibakeComplete.CompleteAudit.m2m_refute_totals_ok", "category": "MBCS ↔ MBCS (113,569)", "summary": "全337×337多バイト組の自己往復(207安全/130欠損)とバイトマスク棄却(90,551件)・バイト判定通過(4,049件)をカーネル検証。残り18,632件の語彙水準分類はPython判定で、33小規模完全表12,992語はLean内にある"},
        {"name": "MojibakeComplete.MBCSCounterexamples.all_mbcs_utf8_witnesses_fail", "category": "MBCS Counterexamples", "summary": "多バイトUTF-8反例134件について破綻自体をカーネルで証明。CJK/メインフレーム主要反例24件は key_mbcs_witness_count が件数（length = 24）のみを証明し、破綻自体はLean定理ではない"},
        {"name": "Mojibake.sbcs_cond1_lift", "category": "Lifting", "summary": "単一バイト往復可逆性を任意長の正当バイト列全体の文字化け上書き不変性(Cond 1)へ帰納リフト"},
        {"name": "Mojibake.universal_cond1_lift", "category": "Lifting", "summary": "256バイト全単射エンコーディングBは任意の文字コードAからの任意入力列を100%無欠損保存"},
        {"name": "Mojibake.BidirectionalGroups.iso1_iso2_bidir", "category": "Bidirectional (Cond 1+2+3)", "summary": "ISO-8859-1 ↔ ISO-8859-2 の双方向完全保存＋C0/C1位置・意味完全一致を256バイト網羅検証"},
        {"name": "Mojibake.BidirectionalGroups.iso1_iso15_bidir", "category": "Bidirectional (Cond 1+2+3)", "summary": "ISO-8859-1 ↔ ISO-8859-15 の双方向 Cond 1+2+3 を網羅証明"},
        {"name": "Mojibake.BidirectionalGroups.mac_koi8r_bidir", "category": "Bidirectional (Cond 1+2+3)", "summary": "MacRoman ↔ KOI8-R (C0一致・C1図形文字領域統一) の双方向 Cond 1+2+3 を網羅証明"},
        {"name": "Mojibake.BidirectionalGroups.cp037_cp500_bidir", "category": "Bidirectional (Cond 1+2+3)", "summary": "EBCDIC IBM-037 ↔ IBM-500 の独自制御文字体系一致を含む双方向 Cond 1+2+3 を網羅証明"},
        {"name": "Mojibake.BidirectionalGroups.cp037_ibm1047_bidir", "category": "Bidirectional (Cond 1+2+3)", "summary": "EBCDIC IBM-037 ↔ IBM-1047 の双方向 Cond 1+2+3 を網羅証明"},
        {"name": "Mojibake.OneWaySafe.utf8_to_macRoman_cond1", "category": "One-Way DFA (Cond 1+2)", "summary": "RFC 3629 UTF-8 DFA受理列がMacRoman上書きで100%可逆保存され、非制御バイトが図形文字に保たれることを証明（逆方向は[0x80]で破綻）"},
        {"name": "Mojibake.OneWaySafe.eucCN_to_cp1252MS_cond1", "category": "One-Way DFA (Cond 1+2)", "summary": "EUC-CN DFA(0xA1..0xFE)が5穴を持つWindows-1252上書きを無欠損通過することを構造帰納で証明（逆方向は[0x80]で破綻）"},
        {"name": "Mojibake.OneWaySafe.iso1_to_viscii_cond2", "category": "Asymmetric Cond 2", "summary": "ISO-8859-1 → VISCII は Cond 1+2 を満たすが、VISCII → ISO-8859-1 は 0x02 のC0ハイジャックで Cond 2 に違反"},
        {"name": "Mojibake.FailureCounterexamples.utf16le_to_utf16be_fails", "category": "Counterexample", "summary": "UTF-16LEの正常文字 [0xD8, 0x00] (U+00D8) が UTF-16BE では孤立上位サロゲート(0xD800)となり破綻する反例を証明"},
        {"name": "Mojibake.FailureCounterexamples.iso1_to_cp1252MS_fails", "category": "Counterexample", "summary": "ISO-8859-1 の [0x81] および UTF-8 の [0xC2, 0x81] が厳格版 Windows-1252 の未定義穴に落ちて欠損する反例"},
        {"name": "Mojibake.FailureCounterexamples.viscii_to_iso1_violates_cond2", "category": "Counterexample (C0 Hijack)", "summary": "VISCII 0x02 ('Ẳ') → STX、GSM 03.38 0x00 ('@') → NUL のC0乗っ取り反例"},
        {"name": "Mojibake.FailureCounterexamples.self_roundtrip_defect_exists", "category": "Counterexample (Self-Loss)", "summary": "多対一合流・重複マッピングを持つエンコーディング単体での自己往復非可逆性の反例"},
    ]

    payload = {
        "anomalies": {
            "c0_hijackers": c0_hijackers[:50],
            "ctrl_zeros": ctrl_zeros[:60],
            "hybrid_c1": hybrid_c1[:50],
            "self_unsafe": self_unsafe[:80],
            "many_holes": many_holes[:50],
            "summary_counts": {
                "c0_hijackers": len(c0_hijackers),
                "ctrl_zeros": len(ctrl_zeros),
                "hybrid_c1": len(hybrid_c1),
                "self_unsafe": len(self_unsafe),
                "with_holes": len(many_holes),
            },
        },
        "lean_proofs": {
            "toolchain": "leanprover/lean4:v4.16.0",
            "theorems": theorems,
            "files": lean_files,
            "proof_log": proof_log,
        },
    }
    out_path = PUB / "anomalies_and_proofs.json"
    out_path.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Wrote {out_path} ({out_path.stat().st_size / 1024:.1f} KB)")
    print("Anomaly counts:", payload["anomalies"]["summary_counts"])


def export_one_way_csv_gz():
    with open(PUB / "explorer_bundle.json", encoding="utf-8") as f:
        bundle = json.load(f)
    charsets = bundle["charsets"]
    rows = bundle["matrix_rows"]
    n = len(charsets)
    out_gz = DATA / "one_way_pairs.csv.gz"
    count = 0
    with gzip.open(out_gz, "wt", encoding="utf-8", newline="") as gz:
        w = csv.writer(gz)
        w.writerow(["from_id", "from_name", "to_id", "to_name", "forward_level", "from_model", "to_model"])
        for i in range(n):
            ri = rows[i]
            ci = charsets[i]
            for j in range(n):
                if i == j:
                    continue
                lv_ab = ord(ri[j]) - 48
                if lv_ab > 0:
                    lv_ba = ord(rows[j][i]) - 48
                    if lv_ba == 0:
                        cj = charsets[j]
                        w.writerow([ci["id"], ci["name"], cj["id"], cj["name"], lv_ab, ci["model_type"], cj["model_type"]])
                        count += 1
    print(f"Wrote {out_gz} ({out_gz.stat().st_size / (1024*1024):.2f} MB), rows={count}")


if __name__ == "__main__":
    if (SRC / "unicode-mappings").exists():
        build_cjk_tables()
    else:
        print("Skipping build_cjk_tables() because .sources/ is not present (keeping existing simulator_cjk_tables.json)")
    build_anomalies_and_proofs()
    export_one_way_csv_gz()

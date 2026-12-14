# 文字コード文字化け可逆性・安全性 網羅検証プロジェクト

**公開Webエクスプローラー（GitHub Pages）:**  
https://arurion.github.io/charset-mojibake-reversibility/

世界中の公的規格・実装由来マッピングテーブル（**1,829規格 → 実体同一統合後 1,205正規化エンコーディング**）を収集し、「文字コード $A$ の正当なバイト列を誤って文字コード $B$ としてデコードし、そのまま $B$ で上書き再保存した際に元のデータへ復元できるか」を **1,205 × 1,205 = 1,452,025 ペア** にわたって網羅検証し、全1,205規格および代表DFAモデル・反例について **Lean 4 (v4.16.0)** 純粋カーネルによる形式証明（0 `sorry` / 0 `native_decide`）を実施したプロジェクトです。

## 公開エクスプローラーの機能
- **カタログ＆特性検索**: 1,205個の正規化文字コードについて、情報源・構造モデル・未定義穴数・C0乗っ取り・ハイブリッドC1・自己往復欠損・実体同一統合グループ（250群）と256バイト格子ヒートマップを閲覧可能。
- **相性チェッカー**: 任意の文字コード $A$ に対する双方向／片方向の可逆パートナーと非可逆要因（穴・衝突・制御汚染・状態遷移不整合）を検索し、**124個のL3完全一致クラスタ / 136個のL2クラスタ / 124個のL1クラスタ** を一覧確認可能。
- **文字化け＆復元シミュレーター**: 任意テキストを入力し、SBCS / EBCDIC / UTF-8・16・32 / Shift_JIS(CP932) / Shift_JIS-2004 / EUC-JP / ISO-2022-JP / CP50220 / GBK / Big5 / EUC-KR 等の間で誤解釈＋上書き保存をライブ実験し、バイト差分と100%復元可否を検証可能。
- **特異ケース＆Lean 4証明ビューア**: VISCII・GSM 03.38・点字コード等の珍種実測データ、ならびに Lean 4 証明コード（`MojibakeProofs` + 全1,205規格 `MojibakeComplete`）と `lake build`・`#print axioms` 実行ログを閲覧可能。

## リポジトリ構成
- `docs/` — GitHub Pages 用ビルド済み静的Webアプリ（`vite build` 出力＋データバンドル）
- `src/` — React + TypeScript + Tailwind CSS インタラクティブUI実装
- `data/` — 機械可読データセット群
  - `analysis_stats.json` — 全体集計サマリー
  - `charsets_canonical.csv` / `charsets_canonical.json` — 1,205正規化文字コード一覧・特性メタデータ
  - `equivalence_groups.json` — 250組の完全実体同一グループ統合辞書
  - `bidirectional_clusters.json` — 条件レベル別（L1 / L2 / L3）完全双方向クリーク一覧
  - `one_way_pairs_sample.json` / `one_way_pairs.csv.gz` — 全383,715件の片方向安全ペア（圧縮CSV＋サンプルJSON）
  - `charset_reversibility.sqlite` — 全1,452,025ペア行列・別名・MBCS診断理由を格納したSQLite DB
- `lean4/` — Lean 4.16.0 形式証明プロジェクト
  - `MojibakeProofs/` — 構造帰納DFA・リフティング定理・代表クラスタ・反例（`Model.lean`, `Universal.lean`, `BidirectionalGroups.lean`, `OneWaySafe.lean`, `FailureCounterexamples.lean`, `FastSBCS.lean`, `Algorithmic.lean`, `MBCSModel.lean`, `AxiomAudit.lean`）
  - `MojibakeComplete/` — 全1,205正規化規格・1,452,025ペアの全数カーネル検証モジュール群（128モジュール＋`CompleteAudit.lean`）
  - `PROOF_LOG.txt` / `summary.json` — `lake build`・`mojibake_verify`・`#print axioms` 実機検証ログ
- `scripts/` — 収集ソース解析・全ペア検証・Leanモジュール生成・テーブル生成スクリプト
- `REPORT.md` — 網羅検証結果・特異ケース・Lean 4形式証明の詳細分析レポート

## 再現方法

```bash
# 1. 全文字コード解析・ペア検証（.sources/ 取得後）
python3 scripts/parse_all.py
python3 scripts/analyze_all.py
python3 scripts/generate_lean_all.py
python3 scripts/build_frontend_extras.py

# 2. Lean 4 形式証明の検証・実行（メモリ4GB環境では LEAN_NUM_THREADS=1 推奨）
lake -d lean4 build mojibake_verify
lake -d lean4 exe mojibake_verify
lake -d lean4 env lean lean4/MojibakeProofs/AxiomAudit.lean
lake -d lean4 env lean lean4/MojibakeComplete/CompleteAudit.lean

# 3. GitHub Pages サイトのビルド
npm install && npm run build
rm -rf docs && cp -r dist docs && touch docs/.nojekyll
```

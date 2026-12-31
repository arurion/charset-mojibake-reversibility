# 文字コード文字化け可逆性・安全性 検証プロジェクト（収録2,249表）

- 文字化けジェネレータ（生成・復元）: https://arurion.github.io/charset-mojibake-reversibility/?tab=generator
- 全表相互変換: https://arurion.github.io/charset-mojibake-reversibility/?tab=converter
- 判定結果の閲覧（カタログ・可逆性判定・特異ケース）: https://arurion.github.io/charset-mojibake-reversibility/

公的規格・実装・レトロ機・放送/字幕・ゲームフォント表など40系統のマッピングテーブル（**3,961規格 → 実体同一統合後 2,249正規化エンコーディング**）を収集し、「文字コード $A$ の正当なバイト列を誤って文字コード $B$ としてデコードし、そのまま $B$ で上書き再保存した際に元のデータへ復元できるか」を **2,249 × 2,249 = 5,058,001 ペア**（対角を除く非同一ペアは5,055,752）について判定したプロジェクトです。非同一ペアの内訳は Level 0 が3,328,971件（65.85%）、Level 1 が847,659件（16.77%）、Level 2 が601,072件（11.89%）、Level 3 が278,050件（5.50%）で、片方向のみ安全なペアは1,372,141件です。

> **判定方法とLean証明の範囲（重要）:** 現在の**2,249規格・5,058,001ペアの行列はPython判定**（`scripts/analyze_all.py`）です。これは推測やヒューリスティックではなく、収録表の語彙集合に対する正確な分割判定（Aの正規出力語彙がすべてBの主語彙へ分割できるかの全語彙走査＋制御条件の評価）ですが、定理証明ではありません。**Lean 4 (v4.16.0)** カーネル検証（0 `sorry` / 0 `native_decide`）は、全表拡張前の**旧1,210正規化エンコーディング**（現行集合のサブセット）に対するもので、現行2,249表はLean証明の対象外です。Lean検証の範囲と限界は `REPORT.md` 6.2節に明記しています。

収録範囲は下記40系統から取得できた3,961規格（統合後2,249表）であり、存在するすべての文字コードの網羅ではありません。未収録・対象外の主なもの: TRONコード（多面構成）、UTF-EBCDIC、SCSU、BOCU-1、UTF-1、ISO-2022各変種の一部、recodeのsurface（HTML/LaTeX等のエスケープ表現）、Adobe CMap（code→CID）、TeX fontenc、Morse符号、機械可読表が見つからなかった携帯絵文字（e-mobile/e-access、Disney Mobile、Astel dot-i、Openwave/WAP）。ゲームフォント表は著名タイトルの厳選11件です。詳細は `REPORT.md` 2.1節の除外・未収録リストを参照してください。

kind別（`encoding` 2,126表のみ）のサブ行列では、非同一4,517,750ペア中 Level 0 が2,920,520件（64.65%）、Level 1 が802,682件（17.77%）、Level 2 が524,925件（11.62%）、Level 3 が269,623件（5.97%）、片方向のみ安全なペアは1,242,640件、双方向クラスタはL1=196（最大570）/ L2=217（最大222）/ L3=213（最大201）です（`scripts/audit_breakdowns.py`、`data/audit_breakdowns.json`）。

出典は `icu-data` 1,050、`kreativekorp-charsets` 849、`glibc` 231、`gnu-recode` 170、`libiconv` 168（全変換をprobingで表生成）、`openjdk` 152、`unicode-mappings` 150、`js-codepage` 145、`gnu-emacs` 140、`.NET`（`dotnet-runtime`）126、`microsoft-codepages` 111、`perl-encode` 103、`kermit` 91、`ruby` 81、`python-encodings` 71、`php-mbstring` 48、`postgresql` 39、`whatwg` 35、`mysql` 34、`mariadb` 33、`zvbi-teletext` 26、`standard-algorithmic` 22、その他（Adobe PDF符号化、CEA-608、点字、携帯絵文字、X68000、ポケモン等のゲームフォント表など）です。各出典の版固定は `sources.lock.json`、ライセンスと取り込み形態は `THIRD_PARTY_NOTICES.md` に記載しています。ライセンス明示のない出典（KreativeKorp、Microsoft配布zip等）は、表ファイル自体を再配布せず、取得スクリプトで `.sources/` に取得してバイト↔Unicodeの対応事実のみを抽出しています。ゲームフォント表は機種標準が存在せず全タイトル網羅は不可能なため、著名タイトルの厳選（`kind: game-font-table`、11件）です。

## 公開エクスプローラーの機能
- **カタログ＆特性検索**: 2,249個の正規化文字コードについて、情報源・構造モデル・未定義穴数・C0乗っ取り・ハイブリッドC1・自己往復欠損・実体同一統合グループ（589群）と256バイト格子ヒートマップを閲覧可能。
- **可逆性判定**: 任意の文字コード $A$ に対する双方向／片方向の可逆パートナーと非可逆要因（穴・衝突・制御汚染・状態遷移不整合）を検索し、**224個のL3クラスタ / 228個のL2クラスタ / 207個のL1クラスタ**（双方向隣接グラフの連結成分を貪欲にクリーク分割したもので、全極大クリークの列挙ではありません）を一覧確認可能。
- **文字化けジェネレータ（単独ページ `?tab=generator`）**: 全2,249表で文字化けの生成と復元が可能（主要コード上位表示、Level/kind/形式/系統の区分選択、日英切替）。
- **シミュレータ**: 任意テキストを入力し、対応1,669規格（全SBCS 1,649規格と、UTF-8/16/32・CESU-8・MUTF-8・Shift_JIS(CP932)・Shift_JIS-2004・EUC-JP・ISO-2022-JP・CP50220系・GBK・Big5・EUC-KR等の専用ドライバ20規格。うち近似表代用は3規格で明示）の間で誤解釈＋上書き保存を実験し、バイト差分と復元可否を確認可能。未対応580規格は選択不可です。
- **全表相互変換**: 2,249正規化エンコーディングすべてについて、テキスト→バイト列（16進）／バイト列→テキストの相互変換が可能。変換表は表ごとに分割したgzip JSON（`public/converter/`、表ファイル2,229件＋アルゴリズム型等の補助データ、合計115.33MB）を必要時に遅延読み込みします。符号化できない文字・復号できないバイト列は置換せず位置付きで表示します。
- **特異ケース＆Lean 4証明ビューア**: VISCII・GSM 03.38・点字コード等の特異ケースの実測データ、ならびに旧1,210規格に対する Lean 4 証明コード（`MojibakeProofs` + `MojibakeComplete`）と `lake build`・`#print axioms` 実行ログを閲覧可能。

## リポジトリ構成
- `docs/` — GitHub Pages 用ビルド済み静的Webアプリ（`vite build` 出力＋データバンドル）
- `src/` — React + TypeScript + Tailwind CSS インタラクティブUI実装
- `data/` — 機械可読データセット群
  - `analysis_stats.json` — 全体集計サマリー
  - `charsets_canonical.csv` / `charsets_canonical.json` — 2,249正規化文字コード一覧・特性メタデータ
  - `equivalence_groups.json` — 589組の完全実体同一グループ統合辞書
  - `bidirectional_clusters.json` — 条件レベル別（L1 / L2 / L3）双方向クリーク分割一覧
  - `one_way_pairs_sample.json` / `one_way_pairs.csv.gz` — 全1,372,141件の片方向安全ペア（圧縮CSV＋サンプルJSON）
  - `charset_reversibility.sqlite` — 全5,058,001ペア行列・別名・MBCS診断理由を格納したSQLite DB
- `public/converter/` — 全表相互変換タブ用の表別gzip JSON（2,229表ファイル＋索引・補助表、115.33MB。`scripts/export_converter_data.py` で生成）
- `lean4/` — Lean 4.16.0 形式証明プロジェクト（旧1,210規格が対象）
  - `MojibakeProofs/` — 構造帰納DFA・リフティング定理・代表クラスタ・反例（`Model.lean`, `Universal.lean`, `BidirectionalGroups.lean`, `OneWaySafe.lean`, `FailureCounterexamples.lean`, `FastSBCS.lean`, `Algorithmic.lean`, `MBCSModel.lean`, `AxiomAudit.lean`）
  - `MojibakeComplete/` — 旧1,210正規化規格のシグネチャとカテゴリ別集計のカーネル検証モジュール群（129ファイル、`CompleteAudit.lean` を含む）
  - `PROOF_LOG.txt` / `summary.json` — `lake build`・`mojibake_verify`・`#print axioms` 実機検証ログ
- `scripts/` — 収集ソース解析・全ペア検証・Leanモジュール生成・テーブル生成スクリプト
- `REPORT.md` — 検証結果・特異ケース・Lean 4形式証明の詳細分析レポート

## 再現方法

```bash
# 0. 公開データセットの整合性チェック（.sources/ 不要）
python3 scripts/verify_dataset.py
npm run test:simulator   # node --import tsx scripts/test_simulator.mjs（test:converter / test:generator も同様）
python3 scripts/reconcile_lean_strict.py   # 旧1,210表行列とLean集計の一致確認（現行2,249表はLean対象外）

# 1. ソース取得（版固定は sources.lock.json、ライセンスは THIRD_PARTY_NOTICES.md）
python3 scripts/fetch_sources.py
python3 scripts/fetch_sources.py --check
node scripts/dump_jscodepage.mjs
python3 scripts/probe_libiconv.py   # libiconv全変換のprobing表生成（要cc/make）
python3 scripts/probe_ruby.py       # Ruby Encodingのprobing表生成（要cc/make、数分）
python3 scripts/probe_php.py        # PHP mbstringのprobing表生成（要cc/make、数分）
python3 scripts/probe_openjdk.py    # OpenJDK charsetのprobing表生成（JDK展開、数分）

# 2. 全文字コード解析・ペア検証
python3 scripts/analyze_all.py
python3 scripts/generate_lean_all.py
python3 scripts/build_frontend_extras.py
python3 scripts/export_converter_data.py   # 全表相互変換用データ（public/converter/）

# 3. Lean 4 形式証明の検証・実行（lean4/ 内で実行すること。elan は
#    カレントディレクトリから lean-toolchain を探します）
cd lean4
lake build
lake exe mojibake_verify
lake env lean MojibakeProofs/AxiomAudit.lean
lake env lean MojibakeComplete/CompleteAudit.lean
cd ..

# 4. GitHub Pages サイトのビルド
npm install && npm run build
rm -rf docs && cp -r dist docs && touch docs/.nojekyll
```

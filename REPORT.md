# 文字コード文字化け可逆性・データ安全性 検証レポート（収録2,249表）

**インタラクティブ検証サイト（GitHub Pages）:**  
https://arurion.github.io/charset-mojibake-reversibility/

---

## 1. エグゼクティブ・サマリー

文字コード $A$ で符号化された正当なバイト列 $x \in L_{\text{out}}(A)$ を、受信側やエディタが誤って別の文字コード $B$ としてデコードし、そのまま $B$ で上書き保存（$y = \text{enc}_B(\text{dec}_B(x))$）した場合に、元のデータへ復元できるかどうかを **40系統・計3,961規格** の実測マッピングテーブルおよびDFAモデルを用いて検証した（収録範囲は2.1節、未収録・対象外も同節に明記する。存在するすべての文字コードの網羅ではない）。

* **収集生テーブル数:** **3,961** 規格（`icu-data` 1,050, `kreativekorp-charsets` 849, `glibc` 231, `gnu-recode` 170, `libiconv` 168, `openjdk` 152, `unicode-mappings` 150, `js-codepage` 145, `gnu-emacs` 140, `dotnet-runtime` 126, `microsoft-codepages` 111, `perl-encode` 103, `kermit` 91, `ruby` 81, `python-encodings` 71, `php-mbstring` 48, `postgresql` 39, `whatwg` 35, `mysql` 34, `mariadb` 33, `zvbi-teletext` 26, `standard-algorithmic` 22, `perl-encode-hanextra` 16, `ghostpdl-pcl-symbol-sets` 14, `jef4j` 14, `adobe-pdf-encodings` 6, `libcaption-cea608` 6, `pret-pokemon-charmaps` 6, `liblouis-braille` 4, `perl-encode-jis2k` 4, `unicode-emoji-sources` 3, `bulbapedia-pokemon-ja` 2, `ebsrc-earthbound-mother2` 2, `ff6-char-tables` 2, `x0213.org` 2, `ariblib` 1, `encode-jp-mobile-airh` 1, `iana-amiga-1251` 1, `rfc1456-viqr` 1, `stdkmd-x68000-charcode` 1）
* **実体統合後の正規化エンコーディング数:** **2,249** 規格（デコード写像ベースでは **1,891** 種、完全実体一致による統合グループ **589** 組。`kind` 内訳は encoding 2,126 / charset-table 108 / game-font-table 11 / approx-model 4）
* **総有向ペア検証数 ($2,249 \times 2,249$):** **5,058,001** ペア（対角除く非同一ペア **5,055,752** 組。以下のレベル別内訳と割合は非同一ペアに対するもの）
  * **条件1+2+3 完全安全 (Level 3):** **278,050** ペア（5.50%）
  * **条件1+2 制御汚染なし (Level 2):** **601,072** ペア（11.89%）
  * **条件1 可逆のみ／制御汚染あり (Level 1):** **847,659** ペア（16.77%）
  * **条件1未満 欠損・破壊 (Level 0):** **3,328,971** ペア（65.85%）
  * 対角（同一規格）2,249件は Level 3 が **1,670** 件、自己往復欠損による Level 0 が **579** 件
* **片方向のみ安全ペア（無順序ペアで一方のみ Level 1以上）:** **1,372,141** ペア
* **双方向クラスタ（サイズ2以上、連結成分の貪欲クリーク分割）:** Level 3 **224組**（最大201） / Level 2 **228組**（最大222） / Level 1 **207組**（最大570）
* **Lean 4検証の適用範囲:** 形式証明は全表拡張前の**旧1,210正規化エンコーディング**に対するものである。現在の2,249規格・5,058,001ペアの行列はPython判定であり、Lean証明の対象外である（6.2節）。
* **全表相互変換:** 公開サイトの相互変換タブは2,249規格すべてに対応し、表別gzip JSON（表ファイル2,229件＋索引・補助表、115.33MB）を遅延読み込みする。符号化不能文字・復号不能バイト列は置換せず位置付きで表示する。

---

## 2. 収集対象とモデル分類

### 2.1 情報源別の収集内訳（3,961規格、40系統）

| 情報源 | 規格数 | 主な収録内容 |
| :--- | ---: | :--- |
| `icu-data` | 1,050 | IBM CDRA、Microsoft、Apple、Solaris、HP-UX、AIX、Java、glibc由来の各種UCM（往復フラグ付） |
| `kreativekorp-charsets` | 849 | KreativeKorp収集表（IBM/Mac/Apple II/MSX/Sharp/TRS-80/ZX等のレトロ機、video版とinterchange版を含む）。ライセンス明示なしのため表ファイルは再配布せず対応事実のみ抽出 |
| `glibc` | 231 | Linux glibc 2.39 charmaps |
| `gnu-recode` | 170 | GNU recode / RFC 1345 strip表（surfaceは対象外） |
| `libiconv` | 168 | GNU libiconv 1.17 全変換（SBCSはヘッダ、MBCS等はビルドしてprobingで表生成） |
| `openjdk` | 152 | OpenJDK (Temurin) charsetをprobingで表生成（173中152） |
| `unicode-mappings` | 150 | Unicode Consortium MAPPINGS（ISO8859、EASTASIA、ETSI/GSM0338、VENDORS、OBSOLETE、WindowsBestFit） |
| `js-codepage` | 145 | SheetJS js-codepage |
| `gnu-emacs` | 140 | GNU Emacs etc/charsets/*.map（MULE内部符号を含む） |
| `dotnet-runtime` | 126 | .NET System.Text.Encoding.CodePages（codepages.nlp＋ISCII等のアルゴリズム実装） |
| `microsoft-codepages` | 111 | Microsoft Windows Supported Code Page Data Files（111表）。ライセンス明示なしのため対応事実のみ抽出 |
| `perl-encode` | 103 | Perl Encode同梱UCM＋GSM0338 |
| `kermit` | 91 | C-Kermit ckcuni.c の x_to_unicode 表 |
| `ruby` | 81 | Ruby Encoding（ビルドしてprobingで表生成。携帯変種、Big5-UAO、CP951等） |
| `python-encodings` | 71 | Python標準ライブラリ1バイトコーデック |
| `php-mbstring` | 48 | PHP mbstring（ビルドしてprobingで表生成。携帯変種等） |
| `postgresql` | 39 | PostgreSQL Unicode変換map |
| `whatwg` | 35 | WHATWG Encoding Standard |
| `mysql` | 34 | MySQL Server charset表 |
| `mariadb` | 33 | MariaDB Server charset表 |
| `zvbi-teletext` | 26 | zvbi（ETS 300 706テレテキスト） |
| `standard-algorithmic` | 22 | RFC/規格定義のアルゴリズム型・状態遷移型（UTF系、CESU-8、MUTF-8、ISO-2022系、CP5022x、HZ、US-ASCII、ISO-8859-1） |
| `perl-encode-hanextra` | 16 | Perl Encode::HanExtra（CCCII、BIG5PLUS等） |
| `ghostpdl-pcl-symbol-sets` | 14 | GhostPDL PCLシンボルセット（対応事実のみ抽出） |
| `jef4j` | 14 | 富士通JEF、日立KEIS、NEC JIPS、IBM EBCDIC-DBCS |
| `adobe-pdf-encodings` | 6 | Adobe PDF符号化ベクタ（Standard/WinAnsi/MacRoman/PDFDoc/Symbol/ZapfDingbats） |
| `libcaption-cea608` | 6 | CEA-608字幕文字集合 |
| `pret-pokemon-charmaps` | 6 | ポケモン第I〜III世代フォント表（pret逆アセンブリ、厳選） |
| `liblouis-braille` | 4 | liblouis点字表（Braille ASCII、Eurobraille、NABCC） |
| `perl-encode-jis2k` | 4 | Perl Encode::JIS2K（JIS X 0213系） |
| `unicode-emoji-sources` | 3 | DoCoMo/KDDI/SoftBank携帯絵文字拡張Shift_JIS |
| `bulbapedia-pokemon-ja` | 2 | ポケモン第I/II世代日本語フォント表（Bulbapedia、厳選） |
| `ebsrc-earthbound-mother2` | 2 | EarthBound/MOTHER2フォント表（厳選） |
| `ff6-char-tables` | 2 | Final Fantasy VIフォント表（厳選） |
| `x0213.org` | 2 | JIS X 0213:2004 |
| `ariblib` | 1 | ARIB STD-B24 |
| `encode-jp-mobile-airh` | 1 | WILLCOM/AirEDGE絵文字Shift_JIS |
| `iana-amiga-1251` | 1 | IANA登録Amiga-1251 |
| `rfc1456-viqr` | 1 | VIQR（RFC 1456） |
| `stdkmd-x68000-charcode` | 1 | X68000 ANK＋漢字表（STUDIO KAMADA。不足分はShift_JIS-2004で補完した合成表であり純粋なROM表ではない） |

各出典の版固定（コミット/タグ/ハッシュ）は `sources.lock.json`、ライセンスと取り込み形態は `THIRD_PARTY_NOTICES.md` に記載する。ライセンス明示のない出典は表ファイルを再配布せず、取得スクリプトで `.sources/` に取得してバイト↔Unicodeの対応事実のみを抽出している。

除外・厳選・未収録の明記: ゲームフォント表は機種標準が存在せず全タイトル網羅は不可能なため著名タイトルの厳選（`game-font-table` 11件）である。recodeのsurface（HTML/LaTeX等のエスケープ表現）、Adobe CMap（code→CIDで別モデル）、TeX fontenc（スロット→glyph）、Morse符号（可変長信号）は byte↔Unicode 表ではないため対象外である。e-mobile/e-access、Disney Mobile、Astel dot-i、Openwave/WAP絵文字は機械可読なコード表が見つからなかったため未収録である。加えて、TRONコード（多面構成）、UTF-EBCDIC、SCSU、BOCU-1、UTF-1 は未収録であり、ISO-2022系も収録は代表変種（JP系・KR・CN・HZ・UTF-7系等）に限る。JIS X 0213は面1・面2の表およびEUC-JISX0213/Shift_JISX0213等の実装表として、CNS 11643は面1〜7の文字集合表として収録しているが、面区点全域を単一エンコーディングとして扱うモデルではない。EBCDIC各国変種はICU/Microsoft/.NET等の実装表の範囲で収録しており、実機ごとの差異の全数ではない。

### 2.2 構造モデル別の内訳（2,249正規化規格）

| 構造モデル (`model_type`) | 規格数 | 特徴 |
| :--- | ---: | :--- |
| `SBCS_8BIT` | 1,029 | 256バイト空間に展開されるASCII系1バイト規格（ISO-8859系、Windows ANSI、DOS OEM、Mac、KOI8等） |
| `MBCS` | 517 | UTF-8・Shift_JIS系・EUC系・GBK/GB18030・Big5等の可変長多バイト規格 |
| `EBCDIC_SBCS` | 335 | IBM系メインフレームの独自制御文字体系を持つ1バイト規格 |
| `SBCS_7BIT` | 285 | 0x00–0x7F の7ビット範囲のみ定義する規格（US-ASCII、ISO 646各国変種、JIS C 6220/6229等） |
| `EBCDIC_STATEFUL` | 39 | SO (`0x0E`) / SI (`0x0F`) シフトを伴う EBCDIC 漢字混合体系 |
| `STATEFUL_7BIT` | 13 | ESC シーケンス（ISO-2022系）、`+`/`-` シフト（UTF-7）、`~{`/`~}`（HZ）等の状態遷移型 |
| `UTF` | 7 | UTF-8, UTF-16LE/BE, UTF-32LE/BE, CESU-8, MUTF-8 |
| `EBCDIC_DBCS` | 23 | 富士通 JEF、日立 KEIS78/83、NEC JIPS、IBM EBCDIC-DBCS 等 |
| `ISO2022_ARIB` | 1 | ARIB STD-B24 放送文字コード |

---

## 3. 判定基準と数学的モデル

文字コード $A$ から文字コード $B$ への誤解釈・上書き保存 $\text{resave}_B(x) = \text{enc}_B(\text{dec}_B(x))$ について、正当出力集合 $L_{\text{out}}(A)$ 上で3段階を判定した。

1. **条件 1 (`COND1_ONLY` / Level 1 — データ消滅なし／完全可逆)**
   - すべての $x \in L_{\text{out}}(A)$ に対してデコードエラー（未定義穴 / `U+FFFD` / `?` 置換）が発生せず、かつ多対一合流や `.ucm` の `|1`・`|3` フォールバック丸めによるバイト変化が起きず $\text{resave}_B(x) = x$ が成立すること。
2. **条件 2 (`COND1_2` / Level 2 — 非制御文字の制御文字化禁止)**
   - 条件 1 に加え、$A$ における非制御文字（Unicode カテゴリ $\neq \text{Cc}$）が $B$ で制御文字（C0 `0x00–0x1F, 0x7F`、C1 `0x80–0x9F`、あるいは EBCDIC の `NEL`/`NL`/`BS` 等）として誤解釈されないこと。制御文字同士の入れ替えは許容。
   - 保守的扱い: マルチバイト列中のC1相当バイト（UTF-8の `0xC2 0x80..0x9F` 等）や、ターゲットがUTF-8/CESU-8/MUTF-8系の場合、条件3は判定せずLevel 2止まりとする（例: `glibc:UTF-8` → `std:utf-8` はC0/C1定義が一致してもLevel 2）。probing由来の異常テーブル（`jscodepage:CP50220`/`CP50225` 等、4.2.2参照）や、エスケープ遷移を含まない静的 `.ucm` としての ISO2022JP 等は、出典テーブルの性質に依存した判定値である。
3. **条件 3 (`COND1_2_3` / Level 3 — 制御文字位置・意味完全一致／制御文字ゼロ同士)**
   - 条件 1+2 に加え、制御文字となるバイト位置およびその Unicode 制御文字コードポイントが $A$ と $B$ で完全一致すること（または両者とも制御文字を全く持たないこと）。

A側の出力バイトマスク（`valid_out_mask` / `nonctrl_mask` / `bytes_used_nonctrl`）は主語彙のみから構成する。以前の実装はSBCSで `|3` 復号専用バイトと非代表の重複 `|0` バイトをこれらのマスクに含めており、31,158ペアをLevel 2からLevel 1へ、168ペアをLevel 1以上（L1:37 / L2:122 / L3:9）からLevel 0へ保守的に格下げしていた（合計31,326ペア、115行）（外部監査で指摘され修正・全行列再計算済み）。判定モデルの約束事も明記する。$L_{\text{out}}(A)$ は原則として `|0`（往復）マッピングの語彙集合であり、重複する `|0` 語彙については代表（SBCSでは最小バイト、MBCSではソース順の先頭語彙）のみが正規エンコーダの出力として往復するものとする。条件2はバイト単位で評価するため、多バイト語彙の内部バイトや `ESC`/`SO`/`SI` のような構造バイトも対象になる。`|1`/`|4`（符号化専用フォールバック）と `|3`（復号専用）は往復を成立させないものとして扱う。また収録表には完全なエンコーディングではなく文字集合表（JIS X 0212、CNS 11643等のGL表）や近似モデル（GSM 03.38のセプテット列をバイト語彙として扱うもの、ARIB STD-B24の合成表）が含まれ、それらが関わるペアの判定はモデル上の値である。

---

## 4. 検証結果の体系的分類

### 4.1 同一規格の統合（589グループ）と情報源間の乖離

変換テーブルの実体（バイト列 $\leftrightarrow$ Unicode 写像および `|0`/`|1`/`|3` フラグ）が完全一致するものは 589 の同値グループに統合した。代表的な統合例：

* **`std:iso-8859-1` (22規格統合):** `glibc:ISO-8859-1`, `ucm:glibc-ISO_8859_1-2.1.2`, `ucm:hpux-iso81-11.0`, `ucm:iso-8859_1-1998`, `ucm:java-ISO8859_1-1.3_P` 等。
* **`std:us-ascii` (30規格統合):** `glibc:ANSI_X3.4-1968`, `ucm:ibm-367_P100-1995` 等。なお、`aix-big5-4.3.6.ucm` や `glibc-EUC_JP-2.1.2.ucm` のように `<mb_cur_max>` ヘッダを省略した `.ucm` も実バイト長から自動判定して MBCS として正しく分離している。

一方で、**名称は同じでも情報源によって実体が分裂する規格**が多数確認された：

1. **Windows-1252 (`CP1252`) の 3〜4 分裂:**
   - `unicode:VENDORS/MICSFT/WINDOWS/CP1252`: `0x81, 0x8D, 0x8F, 0x90, 0x9D` の **5箇所が未定義穴**（C1制御 0個）。
   - `whatwg:windows-1252`: ブラウザ標準。上記5箇所を C1制御文字 `U+0081..U+009D` としてデコードするため **穴0個・ハイブリッドC1**。
   - `ucm:ibm-1252_P100-2000`: 0x80–0x9F 領域に **8個のC1制御文字** を含む IBM 独自定義。
2. **MacRoman の歴史的穴:**
   - `ucm:glibc-MACINTOSH-2.1.2` には `0xF6`, `0xF7` に 2つの未定義穴があったが、`whatwg:macintosh` / `glibc-MACINTOSH-2.3.3` で 256バイト全単射へ修正されている。
3. **EBCDIC 改行文字 NL(`0x15`) ⇄ LF(`0x25`) スワップ:**
   - `CP037` と一部の `IBM-1047` OpenEdition 変種では `0x15` (`NEL`) と `0x25` (`LF`) が入れ替わっており、条件 2 までは通るが条件 3（制御文字意味一致）で別クラスタへ分離される。

### 4.2 双方向完全同値クラスタ（主要クリーク）

#### Level 3（制御文字の位置・意味まで完全一致）— 全224クラスタ（最大201規格）
* **最大クラスタ（201規格）:** `whatwg:macintosh` を含む、256バイト全単射（穴なし）でC0位置が一致し `0x80–0xFF` がすべて図形文字の群（DOS OEM・Mac・KOI8等）。互いに誤解釈して上書き保存してもデータ消滅も制御文字汚染も起きない。
* **EBCDIC系クラスタ（140規格）:** EBCDIC独自の制御文字配置を共有し、図形文字（括弧類等）のみが入れ替わる群。双方向に100%復元可能。
* **`std:iso-8859-1` を含むクラスタ（79規格）:** ISO-8859欧州系など、C0+C1の位置・意味が一致する群。
* **`std:us-ascii` を含むクラスタ（90規格）:** US-ASCIIおよび各国ISO 646変種等の7ビット群。

#### Level 2（条件1+2）および Level 1（条件1のみ）の拡大
* **Level 2（228クラスタ、最大222規格）:** 制御文字の位置一致を緩和すると、たとえば EBCDIC 内で `NL`/`LF` の位置が異なる変種同士や、C0内の一部文字定義が異なる7ビット群が統合され、最大222規格のクリークが出現する。
* **Level 1（207クラスタ、最大570規格）:** 制御汚染を許容すると、穴のない全単射群（EBCDIC系を含む）が最大570規格の単一クリークを形成する。ただし ISO-8859 と Windows-1252 の間は、相互に C1 領域の図形↔制御入れ替わりが起きるため条件 2 には達しない。

### 4.2.1 kind別サブ行列集計

`approx-model`（4件）・`charset-table`（108件）・`game-font-table`（11件）を除く純粋な `encoding` 2,126表のみのサブ行列（`scripts/audit_breakdowns.py` で公表行列から再計算、`data/audit_breakdowns.json`）は次の通りである。全表集計との差は小さく、異質データの混入が全体統計を大きく歪めてはいない。

| 対象 | 表数 | 非同一ペア | L0 | L1 | L2 | L3 | 片方向のみ安全 | 双方向クラスタ L1/L2/L3（最大） |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| 全表 | 2,249 | 5,055,752 | 3,328,971 (65.85%) | 847,659 (16.77%) | 601,072 (11.89%) | 278,050 (5.50%) | 1,372,141 | 207 (570) / 228 (222) / 224 (201) |
| `encoding` のみ | 2,126 | 4,517,750 | 2,920,520 (64.65%) | 802,682 (17.77%) | 524,925 (11.62%) | 269,623 (5.97%) | 1,242,640 | 196 (570) / 217 (222) / 213 (201) |
| `charset-table` のみ | 108 | 11,556 | 11,277 (97.59%) | 0 | 0 | 279 (2.41%) | 243 | 6 (4) / 6 (4) / 6 (4) |
| `game-font-table` のみ | 11 | 110 | 107 (97.27%) | 0 | 0 | 3 (2.73%) | 1 | 1 (2) / 1 (2) / 1 (2) |
| `approx-model` のみ | 4 | 12 | 10 (83.33%) | 0 | 0 | 2 (16.67%) | 2 | 0 / 0 / 0 |

クラスタ数は双方向隣接グラフの連結成分に対する貪欲クリーク分割（サイズ2以上）であり、全表集計と同じ規約である。

### 4.2.2 対角L0（自己往復不可579件）の要因別分類

対角Level 0は579件（25.7%）である。自己往復不可の判定条件は「多対一の重複マッピングがある」または「定義語彙に `|0`（往復）でないもの（主に `|3` 復号専用）がある」ことであり、canonicalデータの集計フィールドから次のように分類できる（`data/audit_breakdowns.json`）。

| 要因（主分類、排他） | 件数 |
| :--- | ---: |
| 多対一の重複マッピングと復号専用（\|3）の両方 | 534 |
| 多対一の重複マッピングのみ | 26 |
| 復号専用（\|3）のみ | 18 |
| どちらでもない特殊ケース | 1（`std:cp50220`: 半角カナ→全角カナ正規化） |

非排他フラグでは、多対一あり560件、復号専用あり552件、符号化専用フォールバック（\|1/\|4）あり355件、未定義穴あり107件、制御文字ゼロ（文字集合表型）101件である。kind別では `encoding` 546件、`charset-table` 31件、`approx-model` 1件、`game-font-table` 1件であり、自己往復不可は異質データだけの現象ではなく、実装表自体に含まれる重複マッピング（例: CP932のIBM拡張とNEC選定IBM拡張の重複）と復号専用エントリ（例: WHATWG Big5のHKSCS復号専用、best-fit復号）が主因である。

パーサー不備の疑いとして分けて挙げるもの（不備と断定はしない）: 対角L0のうち定義数が32未満の2件（全表では定義数32未満は19件あり、残り17件は自己往復安全な断片表・拡張表である）（`kreative:x-bcd`、`kermit:wy-graphics-3`。断片表の可能性）、復号専用が定義の過半を占める9件（`jscodepage:CP50220`、`jscodepage:CP50225`、`whatwg:gbk`、`kermit:sni-blanks`、`kermit:wy-graphics-normal`、`kreative:x-trs80-coco` 系4件）。`whatwg:gbk` はGB18030の4バイト範囲を復号専用として持つ仕様通りの形であり、残りは出典表の性質か抽出範囲の問題か、個別確認が残る。

実コーデック突き合わせ（`scripts/bruteforce_check.py`、現行データで再実行）: Python実コーデックに対応付けできる83規格・6,806ペアについて、BMP全文字＋連結チャンク＋補助面サンプルのコーパスで検証し、Level 1以上のペアが実コーデックで反証されたもの0件、Level 0でコーパス内に証拠が見つからなかったもの0件であった。対象はPythonコーデック対応分のみであり、全2,249表の実機検証ではない。

### 4.3 一方向のみ安全なペア（1,372,141ペアの代表例）

| 元コード $A$ | 誤解釈コード $B$ | $A \to B$ 判定 | $B \to A$ 判定 | 数学的・構造的理由 |
| :--- | :--- | :--- | :--- | :--- |
| `UTF-8` | `MacRoman` (`whatwg:macintosh`) / `KOI8-R` | **Level 2 (安全)** | **Level 0 (破綻)** | `MacRoman` / `KOI8-R` は穴がなく `0x80–0xFF` が全て図形文字のため、有効なUTF-8多バイト列が制御汚染ゼロ・無欠損で通過する。逆は孤立継続バイト `[0x80]` でUTF-8デコード失敗。 |
| `UTF-8` | `WHATWG Windows-1252` | **Level 1 (可逆)** | **Level 0 (破綻)** | WHATWG版は穴をC1制御に割り当てるため無欠損だが、`0xC2 0x81` 等でUTF-8非制御バイトをC1制御に化かすため L1 止まり。 |
| `UTF-8` | `MS Windows-1252` | **Level 0 (破綻)** | **Level 0 (破綻)** | MS厳格版には 5穴 (`0x81,0x8D,0x8F,0x90,0x9D`) があり、`U+0081` (`0xC2 0x81`) や日本語3バイトUTF-8が穴を踏むと即座に `?` に欠損する。 |
| `EUC-CN (GB2312)` | `MS Windows-1252` | **Level 3 (安全)** | **Level 0 (破綻)** | EUC-CN の2バイト文字は `0xA1–0xFE` のみを用い、Windows-1252の5穴 (`0x81..0x9D`) を構造的に完全回避するため、5穴があるにも関わらず無欠損で通過し、双方C1ゼロ・C0一致のためLevel 3（WHATWG windows-1252に対してはC1割当があるためLevel 2。なお `libiconv:gb2312` は制御マップが異なるためMS Windows-1252に対してもLevel 2であり、Level 3になるのは `ruby:gb2312` / `mariadb:gb2312` 等の代表表である）。 |
| `EUC-JP` (`glibc:EUC-JP`) | `MS Windows-1252` | **Level 0 (破綻)** | **Level 0 (破綻)** | EUC-JP は JIS X 0212 の SS3 リードバイトとして **`0x8F`** を使用するため、Windows-1252 の穴 `0x8F` に衝突して破綻する（JIS X 0208 範囲のみなら可逆）。 |
| `Shift_JIS (CP932)` | `ISO-8859-1` | **Level 1 (可逆)** | **Level 0 (破綻)** | ISO-8859-1 に穴はないが、CP932の第1バイト `0x81–0x9F` が ISO-8859-1 の C1 制御文字になるため条件2違反。 |
| `ISO-8859-1` | `VISCII` | **Level 2 (安全)** | **Level 1 (制御汚染)** | 両者256バイト全単射で双方向L1だが、VISCIIは `0x02` 等にベトナム語文字を置くため、VISCII→ISO-8859-1 のみ非制御→C0化が起きてL1に落ちる（非対称な条件2）。 |

### 4.4 多バイト・状態遷移型文字コードの重要な破綻事例

* **`UTF-16LE` ⇄ `UTF-16BE` の完全破綻:** バイトスワップにより相互変換できると思われがちだが、例えば UTF-16LE の `'Ø'` (`U+00D8` = `D8 00`) を UTF-16BE で解釈すると孤立上位サロゲート `0xD800`（不正UTF-16コード単位）となり、即座にデコードエラーで破壊される。逆方向 `[00 D8]` も同様である。
* **同一コード内での自己往復欠損（579規格）:**
  - `FUJITSU_JEF`: **1,770件** の多対一・重複合流により単体再保存でも別コードポイントへ収束。
  - `NEC_JIPS`: **282件** の多対一合流。
  - `CP50220`: 半角カナ（`0xA1–0xDF`）がデコード→再エンコード時に全角カナへ正規化されるためバイト列が変化。
  - `CP932`: IBM拡張文字とNEC選定IBM拡張文字の重複マッピング（例：`Ⅰ`, `髙`, `﨑` 等）。
  - `ARIB STD-B24`: 外字の複数漢字タイトル展開・結合文字等。

---

## 5. 特異ケース（「珍種」文字コード）とデータ検証総括

1. **C0制御領域乗っ取り（775規格）:**
   - `ucm:glibc-VISCII-2.3.3`: `0x02 ('Ẳ'), 0x05 ('Ẵ'), 0x06 ('Ẫ'), 0x14 ('Ỷ'), 0x19 ('Ỹ'), 0x1E ('Ỵ', U+1EF4)` の6バイトが C0 領域を占拠。
   - `unicode:ETSI/GSM0338`: **`0x00` が `'@'`、`0x09` が `'ç'`** など31個の非制御文字を C0 に配置。C言語ヌル終端文字列や TSV パーサを通した瞬間にデータが切断される極めて危険な仕様。
   - `glibc:ISO_11548-1`（8点点字）: `0x00` を含む **33個** が点字図形文字で、制御文字を0個しか持たない。
   - `unicode:VENDORS/APPLE/KEYBOARD`: C0 に22個のキー記号（⌘, ⌥, ⇧ 等）。
   - `glibc:ISIRI-3342`: **glibc原典仕様通りの挙動**（`ISIRI-3342.gz` で `0x80–0x9F` / `0xFF` に `ARABIC NULL`〜`ARABIC DELETE` として C0制御が二重定義され、`c0_count = 66`, `many_to_one = 104` となる）。
2. **制御文字ゼロ規格（378規格）:** `JIS0208`, `JIS0212`, `BIG5`, `KSC5601`, `FUJITSU_JEF`, `HITACHI_KEIS78/83`, `NEC_JIPS`, `APL-ISO-IR-68`, `ISO_11548-1`。
3. **ハイブリッド C1 規格（528規格）:** `whatwg:windows-1252` や各種 DOS OEM コードページ。
4. **glibc ニーモニック形式・WindowsBestFit 実体検証:**
   - `JIS_C6220-1969-JP`・`JIS_C6229-1984-*`・`NATS-*-ADD` 等の `<symname> /xXX <UXXXX>` 形式と4〜6桁 `<UXXXX>` 厳密一致を反映（`JIS_C6220-1969-JP` = 97定義、`ISO_10646` 擬似マッチ除去）。
   - `WindowsBestFit/bestfit932 / 936 / 949 / 950 / 1361` について `DBCSRANGE` および `DBCSTABLE <件数> ;LeadByte = 0xXX` の16進リードバイト抽出を修正し、`bestfit936`（24,070定義）・`bestfit949`（17,366定義）が `ucm:windows-936-2000` / `ucm:windows-949-2000` と完全一致することを確認。

---

## 6. Lean 4 (v4.16.0) による形式証明

`lean4/` ディレクトリに、標準公理（`propext`, `Classical.choice`, `Quot.sound`）のみを用い、`sorry` および `native_decide`（`Lean.ofReduceBool` コンパイラ信頼公理）を一切使用しない形式証明プロジェクトを構築・検証した。

### 6.1 構造モデル・代表定理モジュール (`MojibakeProofs`)

| モジュール | 主要定理 | 証明内容 |
| :--- | :--- | :--- |
| `Model.lean` | `sbcs_cond1_lift`, `universal_cond1_lift`, `forall_uint8_bool` | 単一バイト往復可逆性を**任意長の正当バイト列**への構造帰納によってリフトする一般定理、および16×16ニブル分割による全256バイト網羅補題。 |
| `Universal.lean` | `iso8859_1_universal`, `macRoman_universal`, `cp037_universal` 等9定理 | 256バイト全単射エンコーディングの無条件無欠損性。 |
| `BidirectionalGroups.lean` | `iso1_iso2_bidir`, `iso1_iso15_bidir`, `mac_koi8r_bidir`, `cp037_cp500_bidir`, `cp037_ibm1047_bidir` 他 | 代表的3大クラスタ（ISO-8859欧州系、MacRoman⇄KOI8-R、EBCDIC系）における双方向 **Condition 1+2+3 (`BidirSafe3`)** の厳密証明。 |
| `OneWaySafe.lean` | `utf8_to_macRoman_cond1`, `utf8_to_macRoman_nonC0_graphic`, `eucCN_to_cp1252MS_cond1`, `iso1_to_viscii_cond2`, `ascii_valid_utf8` | 明示的な **RFC 3629 UTF-8 DFA** (`Utf8State`) と **EUC-CN DFA** (`EucState`) を定義し、MacRoman上書きおよび5穴を持つWindows-1252上書きに対する任意長バイト列の100%可逆性を証明。さらに逆方向破綻反例 `[0x80]` および VISCII との非対称条件2を証明。 |
| `FailureCounterexamples.lean` | `utf16le_to_utf16be_fails`, `iso1_to_cp1252MS_fails`, `utf8_to_cp1252MS_fails`, `viscii_to_iso1_violates_cond2`, `gsm0338_to_iso1_violates_cond2`, `self_roundtrip_defect_exists` | UTF-16 エンディアン逆転の孤立サロゲート反例 `[0xD8, 0x00]`、CP1252 穴 `[0x81]` / `[0xC2, 0x81]`、VISCII `0x02`・GSM0338 `0x00` のC0乗っ取り反例、多対一合流による自己往復欠損反例をすべて定理として構成。 |
| `FastSBCS.lean` / `Algorithmic.lean` / `MBCSModel.lean` | `sbcs_self_sound`, `sbcs_pair_sound`, `algoToSbcs_cond1_sound`, `mbcsToSbcs_cond1_sound` | 旧1,210規格の高速純粋カーネル検証に用いる 256要素ビットマスク逆写像・20種アルゴリズム型モデル・多バイト表検証器とその健全性定理。 |

### 6.2 旧1,210正規化規格のシグネチャ・集計カーネル検証 (`MojibakeComplete`)

上記基礎定理の上に、全表拡張前の旧1,210規格を **SBCS 853種・アルゴリズム型 20種・多バイト表 337種** に分類し、`MojibakeComplete`（129ファイル）にて、生成されたシグネチャに対するレベル関数のカテゴリ別集計を Lean 4.16.0 カーネルで検証した（`CompleteAudit.lean` にて集計・公理監査）。

検証範囲の限界を明記する。SBCS表はシグネチャとの整合が検証されるが、元の外部ソース表との一致はLeanでは証明されない。アルゴリズム型とMBCSのシグネチャ（マスク等）は大半がPython生成値の表明であり、実セマンティクスとの一致は代表定理と反例で支えられる範囲に限る。MBCS→MBCSのうちバイトマスクで棄却できない18,632件の語彙水準分類はPython判定であり、Lean定理ではない（小規模33表の全語彙と代表反例はLean内にある）。したがって旧集合でも「1,464,100ペアすべてが純粋カーネルで証明済み」とは言えない。さらに、現在の2,249規格・5,058,001ペア行列はこのLean検証の対象外であり、Python判定（`scripts/analyze_all.py`）とデータ整合性チェック（`scripts/verify_dataset.py`。Lean集計との照合は旧1,210集合の場合のみ行い、現行集合では対象外である旨を表示する）に依る。

* **SBCS 全853規格 (`SBCSVerified`, `SBCSPairs.Shard01..10`)**:
  - 自己往復安全性：**791安全 / 62自己欠損**（全853表の256バイト `Mat256` をカーネル `rfl` で検証）。
  - 非対角 `853 × 852 = 726,756` ペア：**L0 `375,366` / L1 `181,313` / L2 `85,315` / L3 `84,762`**（`sbcs_off_totals_ok`）。
* **アルゴリズム型 全20規格 (`AlgoAll`)**:
  - Algo ↔ Algo 対角20（L0: `1`（`CP50220` の半角カナ→全角正規化による自己往復欠損）, L3: `19`）・非対角380（L0: `331`, L1: `20`, L2: `8`, L3: `21`）。
  - Algo → SBCS `17,060` ペア（L0: `5,933`, L1: `9,084`, L2: `1,263`, L3: `780`）／ SBCS → Algo `17,060` ペア（L0: `16,794`, L1: `5`, L2: `232`, L3: `29`）。
* **多バイト表 全337規格 (`MBCSAll`, `CrossPairs.Shard01..12`, `MBCSWords`, `SmallMBCSPairs`, `MBCSCounterexamples`)**:
  - MBCS → SBCS `287,461` ペア：**L0 `149,619` / L1 `73,261` / L2 `50,369` / L3 `14,212`**（`m2s_totals_ok`）。
  - SBCS → MBCS `287,461` ペア：**L0 `268,460` / L1 `712` / L2 `11,508` / L3 `6,781`**（`s2m_totals_ok`）。
  - MBCS → Algo `6,740` ペア（L0: `6,511`, L1: `42`, L2: `187`, L3: `0`）／ Algo → MBCS `6,740` ペア（L0: `4,296`, L1: `1,870`, L2: `339`, L3: `235`）。
  - MBCS ↔ MBCS `113,569` ペア：自己往復（`207` 安全 / `130` 自己欠損）・バイトマスク棄却 `90,551` 件・バイト判定通過 `4,049` 件（L1=1,271, L2=2,577, L3=201）・語彙水準残り `18,632` 件（うち欠損 `16,526`・通過 L1=5, L2=1,487, L3=614。全体では通過 L1=1,276, L2=4,064, L3=815、欠損 `107,077`）。さらに 2,000語以下の33全テーブル（12,992語）と小規模全通過59ペア、多バイトUTF-8反例134件は破綻自体をカーネル内で直接証明した（`all_mbcs_utf8_witnesses_fail`）。CJK/メインフレーム反例24件については `key_mbcs_witness_count` が件数（length = 24）のみを証明し、各反例の破綻自体はLean定理ではない。

### 6.3 境界精密化（旧Python行列との差1,964ペア、反映済み）

旧Python行列はLean側の厳密定義と1,964ペアで食い違っていた。現在は `analyze_all.py` の判定を厳密定義に合わせ、公開行列・SQLite・クラスタ・片方向ペアを `scripts/reconcile_lean_strict.py` で再照合済みである（同スクリプトはカテゴリ別集計が `lean4/summary.json` と一致することを表明する）。差分の内訳は以下の通り：

1. **重複 `|0` マッピングを含む9種の SBCS 表（`ARMSCII-8`, `CP1006`, `ebcdic1160/838`, `cp1161` 等）:**
   同一Unicode符号位置へ複数の正規バイトが衝突していた箇所を単値逆写像で厳密化した結果、`SBCS→SBCS` で `+83` 件、`MBCS→SBCS` で `+17` 件の隠れた損失ペアが正しく `Level 0` に分類された。
2. **`STATEFUL_7BIT` (`ISO-2022` / `CP5022x`) の `ESC (0x1B)` / `SO (0x0E)` / `SI (0x0F)` 判定:**
   状態遷移用エスケープ／シフトバイトは構造上の非制御文字相当の遷移マーカーであるため、UTF-8 や ASCII 上位互換 MBCS 側で C0 制御文字として誤認される `1,820` 件 (`ALGO→MBCS`) および `20` 件 (`ALGO→ALGO`) が厳密に `Level 1` として検出された（また `CESU-8 → MUTF-8` は `0x00` が `[0xC0, 0x80]` に展開されるためバイト厳密比較で `Level 0`）。
3. **`MBCS → CESU-8 / MUTF-8` の境界:**
   CESU-8（UTR #26）は補助面文字を6バイトのサロゲート対で表し4バイト列を持たないため、`glibc:UTF-8` テーブルはBMPのみ（1〜3バイト、62,039語）で補助面を含まないため CESU-8 へは Level 2 で往復できる。CESU-8 へ往復できないのは補助面を含む `ruby:utf8_*`、`php-mbstring:utf_8_mobile_*`、`std:utf-8` 等の9件である。MUTF-8（JVMS 4.4.7）は `U+0000` を `[0xC0, 0x80]` に符号化し生の `0x00` を出さないため、出力に `0x00` を含む6種のMBCSテーブルは MUTF-8 へ厳密往復できない。Lean側は `hasNonCesu8Out` / `hasNonMutf8Out` フラグで変種ごとに判定する。

### 6.4 実行ログの要点（`lean4/PROOF_LOG.txt` より）
* `MojibakeProofs` + `mojibake_verify` + `MojibakeComplete` がビルド完了（実行ログは `lean4/PROOF_LOG.txt`）。
* `lean4/` 内で `lake exe mojibake_verify`: 実データ入力（UTF-8 `"日本語"` → MacRoman、EUC-CN `"中文"` → Windows-1252 等）を含め全7項目の検証を通過。
* `AxiomAudit.lean`（23定理）＆ `CompleteAudit.lean`（旧1,210規格・22監査定理）：全定理が `[propext]`, `[propext, Quot.sound]`, または `[propext, Classical.choice, Quot.sound]` のみに依存し、`sorryAx` / `Lean.ofReduceBool` 依存が **0件** であることを実機確認。


---

## 7. 主な出典

* CESU-8: Unicode Technical Report #26, *Compatibility Encoding Scheme for UTF-16: 8-Bit (CESU-8)* — 補助面文字は6バイトのサロゲート対で表し、4バイト列は不正。BMPはUTF-8と同一（U+0000は `0x00`）。https://www.unicode.org/reports/tr26/tr26-3.html
* Modified UTF-8: Java Virtual Machine Specification §4.4.7 — U+0000は2バイト形式 `C0 80` で表し、生の `0x00` と4バイト形式は現れない。http://docs.oracle.com/javase/specs/jvms/se7/html/jvms-4.html
* UCM precision: ICU User Guide, *Conversion Data* — `|0` 往復、`|1` 符号化専用フォールバック、`|2` subchar、`|3` 復号専用逆フォールバック、`|4` 符号化専用の good one-way。https://unicode-org.github.io/icu/userguide/conversion/data.html
* ISO-2022-JP: RFC 1468, *Japanese Character Encoding for Internet Messages* — `ESC ( B` ASCII、`ESC ( J` JIS X 0201 Roman、`ESC $ @` JIS X 0208-1978、`ESC $ B` JIS X 0208-1983。

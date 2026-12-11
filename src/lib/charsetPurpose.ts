import type { CanonicalCharset } from '../types/charset';

const EXACT_ID_PURPOSE: Record<string, string> = {
  'std:utf-8': 'Unicode 現代Web・OS標準の可変長1〜4バイト符号化',
  'glibc:utf-8': 'glibc 実装の UTF-8 符号化（Unicode全領域）',
  'std:utf-16le': 'Windows・Java/JS内部表現系 UTF-16 リトルエンディアン',
  'std:utf-16be': 'ネットワーク・Javaクラス等 UTF-16 ビッグエンディアン',
  'std:utf-32le': '固定長4バイト Unicode 符号化（リトルエンディアン）',
  'std:utf-32be': '固定長4バイト Unicode 符号化（ビッグエンディアン）',
  'std:utf-7': '7ビットメール経路向け Unicode 符号化（RFC 2152 / 廃止推奨）',
  'std:utf-7-imap': 'IMAP4 メールボックス名専用 UTF-7 変種（RFC 3501）',
  'std:cesu-8': 'Oracle DB 等で使われるサロゲートペア互換 6バイトUTF-8変種',
  'std:mutf-8': 'Java JNI / Dalvik 内部用 Modified UTF-8（NULをC0 80表現）',
  'std:us-ascii': '米国標準 7ビット基本ラテン文字・制御文字（ANSI X3.4）',
  'std:iso-8859-1': '西欧諸語 8ビット標準（Latin-1 / HTTP・初期HTML基盤）',
  'std:cp50220': 'Windows JISメール用（半角カナを送信時に全角カナへ正規化）',
  'std:cp50221': 'Windows JISメール用（ESC ( I による半角カナ表現許可）',
  'std:cp50222': 'Windows JISメール用（SO/SI 0x0E/0x0F で半角カナ切替）',
  'std:iso-2022-jp': '日本語インターネット電子メール標準 7ビット符号（RFC 1468）',
  'std:iso-2022-jp-1': 'JIS X 0212 補助漢字対応 ISO-2022-JP 拡張（RFC 2237）',
  'std:iso-2022-jp-2': '多言語混合 ISO-2022-JP 拡張（RFC 1554）',
  'std:iso-2022-jp-3': 'JIS X 0213:2000 対応 7ビット符号（RFC 3743前身）',
  'std:iso-2022-jp-2004': 'JIS X 0213:2004 対応 7ビット符号',
  'std:iso-2022-kr': '韓国語 7ビット状態遷移符号（RFC 1557）',
  'std:iso-2022-cn': '中国語（簡体・繁体）7ビット状態遷移符号（RFC 1922）',
  'std:hz-gb-2312': '中国語ニュースグループ用 ~{ ~} シフト7ビット符号（RFC 1843）',
  'unicode:etsi/gsm0338': 'GSM携帯電話 SMS 標準7ビット文字集合（0x00が"@"・0x09が"ç"）',
  'ucm:glibc-viscii-2.3.3': 'ベトナム語1バイト交換符号（0x02等C0領域6箇所に母音字配置）',
  'whatwg:x-user-defined': 'WHATWG バイナリ透過用（0x80–0xFFを私用領域U+F780–F7FFへ写像）',
  'whatwg:macintosh': 'クラシック Mac OS 欧文標準（MacRoman / 全256バイト図形・C0のみ）',
  'whatwg:koi8-r': '旧ソ連・ロシア語インターネットメール/Unix標準（キリル文字）',
  'whatwg:koi8-u': 'ウクライナ語向け KOI8 拡張（キリル文字）',
  'whatwg:x-mac-cyrillic': 'クラシック Mac OS ロシア語・キリル文字環境用',
  'glibc:iso_11548-1': '国際8点点字コード（0x00〜0xFFを点字パターンに割当・制御文字0）',
  'jef4j:fujitsu_jef': '富士通メインフレーム（MSP/FSP）日本語拡張コード JEF',
  'jef4j:hitachi_keis78': '日立メインフレーム（VOS3）日本語漢字コード KEIS78',
  'jef4j:hitachi_keis83': '日立メインフレーム（VOS3）拡張日本語漢字コード KEIS83',
  'jef4j:nec_jips': 'NEC ACOSメインフレーム 日本語情報処理コード JIPS',
  'jef4j:ibm_11684': 'IBM メインフレーム向け 日本語混合DBCSテーブル (IBM-11684)',
  'jef4j:ibm_8482': 'IBM EBCDIC 日本語カタカナ1バイト（CP290互換＋拡張）',
  'jef4j:ibm_5123': 'IBM EBCDIC 日本語英小文字1バイト（CP1027互換＋拡張）',
  'jef4j:fujitsu_ebcdic_ascii': '富士通メインフレーム EBCDIC ASCII互換1バイト',
  'jef4j:fujitsu_ebcdic_kana': '富士通メインフレーム EBCDIK（カタカナ対応1バイト）',
  'jef4j:fujitsu_ebcdic_lower': '富士通メインフレーム EBCDIC 英小文字対応1バイト',
  'jef4j:hitachi_ebcdic': '日立メインフレーム VOS3 EBCDIC 1バイト',
  'jef4j:hitachi_ebcdik': '日立メインフレーム VOS3 EBCDIK（カタカナ対応1バイト）',
  'jef4j:nec_ebcdik': 'NEC ACOSメインフレーム EBCDIK（カタカナ対応1バイト）',
  'jef4j:nec_jis8': 'NEC ACOSメインフレーム JIS8単位符号（1バイト）',
  'jef4j:nec_jis8_ebcdik': 'NEC ACOSメインフレーム JIS8/EBCDIK混合1バイト',
  'ucm:glibc-ebcdic_ca_fr-2.1.2': 'glibc EBCDIC カナダ・フランス語向け',
  'ucm:glibc-ebcdic_is_friss-2.1.2': 'glibc EBCDIC アイスランド語（FRISS規格）向け',
  'ucm:hpux-greee-11.11': 'HP-UX ギリシャ語（Greek8互換）',
  'emoji:docomo-shift_jis': 'NTTドコモ iモード絵文字拡張 Shift_JIS',
  'emoji:kddi-shift_jis': 'KDDI/au EZweb絵文字拡張 Shift_JIS',
  'emoji:softbank-shift_jis': 'SoftBank 携帯絵文字拡張 Shift_JIS',
  'arib:std-b24': '日本のデジタルテレビ放送・字幕標準文字コード ARIB STD-B24',
  'ariblib:arib-std-b24': '日本のデジタルテレビ放送・字幕標準文字コード ARIB STD-B24',
  'jp:euc-jis-2004': 'JIS X 0213:2004 準拠 EUC-JIS-2004（第3・第4水準漢字対応）',
  'jp:sjis-2004': 'JIS X 0213:2004 準拠 Shift_JIS-2004（第3・第4水準漢字対応）',
  'ucm:osd-ebcdic-df03-irv': 'Siemens BS2000/OSD メインフレーム EBCDIC 国際基準版 (IRV)',
  'ucm:osd-ebcdic-df04-1': 'Siemens BS2000/OSD メインフレーム EBCDIC Latin-1',
  'ucm:osd-ebcdic-df04-15': 'Siemens BS2000/OSD メインフレーム EBCDIC Latin-9 (ユーロ付)',
  'ucm:macos-3074-10.2': 'Apple Mac OS 10.2 EBCDIC関連文字コード',
  'glibc:iso_10646': 'ISO/IEC 10646 国際符号化文字集合（Unicode 汎用符号定義）',
  'glibc:iso_6937': 'ISO/IEC 6937 欧州通信・テレテキスト用結合アクセント符号',
  'glibc:iso_6937-2-add': 'ISO/IEC 6937-2 通信用拡張文字定義',
  'glibc:t.101-g2': 'ITU-T T.101 ビデオテックス G2 補助図形集合',
  'unicode:vendors/misc/apl-iso-ir-68': 'APL プログラミング言語専用記号文字集合（ISO-IR-68）',
  'unicode:vendors/misc/datedversions/apl-iso-ir-68-2004': 'APL プログラミング言語記号文字集合（2004年版）',
  'unicode:vendors/misc/kps9566': '朝鮮民主主義人民共和国（北朝鮮）国家標準 KPS 9566',
  'unicode:vendors/apple/chinsimp': 'クラシック Mac OS 簡体字中国語 (MacChineseSimp)',
  'unicode:vendors/apple/chintrad': 'クラシック Mac OS 繁体字中国語 (MacChineseTrad)',
  'unicode:vendors/apple/japanese': 'クラシック Mac OS 日本語 (MacJapanese)',
  'unicode:vendors/apple/korean': 'クラシック Mac OS 韓国語 (MacKorean)',
  'ucm:java-iso2022kr-1.3_p': 'Java JDK 1.3 韓国語 ISO-2022-KR 変換表',
  'glibc:tscii': 'タミル語 8ビット交換標準符号（TSCII）',
  'glibc:windows-31j': 'Windows 日本語標準コードページ（Windows-31J / CP932）',
  'glibc:t.61-8bit': 'ITU-T T.61 テレテックス 8ビット符号',
  'ucm:glibc-t.61_8bit-2.3.3': 'ITU-T T.61 テレテックス 8ビット符号',
  'ucm:glibc-ansi_x3.110-2.3.3': 'NAPLPS 北米ビデオテックス文字符号（ANSI X3.110）',
  'ucm:glibc-iso_6937-2.3.3': 'ISO/IEC 6937 欧州通信用結合アクセント符号',
  'ucm:aix-ibm_udcjp-4.3.6': 'AIX 日本語外字・ユーザ定義文字変換テーブル（IBM_udcJP）',
  'ucm:hpux-hkbig5-11.11': 'HP-UX 香港繁体字中国語（HK Big5）',
  'ucm:hpux-hp15cn-11.11': 'HP-UX 簡体字中国語（hp15CN）',
  'ucm:hpux-roc15-11.11': 'HP-UX 台湾繁体字中国語（roc15）',
  'glibc:euc-jp': 'UNIX/Linux 伝統的日本語標準 EUC-JP（JIS X 0208+0201+0212）',
  'glibc:shift_jis': 'PC/レガシー日本語標準 Shift_JIS',
  'glibc:shift_jisx0213': 'JIS X 0213:2004 対応拡張 Shift_JIS',
  'unicode:vendors/micsft/windows/cp932': 'Windows 日本語標準コードページ（CP932 / NEC・IBM拡張文字含む）',
  'unicode:vendors/micsft/windows/cp1252': 'Windows 西欧諸語標準 ANSI（厳格版・0x81等5箇所が未定義穴）',
  'whatwg:windows-1252': 'ブラウザ標準 WHATWG Windows-1252（5穴をC1制御として透過）',
  'unicode:vendors/apple/keyboard': 'クラシック Mac メニュー表示用特殊キー記号フォント符号',
  'unicode:vendors/apple/symbol': 'クラシック Mac ギリシャ文字・数学記号フォント符号',
  'unicode:vendors/apple/dingbats': 'クラシック Mac ITC Zapf Dingbats 装飾記号符号',
  'unicode:vendors/next/nextstep': 'NeXTSTEP OS 標準欧文 8ビット文字コード',
  'glibc:nextstep': 'NeXTSTEP OS 標準欧文 8ビット文字コード',
  'glibc:mik': 'ブルガリア語 MS-DOS 用キリル文字コード（MIK）',
  'glibc:tcvn5712-1': 'ベトナム国家標準 TCVN 5712 (VSCII) 1バイト符号',
  'glibc:armscii-8': 'アルメニア文字 8ビット標準符号（ArmSCII-8）',
  'glibc:georgian-ps': 'ジョージア語（グルジア文字）8ビット符号（PS準拠）',
  'glibc:georgian-academy': 'ジョージア語（グルジア文字）学術版符号',
  'unicode:vendors/misc/kz1048': 'カザフスタン国家標準キリル文字コード（KZ-1048 / RK-1048）',
  'glibc:pt154': 'タジク語等中央アジア向けキリル文字コード（Paratype PT154）',
};

const CP_NUMBER_PURPOSE: Record<number, string> = {
  37: 'IBM EBCDIC 米国・カナダ・ポルトガル・ブラジル系（基本Latin-1）',
  256: 'IBM EBCDIC オランダ語向け',
  273: 'IBM EBCDIC ドイツ語・オーストリア語向け',
  274: 'IBM EBCDIC ベルギー語向け',
  275: 'IBM EBCDIC ブラジルポルトガル語向け',
  277: 'IBM EBCDIC デンマーク語・ノルウェー語向け',
  278: 'IBM EBCDIC フィンランド語・スウェーデン語向け',
  280: 'IBM EBCDIC イタリア語向け',
  282: 'IBM EBCDIC ポルトガル語向け',
  284: 'IBM EBCDIC スペイン語・ラテンアメリカ向け',
  285: 'IBM EBCDIC 英国英語向け',
  290: 'IBM EBCDIC 日本語半角カタカナ拡張 1バイト',
  297: 'IBM EBCDIC フランス語向け',
  300: 'IBM EBCDIC 日本語 DBCS漢字（基本2バイト漢字集合）',
  301: 'IBM PC 日本語 DBCS漢字（Shift_JIS 2バイト部）',
  420: 'IBM EBCDIC アラビア語向け',
  423: 'IBM EBCDIC ギリシャ語（旧版）向け',
  424: 'IBM EBCDIC ヘブライ語向け',
  425: 'IBM EBCDIC アラビア語（拡張）向け',
  437: '初代IBM PC / MS-DOS 英語・罫線文字コードページ',
  500: 'IBM EBCDIC 国際公用 Latin-1（多国間交換標準）',
  708: 'MS-DOS アラビア語（ASMO 708準拠）',
  720: 'MS-DOS アラビア語（透明アラビア文字）',
  737: 'MS-DOS 現代ギリシャ語',
  770: 'バルト諸語（リトアニア・ラトビア等）PC DOS変種',
  771: 'リトアニア語・ロシア語併用 DOSコードページ',
  772: 'リトアニア語・ロシア語併用 DOSコードページ変種',
  773: 'ラトビア語・バルト諸語 DOSコードページ',
  774: 'リトアニア語 DOSコードページ',
  775: 'MS-DOS バルト諸語（リトアニア・ラトビア・エストニア）',
  803: 'IBM EBCDIC ヘブライ語（旧版）',
  808: 'IBM PC ロシア語キリル文字（ユーロ記号付）',
  813: 'IBM ギリシャ語（ISO-8859-7 互換拡張）',
  819: 'IBM Latin-1（ISO-8859-1 互換コードページ）',
  833: 'IBM EBCDIC 韓国語 1バイト部',
  834: 'IBM EBCDIC 韓国語 DBCS（2バイトハングル・漢字）',
  835: 'IBM EBCDIC 繁体字中国語 DBCS（2バイト漢字）',
  836: 'IBM EBCDIC 簡体字中国語 1バイト部',
  837: 'IBM EBCDIC 簡体字中国語 DBCS（2バイト漢字）',
  838: 'IBM EBCDIC タイ語向け（TACT準拠）',
  848: 'IBM PC ウクライナ語（ユーロ記号付）',
  849: 'IBM PC ベラルーシ語（ユーロ記号付）',
  850: 'MS-DOS 西欧諸語標準（OEM Latin-1）',
  851: 'MS-DOS ギリシャ語（旧版）',
  852: 'MS-DOS 中東欧諸語（OEM Latin-2）',
  853: 'IBM PC トルコ語・南欧向け（Latin-3 OEM）',
  855: 'MS-DOS キリル文字諸語（セルビア・ブルガリア等）',
  856: 'IBM PC ヘブライ語',
  857: 'MS-DOS トルコ語（OEM Latin-5）',
  858: 'MS-DOS 西欧諸語（CP850 + ユーロ記号 €）',
  859: 'IBM PC 西欧（ユーロ記号対応変種）',
  860: 'MS-DOS ポルトガル語',
  861: 'MS-DOS アイスランド語',
  862: 'MS-DOS ヘブライ語',
  863: 'MS-DOS カナダ・フランス語',
  864: 'IBM PC / DOS アラビア語',
  865: 'MS-DOS 北欧（デンマーク・ノルウェー）',
  866: 'MS-DOS ロシア語・キリル文字（ロシアPC標準OEM）',
  867: 'IBM PC チェコ語（Kamenický 拡張）',
  868: 'IBM PC パキスタン・ウルドゥー語',
  869: 'MS-DOS 現代ギリシャ語',
  870: 'IBM EBCDIC 中東欧（Latin-2）',
  871: 'IBM EBCDIC アイスランド語',
  872: 'IBM PC キリル文字（ユーロ記号付）',
  874: 'Windows タイ語標準（TIS-620 拡張）',
  875: 'IBM EBCDIC 現代ギリシャ語',
  878: 'IBM KOI8-R 互換ロシア語コードページ',
  880: 'IBM EBCDIC キリル文字諸語',
  891: 'IBM 韓国語 1バイト部（ASCII/ハングルシフト用）',
  897: 'IBM 日本語 1バイト部（JIS X 0201 / Shift_JIS 1バイト域）',
  903: 'IBM 簡体字中国語 1バイト部',
  904: 'IBM 繁体字中国語 1バイト部',
  905: 'IBM EBCDIC トルコ語',
  912: 'IBM ISO-8859-2 互換中東欧コードページ',
  913: 'IBM ISO-8859-3 互換南欧コードページ',
  914: 'IBM ISO-8859-4 互換北欧・バルトコードページ',
  915: 'IBM ISO-8859-5 互換キリル文字コードページ',
  916: 'IBM ISO-8859-8 互換ヘブライ語コードページ',
  918: 'IBM EBCDIC パキスタン・ウルドゥー語',
  920: 'IBM ISO-8859-9 互換トルコ語コードページ',
  921: 'IBM バルト諸語（エストニア・ラトビア・リトアニア）',
  922: 'IBM エストニア語（ISO-8859-13前身）',
  923: 'IBM ISO-8859-15 互換（西欧ユーロ記号付）',
  924: 'IBM EBCDIC Latin-9（ISO-8859-15 互換ユーロ付）',
  926: 'IBM PC 韓国語 DBCS（2バイト部）',
  927: 'IBM PC 繁体字中国語 DBCS（2バイト部）',
  928: 'IBM PC 簡体字中国語 DBCS（2バイト部）',
  930: 'IBM EBCDIC 日本語（カタカナ1バイト + DBCS漢字混合）',
  932: 'Windows 日本語 Shift_JIS 拡張（Microsoft標準）',
  933: 'IBM EBCDIC 韓国語（1バイト + DBCS混合）',
  935: 'IBM EBCDIC 簡体字中国語（1バイト + DBCS混合）',
  936: 'Windows 簡体字中国語（GBK / GB2312拡張）',
  937: 'IBM EBCDIC 繁体字中国語（1バイト + DBCS混合）',
  939: 'IBM EBCDIC 日本語（英小文字1バイト + DBCS漢字混合）',
  941: 'IBM PC 日本語 DBCS漢字拡張（CP943関連2バイト部）',
  942: 'IBM PC 日本語拡張（旧OS/2等向け Shift_JIS）',
  943: 'IBM PC 日本語標準（Open拡張 Shift_JIS）',
  944: 'IBM PC 韓国語 DBCS（統合2バイト部）',
  949: 'Windows 韓国語（統合ハングルコード UHC）',
  950: 'Windows 繁体字中国語（Big5拡張・台湾/香港）',
  964: 'IBM EUC 繁体字中国語（CNS 11643）',
  970: 'IBM EUC 韓国語（KS C 5601）',
  1006: 'IBM ウルドゥー語（8ビット符号）',
  1025: 'IBM EBCDIC キリル文字（ロシア・ブルガリア・セルビア等）',
  1026: 'IBM EBCDIC トルコ語（Latin-5）',
  1027: 'IBM EBCDIC 日本語英小文字1バイト部',
  1040: 'IBM PC 韓国語拡張 1バイト部',
  1041: 'IBM PC 日本語拡張 1バイト部',
  1043: 'IBM PC 繁体字中国語拡張 1バイト部',
  1046: 'IBM アラビア語（PC/AIX向け拡張）',
  1047: 'IBM EBCDIC OpenEdition UNIX / C言語標準（[ ] 等がASCII互換配置）',
  1051: 'HP-ROMAN8 互換（HP-UX標準欧文）',
  1089: 'IBM ISO-8859-6 互換アラビア語',
  1097: 'IBM EBCDIC ペルシャ語（ファルシ語）',
  1098: 'IBM PC ペルシャ語',
  1112: 'IBM EBCDIC バルト諸語（ラトビア・リトアニア）',
  1114: 'IBM PC 繁体字中国語（Big5 1バイト関連）',
  1115: 'IBM PC 簡体字中国語（GB 1バイト関連）',
  1122: 'IBM EBCDIC エストニア語',
  1123: 'IBM EBCDIC ウクライナ語',
  1124: 'IBM ウクライナ語（ISO-8859-5 拡張）',
  1125: 'IBM PC ウクライナ語（DOS標準 RUSCII）',
  1126: 'IBM PC 韓国語ウィンドウズ互換1バイト部',
  1129: 'IBM ベトナム語（8ビット交換符号）',
  1130: 'IBM EBCDIC ベトナム語',
  1131: 'IBM PC ベラルーシ語',
  1132: 'IBM EBCDIC ラオス語',
  1133: 'IBM ラオス語（8ビット文字コード）',
  1137: 'IBM EBCDIC デーヴァナーガリー（インド文字）',
  1140: 'IBM EBCDIC 米国・カナダ（CP037 + ユーロ記号 €）',
  1141: 'IBM EBCDIC ドイツ・オーストリア（CP273 + ユーロ記号 €）',
  1142: 'IBM EBCDIC デンマーク・ノルウェー（CP277 + ユーロ記号 €）',
  1143: 'IBM EBCDIC フィンランド・スウェーデン（CP278 + ユーロ記号 €）',
  1144: 'IBM EBCDIC イタリア（CP280 + ユーロ記号 €）',
  1145: 'IBM EBCDIC スペイン・ラテンアメリカ（CP284 + ユーロ記号 €）',
  1146: 'IBM EBCDIC 英国（CP285 + ユーロ記号 €）',
  1147: 'IBM EBCDIC フランス（CP297 + ユーロ記号 €）',
  1148: 'IBM EBCDIC 国際Latin-1（CP500 + ユーロ記号 €）',
  1149: 'IBM EBCDIC アイスランド（CP871 + ユーロ記号 €）',
  1153: 'IBM EBCDIC 中東欧（CP870 + ユーロ記号 €）',
  1154: 'IBM EBCDIC キリル文字（CP1025 + ユーロ記号 €）',
  1155: 'IBM EBCDIC トルコ語（CP1026 + ユーロ記号 €）',
  1156: 'IBM EBCDIC バルト諸語（CP1112 + ユーロ記号 €）',
  1157: 'IBM EBCDIC エストニア（CP1122 + ユーロ記号 €）',
  1158: 'IBM EBCDIC ウクライナ（CP1123 + ユーロ記号 €）',
  1159: 'IBM EBCDIC 繁体字中国語 1バイト（ユーロ記号付）',
  1160: 'IBM EBCDIC タイ語（CP838 + ユーロ記号 €）',
  1161: 'IBM タイ語 PC/AIX向け（ユーロ記号付）',
  1162: 'Windows-874 互換タイ語（ユーロ記号付）',
  1163: 'IBM ベトナム語（CP1129 + ユーロ記号 €）',
  1164: 'IBM EBCDIC ベトナム語（CP1130 + ユーロ記号 €）',
  1165: 'IBM EBCDIC OpenEdition Latin-2（CP1047の東欧版）',
  1166: 'IBM EBCDIC カザフ語キリル文字',
  1167: 'KOI8-RU（ロシア/ウクライナ/ベラルーシ拡張）',
  1168: 'KOI8-U 互換ウクライナ語',
  1250: 'Windows 中東欧諸語（チェコ・ポーランド・ハンガリー等）',
  1251: 'Windows キリル文字（ロシア・ウクライナ・ブルガリア・セルビア等）',
  1252: 'Windows 西欧諸語（英語・仏語・独語等 ANSI標準）',
  1253: 'Windows 現代ギリシャ語',
  1254: 'Windows トルコ語',
  1255: 'Windows ヘブライ語',
  1256: 'Windows アラビア語・ペルシャ語・ウルドゥー語',
  1257: 'Windows バルト諸語（エストニア・ラトビア・リトアニア）',
  1258: 'Windows ベトナム語（合成結合記号方式）',
  1275: 'Apple MacRoman 互換 IBMコードページ',
  1277: 'Adobe Standard Encoding 互換 IBMコードページ',
  1280: 'IBM MacGreek 互換コードページ',
  1281: 'IBM MacTurkish 互換コードページ',
  1282: 'IBM MacLatin2（中東欧Mac）互換コードページ',
  1283: 'IBM MacCyrillic 互換コードページ',
  1284: 'Apple MacCroatian 互換コードページ',
  1285: 'Apple MacRomanian 互換コードページ',
  1286: 'Apple MacIcelandic 互換コードページ',
  1350: 'IBM EUC 日本語（日本語EUC統合コードページ）',
  1351: 'IBM PC 日本語 DBCS漢字（JIS X 0213対応2バイト部）',
  1361: 'Windows 韓国語 Johab（組合せ型ハングルコード）',
  1362: 'IBM Windows 韓国語 Johab DBCS部',
  1363: 'IBM 韓国語 PC統合ハングル（KSC 5601拡張）',
  1364: 'IBM EBCDIC 韓国語（拡張Johab/統合漢字混合）',
  1370: 'IBM PC 繁体字中国語 Big5（ユーロ付）',
  1371: 'IBM EBCDIC 繁体字中国語（ユーロ記号付）',
  1373: 'Windows 繁体字中国語 Big5 互換 IBMコードページ',
  1374: 'IBM Big5-HKSCS DBCS（香港拡張2バイト部）',
  1375: 'IBM 繁体字中国語 Big5-HKSCS（香港拡張）',
  1377: 'IBM PC/DBCS 繁体字中国語（HKSCS 2004拡張）',
  1380: 'IBM PC 簡体字中国語 DBCS部',
  1381: 'IBM PC 簡体字中国語 GB2312',
  1382: 'IBM EUC 簡体字中国語 GB2312 DBCS部',
  1383: 'IBM EUC 簡体字中国語（GB2312）',
  1385: 'IBM PC 簡体字中国語 GBK DBCS部',
  1386: 'IBM PC 簡体字中国語（GBK互換）',
  1388: 'IBM EBCDIC 簡体字中国語（GBK拡張混合）',
  1390: 'IBM EBCDIC 日本語（JIS X 0213対応拡張混合）',
  1399: 'IBM EBCDIC 日本語（英小文字優先・JIS X 0213拡張混合）',
  4517: 'IBM EBCDIC アラビア語拡張',
  4899: 'IBM PC ヘブライ語（ユーロ記号付）',
  4909: 'IBM ギリシャ語 ISO-8859-7 ユーロ対応',
  4930: 'IBM EBCDIC 韓国語 DBCS（CP933の2バイト部）',
  4933: 'IBM EBCDIC 簡体字中国語 DBCS（CP935の2バイト部）',
  4971: 'IBM EBCDIC 現代ギリシャ語（ユーロ対応）',
  5039: 'IBM Shift_JIS 日本語（AIX/IBM拡張）',
  5048: 'IBM 日本語 JIS X 0208-1990 DBCS集合',
  5049: 'IBM 日本語 JIS X 0212 補助漢字 DBCS集合',
  5050: 'IBM EUC-JP JIS X 0212 補助漢字（SS3域）',
  5123: 'IBM EBCDIC 日本語英小文字1バイト（CP1027互換拡張）',
  5470: 'IBM 繁体字中国語 DBCS（Big5関連拡張）',
  5471: 'IBM 繁体字中国語 Big5 HKSCS 拡張',
  5473: 'IBM 香港文字拡張（HKSCS関連）',
  5478: 'IBM 簡体字中国語 GB2312/GBK拡張',
  5487: 'IBM 簡体字中国語 GB18030 2バイト拡張',
  5488: 'IBM 簡体字中国語 GB18030（Unicode全領域互換）',
  8482: 'IBM EBCDIC 日本語カタカナ1バイト（CP290互換拡張）',
  8612: 'IBM EBCDIC アラビア語（拡張）',
  9067: 'IBM PC 現代ギリシャ語（ユーロ記号付）',
  13124: 'IBM EBCDIC ペルシャ語（拡張）',
  16684: 'IBM EBCDIC 日本語 DBCS漢字（JIS X 0213拡張2バイト部）',
  33722: 'IBM 日本語 EUC-JP 標準コードページ（AIX/IBM統合版）',
  5346: 'IBM Windows-1250 互換（ユーロ記号付）',
  5347: 'IBM Windows-1251 互換（ユーロ記号付）',
  5348: 'IBM Windows-1252 互換（ユーロ記号付）',
  5349: 'IBM Windows-1253 互換（ユーロ記号付）',
  5350: 'IBM Windows-1254 互換（ユーロ記号付）',
  5351: 'IBM Windows-1255 互換（ユーロ記号付）',
  5352: 'IBM Windows-1256 互換（ユーロ記号付）',
  5353: 'IBM Windows-1257 互換（ユーロ記号付）',
  5354: 'IBM Windows-1258 互換（ユーロ記号付）',
  10000: 'MacRoman（Windows互換コードページ番号 10000）',
  10001: 'MacJapanese（Windows互換 Shift_JIS系）',
  10002: 'MacChineseTrad（繁体字中国語 Mac）',
  10003: 'MacKorean（韓国語 Mac）',
  10004: 'MacArabic（アラビア語 Mac）',
  10005: 'MacHebrew（ヘブライ語 Mac）',
  10006: 'MacGreek（ギリシャ語 Mac）',
  10007: 'MacCyrillic（キリル文字 Mac）',
  10008: 'MacChineseSimp（簡体字中国語 Mac）',
  10010: 'MacRomania（ルーマニア語 Mac）',
  10017: 'MacUkraine（ウクライナ語 Mac）',
  10021: 'MacThai（タイ語 Mac）',
  10029: 'MacCentralEurope（中東欧 Mac Latin-2）',
  10079: 'MacIcelandic（アイスランド語 Mac）',
  10081: 'MacTurkish（トルコ語 Mac）',
  10082: 'MacCroatian（クロアチア語 Mac）',
  12712: 'IBM EBCDIC ヘブライ語（ユーロ記号付）',
  16804: 'IBM EBCDIC アラビア語（ユーロ記号付）',
  20000: 'CNS 台湾文字セット（EUC-TW系 Windowsコードページ）',
  20001: 'TCA 台湾文字セット（Windowsコードページ）',
  20002: 'Eten 倚天中文（台湾伝統文字セット Windows互換）',
  20003: 'IBM 5550 台湾繁体字中国語（Windowsコードページ）',
  20004: 'Teletext 台湾繁体字中国語（Windowsコードページ）',
  20005: 'Wang 台湾繁体字中国語（Windowsコードページ）',
  20127: 'US-ASCII（Windowsコードページ番号）',
  20261: 'T.61 テレテックス 8ビット文字コード',
  20269: 'ISO 6937 非スペーシングアクセント符号',
  20273: 'IBM EBCDIC ドイツ・オーストリア（Windows互換番号）',
  20277: 'IBM EBCDIC デンマーク・ノルウェー（Windows互換番号）',
  20278: 'IBM EBCDIC フィンランド・スウェーデン（Windows互換番号）',
  20280: 'IBM EBCDIC イタリア（Windows互換番号）',
  20284: 'IBM EBCDIC スペイン・ラテンアメリカ（Windows互換番号）',
  20285: 'IBM EBCDIC 英国（Windows互換番号）',
  20290: 'IBM EBCDIC 日本語カタカナ拡張（Windows互換番号）',
  20297: 'IBM EBCDIC フランス（Windows互換番号）',
  20420: 'IBM EBCDIC アラビア語（Windows互換番号）',
  20423: 'IBM EBCDIC ギリシャ語（Windows互換番号）',
  20424: 'IBM EBCDIC ヘブライ語（Windows互換番号）',
  20833: 'IBM EBCDIC 韓国語拡張（Windows互換番号）',
  20838: 'IBM EBCDIC タイ語（Windows互換番号）',
  20866: 'ロシア語 KOI8-R（Windows互換コードページ番号）',
  20871: 'IBM EBCDIC アイスランド（Windows互換番号）',
  20880: 'IBM EBCDIC キリル文字（Windows互換番号）',
  20905: 'IBM EBCDIC トルコ語（Windows互換番号）',
  20924: 'IBM EBCDIC Latin-9 ユーロ対応（Windows互換番号）',
  20932: 'EUC-JP 日本語（Windows互換 JIS X 0208 + 0212）',
  20936: '簡体字中国語 GB2312-80（Windows互換コードページ）',
  20949: '韓国語 Wansung（Windows互換コードページ）',
  21025: 'IBM EBCDIC キリル文字 セルビア/ブルガリア（Windows互換番号）',
  21027: 'Ext Alpha Lowercase（IBM EBCDIC 日本語英小文字拡張）',
  21866: 'ウクライナ語 KOI8-U（Windows互換コードページ番号）',
  28591: 'ISO-8859-1 西欧（Windows互換コードページ番号）',
  28592: 'ISO-8859-2 中東欧（Windows互換コードページ番号）',
  28593: 'ISO-8859-3 南欧（Windows互換コードページ番号）',
  28594: 'ISO-8859-4 北欧・バルト（Windows互換コードページ番号）',
  28595: 'ISO-8859-5 キリル文字（Windows互換コードページ番号）',
  28596: 'ISO-8859-6 アラビア語（Windows互換コードページ番号）',
  28597: 'ISO-8859-7 ギリシャ語（Windows互換コードページ番号）',
  28598: 'ISO-8859-8 ヘブライ語（Windows互換コードページ番号）',
  28599: 'ISO-8859-9 トルコ語（Windows互換コードページ番号）',
  28603: 'ISO-8859-13 バルト諸語（Windows互換コードページ番号）',
  28605: 'ISO-8859-15 西欧ユーロ付（Windows互換コードページ番号）',
  50220: 'Windows ISO-2022-JP メール用（半角カナ→全角変換）',
  50221: 'Windows ISO-2022-JP メール用（半角カナESC許容）',
  50222: 'Windows ISO-2022-JP メール用（半角カナSO/SI切替）',
  50225: 'Windows ISO-2022-KR（韓国語 7ビット符号）',
  51932: 'Windows 互換 EUC-JP（JIS X 0208/0201中心）',
  51936: 'Windows 互換 EUC-CN（簡体字中国語）',
  51949: 'Windows 互換 EUC-KR（韓国語）',
  52936: 'Windows 互換 HZ-GB-2312（簡体字中国語 7ビット符号）',
  54936: '中国国家標準 GB18030（Unicode全領域互換）',
  57002: 'Windows ISCII デーヴァナーガリー（ヒンディー語等）',
  57003: 'Windows ISCII ベンガル語',
  57004: 'Windows ISCII タミル語',
  57005: 'Windows ISCII テルグ語',
  57006: 'Windows ISCII アッサム語',
  57007: 'Windows ISCII オリヤー語',
  57008: 'Windows ISCII カンナダ語',
  57009: 'Windows ISCII マラヤーラム語',
  57010: 'Windows ISCII グジャラート語',
  57011: 'Windows ISCII パンジャーブ語（グルムキー）',
};

const ISO_8859_PURPOSE: Record<number, string> = {
  1: 'ISO/IEC 8859-1 西欧諸語（Latin-1：英・仏・独・西・葡・北欧等）',
  2: 'ISO/IEC 8859-2 中東欧諸語（Latin-2：ポーランド・チェコ・ハンガリー等）',
  3: 'ISO/IEC 8859-3 南欧諸語（Latin-3：マルタ語・エスペラント等）',
  4: 'ISO/IEC 8859-4 北東欧諸語（Latin-4：バルト諸語・サーミ語等）',
  5: 'ISO/IEC 8859-5 キリル文字（ロシア・ウクライナ・ブルガリア等）',
  6: 'ISO/IEC 8859-6 アラビア文字',
  7: 'ISO/IEC 8859-7 現代ギリシャ文字',
  8: 'ISO/IEC 8859-8 ヘブライ文字',
  9: 'ISO/IEC 8859-9 トルコ語（Latin-5：8859-1のアイスランド文字をトルコ文字に置換）',
  10: 'ISO/IEC 8859-10 北欧諸語（Latin-6：アイスランド・グリーンランド語等）',
  11: 'ISO/IEC 8859-11 タイ語（TIS-620ベース＋NBSP）',
  13: 'ISO/IEC 8859-13 バルト諸語（Latin-7：リトアニア・ラトビア・エストニア）',
  14: 'ISO/IEC 8859-14 ケルト諸語（Latin-8：アイルランド・ウェールズ・スコットランド等）',
  15: 'ISO/IEC 8859-15 西欧ユーロ記号対応版（Latin-9：8859-1の8箇所を€等へ置換）',
  16: 'ISO/IEC 8859-16 南東欧諸語（Latin-10：ルーマニア・クロアチア・アルバニア等）',
};

const MACOS_TEC_PURPOSE: Record<number, string> = {
  0: 'クラシック Mac OS 西欧標準（MacRoman）',
  1: 'クラシック Mac OS 日本語（MacJapanese / Shift_JIS独自拡張）',
  2: 'クラシック Mac OS 繁体字中国語（Big5ベース拡張）',
  3: 'クラシック Mac OS 韓国語（MacKorean）',
  4: 'クラシック Mac OS アラビア語（MacArabic）',
  5: 'クラシック Mac OS ヘブライ語（MacHebrew）',
  6: 'クラシック Mac OS ギリシャ語（MacGreek）',
  7: 'クラシック Mac OS キリル文字（MacCyrillic）',
  9: 'クラシック Mac OS デーヴァナーガリー（ヒンディー語等）',
  10: 'クラシック Mac OS グルムキー文字（パンジャーブ語）',
  11: 'クラシック Mac OS グジャラーティー文字',
  21: 'クラシック Mac OS タイ語（MacThai）',
  25: 'クラシック Mac OS 簡体字中国語（MacChineseSimp）',
  29: 'クラシック Mac OS 中東欧（MacCentralEurope）',
  30: 'クラシック Mac OS ベトナム語（MacVietnamese）',
  33: 'クラシック Mac OS シンボル図記号（MacSymbol）',
  34: 'クラシック Mac OS 装飾記号（MacDingbats）',
  35: 'クラシック Mac OS トルコ語（MacTurkish）',
  36: 'クラシック Mac OS クロアチア語（MacCroatian）',
  37: 'クラシック Mac OS アイスランド語（MacIcelandic）',
  38: 'クラシック Mac OS ルーマニア語（MacRomanian）',
  39: 'クラシック Mac OS ケルト語（MacCeltic）',
  40: 'クラシック Mac OS ゲール語（MacGaelic）',
};

export function getCharsetPurpose(charset: Pick<CanonicalCharset, 'id' | 'name' | 'source' | 'aliases'>): string | null {
  const idLow = charset.id.toLowerCase();
  if (EXACT_ID_PURPOSE[idLow]) return EXACT_ID_PURPOSE[idLow];

  // Check exact match across aliases too
  for (const al of charset.aliases ?? []) {
    const alId = al.id.toLowerCase();
    if (EXACT_ID_PURPOSE[alId]) return EXACT_ID_PURPOSE[alId];
  }

  const candidates = [charset.id, charset.name, ...(charset.aliases ?? []).map((a) => a.name)];
  const joined = candidates.join(' ');

  // BestFit tables
  if (idLow.includes('windowsbestfit/bestfit') || charset.name.toLowerCase().startsWith('bestfit')) {
    const m = joined.match(/bestfit(\d+)/i);
    if (m) {
      const cp = Number(m[1]);
      const base = CP_NUMBER_PURPOSE[cp] ?? `CP${cp}`;
      return `Microsoft Unicode→${base} 近似フォールバック変換表（非可逆丸め含）`;
    }
  }

  // Mac OS TEC numbers (macos-<base>[_<sub?>]-10.x)
  const macMatch = idLow.match(/macos-(\d+)(?:_\d+)?-10\./);
  if (macMatch) {
    const base = Number(macMatch[1]);
    if (MACOS_TEC_PURPOSE[base]) return MACOS_TEC_PURPOSE[base];
    if (CP_NUMBER_PURPOSE[base]) return `Mac OS TextEncodingConverter: ${CP_NUMBER_PURPOSE[base]}`;
  }

  // Named Mac encodings
  if (/mac[_-]?roman\b/i.test(joined) && !/romanian/i.test(joined)) return MACOS_TEC_PURPOSE[0];
  if (/mac[_-]?arabic/i.test(joined)) return MACOS_TEC_PURPOSE[4];
  if (/mac[_-]?hebrew/i.test(joined)) return MACOS_TEC_PURPOSE[5];
  if (/mac[_-]?greek/i.test(joined)) return MACOS_TEC_PURPOSE[6];
  if (/mac[_-]?cyrillic/i.test(joined)) return MACOS_TEC_PURPOSE[7];
  if (/mac[_-]?thai/i.test(joined)) return MACOS_TEC_PURPOSE[21];
  if (/mac[_-]?(central|latin2)/i.test(joined)) return MACOS_TEC_PURPOSE[29];
  if (/mac[_-]?turkish/i.test(joined)) return MACOS_TEC_PURPOSE[35];
  if (/mac[_-]?croatian/i.test(joined)) return MACOS_TEC_PURPOSE[36];
  if (/mac[_-]?iceland/i.test(joined)) return MACOS_TEC_PURPOSE[37];
  if (/mac[_-]?romania/i.test(joined)) return MACOS_TEC_PURPOSE[38];
  if (/mac[_-]?farsi/i.test(joined)) return 'クラシック Mac OS ペルシャ語（ファルシ語）';

  // ISO-8859 family
  const isoMatch = joined.match(/(?:iso[-_]?8859[-_]|8859[-_])(\d{1,2})\b/i);
  if (isoMatch) {
    const num = Number(isoMatch[1]);
    if (ISO_8859_PURPOSE[num]) return ISO_8859_PURPOSE[num];
  }
  const hpIso = joined.match(/iso8(\d)\b/i);
  if (hpIso) {
    const num = Number(hpIso[1]);
    if (ISO_8859_PURPOSE[num]) return ISO_8859_PURPOSE[num];
  }

  // Explicit standards / named families
  if (/tis[-_]?620/i.test(joined)) return 'タイ工業規格 8ビットタイ文字標準（TIS-620 / ISO-8859-11母体）';
  if (/koi8[-_]?ru/i.test(joined)) return 'ロシア・ウクライナ・ベラルーシ共通 KOI8拡張';
  if (/koi8[-_]?u/i.test(joined)) return 'ウクライナ語標準 KOI8-U（キリル文字）';
  if (/koi8[-_]?r/i.test(joined)) return 'ロシア語インターネット伝統符号 KOI8-R（キリル文字）';
  if (/jis[-_ ]?x[-_ ]?0213|0213-2004/i.test(joined)) return 'JIS X 0213:2004（第3・第4水準漢字含む拡張日本語規格）';
  if (/jis[-_ ]?x[-_ ]?0212|jis0212/i.test(joined)) return 'JIS X 0212（補助漢字規格・主にEUC-JPのSS3等で使用）';
  if (/jis[-_ ]?x[-_ ]?0208|jis0208/i.test(joined)) return 'JIS X 0208（第一・第二水準漢字を含む日本語基本2バイト集合）';
  if (/jis[-_ ]?(?:c6220|x[-_ ]?0201)/i.test(joined)) return 'JIS X 0201（7ビットラテン＋8ビット半角カタカナ規格）';
  if (/euc[-_]?jp/i.test(joined)) return 'UNIX/Linux向け日本語 EUC-JP（JIS漢字＋半角カナ混在）';
  if (/shift[-_]?jis|sjis/i.test(joined)) return 'パソコン・レガシー環境向け日本語 Shift_JIS';
  if (/big5[-_]?hkscs/i.test(joined)) return '繁体字中国語 Big5 香港政府増補文字集合（HKSCS）';
  if (/\bbig5\b/i.test(joined)) return '台湾・香港向け 繁体字中国語2バイト標準（Big5）';
  if (/gb18030/i.test(joined)) return '中国国家強製標準 GB18030（Unicode全文字往復可逆な1/2/4バイト符号）';
  if (/\bgbk\b/i.test(joined)) return '簡体字中国語拡張（GB2312を約2万字へ拡張したCP936互換）';
  if (/gb[-_ ]?2312|euc[-_]?cn/i.test(joined)) return '中国本土向け 簡体字中国語基本規格（GB2312 / EUC-CN）';
  if (/euc[-_]?tw|cns[-_ ]?11643/i.test(joined)) return '台湾国家標準 CNS 11643（多面繁体字中国語 EUC-TW）';
  if (/euc[-_]?kr|ks[-_ ]?[cx][-_ ]?5601|ksx1001|old5601/i.test(joined)) return '韓国語 2バイト標準（KS X 1001 / 旧KS C 5601 / EUC-KR）';
  if (/johab/i.test(joined)) return '韓国語組合せ型ハングルコード（Johab）';
  if (/hp[-_]?roman8/i.test(joined)) return 'HP-UX 標準 8ビット欧文文字コード（HP Roman-8）';
  if (/hp[-_]?roman9/i.test(joined)) return 'HP-UX ユーロ記号付 8ビット欧文文字コード（HP Roman-9）';
  if (/dec[-_]?mcs/i.test(joined)) return 'DEC VT220端末用 マルチナショナル文字セット（ISO-8859-1前身）';
  if (/adobe[-_ ]?std|stdenc/i.test(joined)) return 'Adobe PostScript 標準欧文エンコーディング';
  if (/ansi_x3\.4|us-ascii|iso[-_]?646/i.test(joined)) return '7ビット ASCII / ISO 646 国際基準・各国変種文字コード';
  if (/ebcdic[-_ ]?at[-_ ]?de/i.test(joined)) return 'glibc EBCDIC ドイツ・オーストリア向け';
  if (/ebcdic[-_ ]?dk[-_ ]?no/i.test(joined)) return 'glibc EBCDIC デンマーク・ノルウェー向け';
  if (/ebcdic[-_ ]?es/i.test(joined)) return 'glibc EBCDIC スペイン向け';
  if (/ebcdic[-_ ]?fi[-_ ]?se/i.test(joined)) return 'glibc EBCDIC フィンランド・スウェーデン向け';
  if (/ebcdic[-_ ]?fr/i.test(joined)) return 'glibc EBCDIC フランス向け';
  if (/ebcdic[-_ ]?it/i.test(joined)) return 'glibc EBCDIC イタリア向け';
  if (/ebcdic[-_ ]?pt/i.test(joined)) return 'glibc EBCDIC ポルトガル向け';
  if (/ebcdic[-_ ]?uk/i.test(joined)) return 'glibc EBCDIC 英国英語向け';
  if (/ebcdic[-_ ]?us/i.test(joined)) return 'glibc EBCDIC 米国英語向け';
  if (/mulelao/i.test(joined)) return 'Emacs/Mule 由来のラオス語 8ビット文字コード';
  if (/iscii/i.test(joined)) return 'インド諸語共通情報交換符号（ISCII）';
  if (/roman8/i.test(joined)) return 'HP-UX 標準欧文文字コード（Roman-8）';

  // Extract numeric IBM / Microsoft / Java codepage IDs
  const cpMatches = [...joined.matchAll(/(?:cp|ibm[-_]?|windows[-_]?|ebcdic[-_]?|ccsid[-_]?|solaris-[a-z]*|hpux-cp)0*(\d{2,5})(?=[_\-\sA-Za-z.]|$)/gi)];
  for (const m of cpMatches) {
    const num = Number(m[1]);
    if (CP_NUMBER_PURPOSE[num]) return CP_NUMBER_PURPOSE[num];
  }

  return null;
}

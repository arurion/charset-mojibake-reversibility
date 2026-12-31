/**
 * Major charsets, category classification, and pair picking for the
 * standalone mojibake generator.  Pure / DOM-free for tests.
 */
import type { ConverterEntry } from './converterEngine';

export interface MajorCode { id: string; labelJa: string; labelEn: string; noteJa: string; noteEn: string }

/** Canonical ids verified against docs/converter/index.json. */
export const MAJOR_CODES: MajorCode[] = [
  { id: 'std:utf-8', labelJa: 'UTF-8', labelEn: 'UTF-8', noteJa: '現在の標準', noteEn: 'Modern standard' },
  { id: 'std:utf-16le', labelJa: 'UTF-16LE', labelEn: 'UTF-16LE', noteJa: 'Windows内部等', noteEn: 'Windows internals' },
  { id: 'std:utf-16be', labelJa: 'UTF-16BE', labelEn: 'UTF-16BE', noteJa: 'Java等', noteEn: 'Java etc.' },
  { id: 'std:utf-32le', labelJa: 'UTF-32LE', labelEn: 'UTF-32LE', noteJa: '固定4バイト', noteEn: 'Fixed 4 bytes' },
  { id: 'unicode:VENDORS/MICSFT/WINDOWS/CP932', labelJa: 'CP932 (Windows日本語)', labelEn: 'CP932 (Windows Japanese)', noteJa: 'Shift_JIS系', noteEn: 'Shift_JIS family' },
  { id: 'glibc:SHIFT_JIS', labelJa: 'Shift_JIS', labelEn: 'Shift_JIS', noteJa: 'JIS X 0208', noteEn: 'JIS X 0208' },
  { id: 'whatwg:euc-jp', labelJa: 'EUC-JP', labelEn: 'EUC-JP', noteJa: 'Unix日本語', noteEn: 'Unix Japanese' },
  { id: 'std:iso-2022-jp', labelJa: 'ISO-2022-JP', labelEn: 'ISO-2022-JP', noteJa: 'メール日本語', noteEn: 'Japanese e-mail' },
  { id: 'unicode:VENDORS/MICSFT/WindowsBestFit/bestfit1252', labelJa: 'windows-1252', labelEn: 'windows-1252', noteJa: '西欧Windows', noteEn: 'Western Windows' },
  { id: 'std:iso-8859-1', labelJa: 'ISO-8859-1', labelEn: 'ISO-8859-1', noteJa: '西欧Latin-1', noteEn: 'Western Latin-1' },
  { id: 'whatwg:gbk', labelJa: 'GBK', labelEn: 'GBK', noteJa: '簡体字中国語', noteEn: 'Simplified Chinese' },
  { id: 'whatwg:gb18030', labelJa: 'GB18030', labelEn: 'GB18030', noteJa: '中国国家標準', noteEn: 'Chinese national' },
  { id: 'whatwg:big5', labelJa: 'Big5', labelEn: 'Big5', noteJa: '繁体字中国語', noteEn: 'Traditional Chinese' },
  { id: 'whatwg:euc-kr', labelJa: 'EUC-KR / CP949', labelEn: 'EUC-KR / CP949', noteJa: '韓国語', noteEn: 'Korean' },
  { id: 'whatwg:koi8-r', labelJa: 'KOI8-R', labelEn: 'KOI8-R', noteJa: 'ロシア語Unix', noteEn: 'Russian Unix' },
  { id: 'whatwg:windows-1251', labelJa: 'windows-1251', labelEn: 'windows-1251', noteJa: 'キリルWindows', noteEn: 'Cyrillic Windows' },
  { id: 'ucm:glibc-MACINTOSH-2.1.2', labelJa: 'MacRoman', labelEn: 'MacRoman', noteJa: '旧Macintosh', noteEn: 'Classic Macintosh' },
  { id: 'microsoft:cp437', labelJa: 'IBM437', labelEn: 'IBM437', noteJa: 'DOS英語', noteEn: 'DOS English' },
  { id: 'microsoft:cp850', labelJa: 'CP850', labelEn: 'CP850', noteJa: 'DOS西欧', noteEn: 'DOS Western' },
  { id: 'whatwg:ibm866', labelJa: 'IBM866', labelEn: 'IBM866', noteJa: 'DOSキリル', noteEn: 'DOS Cyrillic' },
  { id: 'openjdk:ibm037', labelJa: 'EBCDIC IBM037', labelEn: 'EBCDIC IBM037', noteJa: 'メインフレーム', noteEn: 'Mainframe' },
  { id: 'whatwg:windows-1250', labelJa: 'windows-1250', labelEn: 'windows-1250', noteJa: '中欧Windows', noteEn: 'Central European' },
  { id: 'whatwg:iso-8859-2', labelJa: 'ISO-8859-2', labelEn: 'ISO-8859-2', noteJa: '中欧Latin-2', noteEn: 'Central Latin-2' },
  { id: 'whatwg:iso-8859-7', labelJa: 'ISO-8859-7', labelEn: 'ISO-8859-7', noteJa: 'ギリシャ語', noteEn: 'Greek' },
  { id: 'whatwg:windows-1256', labelJa: 'windows-1256', labelEn: 'windows-1256', noteJa: 'アラビア語', noteEn: 'Arabic' },
  { id: 'whatwg:windows-1255', labelJa: 'windows-1255', labelEn: 'windows-1255', noteJa: 'ヘブライ語', noteEn: 'Hebrew' },
  { id: 'microsoft:cp874', labelJa: 'windows-874', labelEn: 'windows-874', noteJa: 'タイ語', noteEn: 'Thai' },
  { id: 'std:utf-7', labelJa: 'UTF-7', labelEn: 'UTF-7', noteJa: '7ビットUnicode', noteEn: '7-bit Unicode' },
  { id: 'std:iso-2022-kr', labelJa: 'ISO-2022-KR', labelEn: 'ISO-2022-KR', noteJa: '韓国語メール', noteEn: 'Korean e-mail' },
  { id: 'glibc:EUC-TW', labelJa: 'EUC-TW', labelEn: 'EUC-TW', noteJa: '台湾Unix', noteEn: 'Taiwan Unix' },
];

/**
 * Initial state (URL parameters and the previous session win over this).
 * UTF-8 misread as CP932 (Shift_JIS family): the result is the familiar
 * Japanese-looking mojibake with no replacement or control characters.
 * UTF-8 misread as windows-1252 / Latin-1 instead shows [U+0081]-style
 * control notations for the same input, which reads as an error dump
 * rather than mojibake, so it is not the default.
 */
export const GENERATOR_DEFAULT = {
  text: 'こんにちは世界',
  aId: 'std:utf-8',
  bId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932',
} as const;

export interface GeneratorPreset { labelJa: string; labelEn: string; text: string; aId: string; bId: string }
export const GENERATOR_PRESETS: GeneratorPreset[] = [
  { labelJa: 'UTF-8 → CP932', labelEn: 'UTF-8 → CP932', text: 'こんにちは世界', aId: 'std:utf-8', bId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932' },
  { labelJa: 'CP932 → UTF-8', labelEn: 'CP932 → UTF-8', text: 'こんにちは世界', aId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932', bId: 'std:utf-8' },
  { labelJa: 'EUC-JP → CP932', labelEn: 'EUC-JP → CP932', text: '日本語のテキストです', aId: 'whatwg:euc-jp', bId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932' },
  { labelJa: 'UTF-8 → windows-1252', labelEn: 'UTF-8 → windows-1252', text: 'café — naïve résumé', aId: 'std:utf-8', bId: 'unicode:VENDORS/MICSFT/WindowsBestFit/bestfit1252' },
  { labelJa: 'GBK → Big5', labelEn: 'GBK → Big5', text: '中文测试文本', aId: 'whatwg:gbk', bId: 'whatwg:big5' },
  { labelJa: 'EUC-KR → UTF-8', labelEn: 'EUC-KR → UTF-8', text: '한국어 텍스트', aId: 'whatwg:euc-kr', bId: 'std:utf-8' },
  { labelJa: 'KOI8-R → windows-1251', labelEn: 'KOI8-R → windows-1251', text: 'Привет мир', aId: 'whatwg:koi8-r', bId: 'whatwg:windows-1251' },
  { labelJa: 'UTF-16LE → UTF-8', labelEn: 'UTF-16LE → UTF-8', text: 'Hello 世界', aId: 'std:utf-16le', bId: 'std:utf-8' },
];

export const SAMPLE_TEXTS = [
  'こんにちは世界', '日本語のテキストです。文字化けしますか？', 'Hello, world!',
  'café — naïve résumé', '中文测试文本', '繁體中文測試', '한국어 텍스트',
  'Привет мир', 'Γειά σου κόσμε', 'مرحبا بالعالم', 'שלום עולם', 'สวัสดีชาวโลก',
];

export type FamilyKey = 'japanese'|'cjk'|'cyrillic'|'western'|'greek'|'arabic-hebrew'|'thai-sea'|'retro'|'game'|'mainframe'|'unicode'|'other';
export const FAMILIES: Array<{key:FamilyKey;ja:string;en:string}> = [
  {key:'japanese',ja:'日本語系',en:'Japanese'},{key:'cjk',ja:'中国語・韓国語系',en:'Chinese / Korean'},
  {key:'cyrillic',ja:'キリル系',en:'Cyrillic'},{key:'western',ja:'西欧・中欧系',en:'Western / Central European'},
  {key:'greek',ja:'ギリシャ系',en:'Greek'},{key:'arabic-hebrew',ja:'アラビア・ヘブライ系',en:'Arabic / Hebrew'},
  {key:'thai-sea',ja:'タイ・東南アジア系',en:'Thai / Southeast Asian'},{key:'retro',ja:'レトロ機・端末系',en:'Retro / terminals'},
  {key:'game',ja:'ゲーム系',en:'Games'},{key:'mainframe',ja:'メインフレーム系',en:'Mainframe'},
  {key:'unicode',ja:'Unicode系',en:'Unicode'},{key:'other',ja:'その他',en:'Other'},
];

export function familyOf(e: ConverterEntry): FamilyKey {
  const hay = `${e.id} ${e.name} ${e.source} ${e.aliases.join(' ')}`.toLowerCase();
  if (e.kind === 'game-font-table' || /pokemon|earthbound|mother2|ff6|game/.test(hay)) return 'game';
  if (/utf-?8|utf-?16|utf-?32|utf-?7|cesu|mutf|ucs-?2|ucs-?4|unicode-1|iso-10646/.test(hay)) return 'unicode';
  if (e.model_type.startsWith('EBCDIC') || /ebcdic|ibm-?0?3[0-9]\b|jef|mainframe|hitachi|fujitsu|nec-jip|keis/.test(hay)) return 'mainframe';
  if (/shift_?jis|cp932|euc-jp|iso-2022-jp|jis|japanese|katakana|cp5022|sjis|docomo|kddi|softbank|x0213|arib/.test(hay)) return 'japanese';
  if (/gbk|gb18030|gb2312|big5|euc-cn|euc-tw|cns|hz-gb|chinese|euc-kr|cp949|johab|ksc|korean|iso-2022-kr|ccc/.test(hay)) return 'cjk';
  if (/koi8|1251|866|cyrillic|russian|ukrain|bulgar|macukraine|maccyrillic/.test(hay)) return 'cyrillic';
  if (/greek|8859-7|1253|elot/.test(hay)) return 'greek';
  if (/arabic|hebrew|1255|1256|8859-6|8859-8|farsi|persian/.test(hay)) return 'arabic-hebrew';
  if (/thai|874|tis-?620|viscii|vietnam|1258|lao|khmer/.test(hay)) return 'thai-sea';
  if (/kreative|kermit|zx|msx|petscii|commodore|atari|apple2|trs-?80|teletext|wst:|cea608|braille|amiga|acorn|bbc|oric|sharp|sega|coleco|amstrad|sinclair|osborne|kaypro|robotron|x68000/.test(hay)) return 'retro';
  if (/8859|125[0-9]|437|850|852|macroman|macintosh|latin|windows-125|cp125|iso646|ascii/.test(hay)) return 'western';
  return 'other';
}

export interface CategoryFilter {
  level: number | null; // null=any, 0..3 exact, 4 = safe>=2
  kind: string; model: string; family: string; // 'all' or value
}
export const EMPTY_FILTER: CategoryFilter = { level: null, kind: 'all', model: 'all', family: 'all' };

export function entryMatches(e: ConverterEntry, f: CategoryFilter): boolean {
  if (f.kind !== 'all' && e.kind !== f.kind) return false;
  if (f.model !== 'all') {
    if (f.model === 'SBCS' && !e.model_type.startsWith('SBCS')) return false;
    else if (f.model === 'EBCDIC' && !e.model_type.startsWith('EBCDIC')) return false;
    else if (f.model === 'STATEFUL' && !(e.model_type.includes('STATEFUL') || e.model_type === 'ISO2022_ARIB')) return false;
    else if (!['SBCS','EBCDIC','STATEFUL'].includes(f.model) && e.model_type !== f.model) return false;
  }
  if (f.family !== 'all' && familyOf(e) !== f.family) return false;
  return true;
}

export function levelMatches(level: number, wanted: number | null): boolean {
  if (wanted === null) return true;
  if (wanted === 4) return level >= 2;
  return level === wanted;
}

/** Random pair within category filter + level, from matrix. */
export function pickCategorizedPair(
  entries: ConverterEntry[], matrixRows: string[], f: CategoryFilter,
  rng: () => number = Math.random,
): { a: ConverterEntry; b: ConverterEntry; level: number } | null {
  const pool = entries.filter((e) => entryMatches(e, f));
  if (pool.length < 2) return null;
  const order = [...pool];
  for (let i = order.length - 1; i > 0; i--) { const j = Math.floor(rng() * (i + 1)); [order[i], order[j]] = [order[j], order[i]]; }
  for (const a of order) {
    const row = matrixRows[a.idx]; if (!row) continue;
    const cands = pool.filter((b) => b.idx !== a.idx && levelMatches(Number(row.charAt(b.idx)), f.level));
    if (cands.length) {
      const b = cands[Math.floor(rng() * cands.length)];
      return { a, b, level: Number(row.charAt(b.idx)) };
    }
  }
  return null;
}

/** Score a restoration candidate; higher is more plausible. */
export function scoreRestoration(opts: {
  unmappedB: number; decodeErrorsA: number; recoveredCps: number[]; inputLen: number;
}): number {
  let score = 100;
  score -= opts.unmappedB * 25;
  score -= opts.decodeErrorsA * 25;
  for (const cp of opts.recoveredCps) {
    if (cp === 0xfffd) score -= 20;
    else if (cp < 0x20 && cp !== 0x0a && cp !== 0x09) score -= 8;
    else if (cp >= 0x80 && cp <= 0x9f) score -= 8;
    else if (cp >= 0xe000 && cp <= 0xf8ff) score -= 4; // PUA
    else if ((cp >= 0x2500 && cp <= 0x2bff) || (cp >= 0x2000 && cp <= 0x206f && cp !== 0x2014)) score -= 3; // box/symbols
    else if (
      (cp >= 0x3040 && cp <= 0x30ff) || (cp >= 0x4e00 && cp <= 0x9fff) || // kana / kanji
      (cp >= 0xac00 && cp <= 0xd7a3) || (cp >= 0x0400 && cp <= 0x04ff) || // hangul / cyrillic
      (cp >= 0x0370 && cp <= 0x03ff) || (cp >= 0x0590 && cp <= 0x05ff) || // greek / hebrew
      (cp >= 0x0600 && cp <= 0x06ff) || (cp >= 0x0e00 && cp <= 0x0e7f) || // arabic / thai
      (cp >= 0x41 && cp <= 0x24f)
    ) score += 1; // common letters
  }
  if (opts.recoveredCps.length === 0) score -= 50;
  return score;
}

export interface GeneratorPageState {
  text: string; aId: string; bId: string; mode: 'generate' | 'restore'; lang: 'ja' | 'en';
}
export function parseGeneratorPageQuery(search: string): Partial<GeneratorPageState> {
  const p = new URLSearchParams(search.startsWith('?') ? search.slice(1) : search);
  const out: Partial<GeneratorPageState> = {};
  if (p.get('text') !== null) out.text = p.get('text')!;
  // `a`/`b` double as the catalog / compatibility deep-link parameters and
  // as the generator's own URL-sync parameters (same names, no conflict).
  if (p.get('a')?.trim()) out.aId = p.get('a')!.trim();
  if (p.get('b')?.trim()) out.bId = p.get('b')!.trim();
  if (p.get('mode') === 'restore' || p.get('mode') === 'generate') out.mode = p.get('mode') as 'restore';
  if (p.get('lang') === 'en' || p.get('lang') === 'ja') out.lang = p.get('lang') as 'en';
  return out;
}
export function buildGeneratorPageQuery(s: GeneratorPageState): string {
  const p = new URLSearchParams();
  p.set('tab', 'generator'); p.set('mode', s.mode); p.set('lang', s.lang);
  p.set('text', s.text); p.set('a', s.aId); p.set('b', s.bId);
  return `?${p.toString()}`;
}

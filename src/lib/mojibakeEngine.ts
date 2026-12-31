import type { CanonicalCharset, CjkTablesMap } from '../types/charset';

export interface ByteStep {
  byte: number;
  status: 'ok' | 'decode_hole' | 'encode_drop' | 'c0_hijack' | 'c1_corrupt' | 'changed';
  decodedCp?: number;
  reencodedByte?: number;
  note?: string;
}

export interface SimulationResult {
  supported: boolean;
  unsupportedReason?: string;
  originalBytes: number[];
  unmappedInputChars: string[];
  mojibakeText: string;
  resavedBytes: number[];
  recoveredText: string;
  bytesEqual: boolean;
  recoveredEqual: boolean;
  decodeErrors: number;
  encodeDrops: number;
  c0Corruptions: Array<{ index: number; byte: number; originalCp: number; newCp: number }>;
  c1Corruptions: Array<{ index: number; byte: number; originalCp: number; newCp: number }>;
  verdictLevel: 0 | 1 | 2 | 3;
  verdictLabel: string;
  verdictDetail: string;
  byteDiffs: Array<{
    index: number;
    origByte: number;
    resavedByte: number | null;
    status: 'match' | 'changed' | 'dropped' | 'ctrl_corrupt';
    note: string;
  }>;
}

export interface CjkCompiledTable {
  decodeMap: Map<number, number>; // raw multi-byte int -> unicode cp
  encodeMap: Map<number, number>; // unicode cp -> raw multi-byte int
}

const compiledCache = new Map<string, CjkCompiledTable>();

export function getCompiledCjk(key: string, tables: CjkTablesMap): CjkCompiledTable | null {
  const cached = compiledCache.get(key);
  if (cached) return cached;
  const tbl = tables[key];
  if (!tbl) return null;
  const decodeMap = new Map<number, number>();
  const encodeMap = new Map<number, number>();
  for (const [hexStr, cp] of tbl.pairs) {
    const raw = parseInt(hexStr, 16);
    if (!decodeMap.has(raw)) decodeMap.set(raw, cp);
    if (!encodeMap.has(cp)) encodeMap.set(cp, raw);
  }
  const res = { decodeMap, encodeMap };
  compiledCache.set(key, res);
  return res;
}

export function isControlCp(cp: number): boolean {
  return (cp >= 0x00 && cp <= 0x1f) || cp === 0x7f || (cp >= 0x80 && cp <= 0x9f);
}

export function controlName(cp: number): string {
  const names: Record<number, string> = {
    0x00: 'NUL', 0x01: 'SOH', 0x02: 'STX', 0x03: 'ETX', 0x04: 'EOT',
    0x05: 'ENQ', 0x06: 'ACK', 0x07: 'BEL', 0x08: 'BS', 0x09: 'HT',
    0x0a: 'LF', 0x0b: 'VT', 0x0c: 'FF', 0x0d: 'CR', 0x0e: 'SO', 0x0f: 'SI',
    0x1b: 'ESC', 0x7f: 'DEL', 0x85: 'NEL',
  };
  if (names[cp]) return names[cp];
  return `U+${cp.toString(16).toUpperCase().padStart(4, '0')}`;
}

export function formatHex(bytes: number[]): string {
  return bytes.map((b) => b.toString(16).toUpperCase().padStart(2, '0')).join(' ');
}

export function cpDisplay(cp: number): string {
  if (cp < 0) return '[消失]';
  if (isControlCp(cp)) return `[${controlName(cp)}]`;
  try {
    return String.fromCodePoint(cp);
  } catch {
    return '?';
  }
}

export type CodecDriverKind =
  | 'sbcs'
  | 'utf8'
  | 'cesu8'
  | 'mutf8'
  | 'gsm0338_unpacked'
  | 'utf16le'
  | 'utf16be'
  | 'utf32le'
  | 'utf32be'
  | 'cp932'
  | 'sjis_2004'
  | 'euc_jp'
  | 'euc_jis_2004'
  | 'iso2022_jp'
  | 'cp50220'
  | 'gbk'
  | 'big5'
  | 'cp949'
  | 'cp50221'
  | 'cp50222'
  | 'unsupported';

export interface DriverInfo {
  kind: CodecDriverKind;
  approximate: boolean;
  note?: string;
}

/**
 * Driver assignment is by exact canonical ID only.  Substring matching used
 * to silently substitute a different table (e.g. GB18030 -> GBK,
 * emoji Shift_JIS -> CP932); anything not listed here is unsupported, and
 * the few deliberate substitutions are flagged approximate so the UI can
 * say so instead of presenting another encoding's behaviour as exact.
 */
const EXACT_DRIVERS: Record<string, CodecDriverKind> = {
  'std:utf-8': 'utf8',
  'std:cesu-8': 'cesu8',
  'std:mutf-8': 'mutf8',
  'std:utf-16le': 'utf16le',
  'std:utf-16be': 'utf16be',
  'std:utf-32le': 'utf32le',
  'std:utf-32be': 'utf32be',
  // Table source is Microsoft CP932.TXT itself.
  'unicode:VENDORS/MICSFT/WINDOWS/CP932': 'cp932',
  'jp:shift_jis-2004': 'sjis_2004',
  'jp:euc-jis-2004': 'euc_jis_2004',
  'std:iso-2022-jp': 'iso2022_jp',
  'std:cp50220': 'cp50220',
  'std:cp50221': 'cp50221',
  'std:cp50222': 'cp50222',
  // Table sources are Microsoft CP936.TXT / CP950.TXT / CP949.TXT.
  'unicode:VENDORS/MICSFT/WINDOWS/CP936': 'gbk',
  'unicode:VENDORS/MICSFT/WINDOWS/CP950': 'big5',
  'unicode:VENDORS/MICSFT/WINDOWS/CP949': 'cp949',
  // WHATWG euc-kr is exactly the CP949/UHC table (merged canonical).
  'whatwg:euc-kr': 'cp949',
};

const APPROXIMATE_DRIVERS: Record<string, { kind: CodecDriverKind; note: string }> = {
  'glibc:UTF-8': {
    kind: 'utf8',
    note: 'glibc UTF-8表（BMPのみの語彙表）を厳密UTF-8ドライバで代用中',
  },
  'glibc:EUC-JP': {
    kind: 'euc_jp',
    note: 'JIS X 0208表で代用中（JIS X 0212のSS3 (0x8F) 等は未対応）',
  },
  'unicode:ETSI/GSM0338': {
    kind: 'gsm0338_unpacked',
    note: '未パックのセプテット列モデル（行列側と同じ近似。実機の7ビットパックとは別）',
  },
};

export function resolveDriverInfo(charset: CanonicalCharset): DriverInfo {
  if (charset.slots && charset.slots.length === 256) return { kind: 'sbcs', approximate: false };
  const exact = EXACT_DRIVERS[charset.id];
  if (exact) return { kind: exact, approximate: false };
  const approx = APPROXIMATE_DRIVERS[charset.id];
  if (approx) return { kind: approx.kind, approximate: true, note: approx.note };
  return { kind: 'unsupported', approximate: false };
}

export function resolveDriver(charset: CanonicalCharset): CodecDriverKind {
  return resolveDriverInfo(charset).kind;
}

/** Codepoints of an SBCS slot (empty for a hole). */
export function slotCps(slot: number | number[] | null | undefined): number[] {
  if (slot === null || slot === undefined) return [];
  if (Array.isArray(slot)) return slot.filter((cp) => cp >= 0);
  return slot >= 0 ? [slot] : [];
}

function halfwidthKatakanaToFull(cp: number): number | null {
  const hw = '｡｢｣､･ｦｧｨｩｪｫｬｭｮｯｰｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝﾞﾟ';
  const fw = '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン゛゜';
  const ch = String.fromCodePoint(cp);
  const idx = hw.indexOf(ch);
  return idx >= 0 ? fw.charCodeAt(idx) : null;
}

/**
 * UTF-8 / CESU-8 (UTR #26) / Modified UTF-8 (JVMS 4.4.7) encoding.
 * CESU-8: BMP identical to UTF-8 (NUL = 0x00); supplementary characters
 * are two 3-byte surrogate encodings, never a 4-byte sequence.
 * MUTF-8: like CESU-8, except NUL is the overlong pair C0 80 and a raw
 * 0x00 byte never appears.
 */
export function encodeUtf8Like(cp: number, kind: 'utf8' | 'cesu8' | 'mutf8'): number[] {
  if (kind === 'mutf8' && cp === 0) return [0xc0, 0x80];
  if (cp >= 0x10000 && kind !== 'utf8') {
    const v = cp - 0x10000;
    return [
      ...encodeUtf8Like(0xd800 + (v >> 10), kind),
      ...encodeUtf8Like(0xdc00 + (v & 0x3ff), kind),
    ];
  }
  if (cp < 0x80) return [cp];
  if (cp < 0x800) return [0xc0 | (cp >> 6), 0x80 | (cp & 0x3f)];
  if (cp < 0x10000) return [0xe0 | (cp >> 12), 0x80 | ((cp >> 6) & 0x3f), 0x80 | (cp & 0x3f)];
  return [
    0xf0 | (cp >> 18),
    0x80 | ((cp >> 12) & 0x3f),
    0x80 | ((cp >> 6) & 0x3f),
    0x80 | (cp & 0x3f),
  ];
}

// GSM 03.38 default alphabet as unpacked septets (the matrix model's
// approximation; real SMS packing into octets is a different byte stream).
const GSM_BASIC =
  '@\u00a3$\u00a5\u00e8\u00e9\u00f9\u00ec\u00f2\u00c7\n\u00d8\u00f8\r\u00c5\u00e5' +
  '\u0394_\u03a6\u0393\u039b\u03a9\u03a0\u03a8\u03a3\u0398\u039e\u001b\u00c6\u00e6\u00df\u00c9' +
  ' !"#\u00a4%&\'()*+,-./0123456789:;<=>?\u00a1' +
  'ABCDEFGHIJKLMNOPQRSTUVWXYZ\u00c4\u00d6\u00d1\u00dc\u00a7\u00bf' +
  'abcdefghijklmnopqrstuvwxyz\u00e4\u00f6\u00f1\u00fc\u00e0';
const GSM_EXTENSION: Record<number, number> = {
  0x0a: 0x000c, 0x14: 0x005e, 0x28: 0x007b, 0x29: 0x007d, 0x2f: 0x005c,
  0x3c: 0x005b, 0x3d: 0x007e, 0x3e: 0x005d, 0x40: 0x007c, 0x65: 0x20ac,
};
const GSM_ENCODE = new Map<number, number[]>();
for (let i = 0; i < GSM_BASIC.length; i++) {
  if (i === 0x1b) continue; // escape prefix, not a character
  GSM_ENCODE.set(GSM_BASIC.codePointAt(i)!, [i]);
}
for (const [septet, cp] of Object.entries(GSM_EXTENSION)) {
  GSM_ENCODE.set(cp, [0x1b, Number(septet)]);
}

function encodeWithDriver(
  text: string,
  charset: CanonicalCharset,
  cjk: CjkTablesMap | null
): { bytes: number[]; unmapped: string[]; cps: number[]; supported: boolean; reason?: string } {
  const driver = resolveDriver(charset);
  if (driver === 'unsupported') {
    return {
      bytes: [],
      unmapped: [],
      cps: [],
      supported: false,
      reason: `${charset.name} (${charset.model_type}) はこの画面の符号化に対応していません。`,
    };
  }

  const chars = Array.from(text);
  const bytes: number[] = [];
  const unmapped: string[] = [];
  const cps: number[] = [];

  if (driver === 'sbcs') {
    const slots = charset.slots!;
    const flags = charset.slot_flags;
    // Only |0 (roundtrip) slots are encoder output; |3 reverse-fallback
    // slots decode but a canonical encoder never emits them.  Ascending
    // byte order makes the smallest |0 byte the representative, matching
    // the matrix model's primary-byte convention.
    const rev = new Map<string, number>();
    let maxSeq = 1;
    for (let b = 0; b < 256; b++) {
      if (flags && flags[b] !== 0) continue;
      const seq = slotCps(slots[b]);
      if (seq.length === 0) continue;
      maxSeq = Math.max(maxSeq, seq.length);
      const key = seq.join(',');
      if (!rev.has(key)) rev.set(key, b);
    }
    const inputCps = chars.map((ch) => ch.codePointAt(0)!);
    for (let i = 0; i < inputCps.length; ) {
      let matched = false;
      for (let len = Math.min(maxSeq, inputCps.length - i); len >= 1; len--) {
        const b = rev.get(inputCps.slice(i, i + len).join(','));
        if (b !== undefined) {
          bytes.push(b);
          cps.push(...inputCps.slice(i, i + len));
          i += len;
          matched = true;
          break;
        }
      }
      if (!matched) {
        unmapped.push(chars[i]);
        i += 1;
      }
    }
    return { bytes, unmapped, cps, supported: true };
  }

  if (driver === 'utf8' || driver === 'cesu8' || driver === 'mutf8') {
    for (const ch of chars) {
      const cp = ch.codePointAt(0)!;
      bytes.push(...encodeUtf8Like(cp, driver));
      cps.push(cp);
    }
    return { bytes, unmapped, cps, supported: true };
  }

  if (driver === 'gsm0338_unpacked') {
    for (const ch of chars) {
      const cp = ch.codePointAt(0)!;
      const septets = GSM_ENCODE.get(cp);
      if (!septets) {
        unmapped.push(ch);
      } else {
        bytes.push(...septets);
        cps.push(cp);
      }
    }
    return { bytes, unmapped, cps, supported: true };
  }

  if (driver === 'utf16le' || driver === 'utf16be') {
    const le = driver === 'utf16le';
    for (let i = 0; i < text.length; i++) {
      const code = text.charCodeAt(i);
      if (le) {
        bytes.push(code & 0xff, (code >> 8) & 0xff);
      } else {
        bytes.push((code >> 8) & 0xff, code & 0xff);
      }
      cps.push(code);
    }
    return { bytes, unmapped, cps, supported: true };
  }

  if (driver === 'utf32le' || driver === 'utf32be') {
    const le = driver === 'utf32le';
    for (const ch of chars) {
      const cp = ch.codePointAt(0)!;
      if (le) {
        bytes.push(cp & 0xff, (cp >> 8) & 0xff, (cp >> 16) & 0xff, (cp >> 24) & 0xff);
      } else {
        bytes.push((cp >> 24) & 0xff, (cp >> 16) & 0xff, (cp >> 8) & 0xff, cp & 0xff);
      }
      cps.push(cp);
    }
    return { bytes, unmapped, cps, supported: true };
  }

  if (!cjk) {
    return { bytes: [], unmapped: [], cps: [], supported: false, reason: 'CJK変換テーブルを読み込み中です...' };
  }

  if (driver === 'cp932' || driver === 'sjis_2004') {
    const tbl = getCompiledCjk(driver === 'cp932' ? 'cp932' : 'sjis_2004', cjk);
    if (!tbl) return { bytes: [], unmapped: [], cps: [], supported: false, reason: 'SJISテーブル未読み込み' };
    for (const ch of chars) {
      const cp = ch.codePointAt(0)!;
      if (cp <= 0x7f) {
        bytes.push(cp);
        cps.push(cp);
      } else if (cp >= 0xff61 && cp <= 0xff9f) {
        bytes.push(cp - 0xff61 + 0xa1);
        cps.push(cp);
      } else {
        const raw = tbl.encodeMap.get(cp);
        if (raw === undefined) unmapped.push(ch);
        else {
          bytes.push((raw >> 8) & 0xff, raw & 0xff);
          cps.push(cp);
        }
      }
    }
    return { bytes, unmapped, cps, supported: true };
  }

  if (driver === 'euc_jp' || driver === 'euc_jis_2004') {
    const key = driver === 'euc_jp' ? 'jis0208' : 'euc_jis_2004';
    const tbl = getCompiledCjk(key, cjk);
    if (!tbl) return { bytes: [], unmapped: [], cps: [], supported: false, reason: 'EUC-JPテーブル未読み込み' };
    for (const ch of chars) {
      const cp = ch.codePointAt(0)!;
      if (cp <= 0x7f) {
        bytes.push(cp);
        cps.push(cp);
      } else if (cp >= 0xff61 && cp <= 0xff9f) {
        bytes.push(0x8e, cp - 0xff61 + 0xa1);
        cps.push(cp);
      } else {
        const raw = tbl.encodeMap.get(cp);
        if (raw === undefined) unmapped.push(ch);
        else {
          const euc = driver === 'euc_jp' ? raw | 0x8080 : raw;
          bytes.push((euc >> 8) & 0xff, euc & 0xff);
          cps.push(cp);
        }
      }
    }
    return { bytes, unmapped, cps, supported: true };
  }

  if (
    driver === 'iso2022_jp' ||
    driver === 'cp50220' ||
    driver === 'cp50221' ||
    driver === 'cp50222'
  ) {
    const tbl = getCompiledCjk('jis0208', cjk);
    if (!tbl) return { bytes: [], unmapped: [], cps: [], supported: false, reason: 'JIS0208テーブル未読み込み' };
    type State = 'ascii' | 'jis' | 'katakana';
    let state: State = 'ascii';
    const toAscii = () => {
      if (state === 'jis') bytes.push(0x1b, 0x28, 0x42);
      else if (state === 'katakana' && driver === 'cp50221') bytes.push(0x1b, 0x28, 0x42);
      else if (state === 'katakana' && driver === 'cp50222') bytes.push(0x0f); // SI
      state = 'ascii';
    };
    for (const ch of chars) {
      let cp = ch.codePointAt(0)!;
      const halfwidth = cp >= 0xff61 && cp <= 0xff9f;
      if (driver === 'cp50220' && halfwidth) {
        // CP50220 sends halfwidth katakana as JIS X 0208 fullwidth.
        cp = halfwidthKatakanaToFull(cp) ?? cp;
      }
      if (halfwidth && (driver === 'cp50221' || driver === 'cp50222')) {
        if (state !== 'katakana') {
          toAscii();
          if (driver === 'cp50221') bytes.push(0x1b, 0x28, 0x49); // ESC ( I
          else bytes.push(0x0e); // SO
          state = 'katakana';
        }
        bytes.push(cp - 0xff61 + 0x21);
        cps.push(cp);
      } else if (cp <= 0x7f) {
        toAscii();
        bytes.push(cp);
        cps.push(cp);
      } else {
        const raw = tbl.encodeMap.get(cp);
        if (raw === undefined) unmapped.push(ch);
        else {
          if (state !== 'jis') {
            toAscii();
            bytes.push(0x1b, 0x24, 0x42);
            state = 'jis';
          }
          bytes.push((raw >> 8) & 0x7f, raw & 0x7f);
          cps.push(cp);
        }
      }
    }
    toAscii();
    return { bytes, unmapped, cps, supported: true };
  }

  if (driver === 'gbk' || driver === 'big5' || driver === 'cp949') {
    const tbl = getCompiledCjk(driver, cjk);
    if (!tbl) return { bytes: [], unmapped: [], cps: [], supported: false, reason: `${driver}テーブル未読み込み` };
    for (const ch of chars) {
      const cp = ch.codePointAt(0)!;
      if (cp <= 0x7f) {
        bytes.push(cp);
        cps.push(cp);
      } else {
        const raw = tbl.encodeMap.get(cp);
        if (raw === undefined) unmapped.push(ch);
        else {
          bytes.push((raw >> 8) & 0xff, raw & 0xff);
          cps.push(cp);
        }
      }
    }
    return { bytes, unmapped, cps, supported: true };
  }

  return { bytes: [], unmapped: [], cps: [], supported: false, reason: '未対応エンコーディング' };
}

interface DecodedToken {
  cp: number | null; // null = decode error; first codepoint when cps has several
  cps?: number[]; // full codepoint sequence (multi-codepoint SBCS slots)
  origBytes: number[];
  isCtrl: boolean;
}

function decodeWithDriver(
  bytes: number[],
  charset: CanonicalCharset,
  cjk: CjkTablesMap | null
): { tokens: DecodedToken[]; supported: boolean; reason?: string } {
  const driver = resolveDriver(charset);
  if (driver === 'unsupported') {
    return { tokens: [], supported: false, reason: `${charset.name} のデコーダは未対応です` };
  }

  const tokens: DecodedToken[] = [];

  if (driver === 'sbcs') {
    const slots = charset.slots!;
    for (const b of bytes) {
      const seq = slotCps(slots[b]);
      if (seq.length === 0) {
        tokens.push({ cp: null, origBytes: [b], isCtrl: false });
      } else {
        tokens.push({
          cp: seq[0],
          cps: seq,
          origBytes: [b],
          isCtrl: seq.length === 1 && isControlCp(seq[0]),
        });
      }
    }
    return { tokens, supported: true };
  }

  if (driver === 'gsm0338_unpacked') {
    let i = 0;
    while (i < bytes.length) {
      const b = bytes[i];
      if (b === 0x1b && i + 1 < bytes.length && GSM_EXTENSION[bytes[i + 1]] !== undefined) {
        tokens.push({ cp: GSM_EXTENSION[bytes[i + 1]], origBytes: [b, bytes[i + 1]], isCtrl: false });
        i += 2;
      } else if (b < 0x80 && b !== 0x1b) {
        const cp = GSM_BASIC.codePointAt(b)!;
        tokens.push({ cp, origBytes: [b], isCtrl: isControlCp(cp) });
        i += 1;
      } else {
        tokens.push({ cp: null, origBytes: [b], isCtrl: false });
        i += 1;
      }
    }
    return { tokens, supported: true };
  }

  if (driver === 'utf8' || driver === 'cesu8' || driver === 'mutf8') {
    let i = 0;
    const cont = (j: number) => j < bytes.length && (bytes[j] & 0xc0) === 0x80;
    // Decode one 3-byte unit; returns codepoint (possibly a surrogate for
    // CESU-8/MUTF-8) or null.  Overlong forms are invalid, except MUTF-8
    // C0 80 which is handled before this is reached.
    const threeByte = (j: number): number | null => {
      const b1 = bytes[j];
      const b2 = bytes[j + 1];
      const b3 = bytes[j + 2];
      if (b1 === 0xe0 && b2 < 0xa0) return null;
      const cp = ((b1 & 0x0f) << 12) | ((b2 & 0x3f) << 6) | (b3 & 0x3f);
      if (driver === 'utf8' && cp >= 0xd800 && cp <= 0xdfff) return null;
      return cp;
    };
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 < 0x80) {
        // MUTF-8 never contains a raw 0x00 byte.
        const valid = !(driver === 'mutf8' && b1 === 0);
        tokens.push({ cp: valid ? b1 : null, origBytes: [b1], isCtrl: valid && isControlCp(b1) });
        i += 1;
      } else if (driver === 'mutf8' && b1 === 0xc0 && bytes[i + 1] === 0x80) {
        tokens.push({ cp: 0, origBytes: [0xc0, 0x80], isCtrl: true });
        i += 2;
      } else if (b1 >= 0xc2 && b1 <= 0xdf && cont(i + 1)) {
        const cp = ((b1 & 0x1f) << 6) | (bytes[i + 1] & 0x3f);
        tokens.push({ cp, origBytes: [b1, bytes[i + 1]], isCtrl: isControlCp(cp) });
        i += 2;
      } else if (b1 >= 0xe0 && b1 <= 0xef && cont(i + 1) && cont(i + 2)) {
        const cp = threeByte(i);
        if (
          cp !== null &&
          cp >= 0xd800 &&
          cp <= 0xdbff &&
          driver !== 'utf8' &&
          bytes[i + 3] === 0xed &&
          cont(i + 4) &&
          cont(i + 5)
        ) {
          const lo = threeByte(i + 3);
          if (lo !== null && lo >= 0xdc00 && lo <= 0xdfff) {
            const full = 0x10000 + ((cp - 0xd800) << 10) + (lo - 0xdc00);
            tokens.push({ cp: full, origBytes: bytes.slice(i, i + 6), isCtrl: false });
            i += 6;
            continue;
          }
        }
        // A lone surrogate is not a character in CESU-8/MUTF-8 either.
        const valid = cp !== null && !(cp >= 0xd800 && cp <= 0xdfff);
        tokens.push({
          cp: valid ? cp : null,
          origBytes: bytes.slice(i, i + 3),
          isCtrl: valid && cp !== null && isControlCp(cp),
        });
        i += 3;
      } else if (
        driver === 'utf8' &&
        b1 >= 0xf0 &&
        b1 <= 0xf4 &&
        cont(i + 1) &&
        cont(i + 2) &&
        cont(i + 3)
      ) {
        const b2 = bytes[i + 1];
        const cp =
          ((b1 & 0x07) << 18) | ((b2 & 0x3f) << 12) | ((bytes[i + 2] & 0x3f) << 6) | (bytes[i + 3] & 0x3f);
        const valid = !(b1 === 0xf0 && b2 < 0x90) && !(b1 === 0xf4 && b2 > 0x8f);
        tokens.push({ cp: valid ? cp : null, origBytes: bytes.slice(i, i + 4), isCtrl: false });
        i += 4;
      } else {
        // Includes 4-byte leads in CESU-8/MUTF-8: illegal there.
        tokens.push({ cp: null, origBytes: [b1], isCtrl: false });
        i += 1;
      }
    }
    return { tokens, supported: true };
  }

  if (driver === 'utf16le' || driver === 'utf16be') {
    const le = driver === 'utf16le';
    for (let i = 0; i < bytes.length; i += 2) {
      if (i + 1 >= bytes.length) {
        tokens.push({ cp: null, origBytes: [bytes[i]], isCtrl: false });
        break;
      }
      const b1 = bytes[i];
      const b2 = bytes[i + 1];
      const u1 = le ? b1 | (b2 << 8) : (b1 << 8) | b2;
      if (u1 >= 0xd800 && u1 <= 0xdbff) {
        if (i + 3 < bytes.length) {
          const b3 = bytes[i + 2];
          const b4 = bytes[i + 3];
          const u2 = le ? b3 | (b4 << 8) : (b3 << 8) | b4;
          if (u2 >= 0xdc00 && u2 <= 0xdfff) {
            const cp = 0x10000 + ((u1 - 0xd800) << 10) + (u2 - 0xdc00);
            tokens.push({ cp, origBytes: [b1, b2, b3, b4], isCtrl: false });
            i += 2;
            continue;
          }
        }
        tokens.push({ cp: null, origBytes: [b1, b2], isCtrl: false });
      } else if (u1 >= 0xdc00 && u1 <= 0xdfff) {
        tokens.push({ cp: null, origBytes: [b1, b2], isCtrl: false });
      } else {
        tokens.push({ cp: u1, origBytes: [b1, b2], isCtrl: isControlCp(u1) });
      }
    }
    return { tokens, supported: true };
  }

  if (driver === 'utf32le' || driver === 'utf32be') {
    const le = driver === 'utf32le';
    for (let i = 0; i < bytes.length; i += 4) {
      if (i + 3 >= bytes.length) {
        tokens.push({ cp: null, origBytes: bytes.slice(i), isCtrl: false });
        break;
      }
      const slice = bytes.slice(i, i + 4);
      const cp = le
        ? slice[0] | (slice[1] << 8) | (slice[2] << 16) | (slice[3] << 24)
        : (slice[0] << 24) | (slice[1] << 16) | (slice[2] << 8) | slice[3];
      const valid = cp >= 0 && cp <= 0x10ffff && !(cp >= 0xd800 && cp <= 0xdfff);
      tokens.push({ cp: valid ? cp : null, origBytes: slice, isCtrl: valid && isControlCp(cp) });
    }
    return { tokens, supported: true };
  }

  if (!cjk) return { tokens: [], supported: false, reason: 'CJKテーブル未読み込み' };

  if (driver === 'cp932' || driver === 'sjis_2004') {
    const tbl = getCompiledCjk(driver === 'cp932' ? 'cp932' : 'sjis_2004', cjk);
    if (!tbl) return { tokens: [], supported: false, reason: 'SJISテーブル未読み込み' };
    let i = 0;
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 < 0x80) {
        tokens.push({ cp: b1, origBytes: [b1], isCtrl: isControlCp(b1) });
        i += 1;
      } else if (b1 >= 0xa1 && b1 <= 0xdf) {
        tokens.push({ cp: 0xff61 + (b1 - 0xa1), origBytes: [b1], isCtrl: false });
        i += 1;
      } else if (
        ((b1 >= 0x81 && b1 <= 0x9f) || (b1 >= 0xe0 && b1 <= 0xfc)) &&
        i + 1 < bytes.length &&
        ((bytes[i + 1] >= 0x40 && bytes[i + 1] <= 0x7e) || (bytes[i + 1] >= 0x80 && bytes[i + 1] <= 0xfc))
      ) {
        const b2 = bytes[i + 1];
        const raw = (b1 << 8) | b2;
        const cp = tbl.decodeMap.get(raw) ?? null;
        tokens.push({ cp, origBytes: [b1, b2], isCtrl: false });
        i += 2;
      } else {
        tokens.push({ cp: null, origBytes: [b1], isCtrl: false });
        i += 1;
      }
    }
    return { tokens, supported: true };
  }

  if (driver === 'euc_jp' || driver === 'euc_jis_2004') {
    const tbl = getCompiledCjk(driver === 'euc_jp' ? 'jis0208' : 'euc_jis_2004', cjk);
    if (!tbl) return { tokens: [], supported: false, reason: 'EUC-JPテーブル未読み込み' };
    let i = 0;
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 < 0x80) {
        tokens.push({ cp: b1, origBytes: [b1], isCtrl: isControlCp(b1) });
        i += 1;
      } else if (b1 === 0x8e && i + 1 < bytes.length && bytes[i + 1] >= 0xa1 && bytes[i + 1] <= 0xdf) {
        const b2 = bytes[i + 1];
        tokens.push({ cp: 0xff61 + (b2 - 0xa1), origBytes: [b1, b2], isCtrl: false });
        i += 2;
      } else if (
        b1 === 0x8f &&
        i + 2 < bytes.length &&
        bytes[i + 1] >= 0xa1 && bytes[i + 1] <= 0xfe &&
        bytes[i + 2] >= 0xa1 && bytes[i + 2] <= 0xfe
      ) {
        // SS3 (JIS X 0212) is outside the bundled JIS X 0208 table.
        tokens.push({ cp: null, origBytes: bytes.slice(i, i + 3), isCtrl: false });
        i += 3;
      } else if (b1 >= 0xa1 && b1 <= 0xfe && i + 1 < bytes.length && bytes[i + 1] >= 0xa1 && bytes[i + 1] <= 0xfe) {
        const b2 = bytes[i + 1];
        const key = driver === 'euc_jp' ? ((b1 & 0x7f) << 8) | (b2 & 0x7f) : (b1 << 8) | b2;
        const cp = tbl.decodeMap.get(key) ?? null;
        tokens.push({ cp, origBytes: [b1, b2], isCtrl: false });
        i += 2;
      } else {
        tokens.push({ cp: null, origBytes: [b1], isCtrl: false });
        i += 1;
      }
    }
    return { tokens, supported: true };
  }

  if (
    driver === 'iso2022_jp' ||
    driver === 'cp50220' ||
    driver === 'cp50221' ||
    driver === 'cp50222'
  ) {
    const tbl = getCompiledCjk('jis0208', cjk);
    if (!tbl) return { tokens: [], supported: false, reason: 'JIS0208テーブル未読み込み' };
    type State = 'ascii' | 'jis' | 'katakana';
    let state: State = 'ascii';
    let i = 0;
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 === 0x1b && i + 2 < bytes.length && bytes[i + 1] === 0x24 && (bytes[i + 2] === 0x42 || bytes[i + 2] === 0x40)) {
        state = 'jis';
        i += 3;
      } else if (b1 === 0x1b && i + 2 < bytes.length && bytes[i + 1] === 0x28 && (bytes[i + 2] === 0x42 || bytes[i + 2] === 0x4a)) {
        state = 'ascii';
        i += 3;
      } else if (b1 === 0x1b && i + 2 < bytes.length && bytes[i + 1] === 0x28 && bytes[i + 2] === 0x49) {
        state = 'katakana'; // ESC ( I: JIS X 0201 katakana
        i += 3;
      } else if (b1 === 0x0e && driver !== 'iso2022_jp') {
        state = 'katakana'; // SO invokes G1 katakana (CP50220/21/22 receive side)
        i += 1;
      } else if (b1 === 0x0f && driver !== 'iso2022_jp') {
        state = 'ascii'; // SI
        i += 1;
      } else if (state === 'katakana' && b1 >= 0x21 && b1 <= 0x5f) {
        tokens.push({ cp: 0xff61 + (b1 - 0x21), origBytes: [b1], isCtrl: false });
        i += 1;
      } else if (state === 'jis' && b1 >= 0x21 && b1 <= 0x7e && i + 1 < bytes.length && bytes[i + 1] >= 0x21 && bytes[i + 1] <= 0x7e) {
        const b2 = bytes[i + 1];
        const cp = tbl.decodeMap.get((b1 << 8) | b2) ?? null;
        tokens.push({ cp, origBytes: [b1, b2], isCtrl: false });
        i += 2;
      } else if (state === 'ascii' && b1 < 0x80) {
        tokens.push({ cp: b1, origBytes: [b1], isCtrl: isControlCp(b1) });
        i += 1;
      } else {
        tokens.push({ cp: null, origBytes: [b1], isCtrl: false });
        i += 1;
      }
    }
    return { tokens, supported: true };
  }

  if (driver === 'gbk' || driver === 'big5' || driver === 'cp949') {
    const tbl = getCompiledCjk(driver, cjk);
    if (!tbl) return { tokens: [], supported: false, reason: `${driver}テーブル未読み込み` };
    const trailOk = (b1: number, b2: number): boolean => {
      if (driver === 'gbk') return b1 >= 0x81 && b1 <= 0xfe && b2 >= 0x40 && b2 <= 0xfe && b2 !== 0x7f;
      if (driver === 'big5')
        return b1 >= 0x81 && b1 <= 0xfe && ((b2 >= 0x40 && b2 <= 0x7e) || (b2 >= 0xa1 && b2 <= 0xfe));
      return b1 >= 0x81 && b1 <= 0xfe && b2 >= 0x41 && b2 <= 0xfe; // cp949
    };
    let i = 0;
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 < 0x80) {
        tokens.push({ cp: b1, origBytes: [b1], isCtrl: isControlCp(b1) });
        i += 1;
      } else if (driver === 'gbk' && b1 === 0x80 && tbl.decodeMap.has(0x80)) {
        tokens.push({ cp: tbl.decodeMap.get(0x80)!, origBytes: [b1], isCtrl: false });
        i += 1;
      } else if (i + 1 < bytes.length && trailOk(b1, bytes[i + 1])) {
        const b2 = bytes[i + 1];
        const cp = tbl.decodeMap.get((b1 << 8) | b2) ?? null;
        tokens.push({ cp, origBytes: [b1, b2], isCtrl: false });
        i += 2;
      } else {
        tokens.push({ cp: null, origBytes: [b1], isCtrl: false });
        i += 1;
      }
    }
    return { tokens, supported: true };
  }

  return { tokens: [], supported: false, reason: 'デコーダ未対応' };
}

export function runMojibakeSimulation(
  inputText: string,
  charsetA: CanonicalCharset,
  charsetB: CanonicalCharset,
  cjk: CjkTablesMap | null
): SimulationResult {
  const encA = encodeWithDriver(inputText, charsetA, cjk);
  if (!encA.supported) {
    return {
      supported: false,
      unsupportedReason: encA.reason,
      originalBytes: [],
      unmappedInputChars: [],
      mojibakeText: '',
      resavedBytes: [],
      recoveredText: '',
      bytesEqual: false,
      recoveredEqual: false,
      decodeErrors: 0,
      encodeDrops: 0,
      c0Corruptions: [],
      c1Corruptions: [],
      verdictLevel: 0,
      verdictLabel: 'この文字コードには対応していません',
      verdictDetail: encA.reason ?? '',
      byteDiffs: [],
    };
  }

  const origBytes = encA.bytes;
  // Also decode origBytes with A to know each byte/char's original control status
  const decA = decodeWithDriver(origBytes, charsetA, cjk);
  const decB = decodeWithDriver(origBytes, charsetB, cjk);
  if (!decB.supported) {
    return {
      supported: false,
      unsupportedReason: decB.reason,
      originalBytes: origBytes,
      unmappedInputChars: encA.unmapped,
      mojibakeText: '',
      resavedBytes: [],
      recoveredText: '',
      bytesEqual: false,
      recoveredEqual: false,
      decodeErrors: 0,
      encodeDrops: 0,
      c0Corruptions: [],
      c1Corruptions: [],
      verdictLevel: 0,
      verdictLabel: 'この文字コードには対応していません',
      verdictDetail: decB.reason ?? '',
      byteDiffs: [],
    };
  }

  let decodeErrors = 0;
  let mojibakeText = '';
  const decodedCpsForResave: number[] = [];

  for (const tok of decB.tokens) {
    if (tok.cp === null) {
      decodeErrors += 1;
      mojibakeText += '\uFFFD';
      decodedCpsForResave.push(0x3f); // '?' replacement on re-save
    } else {
      const seq = tok.cps ?? [tok.cp];
      mojibakeText += seq.map((c) => cpDisplay(c)).join('');
      decodedCpsForResave.push(...seq);
    }
  }

  // Re-save decoded tokens using B
  const resavedTextForEnc = decodedCpsForResave.map((c) => String.fromCodePoint(c)).join('');
  const reencB = encodeWithDriver(resavedTextForEnc, charsetB, cjk);
  const resavedBytes = reencB.bytes;
  const encodeDrops = reencB.unmapped.length;

  // Recover by decoding resavedBytes back as A
  const recA = decodeWithDriver(resavedBytes, charsetA, cjk);
  let recoveredText = '';
  for (const tok of recA.tokens) {
    recoveredText += tok.cp === null ? '\uFFFD' : (tok.cps ?? [tok.cp]).map((c) => cpDisplay(c)).join('');
  }

  const bytesEqual =
    origBytes.length === resavedBytes.length &&
    origBytes.every((b, idx) => b === resavedBytes[idx]);

  const encCleanText = Array.from(inputText)
    .filter((ch) => !encA.unmapped.includes(ch))
    .join('');
  const expectedA = decodeWithDriver(origBytes, charsetA, cjk).tokens
    .map((t) => (t.cp === null ? '' : (t.cps ?? [t.cp]).map((c) => cpDisplay(c)).join('')))
    .join('');
  const recoveredEqual = bytesEqual && recoveredText === expectedA;

  // Inspect per-byte control corruptions when both are SBCS or aligned
  const c0Corruptions: Array<{ index: number; byte: number; originalCp: number; newCp: number }> = [];
  const c1Corruptions: Array<{ index: number; byte: number; originalCp: number; newCp: number }> = [];
  const byteDiffs: SimulationResult['byteDiffs'] = [];

  // Map A's control positions by byte offset
  const aByteCtrl = new Map<number, number>();
  let posA = 0;
  for (const t of decA.tokens) {
    for (let k = 0; k < t.origBytes.length; k++) {
      aByteCtrl.set(posA + k, t.cp ?? -1);
    }
    posA += t.origBytes.length;
  }

  const bByteCp = new Map<number, number>();
  let posB = 0;
  for (const t of decB.tokens) {
    for (let k = 0; k < t.origBytes.length; k++) {
      bByteCp.set(posB + k, t.cp ?? -1);
    }
    posB += t.origBytes.length;
  }

  const maxLen = Math.max(origBytes.length, resavedBytes.length);
  for (let i = 0; i < maxLen; i++) {
    const ob = i < origBytes.length ? origBytes[i] : -1;
    const rb = i < resavedBytes.length ? resavedBytes[i] : null;
    const acp = aByteCtrl.get(i) ?? -1;
    const bcp = bByteCp.get(i) ?? -1;

    let status: 'match' | 'changed' | 'dropped' | 'ctrl_corrupt' = 'match';
    let note = '一致';

    if (rb === null || ob !== rb) {
      status = rb === null ? 'dropped' : 'changed';
      note = rb === null ? '消えた' : `0x${ob.toString(16).toUpperCase()}→0x${rb.toString(16).toUpperCase()}`;
    } else if (acp >= 0 && bcp >= 0 && !isControlCp(acp) && isControlCp(bcp)) {
      status = 'ctrl_corrupt';
      if ((bcp >= 0 && bcp <= 0x1f) || bcp === 0x7f) {
        c0Corruptions.push({ index: i, byte: ob, originalCp: acp, newCp: bcp });
        note = `制御文字に化け（C0: ${controlName(bcp)}）`;
      } else {
        c1Corruptions.push({ index: i, byte: ob, originalCp: acp, newCp: bcp });
        note = `制御文字に化け（C1: ${controlName(bcp)}）`;
      }
    } else if (bcp < 0) {
      status = 'dropped';
      note = 'Bで読めず置換文字に';
    }

    byteDiffs.push({ index: i, origByte: ob, resavedByte: rb, status, note });
  }

  let verdictLevel: 0 | 1 | 2 | 3 = 0;
  let verdictLabel = '壊れて戻りません（レベル0）';
  let verdictDetail = '';

  if (decodeErrors > 0 || encodeDrops > 0 || !bytesEqual) {
    verdictLevel = 0;
    verdictLabel = '壊れて戻りません（レベル0）';
    verdictDetail = `Bで読めなかった箇所が${decodeErrors}件、保存し直すときに落ちた文字が${encodeDrops}件あります。元のバイト列と一致しないため、復元できません。`;
  } else if (c0Corruptions.length > 0 || c1Corruptions.length > 0) {
    verdictLevel = 1;
    verdictLabel = 'バイト列は戻りますが、制御文字に化けます（レベル1）';
    verdictDetail = `バイト列は完全に戻りますが、普通の文字が制御文字として誤解釈されています（C0領域 ${c0Corruptions.length}件 / C1領域 ${c1Corruptions.length}件）。制御文字として扱うソフトでは問題になることがあります。`;
  } else {
    // Check if control positions/meanings also match on the input bytes
    const ctrlMeaningMismatch = origBytes.some((b, i) => {
      const acp = aByteCtrl.get(i) ?? -1;
      const bcp = bByteCp.get(i) ?? -1;
      const aC = acp >= 0 && isControlCp(acp);
      const bC = bcp >= 0 && isControlCp(bcp);
      return aC !== bC || (aC && acp !== bcp);
    });
    if (ctrlMeaningMismatch) {
      verdictLevel = 2;
      verdictLabel = '無欠損で戻り、制御文字にも化けません（レベル2）';
      verdictDetail = '完全に戻り、普通の文字が制御文字に化けることもありません。ただし、もともとの制御文字の意味までは一致しません。';
    } else {
      verdictLevel = 3;
      verdictLabel = '欠けずに戻り、制御文字の位置と意味も一致します（レベル3）';
      verdictDetail = `全${origBytes.length}バイトが欠けずに保存され、制御文字の位置と意味も一致して、元の文字列へ復元できます。`;
    }
  }

  void encCleanText;
  return {
    supported: true,
    originalBytes: origBytes,
    unmappedInputChars: encA.unmapped,
    mojibakeText,
    resavedBytes,
    recoveredText,
    bytesEqual,
    recoveredEqual,
    decodeErrors,
    encodeDrops,
    c0Corruptions,
    c1Corruptions,
    verdictLevel,
    verdictLabel,
    verdictDetail,
    byteDiffs,
  };
}

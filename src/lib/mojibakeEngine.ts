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
  if (cp < 0) return '⊥';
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
  | 'euc_kr'
  | 'unsupported';

export function resolveDriver(charset: CanonicalCharset): CodecDriverKind {
  if (charset.slots && charset.slots.length === 256) return 'sbcs';
  const id = charset.id.toLowerCase();
  if (id === 'std:utf-8' || id === 'glibc:utf-8' || id === 'std:mutf-8' || id === 'std:cesu-8') return 'utf8';
  if (id === 'std:utf-16le') return 'utf16le';
  if (id === 'std:utf-16be') return 'utf16be';
  if (id === 'std:utf-32le') return 'utf32le';
  if (id === 'std:utf-32be') return 'utf32be';
  if (id.includes('cp932') || id.includes('shift_jis') && !id.includes('0213')) return 'cp932';
  if (id.includes('sjis-2004') || id.includes('shift_jisx0213')) return 'sjis_2004';
  if (id.includes('euc-jis-2004')) return 'euc_jis_2004';
  if (id.includes('euc-jp') || id.includes('euc_jp') || id.includes('cp51932')) return 'euc_jp';
  if (id === 'std:cp50220' || id === 'jscodepage:cp50220') return 'cp50220';
  if (id.startsWith('std:iso-2022-jp') || id === 'std:cp50221' || id === 'std:cp50222') return 'iso2022_jp';
  if (id.includes('gbk') || id.includes('cp936') || id.includes('gb18030')) return 'gbk';
  if (id.includes('big5') || id.includes('cp950')) return 'big5';
  if (id.includes('euc-kr') || id.includes('cp949') || id.includes('uhc')) return 'euc_kr';
  return 'unsupported';
}

function halfwidthKatakanaToFull(cp: number): number | null {
  const hw = '｡｢｣､･ｦｧｨｩｪｫｬｭｮｯｰｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝﾞﾟ';
  const fw = '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン゛゜';
  const ch = String.fromCodePoint(cp);
  const idx = hw.indexOf(ch);
  return idx >= 0 ? fw.charCodeAt(idx) : null;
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
      reason: `${charset.name} (${charset.model_type}) のフルマルチバイトエンコーダは軽量ブラウザバンドル対象外です。`,
    };
  }

  const chars = Array.from(text);
  const bytes: number[] = [];
  const unmapped: string[] = [];
  const cps: number[] = [];

  if (driver === 'sbcs') {
    const slots = charset.slots!;
    const rev = new Map<number, number>();
    for (let b = 0; b < 256; b++) {
      const cp = slots[b];
      if (cp >= 0 && !rev.has(cp)) rev.set(cp, b);
    }
    for (const ch of chars) {
      const cp = ch.codePointAt(0)!;
      const b = rev.get(cp);
      if (b === undefined) {
        unmapped.push(ch);
      } else {
        bytes.push(b);
        cps.push(cp);
      }
    }
    return { bytes, unmapped, cps, supported: true };
  }

  if (driver === 'utf8') {
    const enc = new TextEncoder();
    for (const ch of chars) {
      const u = enc.encode(ch);
      for (const b of u) bytes.push(b);
      cps.push(ch.codePointAt(0)!);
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
    return { bytes: [], unmapped: [], cps: [], supported: false, reason: 'CJK変換テーブル読込中です...' };
  }

  if (driver === 'cp932' || driver === 'sjis_2004') {
    const tbl = getCompiledCjk(driver === 'cp932' ? 'cp932' : 'sjis_2004', cjk);
    if (!tbl) return { bytes: [], unmapped: [], cps: [], supported: false, reason: 'SJISテーブル未読込' };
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
    if (!tbl) return { bytes: [], unmapped: [], cps: [], supported: false, reason: 'EUC-JPテーブル未読込' };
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

  if (driver === 'iso2022_jp' || driver === 'cp50220') {
    const tbl = getCompiledCjk('jis0208', cjk);
    if (!tbl) return { bytes: [], unmapped: [], cps: [], supported: false, reason: 'JIS0208テーブル未読込' };
    let inJis = false;
    for (const ch of chars) {
      let cp = ch.codePointAt(0)!;
      if (driver === 'cp50220' && cp >= 0xff61 && cp <= 0xff9f) {
        cp = halfwidthKatakanaToFull(cp) ?? cp;
      }
      if (cp <= 0x7f) {
        if (inJis) {
          bytes.push(0x1b, 0x28, 0x42);
          inJis = false;
        }
        bytes.push(cp);
        cps.push(cp);
      } else {
        const raw = tbl.encodeMap.get(cp);
        if (raw === undefined) unmapped.push(ch);
        else {
          if (!inJis) {
            bytes.push(0x1b, 0x24, 0x42);
            inJis = true;
          }
          bytes.push((raw >> 8) & 0x7f, raw & 0x7f);
          cps.push(cp);
        }
      }
    }
    if (inJis) bytes.push(0x1b, 0x28, 0x42);
    return { bytes, unmapped, cps, supported: true };
  }

  if (driver === 'gbk' || driver === 'big5' || driver === 'euc_kr') {
    const tbl = getCompiledCjk(driver, cjk);
    if (!tbl) return { bytes: [], unmapped: [], cps: [], supported: false, reason: `${driver}テーブル未読込` };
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
  cp: number | null; // null = decode error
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
      const cp = slots[b];
      if (cp === undefined || cp < 0) {
        tokens.push({ cp: null, origBytes: [b], isCtrl: false });
      } else {
        tokens.push({ cp, origBytes: [b], isCtrl: isControlCp(cp) });
      }
    }
    return { tokens, supported: true };
  }

  if (driver === 'utf8') {
    let i = 0;
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 < 0x80) {
        tokens.push({ cp: b1, origBytes: [b1], isCtrl: isControlCp(b1) });
        i += 1;
      } else if (b1 >= 0xc2 && b1 <= 0xdf && i + 1 < bytes.length && (bytes[i + 1] & 0xc0) === 0x80) {
        const cp = ((b1 & 0x1f) << 6) | (bytes[i + 1] & 0x3f);
        tokens.push({ cp, origBytes: [b1, bytes[i + 1]], isCtrl: isControlCp(cp) });
        i += 2;
      } else if (
        b1 >= 0xe0 &&
        b1 <= 0xef &&
        i + 2 < bytes.length &&
        (bytes[i + 1] & 0xc0) === 0x80 &&
        (bytes[i + 2] & 0xc0) === 0x80
      ) {
        const b2 = bytes[i + 1];
        const b3 = bytes[i + 2];
        const cp = ((b1 & 0x0f) << 12) | ((b2 & 0x3f) << 6) | (b3 & 0x3f);
        const valid =
          !(b1 === 0xe0 && b2 < 0xa0) && !(b1 === 0xed && b2 > 0x9f);
        tokens.push({ cp: valid ? cp : null, origBytes: [b1, b2, b3], isCtrl: valid && isControlCp(cp) });
        i += 3;
      } else if (
        b1 >= 0xf0 &&
        b1 <= 0xf4 &&
        i + 3 < bytes.length &&
        (bytes[i + 1] & 0xc0) === 0x80 &&
        (bytes[i + 2] & 0xc0) === 0x80 &&
        (bytes[i + 3] & 0xc0) === 0x80
      ) {
        const b2 = bytes[i + 1];
        const b3 = bytes[i + 2];
        const b4 = bytes[i + 3];
        const cp = ((b1 & 0x07) << 18) | ((b2 & 0x3f) << 12) | ((b3 & 0x3f) << 6) | (b4 & 0x3f);
        const valid = !(b1 === 0xf0 && b2 < 0x90) && !(b1 === 0xf4 && b2 > 0x8f);
        tokens.push({ cp: valid ? cp : null, origBytes: [b1, b2, b3, b4], isCtrl: false });
        i += 4;
      } else {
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

  if (!cjk) return { tokens: [], supported: false, reason: 'CJKテーブル未読込' };

  if (driver === 'cp932' || driver === 'sjis_2004') {
    const tbl = getCompiledCjk(driver === 'cp932' ? 'cp932' : 'sjis_2004', cjk);
    if (!tbl) return { tokens: [], supported: false, reason: 'SJISテーブル未読込' };
    let i = 0;
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 < 0x80) {
        tokens.push({ cp: b1, origBytes: [b1], isCtrl: isControlCp(b1) });
        i += 1;
      } else if (b1 >= 0xa1 && b1 <= 0xdf) {
        tokens.push({ cp: 0xff61 + (b1 - 0xa1), origBytes: [b1], isCtrl: false });
        i += 1;
      } else if (((b1 >= 0x81 && b1 <= 0x9f) || (b1 >= 0xe0 && b1 <= 0xfc)) && i + 1 < bytes.length) {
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
    if (!tbl) return { tokens: [], supported: false, reason: 'EUC-JPテーブル未読込' };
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

  if (driver === 'iso2022_jp' || driver === 'cp50220') {
    const tbl = getCompiledCjk('jis0208', cjk);
    if (!tbl) return { tokens: [], supported: false, reason: 'JIS0208テーブル未読込' };
    let inJis = false;
    let i = 0;
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 === 0x1b && i + 2 < bytes.length && bytes[i + 1] === 0x24 && (bytes[i + 2] === 0x42 || bytes[i + 2] === 0x40)) {
        inJis = true;
        i += 3;
      } else if (b1 === 0x1b && i + 2 < bytes.length && bytes[i + 1] === 0x28 && (bytes[i + 2] === 0x42 || bytes[i + 2] === 0x4a)) {
        inJis = false;
        i += 3;
      } else if (inJis && b1 >= 0x21 && b1 <= 0x7e && i + 1 < bytes.length && bytes[i + 1] >= 0x21 && bytes[i + 1] <= 0x7e) {
        const b2 = bytes[i + 1];
        const cp = tbl.decodeMap.get((b1 << 8) | b2) ?? null;
        tokens.push({ cp, origBytes: [b1, b2], isCtrl: false });
        i += 2;
      } else if (!inJis && b1 < 0x80) {
        tokens.push({ cp: b1, origBytes: [b1], isCtrl: isControlCp(b1) });
        i += 1;
      } else {
        tokens.push({ cp: null, origBytes: [b1], isCtrl: false });
        i += 1;
      }
    }
    return { tokens, supported: true };
  }

  if (driver === 'gbk' || driver === 'big5' || driver === 'euc_kr') {
    const tbl = getCompiledCjk(driver, cjk);
    if (!tbl) return { tokens: [], supported: false, reason: `${driver}テーブル未読込` };
    let i = 0;
    while (i < bytes.length) {
      const b1 = bytes[i];
      if (b1 < 0x80) {
        tokens.push({ cp: b1, origBytes: [b1], isCtrl: isControlCp(b1) });
        i += 1;
      } else if (i + 1 < bytes.length) {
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
      verdictLabel: '未対応エンコーディング',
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
      verdictLabel: '未対応エンコーディング',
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
      mojibakeText += cpDisplay(tok.cp);
      decodedCpsForResave.push(tok.cp);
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
    recoveredText += tok.cp === null ? '\uFFFD' : cpDisplay(tok.cp);
  }

  const bytesEqual =
    origBytes.length === resavedBytes.length &&
    origBytes.every((b, idx) => b === resavedBytes[idx]);

  const encCleanText = Array.from(inputText)
    .filter((ch) => !encA.unmapped.includes(ch))
    .join('');
  const expectedA = decodeWithDriver(origBytes, charsetA, cjk).tokens
    .map((t) => (t.cp === null ? '' : cpDisplay(t.cp)))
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
      note = rb === null ? '欠落' : `0x${ob.toString(16).toUpperCase()}→0x${rb.toString(16).toUpperCase()}`;
    } else if (acp >= 0 && bcp >= 0 && !isControlCp(acp) && isControlCp(bcp)) {
      status = 'ctrl_corrupt';
      if ((bcp >= 0 && bcp <= 0x1f) || bcp === 0x7f) {
        c0Corruptions.push({ index: i, byte: ob, originalCp: acp, newCp: bcp });
        note = `非制御→C0(${controlName(bcp)})`;
      } else {
        c1Corruptions.push({ index: i, byte: ob, originalCp: acp, newCp: bcp });
        note = `非制御→C1(${controlName(bcp)})`;
      }
    } else if (bcp < 0) {
      status = 'dropped';
      note = 'Bデコード不能(U+FFFD)';
    }

    byteDiffs.push({ index: i, origByte: ob, resavedByte: rb, status, note });
  }

  let verdictLevel: 0 | 1 | 2 | 3 = 0;
  let verdictLabel = '[L0] データ欠損・破壊';
  let verdictDetail = '';

  if (decodeErrors > 0 || encodeDrops > 0 || !bytesEqual) {
    verdictLevel = 0;
    verdictLabel = '[L0] データ欠損・復元不能';
    verdictDetail = `デコードエラー ${decodeErrors}件 / 再符号化欠落 ${encodeDrops}件 — 元バイト列と一致せず復元できません。`;
  } else if (c0Corruptions.length > 0 || c1Corruptions.length > 0) {
    verdictLevel = 1;
    verdictLabel = '[L1] 条件1のみ可逆（制御文字汚染あり）';
    verdictDetail = `バイト列は100%復元可能ですが、非制御文字が制御文字として誤解釈されています（C0:${c0Corruptions.length}件 / C1:${c1Corruptions.length}件）。`;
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
      verdictLabel = '[L2] 条件1+2達成（制御文字非一致）';
      verdictDetail = '100%復元可能かつ非制御文字の制御文字化はありません（制御文字体系の差異あり）。';
    } else {
      verdictLevel = 3;
      verdictLabel = '[L3] 条件1+2+3完全安全';
      verdictDetail = `全${origBytes.length}バイトが100%無欠損保存され、制御文字も完全一致して元の文字列へ復元できます。`;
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

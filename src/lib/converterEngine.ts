/**
 * Pure conversion engine for the all-charset converter tab.
 *
 * Data comes from scripts/export_converter_data.py:
 *   converter/index.json       one entry per canonical charset
 *   converter/t/<idx>.json.gz  sbcs / words table (lazy, cached)
 *   converter/aux.json.gz      sub-charset tables for stateful drivers
 *
 * Table entries carry a driver name instead of a table file for the
 * algorithmic encodings (UTF-8/16/32, CESU-8, MUTF-8, UTF-7/-IMAP, HZ,
 * ISO-2022 family, CP50220/21/22); those are implemented here, with the
 * ISO-2022/HZ ones using the aux sub-tables.
 *
 * Conventions (mirroring the matrix model):
 *  - encode uses primary roundtrip words (|0) plus encode-only (|1/|4)
 *    mappings; decode-only (|3) and duplicate |0 words decode but are
 *    not emitted by the encoder.
 *  - decode is longest-match over the word vocabulary.
 *  - an unmappable input character encodes as '?' (0x3F) and is counted;
 *    an undecodable byte becomes U+FFFD, advances one byte, and is
 *    counted.  Code points are carried as number[] so controls and lone
 *    surrogates survive the resave step exactly.
 */

export interface ConverterEntry {
  idx: number;
  id: string;
  name: string;
  source: string;
  model_type: string;
  kind: string;
  mb_cur_min: number;
  mb_cur_max: number;
  defined_count: number;
  aliases: string[];
  driver?: string;
  file?: string;
  format?: 'sbcs' | 'words';
  words?: number;
  bytes?: number;
  raw_bytes?: number;
}

export interface ConverterIndex {
  v: number;
  partial: boolean;
  canonical_total: number;
  exported: number;
  missing: string[];
  missing_count: number;
  aux: { file: string; bytes: number; raw_bytes?: number; tables: Record<string, number> } | null;
  entries: ConverterEntry[];
}

export type TableData =
  | {
      v: number;
      id?: string;
      format: 'sbcs';
      slots: Array<number | number[] | null>;
      flags: Array<number | null>;
      e: Array<[number, number | number[]]>;
    }
  | {
      v: number;
      id?: string;
      format: 'words';
      maxLen: number;
      // [bytesInt, len, cp|[cp...], flag] flag: 0 primary, 4 duplicate
      // roundtrip, 3 decode-only, 5 primary with differing decode value
      d: Array<[number, number, number | number[], number]>;
      e: Array<[number | number[], number, number]>;
    };

export interface CompiledTable {
  decodeMap: Map<string, number[]>; // hex bytes -> code points
  encodeMap: Map<string, number[]>; // "cp,cp" -> bytes
  maxLen: number;
  maxCpLen: number;
}

const cpsKey = (cps: number[]) => cps.join(',');
const bytesKey = (bytes: number[]) =>
  bytes.map((b) => b.toString(16).padStart(2, '0')).join('');
const asCps = (v: number | number[]): number[] => (Array.isArray(v) ? v : [v]);
const intToBytes = (v: number, len: number): number[] => {
  const out = new Array<number>(len);
  for (let i = len - 1; i >= 0; i--) {
    out[i] = v & 0xff;
    v = Math.floor(v / 256);
  }
  return out;
};

/**
 * Table compilation as a resumable job: `process(from, to)` compiles a
 * slice of entries so large tables (GB18030-class) can be built in
 * chunks with progress + cancellation instead of freezing the UI.
 */
interface TableCompiler {
  total: number;
  process: (from: number, to: number) => void;
  finish: () => CompiledTable;
}

function createTableCompiler(table: TableData): TableCompiler {
  const decodeMap = new Map<string, number[]>();
  const encodeMap = new Map<string, number[]>();
  let maxLen = 1;
  let maxCpLen = 1;
  const addEncode = (cps: number[], bytes: number[]) => {
    const k = cpsKey(cps);
    if (!encodeMap.has(k)) encodeMap.set(k, bytes);
    if (cps.length > maxCpLen) maxCpLen = cps.length;
  };
  if (table.format === 'sbcs') {
    return {
      total: 256 + table.e.length,
      process: (from, to) => {
        for (let i = from; i < to; i++) {
          if (i < 256) {
            const slot = table.slots[i];
            if (slot === null || slot === undefined) continue;
            const cps = asCps(slot);
            decodeMap.set(bytesKey([i]), cps);
            // Primary = smallest flag-0 byte per value; iteration is ascending.
            if (table.flags[i] === 0) addEncode(cps, [i]);
          } else {
            const [b, v] = table.e[i - 256];
            addEncode(asCps(v), [b]);
          }
        }
      },
      finish: () => ({ decodeMap, encodeMap, maxLen, maxCpLen }),
    };
  }
  maxLen = table.maxLen;
  return {
    total: table.d.length + table.e.length,
    process: (from, to) => {
      for (let i = from; i < to; i++) {
        if (i < table.d.length) {
          const [v, len, cpsRaw, flag] = table.d[i];
          const bytes = intToBytes(v, len);
          const cps = asCps(cpsRaw);
          const k = bytesKey(bytes);
          if (!decodeMap.has(k)) decodeMap.set(k, cps);
          if (flag === 0) addEncode(cps, bytes);
        } else {
          const [cpsRaw, v, len] = table.e[i - table.d.length];
          addEncode(asCps(cpsRaw), intToBytes(v, len));
        }
      }
    },
    finish: () => ({ decodeMap, encodeMap, maxLen, maxCpLen }),
  };
}

export function compileTable(table: TableData): CompiledTable {
  const job = createTableCompiler(table);
  job.process(0, job.total);
  return job.finish();
}

// ------------------------------------------------- chunked / cancellable work

export type LoadPhase = 'download' | 'expand' | 'parse' | 'compile' | 'search';

export interface LoadProgress {
  phase: LoadPhase;
  /** Subject being loaded (table name etc.), shown before the phase. */
  label: string;
  done: number;
  /** Null when the total is not known up front (gzip expansion). */
  total: number | null;
  unit: 'count' | 'bytes';
  /**
   * True when done/total are estimates. Download progress under
   * Content-Encoding is estimated on the compressed (wire) size, so the
   * numbers stay at transfer scale instead of decompressed scale.
   */
  approx?: boolean;
}

export interface LoadOptions {
  signal?: AbortSignal;
  onProgress?: (p: LoadProgress) => void;
  label?: string;
}

/** Yield to the browser so progress paints and input stays responsive. */
export function yieldToBrowser(): Promise<void> {
  const scheduler = (globalThis as { scheduler?: { yield?: () => Promise<void> } }).scheduler;
  if (scheduler?.yield) return scheduler.yield();
  return new Promise((resolve) => setTimeout(resolve, 0));
}

export function isAbortError(err: unknown): boolean {
  return err instanceof Error && err.name === 'AbortError';
}

function throwIfAborted(signal?: AbortSignal): void {
  if (signal?.aborted) {
    throw signal.reason instanceof Error
      ? signal.reason
      : new DOMException('Aborted', 'AbortError');
  }
}

/** Compile a table in slices, reporting progress and honoring abort. */
export async function compileTableChunked(
  table: TableData,
  opts: LoadOptions = {},
): Promise<CompiledTable> {
  const job = createTableCompiler(table);
  const label = opts.label ?? '';
  const CHUNK = 4000;
  for (let from = 0; from < job.total; from += CHUNK) {
    throwIfAborted(opts.signal);
    job.process(from, Math.min(job.total, from + CHUNK));
    opts.onProgress?.({
      phase: 'compile', label,
      done: Math.min(job.total, from + CHUNK), total: job.total, unit: 'count',
    });
    if (from + CHUNK < job.total) await yieldToBrowser();
  }
  throwIfAborted(opts.signal);
  return job.finish();
}

export interface EncodeResult {
  bytes: number[];
  unmapped: number[]; // code points with no mapping (emitted as '?')
}

export interface DecodeResult {
  cps: number[];
  errors: number; // undecodable bytes (each became U+FFFD)
}

export function encodeWithTable(cps: number[], table: CompiledTable): EncodeResult {
  const bytes: number[] = [];
  const unmapped: number[] = [];
  let i = 0;
  while (i < cps.length) {
    let hit: number[] | undefined;
    let hitLen = 0;
    const maxTry = Math.min(table.maxCpLen, cps.length - i);
    for (let len = maxTry; len >= 1; len--) {
      hit = table.encodeMap.get(cpsKey(cps.slice(i, i + len)));
      if (hit) {
        hitLen = len;
        break;
      }
    }
    if (hit) {
      bytes.push(...hit);
      i += hitLen;
    } else {
      unmapped.push(cps[i]);
      bytes.push(0x3f);
      i += 1;
    }
  }
  return { bytes, unmapped };
}

export function decodeWithTable(bytes: number[], table: CompiledTable): DecodeResult {
  const cps: number[] = [];
  let errors = 0;
  let i = 0;
  while (i < bytes.length) {
    let hit: number[] | undefined;
    let hitLen = 0;
    const maxTry = Math.min(table.maxLen, bytes.length - i);
    for (let len = maxTry; len >= 1; len--) {
      hit = table.decodeMap.get(bytesKey(bytes.slice(i, i + len)));
      if (hit) {
        hitLen = len;
        break;
      }
    }
    if (hit) {
      cps.push(...hit);
      i += hitLen;
    } else {
      cps.push(0xfffd);
      errors += 1;
      i += 1;
    }
  }
  return { cps, errors };
}

// ------------------------------------------------------------ text utils

export function textToCps(text: string): number[] {
  const cps: number[] = [];
  for (const ch of text) cps.push(ch.codePointAt(0)!);
  return cps;
}

/** Display text; lone surrogates become U+FFFD, controls stay raw. */
export function cpsToText(cps: number[]): string {
  return cps
    .map((cp) =>
      cp >= 0xd800 && cp <= 0xdfff ? '\uFFFD' : String.fromCodePoint(cp),
    )
    .join('');
}

/** Visible form: controls shown as [NUL]/[ESC] style tags. */
export function cpsToVisible(cps: number[]): string {
  return cps
    .map((cp) => {
      if (cp === 0x0a) return '\n';
      if (cp === 0x09) return '\t';
      if (cp < 0x20 || cp === 0x7f || (cp >= 0x80 && cp <= 0x9f)) {
        return `[U+${cp.toString(16).toUpperCase().padStart(4, '0')}]`;
      }
      if (cp >= 0xd800 && cp <= 0xdfff) return '\uFFFD';
      return String.fromCodePoint(cp);
    })
    .join('');
}

export function bytesToHex(bytes: number[]): string {
  return bytes.map((b) => b.toString(16).toUpperCase().padStart(2, '0')).join(' ');
}

// ------------------------------------------------------------ aux tables

export type AuxTables = Record<string, CompiledTable>;

export function compileAux(raw: Record<string, TableData>): AuxTables {
  const out: AuxTables = {};
  for (const [k, v] of Object.entries(raw)) out[k] = compileTable(v);
  return out;
}

/** Chunked aux compilation: progress counts sub-tables, yields inside each. */
export async function compileAuxChunked(
  raw: Record<string, TableData>,
  opts: LoadOptions = {},
): Promise<AuxTables> {
  const entries = Object.entries(raw);
  const out: AuxTables = {};
  for (let i = 0; i < entries.length; i++) {
    throwIfAborted(opts.signal);
    opts.onProgress?.({
      phase: 'compile', label: opts.label ?? '',
      done: i, total: entries.length, unit: 'count',
    });
    out[entries[i][0]] = await compileTableChunked(entries[i][1], { signal: opts.signal });
  }
  opts.onProgress?.({
    phase: 'compile', label: opts.label ?? '',
    done: entries.length, total: entries.length, unit: 'count',
  });
  return out;
}

// ------------------------------------------------------------ UTF drivers

function encodeUtf8Cp(cp: number): number[] | null {
  if (cp < 0 || cp > 0x10ffff || (cp >= 0xd800 && cp <= 0xdfff)) return null;
  if (cp < 0x80) return [cp];
  if (cp < 0x800) return [0xc0 | (cp >> 6), 0x80 | (cp & 0x3f)];
  if (cp < 0x10000)
    return [0xe0 | (cp >> 12), 0x80 | ((cp >> 6) & 0x3f), 0x80 | (cp & 0x3f)];
  return [
    0xf0 | (cp >> 18),
    0x80 | ((cp >> 12) & 0x3f),
    0x80 | ((cp >> 6) & 0x3f),
    0x80 | (cp & 0x3f),
  ];
}

function encodeUtf8LikeCp(cp: number, kind: 'cesu8' | 'mutf8'): number[] | null {
  if (cp < 0 || cp > 0x10ffff) return null;
  if (kind === 'mutf8' && cp === 0) return [0xc0, 0x80];
  const units =
    cp >= 0x10000
      ? [0xd800 + ((cp - 0x10000) >> 10), 0xdc00 + ((cp - 0x10000) & 0x3ff)]
      : [cp];
  const out: number[] = [];
  for (const u of units) {
    if (u < 0x80) out.push(u);
    else if (u < 0x800) out.push(0xc0 | (u >> 6), 0x80 | (u & 0x3f));
    else out.push(0xe0 | (u >> 12), 0x80 | ((u >> 6) & 0x3f), 0x80 | (u & 0x3f));
  }
  return out;
}

/** Strict UTF-8-family decode; kind selects surrogate/overlong rules. */
function decodeUtf8Like(bytes: number[], kind: 'utf8' | 'cesu8' | 'mutf8'): DecodeResult {
  const cps: number[] = [];
  let errors = 0;
  let i = 0;
  const cont = (b: number) => b >= 0x80 && b <= 0xbf;
  while (i < bytes.length) {
    const b0 = bytes[i];
    if (b0 < 0x80) {
      if (kind === 'mutf8' && b0 === 0) {
        cps.push(0xfffd);
        errors++;
      } else cps.push(b0);
      i++;
      continue;
    }
    let len = 0;
    let cp = 0;
    let min = 0;
    if (b0 >= 0xc0 && b0 <= 0xdf) {
      len = 2;
      cp = b0 & 0x1f;
      min = 0x80;
    } else if (b0 >= 0xe0 && b0 <= 0xef) {
      len = 3;
      cp = b0 & 0x0f;
      min = 0x800;
    } else if (kind === 'utf8' && b0 >= 0xf0 && b0 <= 0xf4) {
      len = 4;
      cp = b0 & 0x07;
      min = 0x10000;
    }
    if (
      len === 0 ||
      i + len > bytes.length ||
      !bytes.slice(i + 1, i + len).every(cont)
    ) {
      cps.push(0xfffd);
      errors++;
      i++;
      continue;
    }
    for (let k = 1; k < len; k++) cp = (cp << 6) | (bytes[i + k] & 0x3f);
    const overlong = cp < min;
    const mutfNul = kind === 'mutf8' && b0 === 0xc0 && bytes[i + 1] === 0x80;
    const surrogate = cp >= 0xd800 && cp <= 0xdfff;
    if ((overlong && !mutfNul) || cp > 0x10ffff || (kind === 'utf8' && surrogate)) {
      cps.push(0xfffd);
      errors++;
      i++;
      continue;
    }
    cps.push(cp);
    i += len;
  }
  return { cps: combineSurrogates(cps), errors };
}

export function combineSurrogates(cps: number[]): number[] {
  const out: number[] = [];
  for (let i = 0; i < cps.length; i++) {
    const cp = cps[i];
    if (
      cp >= 0xd800 &&
      cp <= 0xdbff &&
      i + 1 < cps.length &&
      cps[i + 1] >= 0xdc00 &&
      cps[i + 1] <= 0xdfff
    ) {
      out.push(0x10000 + ((cp - 0xd800) << 10) + (cps[i + 1] - 0xdc00));
      i++;
    } else out.push(cp);
  }
  return out;
}

function encodeWide(cps: number[], unit: 2 | 4, le: boolean): EncodeResult {
  const bytes: number[] = [];
  const unmapped: number[] = [];
  const pushUnit = (v: number, n: number) => {
    for (let k = 0; k < n; k++) {
      const shift = le ? k * 8 : (n - 1 - k) * 8;
      bytes.push((v >> shift) & 0xff);
    }
  };
  for (const cp of cps) {
    if (cp < 0 || cp > 0x10ffff) {
      unmapped.push(cp);
      bytes.push(0x3f);
      continue;
    }
    if (unit === 4) pushUnit(cp, 4);
    else if (cp >= 0x10000) {
      pushUnit(0xd800 + ((cp - 0x10000) >> 10), 2);
      pushUnit(0xdc00 + ((cp - 0x10000) & 0x3ff), 2);
    } else pushUnit(cp, 2);
  }
  return { bytes, unmapped };
}

function decodeWide(bytes: number[], unit: 2 | 4, le: boolean): DecodeResult {
  const cps: number[] = [];
  let errors = 0;
  let i = 0;
  while (i + unit <= bytes.length) {
    let v = 0;
    for (let k = 0; k < unit; k++) {
      const b = le ? bytes[i + unit - 1 - k] : bytes[i + k];
      v = v * 256 + b;
    }
    if (v > 0x10ffff) {
      cps.push(0xfffd);
      errors++;
    } else cps.push(v);
    i += unit;
  }
  if (i < bytes.length) {
    cps.push(0xfffd);
    errors++;
  }
  return { cps: unit === 2 ? combineSurrogates(cps) : cps, errors };
}

// ------------------------------------------------------------ UTF-7 / HZ

const B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
const B64_IMAP = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+,';

function encodeUtf7(cps: number[], imap: boolean): EncodeResult {
  const trigger = imap ? 0x26 : 0x2b; // & or +
  const alphabet = imap ? B64_IMAP : B64;
  const isDirect = (cp: number) =>
    imap
      ? cp >= 0x20 && cp <= 0x7e && cp !== trigger
      : cp === 0x09 || cp === 0x0a || cp === 0x0d ||
        (cp >= 0x20 && cp <= 0x7d && cp !== 0x5c && cp !== trigger);
  const bytes: number[] = [];
  const unmapped: number[] = [];
  let i = 0;
  while (i < cps.length) {
    const cp = cps[i];
    if (cp === trigger) {
      bytes.push(trigger, 0x2d);
      i++;
      continue;
    }
    if (isDirect(cp)) {
      bytes.push(cp);
      i++;
      continue;
    }
    // Shifted run: UTF-16BE units, base64, '-' terminator.
    const units: number[] = [];
    while (i < cps.length && !isDirect(cps[i]) && cps[i] !== trigger) {
      const c = cps[i];
      if (c > 0x10ffff) {
        unmapped.push(c);
        i++;
        continue;
      }
      if (c >= 0x10000) {
        units.push(0xd800 + ((c - 0x10000) >> 10), 0xdc00 + ((c - 0x10000) & 0x3ff));
      } else units.push(c);
      i++;
    }
    const raw: number[] = [];
    for (const u of units) raw.push(u >> 8, u & 0xff);
    bytes.push(trigger);
    for (let k = 0; k < raw.length; k += 3) {
      const chunk = raw.slice(k, k + 3);
      const v =
        (chunk[0] << 16) | ((chunk[1] ?? 0) << 8) | (chunk[2] ?? 0);
      bytes.push(alphabet.charCodeAt((v >> 18) & 63));
      bytes.push(alphabet.charCodeAt((v >> 12) & 63));
      if (chunk.length > 1) bytes.push(alphabet.charCodeAt((v >> 6) & 63));
      if (chunk.length > 2) bytes.push(alphabet.charCodeAt(v & 63));
    }
    bytes.push(0x2d);
  }
  return { bytes, unmapped };
}

function decodeUtf7(bytes: number[], imap: boolean): DecodeResult {
  const trigger = imap ? 0x26 : 0x2b;
  const alphabet = imap ? B64_IMAP : B64;
  const cps: number[] = [];
  let errors = 0;
  let i = 0;
  while (i < bytes.length) {
    const b = bytes[i];
    if (b !== trigger) {
      if (b < 0x80) cps.push(b);
      else {
        cps.push(0xfffd);
        errors++;
      }
      i++;
      continue;
    }
    if (bytes[i + 1] === 0x2d) {
      cps.push(trigger);
      i += 2;
      continue;
    }
    let j = i + 1;
    const vals: number[] = [];
    while (j < bytes.length) {
      const v = alphabet.indexOf(String.fromCharCode(bytes[j]));
      if (v < 0) break;
      vals.push(v);
      j++;
    }
    if (vals.length === 0) {
      cps.push(0xfffd);
      errors++;
      i++;
      continue;
    }
    const raw: number[] = [];
    let acc = 0;
    let bits = 0;
    for (const v of vals) {
      acc = (acc << 6) | v;
      bits += 6;
      if (bits >= 8) {
        bits -= 8;
        raw.push((acc >> bits) & 0xff);
      }
    }
    if (raw.length % 2 === 1) raw.pop();
    for (let k = 0; k < raw.length; k += 2) cps.push((raw[k] << 8) | raw[k + 1]);
    i = bytes[j] === 0x2d ? j + 1 : j;
  }
  return { cps: combineSurrogates(cps), errors };
}

function encodeHz(cps: number[], aux: AuxTables): EncodeResult {
  const gb = aux['gb2312'];
  const bytes: number[] = [];
  const unmapped: number[] = [];
  let inGb = false;
  const exit = () => {
    if (inGb) {
      bytes.push(0x7e, 0x7d);
      inGb = false;
    }
  };
  for (const cp of cps) {
    if (cp < 0x80) {
      exit();
      if (cp === 0x7e) bytes.push(0x7e, 0x7e);
      else bytes.push(cp);
      continue;
    }
    const hit = gb?.encodeMap.get(cpsKey([cp]));
    if (!hit) {
      exit();
      unmapped.push(cp);
      bytes.push(0x3f);
      continue;
    }
    if (!inGb) {
      bytes.push(0x7e, 0x7b);
      inGb = true;
    }
    bytes.push(hit[0] & 0x7f, hit[1] & 0x7f);
  }
  exit();
  return { bytes, unmapped };
}

function decodeHz(bytes: number[], aux: AuxTables): DecodeResult {
  const gb = aux['gb2312'];
  const cps: number[] = [];
  let errors = 0;
  let inGb = false;
  let i = 0;
  while (i < bytes.length) {
    const b = bytes[i];
    if (b === 0x7e) {
      const n = bytes[i + 1];
      if (n === 0x7b) {
        inGb = true;
        i += 2;
      } else if (n === 0x7d) {
        inGb = false;
        i += 2;
      } else if (n === 0x7e) {
        cps.push(0x7e);
        i += 2;
      } else if (n === 0x0a) {
        i += 2; // line continuation
      } else {
        cps.push(0xfffd);
        errors++;
        i++;
      }
      continue;
    }
    if (inGb) {
      const hit =
        i + 1 < bytes.length
          ? gb?.decodeMap.get(bytesKey([bytes[i], bytes[i + 1]]))
          : undefined;
      if (hit) {
        cps.push(...hit);
        i += 2;
      } else {
        cps.push(0xfffd);
        errors++;
        i++;
      }
    } else if (b < 0x80) {
      cps.push(b);
      i++;
    } else {
      cps.push(0xfffd);
      errors++;
      i++;
    }
  }
  return { cps, errors };
}

// ------------------------------------------------------------ ISO-2022

interface Iso2022Set {
  name: string; // aux table key, or 'ascii' / 'jisx0201-romaji'
  escape: number[]; // designation sequence (empty for SO/SI sets)
  pair: boolean; // 2-byte ku/ten set
}

const ESC = 0x1b;
const ISO2022_SETS: Record<string, Iso2022Set> = {
  ascii: { name: 'ascii', escape: [ESC, 0x28, 0x42], pair: false },
  romaji: { name: 'jisx0201-romaji', escape: [ESC, 0x28, 0x4a], pair: false },
  katakana: { name: 'jis0201_katakana', escape: [ESC, 0x28, 0x49], pair: false },
  jis0208_1978: { name: 'jis0208', escape: [ESC, 0x24, 0x40], pair: true },
  jis0208: { name: 'jis0208', escape: [ESC, 0x24, 0x42], pair: true },
  jis0212: { name: 'jis0212', escape: [ESC, 0x24, 0x28, 0x44], pair: true },
  jis0213_1: { name: 'jis0213_1', escape: [ESC, 0x24, 0x28, 0x4f], pair: true },
  jis0213_1_2004: { name: 'jis0213_1', escape: [ESC, 0x24, 0x28, 0x51], pair: true },
  jis0213_2: { name: 'jis0213_2', escape: [ESC, 0x24, 0x28, 0x50], pair: true },
  gb2312: { name: 'gb2312', escape: [ESC, 0x24, 0x41], pair: true },
  ksc5601: { name: 'ksc5601', escape: [ESC, 0x24, 0x28, 0x43], pair: true },
};

/** Encode-side set priority per driver (ASCII is always first). */
const ISO2022_ENCODE_SETS: Record<string, string[]> = {
  'ISO-2022-JP': ['romaji', 'jis0208'],
  'ISO-2022-JP-1': ['romaji', 'jis0208', 'jis0212'],
  'ISO-2022-JP-2': ['romaji', 'jis0208', 'jis0212', 'gb2312', 'ksc5601'],
  'ISO-2022-JP-3': ['romaji', 'jis0208', 'jis0213_1', 'jis0213_2'],
  'ISO-2022-JP-2004': ['romaji', 'jis0208', 'jis0213_1_2004', 'jis0213_2'],
  CP50220: ['jis0208'],
  CP50221: ['katakana', 'jis0208'],
  CP50222: ['jis0208'], // katakana via SO/SI, handled specially
  'ISO-2022-KR': [], // KSC5601 via SO/SI after ESC $ ) C, special
  'ISO-2022-CN': [], // GB/CNS via SO/SI + SS2, special
};

const HALFWIDTH_TO_FULL: Record<number, number> = (() => {
  const hw = '｡｢｣､･ｦｧｨｩｪｫｬｭｮｯｰｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝﾞﾟ';
  const fw = '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン゛゜';
  const out: Record<number, number> = {};
  [...hw].forEach((ch, i) => {
    out[ch.codePointAt(0)!] = [...fw][i].codePointAt(0)!;
  });
  return out;
})();

function encodeIso2022(
  driver: string,
  cpsIn: number[],
  aux: AuxTables,
): EncodeResult {
  const bytes: number[] = [];
  const unmapped: number[] = [];
  let cps = cpsIn;
  if (driver === 'CP50220') {
    // Halfwidth katakana are sent as JIS X 0208 fullwidth (lossy).
    cps = cps.map((cp) => HALFWIDTH_TO_FULL[cp] ?? cp);
  }
  const setNames = ISO2022_ENCODE_SETS[driver] ?? [];
  let state = 'ascii';
  const toAscii = () => {
    if (state === 'so') bytes.push(0x0f);
    else if (state !== 'ascii') bytes.push(...ISO2022_SETS.ascii.escape);
    state = 'ascii';
  };

  if (driver === 'ISO-2022-KR' || driver === 'ISO-2022-CN') {
    // Designate G1 (and G2 for CN plane 2) once, then SO/SI shifts.
    const g1 =
      driver === 'ISO-2022-KR'
        ? { table: 'ksc5601', designate: [ESC, 0x24, 0x29, 0x43] }
        : { table: 'gb2312', designate: [ESC, 0x24, 0x29, 0x41] };
    let designated = false;
    let cnPlane: 'gb2312' | 'cns11643_1' | null = null;
    for (const cp of cps) {
      if (cp < 0x80) {
        toAscii();
        bytes.push(cp);
        continue;
      }
      // CN: try GB2312, then CNS11643 plane 1 (G1), then plane 2 (SS2).
      const candidates =
        driver === 'ISO-2022-KR'
          ? [{ table: 'ksc5601', designate: g1.designate, ss2: false }]
          : [
              { table: 'gb2312', designate: [ESC, 0x24, 0x29, 0x41], ss2: false },
              { table: 'cns11643_1', designate: [ESC, 0x24, 0x29, 0x47], ss2: false },
              { table: 'cns11643_2', designate: [ESC, 0x24, 0x2a, 0x48], ss2: true },
            ];
      let done = false;
      for (const cand of candidates) {
        const hit = aux[cand.table]?.encodeMap.get(cpsKey([cp]));
        if (!hit) continue;
        if (cand.ss2) {
          toAscii();
          bytes.push(...cand.designate, ESC, 0x4e, hit[0], hit[1]);
        } else {
          if (driver === 'ISO-2022-CN' && cnPlane !== cand.table) {
            toAscii();
            bytes.push(...cand.designate);
            cnPlane = cand.table as 'gb2312' | 'cns11643_1';
            designated = true;
          } else if (!designated) {
            bytes.push(...cand.designate);
            designated = true;
          }
          if (state !== 'so') {
            bytes.push(0x0e);
            state = 'so';
          }
          bytes.push(hit[0], hit[1]);
        }
        done = true;
        break;
      }
      if (!done) {
        toAscii();
        unmapped.push(cp);
        bytes.push(0x3f);
      }
    }
    toAscii();
    return { bytes, unmapped };
  }

  for (const cp of cps) {
    if (driver === 'CP50222' && cp >= 0xff61 && cp <= 0xff9f) {
      if (state !== 'so') {
        toAscii();
        bytes.push(0x0e);
        state = 'so';
      }
      bytes.push(cp - 0xff61 + 0x21);
      continue;
    }
    if (cp < 0x80 && !(driver.startsWith('ISO-2022-JP') && (cp === 0x5c || cp === 0x7e))) {
      toAscii();
      bytes.push(cp);
      continue;
    }
    let done = false;
    for (const setName of setNames) {
      const set = ISO2022_SETS[setName];
      let hit: number[] | undefined;
      if (set.name === 'jisx0201-romaji') {
        if (cp === 0x00a5) hit = [0x5c];
        else if (cp === 0x203e) hit = [0x7e];
        else if (cp < 0x80) hit = [cp];
      } else {
        hit = aux[set.name]?.encodeMap.get(cpsKey([cp]));
      }
      if (!hit) continue;
      if (state !== setName) {
        toAscii();
        bytes.push(...set.escape);
        state = setName;
      }
      bytes.push(...hit);
      done = true;
      break;
    }
    if (!done) {
      toAscii();
      unmapped.push(cp);
      bytes.push(0x3f);
    }
  }
  toAscii();
  return { bytes, unmapped };
}

function decodeIso2022(
  driver: string,
  bytes: number[],
  aux: AuxTables,
): DecodeResult {
  const cps: number[] = [];
  let errors = 0;
  // Current G0 set name ('ascii' default) and G1/G2 designations.
  let g0 = 'ascii';
  let g1: string | null = driver === 'ISO-2022-KR' ? 'ksc5601' : null;
  let g2: string | null = null;
  let so = false; // G1 invoked via SO
  let i = 0;

  const pairDecode = (tableName: string, b1: number, b2: number) =>
    aux[tableName]?.decodeMap.get(bytesKey([b1, b2]));

  while (i < bytes.length) {
    const b = bytes[i];
    if (b === ESC) {
      const rest = bytes.slice(i, i + 4);
      const seq = (arr: number[]) => arr.every((v, k) => rest[k] === v);
      let consumed = 0;
      if (seq([ESC, 0x28, 0x42])) { g0 = 'ascii'; consumed = 3; }
      else if (seq([ESC, 0x28, 0x4a])) { g0 = 'romaji'; consumed = 3; }
      else if (seq([ESC, 0x28, 0x49])) { g0 = 'katakana'; consumed = 3; }
      else if (seq([ESC, 0x24, 0x40])) { g0 = 'jis0208'; consumed = 3; }
      else if (seq([ESC, 0x24, 0x42])) { g0 = 'jis0208'; consumed = 3; }
      else if (seq([ESC, 0x24, 0x41])) { g0 = 'gb2312'; consumed = 3; }
      else if (seq([ESC, 0x24, 0x28, 0x44])) { g0 = 'jis0212'; consumed = 4; }
      else if (seq([ESC, 0x24, 0x28, 0x43])) { g0 = 'ksc5601'; consumed = 4; }
      else if (seq([ESC, 0x24, 0x28, 0x4f]) || seq([ESC, 0x24, 0x28, 0x51])) {
        g0 = 'jis0213_1'; consumed = 4;
      } else if (seq([ESC, 0x24, 0x28, 0x50])) { g0 = 'jis0213_2'; consumed = 4; }
      else if (seq([ESC, 0x24, 0x29, 0x43])) { g1 = 'ksc5601'; consumed = 4; }
      else if (seq([ESC, 0x24, 0x29, 0x41])) { g1 = 'gb2312'; consumed = 4; }
      else if (seq([ESC, 0x24, 0x29, 0x47])) { g1 = 'cns11643_1'; consumed = 4; }
      else if (seq([ESC, 0x24, 0x2a, 0x48])) { g2 = 'cns11643_2'; consumed = 4; }
      else if (seq([ESC, 0x2e, 0x41])) { g2 = 'iso8859_1_gl'; consumed = 3; }
      else if (seq([ESC, 0x2e, 0x46])) { g2 = 'iso8859_7_gl'; consumed = 3; }
      else if (seq([ESC, 0x4e])) {
        // SS2: one G2 character follows.
        if (g2 && i + 2 < bytes.length + 1 && bytes[i + 2] !== undefined) {
          const tbl = aux[g2];
          if (tbl && tbl.maxLen === 2) {
            const hit = pairDecode(g2, bytes[i + 2], bytes[i + 3] ?? 0);
            if (hit) { cps.push(...hit); consumed = 4; }
          } else if (tbl) {
            const hit = tbl.decodeMap.get(bytesKey([bytes[i + 2]]));
            if (hit) { cps.push(...hit); consumed = 3; }
          }
        }
        if (!consumed) { cps.push(0xfffd); errors++; consumed = 2; }
      }
      if (consumed === 0) {
        cps.push(0xfffd);
        errors++;
        consumed = 1;
      }
      i += consumed;
      continue;
    }
    if (b === 0x0e) { so = true; i++; continue; }
    if (b === 0x0f) { so = false; i++; continue; }

    const active = so && g1 ? g1 : g0;
    if (so && driver === 'CP50222' && !g1) {
      const hit = aux['jis0201_katakana']?.decodeMap.get(bytesKey([b]));
      if (hit) cps.push(...hit);
      else if (b < 0x80) cps.push(b);
      else { cps.push(0xfffd); errors++; }
      i++;
    } else if (active === 'ascii') {
      if (b < 0x80) cps.push(b);
      else { cps.push(0xfffd); errors++; }
      i++;
    } else if (active === 'romaji') {
      if (b === 0x5c) cps.push(0x00a5);
      else if (b === 0x7e) cps.push(0x203e);
      else if (b < 0x80) cps.push(b);
      else { cps.push(0xfffd); errors++; }
      i++;
    } else if (active === 'katakana' || (so && driver === 'CP50222')) {
      const hit = aux['jis0201_katakana']?.decodeMap.get(bytesKey([b]));
      if (hit) cps.push(...hit);
      else if (b < 0x80) cps.push(b);
      else { cps.push(0xfffd); errors++; }
      i++;
    } else {
      // 2-byte ku/ten set.  Control bytes pass through as themselves.
      if (b < 0x21 || b > 0x7e) {
        if (b < 0x80) cps.push(b);
        else { cps.push(0xfffd); errors++; }
        i++;
        continue;
      }
      const hit =
        i + 1 < bytes.length ? pairDecode(active, b, bytes[i + 1]) : undefined;
      if (hit) {
        cps.push(...hit);
        i += 2;
      } else {
        cps.push(0xfffd);
        errors++;
        i++;
      }
    }
  }
  return { cps, errors };
}

// ------------------------------------------------------------ dispatch

export const STATEFUL_DRIVERS = new Set([
  'HZ',
  'ISO-2022-JP', 'ISO-2022-JP-1', 'ISO-2022-JP-2', 'ISO-2022-JP-3',
  'ISO-2022-JP-2004', 'CP50220', 'CP50221', 'CP50222',
  'ISO-2022-KR', 'ISO-2022-CN',
]);

export function encodeWithDriver(
  driver: string,
  cps: number[],
  aux: AuxTables | null,
): EncodeResult {
  switch (driver) {
    case 'UTF-8':
    case 'CESU-8':
    case 'MUTF-8': {
      const bytes: number[] = [];
      const unmapped: number[] = [];
      for (const cp of cps) {
        const hit =
          driver === 'UTF-8'
            ? encodeUtf8Cp(cp)
            : encodeUtf8LikeCp(cp, driver === 'CESU-8' ? 'cesu8' : 'mutf8');
        if (hit) bytes.push(...hit);
        else {
          unmapped.push(cp);
          bytes.push(0x3f);
        }
      }
      return { bytes, unmapped };
    }
    case 'UTF-16LE': return encodeWide(cps, 2, true);
    case 'UTF-16BE': return encodeWide(cps, 2, false);
    case 'UTF-32LE': return encodeWide(cps, 4, true);
    case 'UTF-32BE': return encodeWide(cps, 4, false);
    case 'UTF-7': return encodeUtf7(cps, false);
    case 'UTF-7-IMAP': return encodeUtf7(cps, true);
    case 'HZ': return encodeHz(cps, aux ?? {});
    default:
      if (STATEFUL_DRIVERS.has(driver)) return encodeIso2022(driver, cps, aux ?? {});
      throw new Error(`unknown driver: ${driver}`);
  }
}

export function decodeWithDriver(
  driver: string,
  bytes: number[],
  aux: AuxTables | null,
): DecodeResult {
  switch (driver) {
    case 'UTF-8': return decodeUtf8Like(bytes, 'utf8');
    case 'CESU-8': return decodeUtf8Like(bytes, 'cesu8');
    case 'MUTF-8': return decodeUtf8Like(bytes, 'mutf8');
    case 'UTF-16LE': return decodeWide(bytes, 2, true);
    case 'UTF-16BE': return decodeWide(bytes, 2, false);
    case 'UTF-32LE': return decodeWide(bytes, 4, true);
    case 'UTF-32BE': return decodeWide(bytes, 4, false);
    case 'UTF-7': return decodeUtf7(bytes, false);
    case 'UTF-7-IMAP': return decodeUtf7(bytes, true);
    case 'HZ': return decodeHz(bytes, aux ?? {});
    default:
      if (STATEFUL_DRIVERS.has(driver)) return decodeIso2022(driver, bytes, aux ?? {});
      throw new Error(`unknown driver: ${driver}`);
  }
}

export interface ResolvedCharset {
  entry: ConverterEntry;
  table: CompiledTable | null; // null for driver entries
}

export function encodeCharset(
  rc: ResolvedCharset,
  cps: number[],
  aux: AuxTables | null,
): EncodeResult {
  if (rc.entry.driver) return encodeWithDriver(rc.entry.driver, cps, aux);
  if (!rc.table) throw new Error(`table not loaded: ${rc.entry.id}`);
  return encodeWithTable(cps, rc.table);
}

export function decodeCharset(
  rc: ResolvedCharset,
  bytes: number[],
  aux: AuxTables | null,
): DecodeResult {
  if (rc.entry.driver) return decodeWithDriver(rc.entry.driver, bytes, aux);
  if (!rc.table) throw new Error(`table not loaded: ${rc.entry.id}`);
  return decodeWithTable(bytes, rc.table);
}

export interface ConversionResult {
  inputCps: number[];
  originalBytes: number[];
  unmappedInput: number[];
  mojibakeCps: number[];
  decodeErrors: number;
  resavedBytes: number[];
  unmappedResave: number[];
  recoveredCps: number[];
  recoverErrors: number;
  bytesEqual: boolean;
  recoveredEqual: boolean;
  firstDiff: number; // byte index, -1 when equal
}

/** A encode -> B decode -> B encode -> A decode. */
export function runConversion(
  text: string,
  a: ResolvedCharset,
  b: ResolvedCharset,
  aux: AuxTables | null,
): ConversionResult {
  const inputCps = textToCps(text);
  const encA = encodeCharset(a, inputCps, aux);
  const decB = decodeCharset(b, encA.bytes, aux);
  const encB = encodeCharset(b, decB.cps, aux);
  const decA = decodeCharset(a, encB.bytes, aux);
  let firstDiff = -1;
  const n = Math.max(encA.bytes.length, encB.bytes.length);
  for (let i = 0; i < n; i++) {
    if (encA.bytes[i] !== encB.bytes[i]) {
      firstDiff = i;
      break;
    }
  }
  return {
    inputCps,
    originalBytes: encA.bytes,
    unmappedInput: encA.unmapped,
    mojibakeCps: decB.cps,
    decodeErrors: decB.errors,
    resavedBytes: encB.bytes,
    unmappedResave: encB.unmapped,
    recoveredCps: decA.cps,
    recoverErrors: decA.errors,
    bytesEqual: firstDiff === -1,
    recoveredEqual:
      decA.cps.length === inputCps.length &&
      decA.cps.every((cp, i) => cp === inputCps[i]),
    firstDiff,
  };
}

// ------------------------------------------------------------ URL state

export interface ConverterState {
  text: string;
  aId: string;
  bId: string;
}

export function parseConverterQuery(search: string): Partial<ConverterState> {
  const params = new URLSearchParams(search.startsWith('?') ? search.slice(1) : search);
  const out: Partial<ConverterState> = {};
  const text = params.get('text');
  const a = params.get('a');
  const b = params.get('b');
  if (text !== null) out.text = text;
  if (a) out.aId = a;
  if (b) out.bId = b;
  return out;
}

export function buildConverterQuery(state: ConverterState): string {
  const params = new URLSearchParams();
  params.set('tab', 'converter');
  params.set('text', state.text);
  params.set('a', state.aId);
  params.set('b', state.bId);
  return `?${params.toString()}`;
}

// ------------------------------------------------------------ table loading
//
// One loader shared by the Generator and Converter tabs (previously each
// view carried its own copy). Downloads stream in chunks so progress is
// real (bytes read), gzip tables report expansion progress against the
// known raw size, and JSON parsing / table compilation yield to the
// browser. Every step honors an AbortSignal from a cancel button.

/**
 * Fetch JSON (optionally gzipped) with byte-level progress.
 * `expectedBytes` is the decompressed size when known (entry.raw_bytes),
 * which makes gzip expansion show a percentage; `expectedCompressedBytes`
 * (entry.bytes) does the same for the download itself.
 *
 * Some servers (Vite dev) send .gz files with `Content-Encoding: gzip`,
 * so the browser has already decompressed the body; others (GitHub
 * Pages) serve the raw gzip bytes. Sniff the gzip magic instead of
 * trusting the URL suffix, so both work.
 */
export async function fetchJsonWithProgress(
  url: string,
  opts: LoadOptions & { expectedBytes?: number; expectedCompressedBytes?: number } = {},
): Promise<unknown> {
  const label = opts.label ?? url;
  throwIfAborted(opts.signal);
  opts.onProgress?.({ phase: 'download', label, done: 0, total: null, unit: 'bytes' });
  const res = await fetch(url, { signal: opts.signal });
  if (!res.ok) throw new Error(`${url} HTTP ${res.status}`);
  if (!res.body) {
    const data: unknown = await res.json();
    throwIfAborted(opts.signal);
    return data;
  }
  const contentLength = Number(res.headers.get('content-length')) || null;
  // Download progress is always shown at wire (transfer) scale so users
  // can see the actual traffic: raw .gz bodies are counted directly,
  // while under Content-Encoding the browser hands us decompressed
  // bytes, so wire progress is estimated from the decompressed
  // fraction (done stays 0 = "about <total>" when the raw size is not
  // known). The decompressed scale only appears in the expand phase,
  // which is local work, not traffic.
  const encoding = res.headers.get('content-encoding')?.toLowerCase();
  const wireCompressed = !!encoding && encoding !== 'identity';
  const wireTotal = contentLength ?? opts.expectedCompressedBytes ?? null;
  const downloadTotal = wireCompressed
    ? wireTotal
    : (opts.expectedCompressedBytes ?? contentLength);
  const reader = res.body.getReader();
  const chunks: Uint8Array[] = [];
  let downloaded = 0;
  try {
    for (;;) {
      throwIfAborted(opts.signal);
      const { done: eof, value } = await reader.read();
      if (eof) break;
      if (value) {
        downloaded += value.byteLength;
        chunks.push(value);
        if (wireCompressed) {
          const est = wireTotal && opts.expectedBytes
            ? Math.min(wireTotal, (wireTotal * downloaded) / opts.expectedBytes)
            : 0;
          opts.onProgress?.({
            phase: 'download', label, done: est, total: wireTotal,
            unit: 'bytes', approx: true,
          });
        } else {
          opts.onProgress?.({
            phase: 'download', label,
            done: downloadTotal ? Math.min(downloaded, downloadTotal) : downloaded,
            total: downloadTotal, unit: 'bytes',
          });
        }
      }
    }
  } catch (err) {
    await reader.cancel().catch(() => undefined);
    throw err;
  }
  const isGzip = chunks.length > 0 && chunks[0].length >= 2
    && chunks[0][0] === 0x1f && chunks[0][1] === 0x8b;
  let text: string;
  if (isGzip) {
    if (typeof DecompressionStream === 'undefined') {
      throw new Error('このブラウザは gzip 展開 (DecompressionStream) に対応していません');
    }
    const blob = new Blob(chunks as BlobPart[]);
    const expandReader = blob.stream()
      .pipeThrough(new DecompressionStream('gzip')).getReader();
    const decoder = new TextDecoder();
    const parts: string[] = [];
    let expanded = 0;
    try {
      for (;;) {
        throwIfAborted(opts.signal);
        const { done: eof, value } = await expandReader.read();
        if (eof) break;
        if (value) {
          expanded += value.byteLength;
          parts.push(decoder.decode(value, { stream: true }));
          opts.onProgress?.({
            phase: 'expand', label,
            done: opts.expectedBytes ? Math.min(expanded, opts.expectedBytes) : expanded,
            total: opts.expectedBytes ?? null, unit: 'bytes',
          });
        }
      }
    } catch (err) {
      await expandReader.cancel().catch(() => undefined);
      throw err;
    }
    parts.push(decoder.decode());
    text = parts.join('');
  } else {
    if (wireCompressed) {
      // The browser expanded while downloading; report the expanded
      // size once, as its own phase, separate from the transfer size.
      opts.onProgress?.({
        phase: 'expand', label, done: downloaded, total: downloaded, unit: 'bytes',
      });
      await yieldToBrowser();
    }
    const decoder = new TextDecoder();
    text = chunks.map((c) => decoder.decode(c, { stream: true })).join('')
      + decoder.decode();
  }
  throwIfAborted(opts.signal);
  // No byte counts here: the expanded size was already shown in the
  // expand phase, and repeating it next to "parsing" reads as traffic.
  opts.onProgress?.({
    phase: 'parse', label, done: 0, total: null, unit: 'bytes',
  });
  // Let the "parsing" progress paint before JSON.parse blocks briefly.
  await yieldToBrowser();
  throwIfAborted(opts.signal);
  return JSON.parse(text) as unknown;
}

/** Reject the caller's wait on abort without cancelling a shared load. */
function withAbort<T>(promise: Promise<T>, signal?: AbortSignal): Promise<T> {
  if (!signal) return promise;
  throwIfAborted(signal);
  return Promise.race([
    promise,
    new Promise<T>((_resolve, reject) => {
      signal.addEventListener('abort', () => reject(
        signal.reason instanceof Error
          ? signal.reason
          : new DOMException('Aborted', 'AbortError'),
      ), { once: true });
    }),
  ]);
}

let indexCache: Promise<ConverterIndex> | null = null;
export function loadConverterIndex(opts: LoadOptions = {}): Promise<ConverterIndex> {
  if (!indexCache) {
    const p = fetchJsonWithProgress('./converter/index.json', {
      ...opts,
      label: opts.label ?? '変換表の一覧',
    }).then((raw) => raw as ConverterIndex);
    indexCache = p;
    // A failed/cancelled load must not poison the cache; retry re-fetches.
    p.catch(() => { if (indexCache === p) indexCache = null; });
    return p;
  }
  opts.onProgress?.({ phase: 'download', label: opts.label ?? '変換表の一覧', done: 0, total: null, unit: 'bytes' });
  return withAbort(indexCache, opts.signal);
}

const tableCache = new Map<string, Promise<CompiledTable>>();
export function loadConverterTable(
  entry: ConverterEntry,
  opts: LoadOptions = {},
): Promise<CompiledTable> {
  const label = opts.label ?? entry.name;
  let p = tableCache.get(entry.id);
  if (!p) {
    p = (async () => {
      const raw = await fetchJsonWithProgress(`./converter/${entry.file}`, {
        signal: opts.signal,
        onProgress: opts.onProgress,
        label,
        expectedBytes: entry.raw_bytes,
        expectedCompressedBytes: entry.bytes,
      });
      return compileTableChunked(raw as TableData, {
        signal: opts.signal,
        onProgress: opts.onProgress,
        label,
      });
    })();
    tableCache.set(entry.id, p);
    p.catch(() => { if (tableCache.get(entry.id) === p) tableCache.delete(entry.id); });
    return p;
  }
  opts.onProgress?.({ phase: 'download', label, done: 0, total: null, unit: 'bytes' });
  return withAbort(p, opts.signal);
}

let auxCache: Promise<AuxTables> | null = null;
export function loadConverterAux(
  index: ConverterIndex,
  opts: LoadOptions = {},
): Promise<AuxTables> {
  const label = opts.label ?? '補助表';
  if (!auxCache) {
    const p = (async () => {
      const raw = await fetchJsonWithProgress(`./converter/${index.aux!.file}`, {
        signal: opts.signal,
        onProgress: opts.onProgress,
        label,
        expectedCompressedBytes: index.aux!.bytes,
        expectedBytes: index.aux!.raw_bytes,
      });
      return compileAuxChunked(raw as Record<string, TableData>, {
        signal: opts.signal,
        onProgress: opts.onProgress,
        label,
      });
    })();
    auxCache = p;
    p.catch(() => { if (auxCache === p) auxCache = null; });
    return p;
  }
  opts.onProgress?.({ phase: 'download', label, done: 0, total: null, unit: 'bytes' });
  return withAbort(auxCache, opts.signal);
}

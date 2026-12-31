/**
 * Pure helpers for the mojibake generator: URL state round-trip and
 * random safe/dangerous pair suggestion from the pair matrix.
 * Kept free of DOM/React so scripts/test_simulator.mjs can test them.
 */

export interface GeneratorState {
  text: string;
  aId: string;
  bId: string;
}

/** Parse generator state from a query string ("?tab=simulator&a=..."). */
export function parseGeneratorQuery(search: string): Partial<GeneratorState> {
  const params = new URLSearchParams(search.startsWith('?') ? search.slice(1) : search);
  const out: Partial<GeneratorState> = {};
  const text = params.get('text');
  const a = params.get('a');
  const b = params.get('b');
  if (text !== null) out.text = text;
  if (a) out.aId = a;
  if (b) out.bId = b;
  return out;
}

/** Serialize generator state as a shareable query string. */
export function buildGeneratorQuery(state: GeneratorState): string {
  const params = new URLSearchParams();
  params.set('tab', 'simulator');
  params.set('text', state.text);
  params.set('a', state.aId);
  params.set('b', state.bId);
  return `?${params.toString()}`;
}

/**
 * Resolve the generator UI language. An explicit URL `lang` wins;
 * otherwise the browser's preferred languages decide (first ja/en entry,
 * case-insensitive, so "ja-JP" and "JA" both count as Japanese).
 * With no usable preference the site default (Japanese) applies;
 * a preference list with neither ja nor en falls back to English.
 */
export function resolveGeneratorLang(
  urlLang: 'ja' | 'en' | undefined,
  preferredLanguages: readonly string[],
): 'ja' | 'en' {
  if (urlLang) return urlLang;
  let sawPreference = false;
  for (const pref of preferredLanguages) {
    const primary = pref.trim().toLowerCase().split('-')[0];
    if (!primary) continue;
    sawPreference = true;
    if (primary === 'ja') return 'ja';
    if (primary === 'en') return 'en';
  }
  return sawPreference ? 'en' : 'ja';
}

export type PairKind = 'safe' | 'danger';

/**
 * Pick a random (A, B) pair among supported charsets whose matrix level
 * is safe (>= 2) or dangerous (0).  `supportedIdx` are indices into the
 * canonical charset list (same order as matrixRows).  Returns indices
 * into the canonical list, or null if no such pair exists.
 * `rng` is injectable for tests; defaults to Math.random.
 */
export function pickRandomPair(
  matrixRows: string[],
  supportedIdx: number[],
  kind: PairKind,
  rng: () => number = Math.random,
): { aIdx: number; bIdx: number; level: number } | null {
  if (supportedIdx.length < 2) return null;
  const want = (level: number) => (kind === 'safe' ? level >= 2 : level === 0);
  // Try random A rows first; fall back to a full scan so a result is
  // guaranteed whenever one exists.
  const order = [...supportedIdx];
  for (let i = order.length - 1; i > 0; i--) {
    const j = Math.floor(rng() * (i + 1));
    [order[i], order[j]] = [order[j], order[i]];
  }
  for (const aIdx of order) {
    const row = matrixRows[aIdx];
    if (!row) continue;
    const candidates: number[] = [];
    for (const bIdx of supportedIdx) {
      if (bIdx === aIdx) continue;
      const level = Number(row.charAt(bIdx));
      if (want(level)) candidates.push(bIdx);
    }
    if (candidates.length > 0) {
      const bIdx = candidates[Math.floor(rng() * candidates.length)];
      return { aIdx, bIdx, level: Number(row.charAt(bIdx)) };
    }
  }
  return null;
}

/** First byte position where original and resaved differ, or -1. */
export function firstDiffIndex(original: number[], resaved: number[]): number {
  const n = Math.max(original.length, resaved.length);
  for (let i = 0; i < n; i++) {
    if (original[i] !== resaved[i]) return i;
  }
  return -1;
}

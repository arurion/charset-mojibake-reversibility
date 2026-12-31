import React, { useEffect, useMemo, useRef, useState } from 'react';
import { ArrowRight, CheckCircle2, Copy, Dices, Link2, RotateCcw, XCircle } from 'lucide-react';
import type { CanonicalCharset } from '../types/charset';
import {
  STATEFUL_DRIVERS, bytesToHex, compileAux, compileTable, cpsToText, cpsToVisible,
  decodeCharset, encodeCharset, runConversion, textToCps,
  type AuxTables, type CompiledTable, type ConverterEntry, type ConverterIndex,
  type ResolvedCharset, type TableData,
} from '../lib/converterEngine';
import {
  EMPTY_FILTER, FAMILIES, GENERATOR_PRESETS, MAJOR_CODES, SAMPLE_TEXTS,
  buildGeneratorPageQuery, entryMatches, familyOf, parseGeneratorPageQuery,
  pickCategorizedPair, scoreRestoration, type CategoryFilter,
} from '../lib/generatorCategories';
import { resolveGeneratorLang } from '../lib/generatorState';

async function fetchJsonGz(url: string): Promise<unknown> {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`${url} HTTP ${res.status}`);
  if (!url.endsWith('.gz')) return res.json();
  if (typeof DecompressionStream === 'undefined') throw new Error('DecompressionStream unsupported');
  return new Response(res.body!.pipeThrough(new DecompressionStream('gzip'))).json();
}
const tableCache = new Map<string, Promise<CompiledTable>>();
function loadTable(entry: ConverterEntry): Promise<CompiledTable> {
  let p = tableCache.get(entry.id);
  if (!p) { p = fetchJsonGz(`./converter/${entry.file}`).then((r) => compileTable(r as TableData)); tableCache.set(entry.id, p); }
  return p;
}
let auxPromise: Promise<AuxTables> | null = null;
function loadAux(index: ConverterIndex): Promise<AuxTables> {
  if (!auxPromise) auxPromise = fetchJsonGz(`./converter/${index.aux!.file}`).then((r) => compileAux(r as Record<string, TableData>));
  return auxPromise;
}
const needsAux = (e?: ConverterEntry) => !!e?.driver && STATEFUL_DRIVERS.has(e.driver);

const T = {
  ja: {
    title: '文字化けジェネレータ', sub: '2,249種の文字コードで、文字化けの生成と復元ができます。入力は外部へ送信されず、すべてブラウザ内で処理されます。',
    generate: '文字化けを作る', restore: '文字化けを戻す', major: '主要コード', presets: 'よくある組み合わせ',
    aGen: 'A: 元の文字コード', bGen: 'B: 誤って読む文字コード', aRes: 'A: 本来の文字コード（候補）', bRes: 'B: 誤読した文字コード（候補）',
    inputGen: '入力テキスト', inputRes: '文字化けしたテキスト', search: '名前・ID・出典で検索（全2,249表）',
    swap: 'AとBを入れ替え', copy: 'コピー', copied: 'コピー済み', share: '共有URLをコピー',
    level: '安全性Level', kind: '表の種類', model: '形式', family: '系統・地域', all: 'すべて',
    random: 'この区分でランダム', samples: '入力例', large: '大きな文字',
    levelHelp: 'Levelは「Aのバイト列をBで読み、Bで保存し直したとき元に戻るか」の区分です。L0=壊れる入力がある、L1=バイト列は無欠損、L2=無欠損で制御文字にも化けない、L3=制御文字の位置と意味まで一致。',
    restoreHelp: '文字化け文をBで符号化して元のバイト列に戻し、Aで読み直した候補を提示します。候補は推定であり断定ではありません。すでに「?」や置換文字に潰れた部分は、元のバイト列が失われているため復元できません。',
    tryRestore: '主要コードの組み合わせで復元候補を探す', searching: '候補を探しています…',
    candidates: '復元候補（推定）', score: ' plausibility'.trim(), useThis: 'この候補を使う',
    loading: '変換表を読込中…', empty: '(空)', unmapped: '無い文字', decodeErr: '読めないバイト',
    stage1: 'Aで符号化（バイト列）', stage2: 'Bで読む（文字化け）', stage3: 'Bで保存し直す（バイト列）', stage4: 'Aで読み直す（復元）',
    okMsg: 'この入力ではバイト列が完全に戻ります', ngMsg: 'この入力ではバイト列が変わります',
    firstDiff: '最初の相違', byteAt: 'バイト目', recoveredSame: '復元テキストは入力と一致', recoveredDiff: '復元テキストは入力と不一致',
    backToLab: '検証ラボ全体へ', approxNote: '近似モデル／文字集合表／ゲームフォント表を含むため、実機とは異なる場合があります',
    noPair: 'この区分では該当ペアがありませんでした', filterNote: '区分はランダム抽選と候補の絞り込みに使われます',
    showMoreMajor: '主要コードをもっと見る', showLessMajor: '主要コードを閉じる', filterActive: '適用中',
  },
  en: {
    title: 'Mojibake Generator', sub: 'Create and undo mojibake across 2,249 charsets. Nothing is sent anywhere; everything runs in your browser.',
    generate: 'Create mojibake', restore: 'Undo mojibake', major: 'Major charsets', presets: 'Common combinations',
    aGen: 'A: Original charset', bGen: 'B: Misread as', aRes: 'A: Intended charset (candidate)', bRes: 'B: Misread charset (candidate)',
    inputGen: 'Input text', inputRes: 'Mojibake text', search: 'Search all 2,249 tables by name / ID / source',
    swap: 'Swap A and B', copy: 'Copy', copied: 'Copied', share: 'Copy share URL',
    level: 'Safety level', kind: 'Table kind', model: 'Form', family: 'Family / region', all: 'All',
    random: 'Random in this category', samples: 'Examples', large: 'Large text',
    levelHelp: 'Level grades whether A bytes, read as B and re-saved as B, return unchanged. L0 = some input breaks, L1 = bytes lossless, L2 = lossless and never becomes control characters, L3 = control positions and meanings also match.',
    restoreHelp: 'Candidates re-encode the mojibake as B to recover bytes, then decode as A. These are estimates, not certainties. Parts already collapsed to "?" or replacement characters cannot be restored because the original bytes are lost.',
    tryRestore: 'Search restoration candidates among major charsets', searching: 'Searching candidates…',
    candidates: 'Restoration candidates (estimates)', score: 'score', useThis: 'Use this candidate',
    loading: 'Loading tables…', empty: '(empty)', unmapped: 'unmappable characters', decodeErr: 'undecodable bytes',
    stage1: 'Encode as A (bytes)', stage2: 'Read as B (mojibake)', stage3: 'Re-save as B (bytes)', stage4: 'Read back as A (restored)',
    okMsg: 'For this input, the bytes return exactly', ngMsg: 'For this input, the bytes change',
    firstDiff: 'first difference at byte', byteAt: '', recoveredSame: 'restored text matches input', recoveredDiff: 'restored text differs from input',
    backToLab: 'Open the full lab', approxNote: 'Includes approximate / charset-table / game-font tables; may differ from real hardware',
    noPair: 'No pair in this category', filterNote: 'Categories drive random picks and candidate filtering',
    showMoreMajor: 'Show more major charsets', showLessMajor: 'Hide major charsets', filterActive: 'active',
  },
} as const;

// Major codes shown without expanding; the rest stay one click away so the
// input and result fit in the initial viewport. The current selection is
// always pinned visible even when it is not in this set.
const COMMON_MAJOR_IDS = new Set([
  'std:utf-8', 'std:utf-16le', 'unicode:VENDORS/MICSFT/WINDOWS/CP932', 'glibc:SHIFT_JIS',
  'whatwg:euc-jp', 'unicode:VENDORS/MICSFT/WindowsBestFit/bestfit1252', 'whatwg:gbk', 'whatwg:euc-kr',
]);

function Picker({ label, entries, value, onChange, lang, filter }: {
  label: string; entries: ConverterEntry[]; value: string; onChange: (id: string) => void;
  lang: 'ja' | 'en'; filter: CategoryFilter;
}) {
  const [q, setQ] = useState('');
  const [majorExpanded, setMajorExpanded] = useState(false);
  const t = T[lang];
  const major = useMemo(() => MAJOR_CODES.map((m) => ({ m, e: entries.find((e) => e.id === m.id) })).filter((x) => x.e), [entries]);
  const visibleMajor = majorExpanded ? major : major.filter(({ m }) => COMMON_MAJOR_IDS.has(m.id) || m.id === value);
  const hiddenMajorCount = major.length - visibleMajor.length;
  const options = useMemo(() => {
    const query = q.trim().toLowerCase();
    const pool = entries.filter((e) => entryMatches(e, filter));
    const list = query ? pool.filter((e) => e.id.toLowerCase().includes(query) || e.name.toLowerCase().includes(query) || e.source.toLowerCase().includes(query) || e.aliases.some((a) => a.toLowerCase().includes(query))) : pool;
    const head = list.slice(0, 100);
    const sel = entries.find((e) => e.id === value);
    return sel && !head.some((e) => e.id === sel.id) ? [sel, ...head.slice(0, 99)] : head;
  }, [entries, q, value, filter]);
  const selected = entries.find((e) => e.id === value);
  return (
    <fieldset className="space-y-2 min-w-0 border-0 p-0 m-0">
      <legend className="text-sm font-semibold text-slate-800">{label}</legend>
      <div className="flex flex-wrap gap-1" role="group" aria-label={`${label}: ${t.major}`}>
        {visibleMajor.map(({ m, e }) => (
          <button key={m.id} type="button" onClick={() => onChange(m.id)} aria-pressed={value === m.id}
            title={lang === 'ja' ? m.noteJa : m.noteEn}
            className={`px-2 py-1 text-xs rounded border focus:outline-none focus:ring-2 focus:ring-sky-600 ${value === m.id ? 'bg-sky-700 text-white border-sky-700 font-semibold' : 'bg-white border-slate-300 hover:bg-slate-50'}`}>
            {lang === 'ja' ? m.labelJa : m.labelEn}
          </button>
        ))}
        {(hiddenMajorCount > 0 || majorExpanded) && (
          <button type="button" aria-expanded={majorExpanded} onClick={() => setMajorExpanded(!majorExpanded)}
            className="px-2 py-1 text-xs rounded border border-slate-300 bg-slate-50 text-sky-800 hover:bg-slate-100 focus:outline-none focus:ring-2 focus:ring-sky-600">
            {majorExpanded ? t.showLessMajor : `${t.showMoreMajor} (+${hiddenMajorCount})`}
          </button>
        )}
      </div>
      <label className="block">
        <span className="sr-only">{t.search}</span>
        <input type="search" value={q} onChange={(ev) => setQ(ev.target.value)} placeholder={t.search}
          className="w-full border border-slate-300 rounded px-3 py-1.5 text-sm bg-white focus:outline-none focus:ring-2 focus:ring-sky-600" />
      </label>
      <label className="block">
        <span className="sr-only">{label}</span>
        <select value={value} onChange={(ev) => onChange(ev.target.value)} size={1}
          className="w-full border border-slate-300 rounded px-3 py-1.5 text-sm bg-white font-mono focus:outline-none focus:ring-2 focus:ring-sky-600">
          {options.map((e) => <option key={e.id} value={e.id}>{e.name} ({e.id})</option>)}
        </select>
      </label>
      {selected && <div className="text-xs text-slate-600 font-mono break-all">{selected.model_type} · {selected.kind} · {selected.source} · {familyOf(selected)}</div>}
    </fieldset>
  );
}

interface Candidate { a: ConverterEntry; b: ConverterEntry; text: string; cps: number[]; score: number; errors: number }

export const GeneratorView: React.FC<{ charsets: CanonicalCharset[]; matrixRows?: string[]; standalone?: boolean }> = ({ matrixRows, standalone }) => {
  const url = useMemo(() => (typeof window !== 'undefined' ? parseGeneratorPageQuery(window.location.search) : {}), []);
  const [lang, setLang] = useState<'ja' | 'en'>(() => resolveGeneratorLang(
    url.lang,
    typeof navigator !== 'undefined' ? [...(navigator.languages ?? []), navigator.language] : [],
  ));
  const [mode, setMode] = useState<'generate' | 'restore'>(url.mode ?? 'generate');
  const [text, setText] = useState(url.text ?? 'こんにちは世界');
  const [aId, setAId] = useState(url.aId ?? 'std:utf-8');
  const [bId, setBId] = useState(url.bId ?? 'unicode:VENDORS/MICSFT/WINDOWS/CP932');
  const [filter, setFilter] = useState<CategoryFilter>(EMPTY_FILTER);
  const [index, setIndex] = useState<ConverterIndex | null>(null);
  const [indexError, setIndexError] = useState<string | null>(null);
  const [resolved, setResolved] = useState<Record<string, ResolvedCharset>>({});
  const [aux, setAux] = useState<AuxTables | null>(null);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [copied, setCopied] = useState<string | null>(null);
  const [large, setLarge] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [candidates, setCandidates] = useState<Candidate[]>([]);
  const [searching, setSearching] = useState(false);
  const copyTimer = useRef<number | undefined>(undefined);
  const t = T[lang];
  const activeFilterCount = (filter.level !== null ? 1 : 0) + (filter.kind !== 'all' ? 1 : 0)
    + (filter.model !== 'all' ? 1 : 0) + (filter.family !== 'all' ? 1 : 0);

  useEffect(() => {
    let cancelled = false;
    fetch('./converter/index.json').then((r) => { if (!r.ok) throw new Error(`HTTP ${r.status}`); return r.json(); })
      .then((d: ConverterIndex) => { if (!cancelled) setIndex(d); })
      .catch((err) => { if (!cancelled) setIndexError(err instanceof Error ? err.message : 'load failed'); });
    return () => { cancelled = true; };
  }, []);
  const entries = useMemo(() => index?.entries ?? [], [index]);
  const entryA = entries.find((e) => e.id === aId) ?? entries[0];
  const entryB = entries.find((e) => e.id === bId) ?? entries[1] ?? entries[0];

  useEffect(() => {
    if (!index || !entries.length) return;
    if (!entries.some((e) => e.id === aId)) setAId('std:utf-8');
    if (!entries.some((e) => e.id === bId)) setBId('unicode:VENDORS/MICSFT/WINDOWS/CP932');
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [index]);

  useEffect(() => {
    if (typeof window === 'undefined' || !entryA || !entryB) return;
    const q = buildGeneratorPageQuery({ text, aId: entryA.id, bId: entryB.id, mode, lang });
    window.history.replaceState(null, '', `${window.location.pathname}${q}`);
  }, [text, entryA, entryB, mode, lang]);

  const ensureResolved = async (entry: ConverterEntry): Promise<ResolvedCharset> => {
    if (entry.driver) return { entry, table: null };
    if (resolved[entry.id]) return resolved[entry.id];
    const table = await loadTable(entry);
    const rc = { entry, table };
    setResolved((prev) => ({ ...prev, [entry.id]: rc }));
    return rc;
  };
  const ensureAux = async (): Promise<AuxTables | null> => {
    if (aux) return aux;
    if (!index?.aux) return null;
    const loaded = await loadAux(index); setAux(loaded); return loaded;
  };

  useEffect(() => {
    if (!index || !entryA || !entryB) return;
    let cancelled = false; setLoadError(null);
    (async () => {
      for (const e of [entryA, entryB]) if (!e.driver && !resolved[e.id]) await ensureResolved(e);
      if ((needsAux(entryA) || needsAux(entryB)) && !aux) await ensureAux();
    })().catch((err) => { if (!cancelled) setLoadError(err instanceof Error ? err.message : 'load failed'); });
    return () => { cancelled = true; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [index, entryA?.id, entryB?.id]);

  const rcA: ResolvedCharset | null = entryA ? (entryA.driver ? { entry: entryA, table: null } : resolved[entryA.id] ?? null) : null;
  const rcB: ResolvedCharset | null = entryB ? (entryB.driver ? { entry: entryB, table: null } : resolved[entryB.id] ?? null) : null;
  const auxReady = !(needsAux(entryA) || needsAux(entryB)) || aux !== null;

  const result = useMemo(() => {
    if (!rcA || !rcB || !auxReady || mode !== 'generate') return null;
    try { return runConversion(text, rcA, rcB, aux); } catch { return null; }
  }, [text, rcA, rcB, aux, auxReady, mode]);

  const restoreOne = useMemo(() => {
    if (!rcA || !rcB || !auxReady || mode !== 'restore') return null;
    try {
      const encB = encodeCharset(rcB, textToCps(text), aux);
      const decA = decodeCharset(rcA, encB.bytes, aux);
      return { bytes: encB.bytes, unmapped: encB.unmapped, cps: decA.cps, errors: decA.errors };
    } catch { return null; }
  }, [text, rcA, rcB, aux, auxReady, mode]);

  const level = useMemo(() => {
    if (!matrixRows || !entryA || !entryB) return null;
    const row = matrixRows[entryA.idx]; if (!row) return null;
    const ch = row.charAt(entryB.idx); return ch === '' ? null : Number(ch);
  }, [matrixRows, entryA, entryB]);

  const copyText = async (label: string, value: string) => {
    try { await navigator.clipboard.writeText(value); } catch {
      const ta = document.createElement('textarea'); ta.value = value; document.body.appendChild(ta); ta.select(); document.execCommand('copy'); ta.remove();
    }
    setCopied(label); window.clearTimeout(copyTimer.current);
    copyTimer.current = window.setTimeout(() => setCopied(null), 1600);
  };

  const randomPair = (f: CategoryFilter) => {
    if (!matrixRows) return;
    const picked = pickCategorizedPair(entries, matrixRows, f);
    if (!picked) { setNotice(t.noPair); return; }
    setNotice(null); setAId(picked.a.id); setBId(picked.b.id);
  };

  const searchCandidates = async () => {
    if (!index) return;
    setSearching(true); setCandidates([]);
    try {
      const auxLoaded = await ensureAux();
      const pool = MAJOR_CODES.map((m) => entries.find((e) => e.id === m.id)).filter((e): e is ConverterEntry => !!e && entryMatches(e, filter) && (e.words ?? 0) < 200000); // skip GB18030-class huge tables in auto search
      const cps = textToCps(text);
      const out: Candidate[] = [];
      for (const b of pool) {
        const rcB2 = await ensureResolved(b);
        let encB; try { encB = encodeCharset(rcB2, cps, auxLoaded); } catch { continue; }
        for (const a of pool) {
          if (a.id === b.id) continue;
          const rcA2 = await ensureResolved(a);
          let decA; try { decA = decodeCharset(rcA2, encB.bytes, auxLoaded); } catch { continue; }
          const score = scoreRestoration({ unmappedB: encB.unmapped.length, decodeErrorsA: decA.errors, recoveredCps: decA.cps, inputLen: cps.length });
          out.push({ a, b, text: cpsToText(decA.cps), cps: decA.cps, score, errors: encB.unmapped.length + decA.errors });
        }
      }
      out.sort((x, y) => y.score - x.score);
      // de-duplicate identical recovered text, keep best
      const seen = new Set<string>(); const dedup: Candidate[] = [];
      for (const c of out) { if (!seen.has(c.text)) { seen.add(c.text); dedup.push(c); } if (dedup.length >= 10) break; }
      setCandidates(dedup);
    } catch (err) { setLoadError(err instanceof Error ? err.message : 'search failed'); }
    setSearching(false);
  };

  if (indexError) return <div role="alert" className="bg-rose-50 border border-rose-200 rounded p-5 text-sm text-rose-900">converter/index.json: {indexError}</div>;
  if (!index || !entryA || !entryB) return <div className="bg-white border border-slate-200 rounded p-8 text-center text-sm" aria-live="polite">{t.loading}</div>;

  const textCls = large ? 'text-xl leading-relaxed' : 'text-base leading-relaxed';
  const stage = (n: number, title: string, body: React.ReactNode, copyLabel?: string, copyValue?: string) => (
    <section className="bg-white border border-slate-200 rounded p-4 space-y-2 min-w-0" aria-label={title}>
      <div className="flex items-center justify-between gap-2">
        <h3 className="text-sm font-semibold text-slate-800">{n}. {title}</h3>
        {copyLabel && copyValue !== undefined && (
          <button type="button" onClick={() => copyText(copyLabel, copyValue)} className="text-xs border border-slate-300 rounded px-2 py-1 inline-flex items-center gap-1 hover:bg-slate-50 focus:outline-none focus:ring-2 focus:ring-sky-600">
            <Copy className="w-3.5 h-3.5" aria-hidden />{copied === copyLabel ? t.copied : t.copy}
          </button>)}
      </div>{body}
    </section>
  );
  const hexBlock = (bytes: number[], diffAt = -1) => (
    <div className="font-mono text-sm break-all leading-relaxed">{bytes.length === 0 ? t.empty : bytes.map((b, i) => (
      <span key={i} className={i === diffAt ? 'bg-rose-200 rounded px-0.5 font-bold' : ''}>{b.toString(16).toUpperCase().padStart(2, '0')}{i + 1 < bytes.length ? ' ' : ''}</span>))}</div>
  );
  const textBlock = (cps: number[]) => <div className={`${textCls} break-all whitespace-pre-wrap text-slate-900`}>{cps.length === 0 ? t.empty : cpsToVisible(cps)}</div>;

  return (
    <div className="space-y-4" lang={lang}>
      <div className="bg-white border border-slate-200 rounded p-3 sm:p-5 space-y-3">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div className="min-w-0">
            <h1 className="text-xl sm:text-2xl font-bold text-slate-900">{t.title}</h1>
            <p className="text-sm text-slate-700 mt-1 max-w-3xl">{t.sub}</p>
          </div>
          <div className="flex items-center gap-2 shrink-0">
            <div role="group" aria-label="Language / 言語" className="flex border border-slate-300 rounded overflow-hidden">
              {(['ja', 'en'] as const).map((l) => (
                <button key={l} type="button" aria-pressed={lang === l} onClick={() => setLang(l)}
                  className={`px-3 py-1.5 text-sm focus:outline-none focus:ring-2 focus:ring-sky-600 ${lang === l ? 'bg-sky-700 text-white font-semibold' : 'bg-white hover:bg-slate-50'}`}>{l === 'ja' ? '日本語' : 'English'}</button>
              ))}
            </div>
            <label className="text-sm inline-flex items-center gap-1.5">
              <input type="checkbox" checked={large} onChange={(ev) => setLarge(ev.target.checked)} className="w-4 h-4" />{t.large}
            </label>
          </div>
        </div>

        <div role="tablist" aria-label={t.title} className="grid grid-cols-2 gap-2">
          {([['generate', t.generate], ['restore', t.restore]] as const).map(([m, label]) => (
            <button key={m} role="tab" aria-selected={mode === m} type="button" onClick={() => setMode(m)}
              className={`py-2 px-3 rounded border text-sm sm:text-base font-semibold focus:outline-none focus:ring-2 focus:ring-sky-600 ${mode === m ? 'bg-sky-700 text-white border-sky-700' : 'bg-white border-slate-300 hover:bg-slate-50'}`}>
              {m === 'restore' ? <RotateCcw className="w-4 h-4 inline mr-1.5 -mt-0.5" aria-hidden /> : null}{label}
            </button>
          ))}
        </div>

        <div className="space-y-1.5">
          <label htmlFor="generator-input" className="text-sm font-semibold text-slate-800">{mode === 'generate' ? t.inputGen : t.inputRes}</label>
          <textarea id="generator-input" value={text} onChange={(ev) => setText(ev.target.value)} rows={3}
            className={`w-full border border-slate-300 rounded px-3 py-2 bg-white focus:outline-none focus:ring-2 focus:ring-sky-600 ${textCls}`} />
          <div className="flex flex-wrap gap-1.5" aria-label={t.samples}>
            <span className="text-xs text-slate-500 self-center">{t.samples}:</span>
            {SAMPLE_TEXTS.map((s) => (
              <button key={s} type="button" onClick={() => setText(s)} className="px-2 py-1 text-xs border border-slate-200 rounded bg-slate-50 hover:bg-slate-100 focus:outline-none focus:ring-2 focus:ring-sky-600">{s}</button>
            ))}
          </div>
        </div>

        {mode === 'restore' && <p className="text-sm text-slate-700 bg-amber-50 border border-amber-200 rounded p-3 leading-relaxed">{t.restoreHelp}</p>}

        <div aria-label={t.presets}>
          <div className="text-xs font-semibold text-slate-600 mb-1.5">{t.presets}</div>
          <div className="flex flex-wrap gap-1.5">
            {GENERATOR_PRESETS.map((p) => (
              <button key={p.labelEn} type="button" onClick={() => { setMode('generate'); setText(p.text); setAId(p.aId); setBId(p.bId); }}
                className="px-2.5 py-1 text-xs sm:text-sm border border-slate-300 rounded bg-slate-50 hover:bg-slate-100 focus:outline-none focus:ring-2 focus:ring-sky-600">
                {lang === 'ja' ? p.labelJa : p.labelEn}
              </button>
            ))}
          </div>
        </div>

        <div className="grid md:grid-cols-[1fr_auto_1fr] gap-3 items-start">
          <Picker label={mode === 'generate' ? t.aGen : t.aRes} entries={entries} value={entryA.id} onChange={setAId} lang={lang} filter={filter} />
          <button type="button" aria-label={t.swap} title={t.swap} onClick={() => { setAId(entryB.id); setBId(entryA.id); }}
            className="md:mt-8 border border-slate-300 rounded px-3 py-1.5 text-sm hover:bg-slate-50 inline-flex items-center gap-1 justify-self-center focus:outline-none focus:ring-2 focus:ring-sky-600">
            <ArrowRight className="w-4 h-4" aria-hidden />{lang === 'ja' ? '入替' : 'Swap'}
          </button>
          <Picker label={mode === 'generate' ? t.bGen : t.bRes} entries={entries} value={entryB.id} onChange={setBId} lang={lang} filter={filter} />
        </div>

        <div className="flex flex-wrap items-center gap-2 text-sm">
          {level !== null && <span className="border border-slate-300 rounded px-2.5 py-1.5 font-mono">Level A→B: {level}</span>}
          <button type="button" onClick={() => copyText('url', `${window.location.origin}${window.location.pathname}${buildGeneratorPageQuery({ text, aId: entryA.id, bId: entryB.id, mode, lang })}`)}
            className="border border-slate-300 rounded px-2.5 py-1.5 inline-flex items-center gap-1.5 hover:bg-slate-50 focus:outline-none focus:ring-2 focus:ring-sky-600">
            <Link2 className="w-4 h-4" aria-hidden />{copied === 'url' ? t.copied : t.share}</button>
          {(entryA.kind !== 'encoding' || entryB.kind !== 'encoding') && <span className="text-amber-800 text-xs">{t.approxNote}</span>}
          {standalone && <a href="?tab=catalog" className="text-sky-700 hover:underline text-sm ml-auto">{t.backToLab}</a>}
        </div>

        <details className="border border-slate-200 rounded">
          <summary className="text-xs font-semibold text-slate-600 px-3 py-2.5 cursor-pointer rounded focus:outline-none focus:ring-2 focus:ring-sky-600">{lang === 'ja' ? '規定区分で絞る' : 'Filter by category'} · {t.filterNote}{activeFilterCount > 0 ? `（${t.filterActive}: ${activeFilterCount}）` : ''}</summary>
          <div className="px-3 pb-3 space-y-2">
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-2">
              <label className="text-xs font-semibold text-slate-700">{t.level}
                <select aria-label={t.level} value={filter.level === null ? 'all' : String(filter.level)}
                  onChange={(ev) => setFilter({ ...filter, level: ev.target.value === 'all' ? null : Number(ev.target.value) })}
                  className="mt-1 w-full border border-slate-300 rounded px-2 py-2 text-sm bg-white focus:outline-none focus:ring-2 focus:ring-sky-600">
                  <option value="all">{t.all}</option>
                  <option value="0">L0 {lang === 'ja' ? '壊れる' : 'breaks'}</option>
                  <option value="1">L1 {lang === 'ja' ? 'バイト保存' : 'bytes lossless'}</option>
                  <option value="2">L2 {lang === 'ja' ? '制御安全' : 'control-safe'}</option>
                  <option value="3">L3 {lang === 'ja' ? '完全一致' : 'exact'}</option>
                  <option value="4">L2+ {lang === 'ja' ? '安全側' : 'safe side'}</option>
                </select></label>
              <label className="text-xs font-semibold text-slate-700">{t.kind}
                <select aria-label={t.kind} value={filter.kind} onChange={(ev) => setFilter({ ...filter, kind: ev.target.value })}
                  className="mt-1 w-full border border-slate-300 rounded px-2 py-2 text-sm bg-white focus:outline-none focus:ring-2 focus:ring-sky-600">
                  <option value="all">{t.all}</option><option value="encoding">encoding</option>
                  <option value="charset-table">charset-table</option><option value="game-font-table">game-font-table</option>
                  <option value="approx-model">approx-model</option>
                </select></label>
              <label className="text-xs font-semibold text-slate-700">{t.model}
                <select aria-label={t.model} value={filter.model} onChange={(ev) => setFilter({ ...filter, model: ev.target.value })}
                  className="mt-1 w-full border border-slate-300 rounded px-2 py-2 text-sm bg-white focus:outline-none focus:ring-2 focus:ring-sky-600">
                  <option value="all">{t.all}</option><option value="SBCS">SBCS</option><option value="MBCS">MBCS</option>
                  <option value="EBCDIC">EBCDIC</option><option value="UTF">UTF</option><option value="STATEFUL">stateful</option>
                </select></label>
              <label className="text-xs font-semibold text-slate-700">{t.family}
                <select aria-label={t.family} value={filter.family} onChange={(ev) => setFilter({ ...filter, family: ev.target.value })}
                  className="mt-1 w-full border border-slate-300 rounded px-2 py-2 text-sm bg-white focus:outline-none focus:ring-2 focus:ring-sky-600">
                  <option value="all">{t.all}</option>
                  {FAMILIES.map((f) => <option key={f.key} value={f.key}>{lang === 'ja' ? f.ja : f.en}</option>)}
                </select></label>
            </div>
            <div className="flex flex-wrap gap-2">
              <button type="button" onClick={() => randomPair(filter)} className="px-3 py-2 text-sm border border-sky-700 text-sky-800 rounded inline-flex items-center gap-1.5 hover:bg-sky-50 focus:outline-none focus:ring-2 focus:ring-sky-600">
                <Dices className="w-4 h-4" aria-hidden />{t.random}</button>
              <button type="button" onClick={() => randomPair({ ...filter, level: 4 })} className="px-3 py-2 text-sm border border-slate-300 rounded hover:bg-slate-50 focus:outline-none focus:ring-2 focus:ring-sky-600">
                {lang === 'ja' ? 'ランダムな安全ペア (L2+)' : 'Random safe pair (L2+)'}</button>
              <button type="button" onClick={() => randomPair({ ...filter, level: 0 })} className="px-3 py-2 text-sm border border-slate-300 rounded hover:bg-slate-50 focus:outline-none focus:ring-2 focus:ring-sky-600">
                {lang === 'ja' ? 'ランダムな危険ペア (L0)' : 'Random dangerous pair (L0)'}</button>
              {notice && <span role="status" className="text-sm text-rose-700 self-center">{notice}</span>}
            </div>
            <p className="text-xs text-slate-600 leading-relaxed">{t.levelHelp}</p>
          </div>
        </details>
      </div>

      {loadError ? (
        <div role="alert" className="bg-rose-50 border border-rose-200 rounded p-4 text-sm text-rose-900">{loadError}</div>
      ) : mode === 'generate' ? (
        !result ? <div className="bg-white border border-slate-200 rounded p-6 text-center text-sm" aria-live="polite">{t.loading}</div> : (
          <>
            <div role="status" className={`border rounded p-4 text-sm sm:text-base flex items-start gap-2 ${result.bytesEqual ? 'bg-emerald-50 border-emerald-300 text-emerald-950' : 'bg-rose-50 border-rose-300 text-rose-950'}`}>
              {result.bytesEqual ? <CheckCircle2 className="w-5 h-5 mt-0.5 shrink-0" aria-hidden /> : <XCircle className="w-5 h-5 mt-0.5 shrink-0" aria-hidden />}
              <div>{result.bytesEqual ? t.okMsg : t.ngMsg}
                {result.firstDiff >= 0 ? `（${t.firstDiff} ${result.firstDiff}${t.byteAt}）` : ''}。{result.recoveredEqual ? t.recoveredSame : t.recoveredDiff}。</div>
            </div>
            <div className="grid md:grid-cols-2 gap-3">
              {stage(1, `${t.stage1} — ${entryA.name}`, <>{hexBlock(result.originalBytes)}
                {result.unmappedInput.length > 0 && <div className="text-xs text-rose-700">{t.unmapped} {result.unmappedInput.length}</div>}</>, 'hexA', bytesToHex(result.originalBytes))}
              {stage(2, `${t.stage2} — ${entryB.name}`, <>{textBlock(result.mojibakeCps)}
                {result.decodeErrors > 0 && <div className="text-xs text-rose-700">{t.decodeErr} {result.decodeErrors}</div>}</>, 'mojibake', cpsToText(result.mojibakeCps))}
              {stage(3, `${t.stage3} — ${entryB.name}`, <>{hexBlock(result.resavedBytes, result.firstDiff)}
                {result.unmappedResave.length > 0 && <div className="text-xs text-rose-700">{t.unmapped} {result.unmappedResave.length}</div>}</>, 'hexB', bytesToHex(result.resavedBytes))}
              {stage(4, `${t.stage4} — ${entryA.name}`, <>{textBlock(result.recoveredCps)}
                {result.recoverErrors > 0 && <div className="text-xs text-rose-700">{t.decodeErr} {result.recoverErrors}</div>}</>, 'recovered', cpsToText(result.recoveredCps))}
            </div>
          </>
        )
      ) : (
        <>
          {!restoreOne ? <div className="bg-white border border-slate-200 rounded p-6 text-center text-sm" aria-live="polite">{t.loading}</div> : (
            <div className="grid md:grid-cols-2 gap-3">
              {stage(1, `${lang === 'ja' ? 'Bで符号化してバイト列に戻す' : 'Encode as B to recover bytes'} — ${entryB.name}`,
                <>{hexBlock(restoreOne.bytes)}{restoreOne.unmapped.length > 0 && <div className="text-xs text-rose-700">{t.unmapped} {restoreOne.unmapped.length}</div>}</>,
                'restoreHex', bytesToHex(restoreOne.bytes))}
              {stage(2, `${lang === 'ja' ? 'Aで読み直す（復元結果）' : 'Decode as A (restored)'} — ${entryA.name}`,
                <>{textBlock(restoreOne.cps)}{restoreOne.errors > 0 && <div className="text-xs text-rose-700">{t.decodeErr} {restoreOne.errors}</div>}</>,
                'restored', cpsToText(restoreOne.cps))}
            </div>
          )}
          <div className="bg-white border border-slate-200 rounded p-4 space-y-3">
            <button type="button" disabled={searching} onClick={searchCandidates}
              className="px-4 py-2.5 bg-sky-700 text-white rounded font-semibold text-sm disabled:opacity-60 focus:outline-none focus:ring-2 focus:ring-sky-600">
              {searching ? t.searching : t.tryRestore}</button>
            {candidates.length > 0 && (
              <div className="space-y-2">
                <h2 className="text-sm font-bold text-slate-900">{t.candidates}</h2>
                <ol className="space-y-2">
                  {candidates.map((c, i) => (
                    <li key={`${c.a.id}-${c.b.id}-${i}`} className="border border-slate-200 rounded p-3 flex flex-wrap items-start gap-3">
                      <div className="min-w-0 flex-1">
                        <div className={`${textCls} break-all whitespace-pre-wrap`}>{cpsToVisible(c.cps) || t.empty}</div>
                        <div className="text-xs text-slate-600 font-mono mt-1 break-all">
                          B={c.b.name} → A={c.a.name} · {t.score} {c.score} · errors {c.errors}</div>
                      </div>
                      <div className="flex gap-1.5 shrink-0">
                        <button type="button" onClick={() => copyText(`cand${i}`, c.text)} className="text-xs border border-slate-300 rounded px-2 py-1.5 hover:bg-slate-50 focus:outline-none focus:ring-2 focus:ring-sky-600">
                          {copied === `cand${i}` ? t.copied : t.copy}</button>
                        <button type="button" onClick={() => { setAId(c.a.id); setBId(c.b.id); }} className="text-xs border border-sky-700 text-sky-800 rounded px-2 py-1.5 hover:bg-sky-50 focus:outline-none focus:ring-2 focus:ring-sky-600">{t.useThis}</button>
                      </div>
                    </li>
                  ))}
                </ol>
              </div>
            )}
          </div>
        </>
      )}
    </div>
  );
};

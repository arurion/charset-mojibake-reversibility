import React, { useEffect, useMemo, useRef, useState } from 'react';
import { ArrowLeftRight, Dices, Link2 } from 'lucide-react';
import type { CanonicalCharset } from '../types/charset';
import {
  STATEFUL_DRIVERS, bytesToHex, cpsToText, cpsToVisible,
  decodeCharset, encodeCharset, isAbortError, loadConverterAux,
  loadConverterIndex, loadConverterTable, runConversion, textToCps,
  yieldToBrowser,
  type AuxTables, type ConverterEntry, type ConverterIndex,
  type LoadProgress, type ResolvedCharset,
} from '../lib/converterEngine';
import {
  EMPTY_FILTER, FAMILIES, GENERATOR_DEFAULT, GENERATOR_PRESETS, MAJOR_CODES, SAMPLE_TEXTS,
  buildGeneratorPageQuery, entryMatches, familyOf, parseGeneratorPageQuery,
  pickCategorizedPair, scoreRestoration, type CategoryFilter,
} from '../lib/generatorCategories';
import { resolveGeneratorLang } from '../lib/generatorState';
import {
  CharsetSelect, ConversionStages, ProgressPanel, ResultSummary, VerdictBanner,
  readSessionState, useCopyFeedback, useHistorySync,
  type CharsetOptionItem, type ProgressLabels,
} from './ConversionShared';

const needsAux = (e?: ConverterEntry) => !!e?.driver && STATEFUL_DRIVERS.has(e.driver);
const SESSION_KEY = 'charset-lab:generator';

interface GeneratorSession {
  text: string; aId: string; bId: string;
  mode: 'generate' | 'restore'; lang: 'ja' | 'en';
  filter: CategoryFilter; large: boolean;
}

const T = {
  ja: {
    title: '文字化けジェネレータ', sub: '2,249種の文字コードで、文字化けの生成と復元を行います。入力は外部へ送信されず、すべてブラウザ内で処理されます。',
    generate: '文字化け生成', restore: '文字化け復元', major: '主要コード', presets: 'よくある組み合わせ',
    aGen: 'A: 元の文字コード', bGen: 'B: 誤読する文字コード', aRes: 'A: 元の文字コード（候補）', bRes: 'B: 誤読する文字コード（候補）',
    inputGen: '入力テキスト', inputRes: '文字化けしたテキスト', search: '名前・ID・出典で検索（全2,249表）',
    swap: 'AとBを入れ替え', copy: 'コピー', copied: 'コピー済み', share: '共有URLをコピー',
    level: '可逆性レベル', kind: '表の種類', model: '形式', family: '系統・地域', all: 'すべて',
    random: 'この区分でランダム', samples: '入力例', large: '大きな文字',
    levelHelp: '可逆性レベルは「Aのバイト列をBで読み、Bで保存し直したとき元に戻るか」の区分です。L0=壊れる入力がある、L1=バイト列は無欠損、L2=無欠損で制御文字にも化けない、L3=制御文字の位置と意味まで一致。',
    restoreHelp: '文字化け文をBで符号化して元のバイト列に戻し、Aで読み直した候補を提示します。候補は推定であり断定ではありません。すでに「?」や置換文字に潰れた部分は、元のバイト列が失われているため復元できません。',
    tryRestore: '主要コードの組み合わせで復元候補を探す', searching: '候補を探しています…',
    candidates: '復元候補（推定）', score: 'もっともらしさ', errors: 'エラー数', useThis: 'この候補を使う',
    noCandidates: '復元候補は見つかりませんでした。入力テキストを確認するか、区分フィルタを解除して再検索してください。',
    loading: '変換表を読み込み中…', empty: '（空）', unmapped: '無い文字', decodeErr: '読めないバイト',
    stage1: 'Aで符号化（バイト列）', stage2: 'Bで読む（文字化け）', stage3: 'Bで保存し直す（バイト列）', stage4: 'Aで読み直す（復元）',
    okMsg: 'この入力ではバイト列が完全に戻ります', ngMsg: 'この入力ではバイト列が変わります',
    firstDiff: '最初の相違', byteAt: 'バイト目', recoveredSame: '復元テキストは入力と一致', recoveredDiff: '復元テキストは入力と不一致',
    approxNote: '近似モデル／文字集合表／ゲームフォント表を含むため、実機とは異なる場合があります',
    noPair: 'この区分では該当ペアがありませんでした', filterNote: '区分はランダム抽選と候補の絞り込みに使われます',
    showMoreMajor: '主要コードをもっと見る', showLessMajor: '主要コードを閉じる', majorOpen: '主要コードを表示', majorClose: '主要コードを隠す', resultGen: '文字化け結果', resultRes: '復元結果', jumpToResult: '結果へ', filterActive: '適用中',
    showing: '全{total}件中{shown}件表示（検索で絞り込み）', resetFilters: 'フィルタをすべて解除',
    filterByCategory: '規定区分で絞る', randomSafe: 'ランダム抽選（レベル2以上）', randomDanger: 'ランダム抽選（レベル0）',
    swapShort: '入替', levelBadge: 'レベル', restoreStage1: 'Bで符号化してバイト列に戻す', restoreStage2: 'Aで読み直す（復元結果）',
    l0: '壊れる', l1: 'バイト保存', l2: '制御に化けない', l3: '完全一致', l4: '戻せる側',
    kindEncoding: '符号化方式 (encoding)', kindCharsetTable: '文字集合表 (charset-table)',
    kindGameFont: 'ゲームフォント表 (game-font-table)', kindApprox: '近似モデル (approx-model)', modelStateful: 'ステートフル (stateful)',
    cancel: '中止', retry: 'もう一度読み込む', loadCancelled: '読み込みを中止しました。',
    searchCancelled: '候補探しを中止しました。途中までに見つかった候補を表示しています。',
    indexLabel: '変換表の一覧', auxLabel: '補助表',
    phaseDownload: 'ダウンロード中（通信量）', phaseExpand: '圧縮を展開中（通信量ではありません）', phaseApprox: '約', phaseParse: '読み取り中',
    phaseCompile: '変換表を準備中', phaseSearch: '組み合わせを確認中',
    urlMissing: 'URLで指定された文字コード（{ids}）は変換表にないため、現在の表のままにしました。',
  },
  en: {
    title: 'Mojibake Generator', sub: 'Generate and restore mojibake across 2,249 charsets. Nothing is sent anywhere; everything runs in your browser.',
    generate: 'Generate mojibake', restore: 'Restore mojibake', major: 'Major charsets', presets: 'Common combinations',
    aGen: 'A: Original charset', bGen: 'B: Misread as', aRes: 'A: Intended charset (candidate)', bRes: 'B: Misread charset (candidate)',
    inputGen: 'Input text', inputRes: 'Mojibake text', search: 'Search all 2,249 tables by name / ID / source',
    swap: 'Swap A and B', copy: 'Copy', copied: 'Copied', share: 'Copy share URL',
    level: 'Reversibility level', kind: 'Table kind', model: 'Form', family: 'Family / region', all: 'All',
    random: 'Random in this category', samples: 'Examples', large: 'Large text',
    levelHelp: 'The reversibility level grades whether A bytes, read as B and re-saved as B, return unchanged. L0 = some input breaks, L1 = bytes lossless, L2 = lossless and never becomes control characters, L3 = control positions and meanings also match.',
    restoreHelp: 'Candidates re-encode the mojibake as B to recover bytes, then decode as A. These are estimates, not certainties. Parts already collapsed to "?" or replacement characters cannot be restored because the original bytes are lost.',
    tryRestore: 'Search restoration candidates among major charsets', searching: 'Searching candidates…',
    candidates: 'Restoration candidates (estimates)', score: 'plausibility', errors: 'errors', useThis: 'Use this candidate',
    noCandidates: 'No restoration candidates found. Check the input text, or clear the category filters and search again.',
    loading: 'Loading tables…', empty: '(empty)', unmapped: 'unmappable characters', decodeErr: 'undecodable bytes',
    stage1: 'Encode as A (bytes)', stage2: 'Read as B (mojibake)', stage3: 'Re-save as B (bytes)', stage4: 'Read back as A (restored)',
    okMsg: 'For this input, the bytes return exactly', ngMsg: 'For this input, the bytes change',
    firstDiff: 'first difference at byte', byteAt: '', recoveredSame: 'restored text matches input', recoveredDiff: 'restored text differs from input',
    approxNote: 'Includes approximate / charset-table / game-font tables; may differ from real hardware',
    noPair: 'No pair in this category', filterNote: 'Categories drive random picks and candidate filtering',
    showMoreMajor: 'Show more major charsets', showLessMajor: 'Hide major charsets', majorOpen: 'Show major charsets', majorClose: 'Hide major charsets', resultGen: 'Mojibake result', resultRes: 'Restored result', jumpToResult: 'Result', filterActive: 'active',
    showing: 'Showing {shown} of {total} (search to narrow down)', resetFilters: 'Clear all filters',
    filterByCategory: 'Filter by category', randomSafe: 'Random pair (level 2+)', randomDanger: 'Random pair (level 0)',
    swapShort: 'Swap', levelBadge: 'Level', restoreStage1: 'Encode as B to recover bytes', restoreStage2: 'Decode as A (restored)',
    l0: 'breaks', l1: 'bytes lossless', l2: 'no new control chars', l3: 'exact', l4: 'reversible',
    kindEncoding: 'encoding', kindCharsetTable: 'charset-table',
    kindGameFont: 'game-font-table', kindApprox: 'approx-model', modelStateful: 'stateful',
    cancel: 'Cancel', retry: 'Load again', loadCancelled: 'Loading was cancelled.',
    searchCancelled: 'Search cancelled. Showing candidates found so far.',
    indexLabel: 'Charset index', auxLabel: 'Auxiliary tables',
    phaseDownload: 'downloading (transfer size)', phaseExpand: 'expanding in your browser (not transfer)', phaseApprox: 'approx. ', phaseParse: 'parsing',
    phaseCompile: 'preparing table', phaseSearch: 'checking combinations',
    urlMissing: 'The charset in the URL ({ids}) is not in the tables, so the current selection was kept.',
  },
} as const;

// Major codes shown without expanding; the rest stay one click away so the
// input and result fit in the initial viewport. The current selection is
// always pinned visible even when it is not in this set.
const COMMON_MAJOR_IDS = new Set([
  'std:utf-8', 'std:utf-16le', 'unicode:VENDORS/MICSFT/WINDOWS/CP932', 'glibc:SHIFT_JIS',
  'whatwg:euc-jp', 'unicode:VENDORS/MICSFT/WindowsBestFit/bestfit1252', 'whatwg:gbk', 'whatwg:euc-kr',
]);

interface Candidate { a: ConverterEntry; b: ConverterEntry; text: string; cps: number[]; score: number; errors: number }

export const GeneratorView: React.FC<{ charsets: CanonicalCharset[]; matrixRows?: string[]; standalone?: boolean; active: boolean; onLangChange?: (lang: 'ja' | 'en') => void }> = ({ matrixRows, standalone, active, onLangChange }) => {
  // Initial state: URL wins, then the previous session (tab switch /
  // reload), then defaults. `a`/`b` are the same parameter names the
  // URL sync writes, so catalog / compatibility links seed selection.
  const url = useMemo(() => (typeof window !== 'undefined' ? parseGeneratorPageQuery(window.location.search) : {}), []);
  const session = useMemo(() => (typeof window !== 'undefined' ? readSessionState<GeneratorSession>(SESSION_KEY) : null), []);
  const [lang, setLang] = useState<'ja' | 'en'>(() => resolveGeneratorLang(
    url.lang ?? (session?.lang === 'ja' || session?.lang === 'en' ? session.lang : undefined),
    standalone && typeof navigator !== 'undefined' ? [...(navigator.languages ?? []), navigator.language] : [],
  ));
  const [mode, setMode] = useState<'generate' | 'restore'>(
    url.mode ?? (session?.mode === 'restore' ? 'restore' : 'generate'));
  const [text, setText] = useState(url.text ?? (typeof session?.text === 'string' ? session.text : GENERATOR_DEFAULT.text));
  const [aId, setAId] = useState(url.aId ?? (typeof session?.aId === 'string' ? session.aId : GENERATOR_DEFAULT.aId));
  const [bId, setBId] = useState(url.bId ?? (typeof session?.bId === 'string' ? session.bId : GENERATOR_DEFAULT.bId));
  const [filter, setFilter] = useState<CategoryFilter>(() => {
    const f = session?.filter;
    return f && typeof f.kind === 'string' && typeof f.model === 'string' && typeof f.family === 'string'
      ? { level: typeof f.level === 'number' ? f.level : null, kind: f.kind, model: f.model, family: f.family }
      : EMPTY_FILTER;
  });
  const [index, setIndex] = useState<ConverterIndex | null>(null);
  const [indexError, setIndexError] = useState<string | null>(null);
  const [indexProgress, setIndexProgress] = useState<LoadProgress | null>(null);
  const [indexCancelled, setIndexCancelled] = useState(false);
  const [indexRetry, setIndexRetry] = useState(0);
  const indexAbortRef = useRef<AbortController | null>(null);
  const [resolved, setResolved] = useState<Record<string, ResolvedCharset>>({});
  const [aux, setAux] = useState<AuxTables | null>(null);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [tableProgress, setTableProgress] = useState<LoadProgress | null>(null);
  const [tableCancelled, setTableCancelled] = useState(false);
  const [tableRetry, setTableRetry] = useState(0);
  const tableAbortRef = useRef<AbortController | null>(null);
  const [copied, copyText] = useCopyFeedback();
  const [large, setLarge] = useState(session?.large === true);
  const [notice, setNotice] = useState<string | null>(null);
  const [urlNotice, setUrlNotice] = useState<string | null>(null);
  const [candidates, setCandidates] = useState<Candidate[]>([]);
  const [candidatesSearched, setCandidatesSearched] = useState(false);
  const [searching, setSearching] = useState(false);
  const [searchProgress, setSearchProgress] = useState<LoadProgress | null>(null);
  const [searchNotice, setSearchNotice] = useState<string | null>(null);
  const searchAbortRef = useRef<AbortController | null>(null);
  // A fruitless-search message refers to the text that was searched;
  // editing the input makes it stale, so hide it until the next search.
  useEffect(() => { setCandidatesSearched(false); setSearchNotice(null); }, [text]);
  const t = T[lang];
  useEffect(() => { onLangChange?.(lang); }, [lang, onLangChange]);
  const progressLabels: ProgressLabels = {
    download: t.phaseDownload, expand: t.phaseExpand, parse: t.phaseParse,
    compile: t.phaseCompile, search: t.phaseSearch, approx: t.phaseApprox,
  };
  const activeFilterCount = (filter.level !== null ? 1 : 0) + (filter.kind !== 'all' ? 1 : 0)
    + (filter.model !== 'all' ? 1 : 0) + (filter.family !== 'all' ? 1 : 0);

  useEffect(() => {
    let ignore = false;
    const controller = new AbortController();
    indexAbortRef.current = controller;
    setIndexCancelled(false); setIndexError(null);
    loadConverterIndex({
      signal: controller.signal, onProgress: setIndexProgress, label: t.indexLabel,
    }).then((d) => { if (!ignore) { setIndex(d); setIndexProgress(null); } })
      .catch((err) => {
        if (ignore) return;
        if (isAbortError(err)) setIndexCancelled(true);
        else setIndexError(err instanceof Error ? err.message : 'load failed');
      });
    // Do not abort on unmount: the shared cache keeps the load for the
    // next visit. Only the cancel button aborts.
    return () => { ignore = true; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [indexRetry]);
  const entries = useMemo(() => index?.entries ?? [], [index]);
  const entryA = entries.find((e) => e.id === aId) ?? entries[0];
  const entryB = entries.find((e) => e.id === bId) ?? entries[1] ?? entries[0];

  useEffect(() => {
    if (!index || !entries.length) return;
    if (!entries.some((e) => e.id === aId)) setAId(GENERATOR_DEFAULT.aId);
    if (!entries.some((e) => e.id === bId)) setBId(GENERATOR_DEFAULT.bId);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [index]);

  const idsValid = !!entryA && !!entryB
    && entries.some((e) => e.id === aId) && entries.some((e) => e.id === bId);
  useHistorySync({
    query: entryA && entryB
      ? buildGeneratorPageQuery({ text, aId: entryA.id, bId: entryB.id, mode, lang })
      : '',
    sessionKey: SESSION_KEY,
    sessionValue: { text, aId, bId, mode, lang, filter, large } satisfies GeneratorSession,
    // Wait until both ids resolve to real entries; otherwise the fallback
    // entries would overwrite a supplied ?a=/?b= before validation runs.
    enabled: idsValid,
    active,
    tab: 'generator',
    onPopState: (search) => {
      const next = parseGeneratorPageQuery(search);
      if (next.text !== undefined) setText(next.text);
      if (next.mode) setMode(next.mode);
      if (next.lang) setLang(next.lang);
      const missing: string[] = [];
      if (next.aId) {
        if (entries.length === 0 || entries.some((e) => e.id === next.aId)) setAId(next.aId);
        else missing.push(next.aId);
      }
      if (next.bId) {
        if (entries.length === 0 || entries.some((e) => e.id === next.bId)) setBId(next.bId);
        else missing.push(next.bId);
      }
      setUrlNotice(missing.length > 0 ? t.urlMissing.replace('{ids}', missing.join('、')) : null);
    },
  });

  const ensureResolved = async (
    entry: ConverterEntry, signal?: AbortSignal,
    onProgress?: (p: LoadProgress) => void,
  ): Promise<ResolvedCharset> => {
    if (entry.driver) return { entry, table: null };
    if (resolved[entry.id]) return resolved[entry.id];
    const table = await loadConverterTable(entry, { signal, onProgress });
    const rc = { entry, table };
    setResolved((prev) => ({ ...prev, [entry.id]: rc }));
    return rc;
  };
  const ensureAux = async (
    signal?: AbortSignal, onProgress?: (p: LoadProgress) => void,
  ): Promise<AuxTables | null> => {
    if (aux) return aux;
    if (!index?.aux) return null;
    const loaded = await loadConverterAux(index, { signal, onProgress, label: t.auxLabel });
    setAux(loaded); return loaded;
  };

  useEffect(() => {
    if (!index || !entryA || !entryB) return;
    const needTable = [entryA, entryB].some((e) => !e.driver && !resolved[e.id]);
    const needAux = (needsAux(entryA) || needsAux(entryB)) && !aux;
    if (!needTable && !needAux) return;
    let ignore = false;
    const controller = new AbortController();
    tableAbortRef.current = controller;
    setLoadError(null); setTableCancelled(false);
    (async () => {
      for (const e of [entryA, entryB]) {
        if (!e.driver && !resolved[e.id]) {
          await ensureResolved(e, controller.signal, setTableProgress);
        }
      }
      if (needAux) await ensureAux(controller.signal, setTableProgress);
      if (!ignore) setTableProgress(null);
    })().catch((err) => {
      if (ignore) return;
      if (isAbortError(err)) setTableCancelled(true);
      else setLoadError(err instanceof Error ? err.message : 'load failed');
    });
    return () => { ignore = true; };
    // resolved/aux are outputs of this effect; entry ids + retry drive it.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [index, entryA?.id, entryB?.id, tableRetry]);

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

  const randomPair = (f: CategoryFilter) => {
    if (!matrixRows) return;
    const picked = pickCategorizedPair(entries, matrixRows, f);
    if (!picked) { setNotice(t.noPair); return; }
    setNotice(null); setAId(picked.a.id); setBId(picked.b.id);
  };

  const searchCandidates = async () => {
    if (!index || searching) return;
    const controller = new AbortController();
    searchAbortRef.current = controller;
    setSearching(true); setCandidates([]); setCandidatesSearched(false); setSearchNotice(null);
    const out: Candidate[] = [];
    const finish = (cancelled: boolean) => {
      out.sort((x, y) => y.score - x.score);
      // de-duplicate identical recovered text, keep best
      const seen = new Set<string>(); const dedup: Candidate[] = [];
      for (const c of out) { if (!seen.has(c.text)) { seen.add(c.text); dedup.push(c); } if (dedup.length >= 10) break; }
      setCandidates(dedup); setCandidatesSearched(true);
      if (cancelled) setSearchNotice(t.searchCancelled);
    };
    try {
      const pool = MAJOR_CODES.map((m) => entries.find((e) => e.id === m.id)).filter((e): e is ConverterEntry => !!e && entryMatches(e, filter) && (e.words ?? 0) < 200000); // skip GB18030-class huge tables in auto search
      const totalPairs = pool.length * Math.max(0, pool.length - 1);
      let donePairs = 0;
      const reportSearch = () => setSearchProgress({
        phase: 'search', label: '', done: donePairs, total: totalPairs, unit: 'count',
      });
      reportSearch();
      const auxLoaded = await ensureAux(controller.signal, setSearchProgress);
      const cps = textToCps(text);
      let lastYield = performance.now();
      for (const b of pool) {
        const rcB2 = await ensureResolved(b, controller.signal, setSearchProgress);
        let encB; try { encB = encodeCharset(rcB2, cps, auxLoaded); } catch { donePairs += pool.length - 1; continue; }
        for (const a of pool) {
          if (a.id === b.id) continue;
          if (controller.signal.aborted) throw new DOMException('Aborted', 'AbortError');
          const rcA2 = await ensureResolved(a, controller.signal, setSearchProgress);
          let decA; try { decA = decodeCharset(rcA2, encB.bytes, auxLoaded); } catch { donePairs++; continue; }
          const score = scoreRestoration({ unmappedB: encB.unmapped.length, decodeErrorsA: decA.errors, recoveredCps: decA.cps, inputLen: cps.length });
          out.push({ a, b, text: cpsToText(decA.cps), cps: decA.cps, score, errors: encB.unmapped.length + decA.errors });
          donePairs++;
          // Time-slice: yield roughly every frame so the page stays
          // responsive and the progress / cancel button can paint.
          if (performance.now() - lastYield > 12) {
            reportSearch();
            await yieldToBrowser();
            lastYield = performance.now();
          }
        }
        reportSearch();
      }
      finish(false);
    } catch (err) {
      if (isAbortError(err)) finish(true);
      else setLoadError(err instanceof Error ? err.message : 'search failed');
    } finally {
      setSearching(false); setSearchProgress(null); searchAbortRef.current = null;
    }
  };

  // Picker items (category filter narrows the pool; the current
  // selection stays pinned by CharsetSelect even when filtered out).
  const pickerItems: CharsetOptionItem[] = useMemo(() => entries
    .filter((e) => entryMatches(e, filter))
    .map((e) => {
      // Major codes show their familiar name first (e.g. the default
      // B reads "CP932 (Windows日本語) — Shift_JIS系", not the raw
      // internal id), so the initial pair is recognizable at a glance.
      const major = MAJOR_CODES.find((m) => m.id === e.id);
      return {
        id: e.id,
        label: major
          ? `${lang === 'ja' ? major.labelJa : major.labelEn} — ${lang === 'ja' ? major.noteJa : major.noteEn}`
          : `${e.name} (${e.id})`,
        searchText: `${e.id} ${e.name} ${e.source} ${e.aliases.join(' ')} ${major ? `${major.labelJa} ${major.labelEn} ${major.noteJa} ${major.noteEn}` : ''}`.toLowerCase(),
      };
    }), [entries, filter, lang]);
  const majorOptions = useMemo(() => ({
    label: t.major, showMoreLabel: t.showMoreMajor, showLessLabel: t.showLessMajor, openLabel: t.majorOpen, closeLabel: t.majorClose,
    commonIds: COMMON_MAJOR_IDS,
    options: MAJOR_CODES
      .filter((m) => entries.some((e) => e.id === m.id))
      .map((m) => ({
        id: m.id,
        label: lang === 'ja' ? m.labelJa : m.labelEn,
        note: lang === 'ja' ? m.noteJa : m.noteEn,
        ariaLabel: `${lang === 'ja' ? m.labelJa : m.labelEn} (${lang === 'ja' ? m.noteJa : m.noteEn})`,
      })),
  }), [entries, lang, t]);
  const entryMeta = (entry: ConverterEntry) => (
    <div className="text-xs text-neutral-600 dark:text-neutral-300 font-mono break-words">{entry.model_type} · {entry.kind === 'encoding' ? t.kindEncoding : entry.kind === 'charset-table' ? t.kindCharsetTable : entry.kind === 'game-font-table' ? t.kindGameFont : entry.kind === 'approx-model' ? t.kindApprox : entry.kind} · {entry.source} · {(() => { const f = FAMILIES.find((x) => x.key === familyOf(entry)); return f ? (lang === 'ja' ? f.ja : f.en) : familyOf(entry); })()}</div>
  );
  const showingText = (shown: number, total: number) =>
    t.showing.replace('{total}', String(total)).replace('{shown}', String(shown));
  const loadingPanel = tableCancelled ? (
    <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-6 text-center space-y-3">
      <p role="status" className="text-sm">{t.loadCancelled}</p>
      <button type="button" onClick={() => setTableRetry((n) => n + 1)}
        className="px-4 py-2 bg-black hover:bg-neutral-800 text-white border border-black dark:border-neutral-400 rounded-sm font-semibold text-sm focus:outline-none">
        {t.retry}</button>
    </div>
  ) : (
    <ProgressPanel progress={tableProgress} labels={progressLabels} cancelLabel={t.cancel}
      onCancel={() => tableAbortRef.current?.abort()} />
  );

  if (indexError) return <div role="alert" className="bg-rose-50 dark:bg-rose-950 border border-rose-200 dark:border-rose-800 rounded-sm p-5 text-sm text-rose-900 dark:text-rose-100">converter/index.json: {indexError}</div>;
  if (!index || !entryA || !entryB) {
    if (indexCancelled) return (
      <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-8 text-center space-y-3">
        <p role="status" className="text-sm">{t.loadCancelled}</p>
        <button type="button" onClick={() => setIndexRetry((n) => n + 1)}
          className="px-4 py-2 bg-black hover:bg-neutral-800 text-white border border-black dark:border-neutral-400 rounded-sm font-semibold text-sm focus:outline-none">
          {t.retry}</button>
      </div>
    );
    return <ProgressPanel progress={indexProgress} labels={progressLabels} cancelLabel={t.cancel}
      onCancel={() => indexAbortRef.current?.abort()} />;
  }

  const textCls = large ? 'text-xl leading-relaxed' : 'text-base leading-relaxed';
  const errNote = (msg: string) => <div className="text-xs text-rose-700 dark:text-rose-300">{msg}</div>;

  return (
    <div className="space-y-4" lang={lang}>
      <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-3 sm:p-5 space-y-3">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div className="min-w-0">
            <h1 className="text-xl sm:text-2xl font-bold text-neutral-900 dark:text-neutral-50 break-words">{t.title}</h1>
          </div>
          <div className="flex items-center gap-2 shrink-0">
            <div role="group" aria-label="Language / 言語" className="flex border border-neutral-300 dark:border-neutral-600 rounded-sm overflow-hidden">
              {(['ja', 'en'] as const).map((l) => (
                <button key={l} type="button" aria-pressed={lang === l} onClick={() => setLang(l)}
                  className={`px-3 py-1.5 text-sm focus:outline-none ${lang === l ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-semibold tg-selected' : 'bg-white dark:bg-neutral-900 hover:bg-neutral-50 dark:hover:bg-neutral-800'}`}>{l === 'ja' ? '日本語' : 'English'}</button>
              ))}
            </div>
            <label htmlFor="generator-large-text" className="text-sm inline-flex items-center gap-1.5">
              <input id="generator-large-text" type="checkbox" checked={large} onChange={(ev) => setLarge(ev.target.checked)} className="w-4 h-4" />{t.large}
            </label>
          </div>
        </div>

        <div role="group" aria-label={t.title} className="grid grid-cols-2 gap-2">
          {([['generate', t.generate], ['restore', t.restore]] as const).map(([m, label]) => (
            <button key={m} aria-pressed={mode === m} type="button" onClick={() => setMode(m)}
              className={`py-2 px-3 rounded-sm border text-sm sm:text-base font-semibold focus:outline-none ${mode === m ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 border-black dark:border-neutral-100 tg-selected' : 'bg-white dark:bg-neutral-900 border-neutral-300 dark:border-neutral-600 hover:bg-neutral-50 dark:hover:bg-neutral-800'}`}>
              {label}
            </button>
          ))}
        </div>

        <div className="space-y-1.5">
          <label htmlFor="generator-input" className="text-sm font-semibold text-neutral-800 dark:text-neutral-100">{mode === 'generate' ? t.inputGen : t.inputRes}</label>
          <textarea id="generator-input" value={text} onChange={(ev) => setText(ev.target.value)} rows={2}
            className={`w-full border border-neutral-300 dark:border-neutral-600 rounded-sm px-3 py-2 bg-white dark:bg-neutral-900 focus:outline-none ${textCls}`} />
        </div>

        <div className="grid md:grid-cols-[1fr_auto_1fr] gap-3 items-start">
          <CharsetSelect label={mode === 'generate' ? t.aGen : t.aRes} items={pickerItems} value={entryA.id}
            onChange={(id) => { setUrlNotice(null); setAId(id); }} searchPlaceholder={t.search}
            showingText={showingText} cap={100} major={majorOptions} selectedMeta={entryMeta(entryA)} />
          <button type="button" aria-label={t.swap} title={t.swap} onClick={() => { setAId(entryB.id); setBId(entryA.id); }}
            className="tg-swap-btn md:self-center border border-neutral-300 dark:border-neutral-600 rounded-sm hover:bg-neutral-50 dark:hover:bg-neutral-800 justify-self-center focus:outline-none">
            <ArrowLeftRight aria-hidden />{t.swapShort}
          </button>
          <CharsetSelect label={mode === 'generate' ? t.bGen : t.bRes} items={pickerItems} value={entryB.id}
            onChange={(id) => { setUrlNotice(null); setBId(id); }} searchPlaceholder={t.search}
            showingText={showingText} cap={100} major={majorOptions} selectedMeta={entryMeta(entryB)} />
        </div>

        {urlNotice && <div className="text-xs text-amber-700 dark:text-amber-300 break-words" role="status">{urlNotice}</div>}
        <div className="flex flex-wrap items-center gap-2 text-sm">
          {level !== null && <span className="border border-neutral-300 dark:border-neutral-600 rounded-sm px-2.5 py-1.5 font-mono break-words">{t.levelBadge} A→B: {level}</span>}
          <button type="button" onClick={() => copyText('url', `${window.location.origin}${window.location.pathname}${buildGeneratorPageQuery({ text, aId: entryA.id, bId: entryB.id, mode, lang })}`)}
            className="border border-neutral-300 dark:border-neutral-600 rounded-sm px-2.5 py-1.5 inline-flex items-center gap-1.5 hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none">
            <Link2 className="w-4 h-4" aria-hidden />{copied === 'url' ? t.copied : t.share}</button>
          {(entryA.kind !== 'encoding' || entryB.kind !== 'encoding') && <span className="text-amber-800 dark:text-amber-200 text-xs break-words">{t.approxNote}</span>}
        </div>

      </div>

      {loadError ? (
        <div role="alert" className="bg-rose-50 dark:bg-rose-950 border border-rose-200 dark:border-rose-800 rounded-sm p-4 text-sm text-rose-900 dark:text-rose-100">{loadError}</div>
      ) : mode === 'generate' ? (
        !result ? loadingPanel : (
          <>
            <ResultSummary label={t.resultGen} text={cpsToVisible(result.mojibakeCps)} emptyLabel={t.empty}
              copied={copied} onCopy={copyText} copyId="mojibake" copyValue={cpsToText(result.mojibakeCps)}
              copyLabel={t.copy} copiedLabel={t.copied} jumpLabel={t.jumpToResult} active={active} large={large} />
            <VerdictBanner tone={result.bytesEqual ? 'ok' : 'ng'}>
              {result.bytesEqual ? t.okMsg : t.ngMsg}
              {result.firstDiff >= 0 ? (lang === 'ja' ? `（${t.firstDiff} ${result.firstDiff}${t.byteAt}）` : ` (${t.firstDiff} ${result.firstDiff})`) : ''}{lang === 'ja' ? '。' : '. '}{result.recoveredEqual ? t.recoveredSame : t.recoveredDiff}{lang === 'ja' ? '。' : '.'}
            </VerdictBanner>
            <ConversionStages copied={copied} onCopy={copyText} copyLabel={t.copy} copiedLabel={t.copied}
              emptyLabel={t.empty} large={large} stages={[
                { title: `${t.stage1} — ${entryA.name}`, kind: 'hex', bytes: result.originalBytes,
                  note: result.unmappedInput.length > 0 ? errNote(`${t.unmapped} ${result.unmappedInput.length}`) : undefined,
                  copyLabel: 'hexA', copyValue: bytesToHex(result.originalBytes) },
                { title: `${t.stage2} — ${entryB.name}`, kind: 'text', text: cpsToVisible(result.mojibakeCps),
                  note: result.decodeErrors > 0 ? errNote(`${t.decodeErr} ${result.decodeErrors}`) : undefined,
                  copyLabel: 'mojibake', copyValue: cpsToText(result.mojibakeCps) },
                { title: `${t.stage3} — ${entryB.name}`, kind: 'hex', bytes: result.resavedBytes, diffAt: result.firstDiff,
                  note: result.unmappedResave.length > 0 ? errNote(`${t.unmapped} ${result.unmappedResave.length}`) : undefined,
                  copyLabel: 'hexB', copyValue: bytesToHex(result.resavedBytes) },
                { title: `${t.stage4} — ${entryA.name}`, kind: 'text', text: cpsToVisible(result.recoveredCps),
                  note: result.recoverErrors > 0 ? errNote(`${t.decodeErr} ${result.recoverErrors}`) : undefined,
                  copyLabel: 'recovered', copyValue: cpsToText(result.recoveredCps) },
              ]} />
          </>
        )
      ) : (
        <>
          {!restoreOne ? loadingPanel : (
            <>
            <ResultSummary label={t.resultRes} text={cpsToVisible(restoreOne.cps)} emptyLabel={t.empty}
              copied={copied} onCopy={copyText} copyId="restored" copyValue={cpsToText(restoreOne.cps)}
              copyLabel={t.copy} copiedLabel={t.copied} jumpLabel={t.jumpToResult} active={active} large={large} />
            <ConversionStages copied={copied} onCopy={copyText} copyLabel={t.copy} copiedLabel={t.copied}
              emptyLabel={t.empty} large={large} stages={[
                { title: `${t.restoreStage1} — ${entryB.name}`, kind: 'hex', bytes: restoreOne.bytes,
                  note: restoreOne.unmapped.length > 0 ? errNote(`${t.unmapped} ${restoreOne.unmapped.length}`) : undefined,
                  copyLabel: 'restoreHex', copyValue: bytesToHex(restoreOne.bytes) },
                { title: `${t.restoreStage2} — ${entryA.name}`, kind: 'text', text: cpsToVisible(restoreOne.cps),
                  note: restoreOne.errors > 0 ? errNote(`${t.decodeErr} ${restoreOne.errors}`) : undefined,
                  copyLabel: 'restored', copyValue: cpsToText(restoreOne.cps) },
              ]} />
            </>
          )}
          <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-4 space-y-3">
            {searching ? (
              <div aria-busy="true">
                <p className="text-sm font-semibold text-neutral-800 dark:text-neutral-100 mb-2">{t.searching}</p>
                <ProgressPanel progress={searchProgress} labels={progressLabels} cancelLabel={t.cancel}
                  onCancel={() => searchAbortRef.current?.abort()} />
              </div>
            ) : (
              <button type="button" onClick={searchCandidates}
                className="px-4 py-2.5 bg-black hover:bg-neutral-800 text-white border border-black dark:border-neutral-400 rounded-sm font-semibold text-sm focus:outline-none">
                {t.tryRestore}</button>
            )}
            {searchNotice && (
              <p role="status" className="text-sm text-amber-800 dark:text-amber-200 bg-amber-50 dark:bg-amber-950 border border-amber-200 dark:border-amber-800 rounded-sm p-3 break-words">{searchNotice}</p>
            )}
            {!searching && candidatesSearched && candidates.length === 0 && (
              <p role="status" className="text-sm text-neutral-700 dark:text-neutral-200 bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 rounded-sm p-3 break-words">{t.noCandidates}</p>
            )}
            {candidates.length > 0 && (
              <div className="space-y-2">
                <h2 className="text-sm font-bold text-neutral-900 dark:text-neutral-50 break-words">{t.candidates}</h2>
                <ol className="space-y-2">
                  {candidates.map((c, i) => (
                    <li key={`${c.a.id}-${c.b.id}-${i}`} className="border border-neutral-200 dark:border-neutral-700 rounded-sm p-3 flex flex-wrap items-start gap-3">
                      <div className="min-w-0 flex-1">
                        <div className={`${textCls} break-words whitespace-pre-wrap`}>{cpsToVisible(c.cps) || t.empty}</div>
                        <div className="text-xs text-neutral-600 dark:text-neutral-300 font-mono mt-1 break-all">
                          B={c.b.name} → A={c.a.name} · {t.score} {c.score} · {t.errors} {c.errors}</div>
                      </div>
                      <div className="flex gap-1.5 shrink-0">
                        <button type="button" aria-label={`${t.candidates} ${i + 1}: ${t.copy}`} onClick={() => copyText(`cand${i}`, c.text)} className="text-xs border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-1.5 hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none">
                          {copied === `cand${i}` ? t.copied : t.copy}</button>
                        <button type="button" onClick={() => { setAId(c.a.id); setBId(c.b.id); }} className="text-xs border border-neutral-800 text-neutral-800 dark:text-neutral-200 rounded-sm px-2 py-1.5 hover:bg-neutral-100 dark:hover:bg-neutral-800 focus:outline-none">{t.useThis}</button>
                      </div>
                    </li>
                  ))}
                </ol>
              </div>
            )}
          </div>
        </>
      )}
      {/* Candidates and details come after input, selection and result:
          the executable path stays at the top of the screen. */}
      <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-3 sm:p-5 space-y-4">
        <p className="text-sm text-neutral-700 dark:text-neutral-200 max-w-3xl break-words">{t.sub}</p>
        {mode === 'restore' && <p className="text-sm text-neutral-700 dark:text-neutral-200 bg-amber-50 dark:bg-amber-950 border border-amber-200 dark:border-amber-800 rounded-sm p-3 leading-relaxed">{t.restoreHelp}</p>}

          {/* Input examples are a candidate list: ruled rows in a grid,
              each with a radio-style marker, not a wrap of pills. */}
          <div>
            <div className="text-xs font-semibold text-neutral-600 dark:text-neutral-300 mb-1.5">{t.samples}</div>
            <ul className="grid sm:grid-cols-2 lg:grid-cols-4 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600" aria-label={t.samples}>
              {SAMPLE_TEXTS.map((s) => (
                <li key={s} className="min-w-0">
                  <button type="button" aria-pressed={text === s} onClick={() => setText(s)}
                    className={`w-full h-full px-2.5 py-2 text-xs break-words text-left flex items-start gap-2 focus:outline-none ${text === s
                      ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-semibold tg-selected'
                      : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 hover:bg-neutral-50 dark:hover:bg-neutral-800'}`}>
                    <span aria-hidden className={`tg-radio-marker mt-0.5 rounded-full border ${text === s ? 'border-2 border-white bg-neutral-800 outline outline-1 outline-neutral-800' : 'border-neutral-400 dark:border-neutral-500'}`} />
                    <span className="min-w-0">{s}</span>
                  </button>
                </li>
              ))}
            </ul>
          </div>
        <div aria-label={t.presets}>
          <div className="text-xs font-semibold text-neutral-600 dark:text-neutral-300 mb-1.5">{t.presets}</div>
          {/* Common combinations: ruled grid cells showing the pair and
              its sample text, so candidates can be compared in place. */}
          <ul className="grid sm:grid-cols-2 lg:grid-cols-4 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600">
            {GENERATOR_PRESETS.map((p) => {
              const selected = mode === 'generate' && text === p.text && entryA.id === p.aId && entryB.id === p.bId;
              return (
                <li key={p.labelEn} className="min-w-0">
                  <button type="button" aria-pressed={selected}
                    onClick={() => { setMode('generate'); setText(p.text); setAId(p.aId); setBId(p.bId); }}
                    className={`w-full h-full px-2.5 py-2 break-words text-left focus:outline-none ${selected
                      ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 tg-selected'
                      : 'bg-white dark:bg-neutral-900 text-neutral-800 dark:text-neutral-100 hover:bg-neutral-50 dark:hover:bg-neutral-800'}`}>
                    <span className={`block text-xs sm:text-sm ${selected ? 'font-bold' : 'font-medium'}`}>{lang === 'ja' ? p.labelJa : p.labelEn}</span>
                    <span className={`block text-[11px] mt-0.5 break-words ${selected ? 'text-neutral-700' : 'text-neutral-500 dark:text-neutral-400'}`}>{p.text}</span>
                  </button>
                </li>
              );
            })}
          </ul>
        </div>

        <details className="border border-neutral-200 dark:border-neutral-700 rounded-sm">
          <summary className="text-xs font-semibold text-neutral-600 dark:text-neutral-300 px-3 py-2.5 cursor-pointer rounded-sm focus:outline-none">{t.filterByCategory} · {t.filterNote}{activeFilterCount > 0 ? `（${t.filterActive}: ${activeFilterCount}）` : ''}</summary>
          <div className="px-3 pb-3 space-y-2">
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-2">
              <label htmlFor="generator-filter-level" className="text-xs font-semibold text-neutral-700 dark:text-neutral-200">{t.level}
                <select id="generator-filter-level" aria-label={t.level} value={filter.level === null ? 'all' : String(filter.level)}
                  onChange={(ev) => setFilter({ ...filter, level: ev.target.value === 'all' ? null : Number(ev.target.value) })}
                  className="mt-1 w-full border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-2 text-sm bg-white dark:bg-neutral-900 focus:outline-none">
                  <option value="all">{t.all}</option>
                  <option value="0">L0 {t.l0}</option>
                  <option value="1">L1 {t.l1}</option>
                  <option value="2">L2 {t.l2}</option>
                  <option value="3">L3 {t.l3}</option>
                  <option value="4">L2+ {t.l4}</option>
                </select></label>
              <label htmlFor="generator-filter-kind" className="text-xs font-semibold text-neutral-700 dark:text-neutral-200">{t.kind}
                <select id="generator-filter-kind" aria-label={t.kind} value={filter.kind} onChange={(ev) => setFilter({ ...filter, kind: ev.target.value })}
                  className="mt-1 w-full border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-2 text-sm bg-white dark:bg-neutral-900 focus:outline-none">
                  <option value="all">{t.all}</option><option value="encoding">{t.kindEncoding}</option>
                  <option value="charset-table">{t.kindCharsetTable}</option><option value="game-font-table">{t.kindGameFont}</option>
                  <option value="approx-model">{t.kindApprox}</option>
                </select></label>
              <label htmlFor="generator-filter-model" className="text-xs font-semibold text-neutral-700 dark:text-neutral-200">{t.model}
                <select id="generator-filter-model" aria-label={t.model} value={filter.model} onChange={(ev) => setFilter({ ...filter, model: ev.target.value })}
                  className="mt-1 w-full border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-2 text-sm bg-white dark:bg-neutral-900 focus:outline-none">
                  <option value="all">{t.all}</option>
                  <option value="SBCS">{lang === 'ja' ? 'SBCS（1バイト文字）' : 'SBCS (single-byte)'}</option>
                  <option value="MBCS">{lang === 'ja' ? 'MBCS（多バイト文字）' : 'MBCS (multi-byte)'}</option>
                  <option value="EBCDIC">EBCDIC</option><option value="UTF">UTF</option>
                  <option value="STATEFUL">{t.modelStateful}</option>
                </select></label>
              <label htmlFor="generator-filter-family" className="text-xs font-semibold text-neutral-700 dark:text-neutral-200">{t.family}
                <select id="generator-filter-family" aria-label={t.family} value={filter.family} onChange={(ev) => setFilter({ ...filter, family: ev.target.value })}
                  className="mt-1 w-full border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-2 text-sm bg-white dark:bg-neutral-900 focus:outline-none">
                  <option value="all">{t.all}</option>
                  {FAMILIES.map((f) => <option key={f.key} value={f.key}>{lang === 'ja' ? f.ja : f.en}</option>)}
                </select></label>
            </div>
            <div className="flex flex-wrap gap-2">
              <button type="button" onClick={() => randomPair(filter)} className="px-3 py-2 text-sm border border-neutral-800 text-neutral-800 dark:text-neutral-200 rounded-sm inline-flex items-center gap-1.5 hover:bg-neutral-100 dark:hover:bg-neutral-800 focus:outline-none">
                <Dices className="w-4 h-4" aria-hidden />{t.random}</button>
              <button type="button" onClick={() => randomPair({ ...filter, level: 4 })} className="px-3 py-2 text-sm border border-neutral-300 dark:border-neutral-600 rounded-sm hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none">
                {t.randomSafe}</button>
              <button type="button" onClick={() => randomPair({ ...filter, level: 0 })} className="px-3 py-2 text-sm border border-neutral-300 dark:border-neutral-600 rounded-sm hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none">
                {t.randomDanger}</button>
              {activeFilterCount > 0 && (
                <button type="button" onClick={() => { setFilter({ ...EMPTY_FILTER }); setNotice(null); }}
                  className="px-3 py-2 text-sm border border-neutral-300 dark:border-neutral-600 rounded-sm hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none">
                  {t.resetFilters}（{t.filterActive}: {activeFilterCount}）</button>
              )}
              {notice && <span role="status" className="text-sm text-rose-700 dark:text-rose-300 self-center break-words">{notice}</span>}
            </div>
            <p className="text-xs text-neutral-600 dark:text-neutral-300 leading-relaxed">{t.levelHelp}</p>
          </div>
        </details>
      </div>
    </div>
  );
};

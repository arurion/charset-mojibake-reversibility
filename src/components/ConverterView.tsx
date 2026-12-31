import React, { useEffect, useMemo, useRef, useState } from 'react';
import { ArrowLeftRight, Link2 } from 'lucide-react';
import type { CanonicalCharset } from '../types/charset';
import {
  STATEFUL_DRIVERS,
  buildConverterQuery,
  bytesToHex,
  cpsToText,
  cpsToVisible,
  isAbortError,
  loadConverterAux,
  loadConverterIndex,
  loadConverterTable,
  parseConverterQuery,
  runConversion,
  type AuxTables,
  type ConverterEntry,
  type ConverterIndex,
  type LoadProgress,
  type ResolvedCharset,
} from '../lib/converterEngine';
import {
  CharsetSelect, ConversionStages, ProgressPanel, ResultSummary, VerdictBanner,
  readSessionState, useCopyFeedback, useHistorySync,
  type CharsetOptionItem, type ProgressLabels,
} from './ConversionShared';

interface ConverterViewProps {
  charsets: CanonicalCharset[];
  matrixRows?: string[];
  active: boolean;
}

const needsAux = (e: ConverterEntry | undefined) =>
  !!e?.driver && STATEFUL_DRIVERS.has(e.driver);
const SESSION_KEY = 'charset-lab:converter';
const PROGRESS_LABELS: ProgressLabels = {
  download: 'ダウンロード中（通信量）', expand: '圧縮を展開中（通信量ではありません）', parse: '読み取り中',
  compile: '変換表を準備中', search: '確認中', approx: '約',
};

interface ConverterSession { text: string; aId: string; bId: string }

export const ConverterView: React.FC<ConverterViewProps> = ({ charsets, matrixRows, active }) => {
  const [index, setIndex] = useState<ConverterIndex | null>(null);
  const [indexError, setIndexError] = useState<string | null>(null);
  const [indexProgress, setIndexProgress] = useState<LoadProgress | null>(null);
  const [indexCancelled, setIndexCancelled] = useState(false);
  const [indexRetry, setIndexRetry] = useState(0);
  const indexAbortRef = useRef<AbortController | null>(null);
  // Initial state: URL wins, then the previous session, then defaults.
  const urlState = useMemo(
    () => (typeof window !== 'undefined' ? parseConverterQuery(window.location.search) : {}),
    [],
  );
  const session = useMemo(
    () => (typeof window !== 'undefined' ? readSessionState<ConverterSession>(SESSION_KEY) : null),
    [],
  );
  const [inputText, setInputText] = useState(
    urlState.text ?? (typeof session?.text === 'string' ? session.text : 'こんにちは世界'));
  const [aId, setAId] = useState(
    urlState.aId ?? (typeof session?.aId === 'string' ? session.aId : 'std:utf-8'));
  const [bId, setBId] = useState(
    urlState.bId ?? (typeof session?.bId === 'string' ? session.bId : 'unicode:VENDORS/MICSFT/WINDOWS/CP932'));
  const [resolved, setResolved] = useState<Record<string, ResolvedCharset>>({});
  const [aux, setAux] = useState<AuxTables | null>(null);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [tableProgress, setTableProgress] = useState<LoadProgress | null>(null);
  const [tableCancelled, setTableCancelled] = useState(false);
  const [tableRetry, setTableRetry] = useState(0);
  const tableAbortRef = useRef<AbortController | null>(null);
  const [copied, copyText] = useCopyFeedback();
  const [urlNotice, setUrlNotice] = useState<string | null>(null);

  useEffect(() => {
    let ignore = false;
    const controller = new AbortController();
    indexAbortRef.current = controller;
    setIndexCancelled(false); setIndexError(null);
    loadConverterIndex({
      signal: controller.signal, onProgress: setIndexProgress, label: '変換表の一覧',
    }).then((data) => { if (!ignore) { setIndex(data); setIndexProgress(null); } })
      .catch((err) => {
        if (ignore) return;
        if (isAbortError(err)) setIndexCancelled(true);
        else setIndexError(err instanceof Error ? err.message : '変換表インデックスの読み込みに失敗しました');
      });
    // Do not abort on unmount: the shared cache keeps the load for the
    // next visit. Only the cancel button aborts.
    return () => { ignore = true; };
  }, [indexRetry]);

  const entries = useMemo(() => index?.entries ?? [], [index]);
  const entryA = entries.find((e) => e.id === aId) ?? entries[0];
  const entryB =
    entries.find((e) => e.id === bId) ?? entries[1] ?? entries[0];

  // Keep ids valid once the index arrives (defaults may not exist).
  // Initial ?a=<id>&b=<id> (e.g. linked from another tab) is read into
  // aId/bId above; if such an id has no converter table, say so instead
  // of silently swapping it when the URL is re-synced below.
  useEffect(() => {
    if (!index || entries.length === 0) return;
    const missing = [urlState.aId, urlState.bId].filter(
      (id): id is string => !!id && !entries.some((e) => e.id === id),
    );
    if (missing.length > 0) {
      setUrlNotice(
        `URLで指定された文字コード（${missing.join('、')}）は変換表にないため、別の表に置き換えました。`,
      );
    }
    if (!entries.some((e) => e.id === aId)) setAId(entries[0].id);
    if (!entries.some((e) => e.id === bId)) {
      setBId((entries[1] ?? entries[0]).id);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [index]);

  const idsValid = !!entryA && !!entryB
    && entries.some((e) => e.id === aId) && entries.some((e) => e.id === bId);
  useHistorySync({
    query: entryA && entryB
      ? buildConverterQuery({ text: inputText, aId: entryA.id, bId: entryB.id })
      : '',
    sessionKey: SESSION_KEY,
    sessionValue: { text: inputText, aId, bId } satisfies ConverterSession,
    enabled: idsValid,
    active,
    tab: 'converter',
    onPopState: (search) => {
      const next = parseConverterQuery(search);
      if (next.text !== undefined) setInputText(next.text);
      const missing: string[] = [];
      if (next.aId) {
        if (entries.length === 0 || entries.some((e) => e.id === next.aId)) setAId(next.aId);
        else missing.push(next.aId);
      }
      if (next.bId) {
        if (entries.length === 0 || entries.some((e) => e.id === next.bId)) setBId(next.bId);
        else missing.push(next.bId);
      }
      setUrlNotice(
        missing.length > 0
          ? `URLで指定された文字コード（${missing.join('、')}）は変換表にないため、現在の表のままにしました。`
          : null,
      );
    },
  });

  // Lazy-load the selected tables (and aux for stateful drivers),
  // chunked with progress; the cancel button aborts the download.
  useEffect(() => {
    if (!index || !entryA || !entryB) return;
    const needTable = [entryA, entryB].some((e) => !e.driver && !resolved[e.id]);
    const needAux = (needsAux(entryA) || needsAux(entryB)) && !aux && !!index.aux;
    if (!needTable && !needAux) return;
    let ignore = false;
    const controller = new AbortController();
    tableAbortRef.current = controller;
    setLoadError(null); setTableCancelled(false);
    (async () => {
      for (const entry of [entryA, entryB]) {
        if (entry.driver || resolved[entry.id]) continue;
        const table = await loadConverterTable(entry, {
          signal: controller.signal, onProgress: setTableProgress,
        });
        if (!ignore) setResolved((prev) => ({ ...prev, [entry.id]: { entry, table } }));
      }
      if (needAux) {
        const loaded = await loadConverterAux(index, {
          signal: controller.signal, onProgress: setTableProgress, label: '補助表',
        });
        if (!ignore) setAux(loaded);
      }
      if (!ignore) setTableProgress(null);
    })().catch((err) => {
      if (ignore) return;
      if (isAbortError(err)) setTableCancelled(true);
      else setLoadError(err instanceof Error ? err.message : '変換表の読み込みに失敗しました');
    });
    return () => { ignore = true; };
    // resolved/aux are outputs of this effect; entry ids + retry drive it.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [index, entryA?.id, entryB?.id, tableRetry]);

  const rcA: ResolvedCharset | null = entryA
    ? entryA.driver
      ? { entry: entryA, table: null }
      : (resolved[entryA.id] ?? null)
    : null;
  const rcB: ResolvedCharset | null = entryB
    ? entryB.driver
      ? { entry: entryB, table: null }
      : (resolved[entryB.id] ?? null)
    : null;
  const auxReady = !(needsAux(entryA) || needsAux(entryB)) || aux !== null;

  const result = useMemo(() => {
    if (!rcA || !rcB || !auxReady) return null;
    try {
      return runConversion(inputText, rcA, rcB, aux);
    } catch {
      return null;
    }
  }, [inputText, rcA, rcB, aux, auxReady]);

  const level = useMemo(() => {
    if (!matrixRows || !entryA || !entryB) return null;
    const ia = charsets.findIndex((c) => c.id === entryA.id);
    const ib = charsets.findIndex((c) => c.id === entryB.id);
    if (ia < 0 || ib < 0 || !matrixRows[ia]) return null;
    const ch = matrixRows[ia].charAt(ib);
    return ch === '' ? null : Number(ch);
  }, [matrixRows, charsets, entryA, entryB]);

  const pickerItems: CharsetOptionItem[] = useMemo(() => entries.map((e) => ({
    id: e.id,
    label: `${e.name} (${e.id})`,
    searchText: `${e.id} ${e.name} ${e.source} ${e.aliases.join(' ')}`.toLowerCase(),
  })), [entries]);
  const entryMeta = (entry: ConverterEntry) => (
    <div className="text-[11px] text-neutral-500 dark:text-neutral-400 font-mono break-all">
      {entry.model_type} · {entry.source} · 定義 {entry.defined_count.toLocaleString()}
      {entry.driver ? ` · 専用方式 ${entry.driver}` : ''}
      {entry.kind !== 'encoding' ? ` · ${entry.kind === 'charset-table' ? '文字集合表' : entry.kind === 'game-font-table' ? 'ゲームフォント表' : entry.kind === 'approx-model' ? '近似モデル' : entry.kind}` : ''}
      {entry.aliases.length > 1 ? ` · 別名 ${entry.aliases.length}件` : ''}
    </div>
  );
  const showingText = (shown: number, total: number, forced: boolean) =>
    `全${total.toLocaleString()}件中${shown.toLocaleString()}件表示`
    + (total > shown ? '（検索で絞り込めます）' : '')
    + (forced ? '（選択中の1件を含む）' : '')
    + (total === 0 ? '。該当する文字コードがありません' : '');
  const loadingPanel = tableCancelled ? (
    <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-6 text-center space-y-3">
      <p role="status" className="text-sm">読み込みを中止しました。</p>
      <button type="button" onClick={() => setTableRetry((n) => n + 1)}
        className="px-4 py-2 bg-black hover:bg-neutral-800 text-white border border-black dark:border-neutral-400 rounded-sm font-semibold text-sm focus:outline-none">
        もう一度読み込む</button>
    </div>
  ) : (
    <ProgressPanel progress={tableProgress} labels={PROGRESS_LABELS} cancelLabel="中止"
      onCancel={() => tableAbortRef.current?.abort()} />
  );

  if (indexError) {
    return (
      <div className="bg-rose-50 dark:bg-rose-950 border border-rose-200 dark:border-rose-800 rounded-sm p-5 text-sm text-rose-900 dark:text-rose-100 space-y-1">
        <div>変換表インデックスを読めませんでした: {indexError}</div>
        <div className="text-xs">
          データ生成後に <code className="font-mono">python3 scripts/export_converter_data.py</code>{' '}
          を実行すると <code className="font-mono">public/converter/</code> が作られます。
        </div>
      </div>
    );
  }
  if (!index || !entryA || !entryB) {
    if (indexCancelled) {
      return (
        <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-8 text-center space-y-3">
          <p role="status" className="text-sm">読み込みを中止しました。</p>
          <button type="button" onClick={() => setIndexRetry((n) => n + 1)}
            className="px-4 py-2 bg-black hover:bg-neutral-800 text-white border border-black dark:border-neutral-400 rounded-sm font-semibold text-sm focus:outline-none">
            もう一度読み込む</button>
        </div>
      );
    }
    return <ProgressPanel progress={indexProgress} labels={PROGRESS_LABELS} cancelLabel="中止"
      onCancel={() => indexAbortRef.current?.abort()} />;
  }

  const errNote = (msg: string) => <div className="text-xs text-rose-700 dark:text-rose-300">{msg}</div>;

  return (
    <div className="space-y-4">
      <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-4 space-y-3">
        <div className="flex flex-wrap items-baseline gap-x-3 gap-y-1">
          <h2 className="text-base font-bold text-neutral-900 dark:text-neutral-50">全表相互変換</h2>
          <span className="text-xs text-neutral-500 dark:text-neutral-400">
            全{index.canonical_total.toLocaleString()}表中{' '}
            {index.exported.toLocaleString()}表対応
            {index.partial ? '（部分エクスポート）' : ''}
            {index.missing_count > 0 ? ` · 未対応 ${index.missing_count}表` : ''}
          </span>
        </div>
        <div className="space-y-1.5">
          <label htmlFor="converter-input-text" className="text-xs font-semibold text-neutral-700 dark:text-neutral-200">
            入力テキスト（Aで書かれたつもり）
          </label>
          <textarea
            id="converter-input-text"
            value={inputText}
            onChange={(ev) => setInputText(ev.target.value)}
            rows={2}
            className="w-full border border-neutral-300 dark:border-neutral-600 rounded-sm px-2.5 py-1.5 text-sm bg-white dark:bg-neutral-900"
          />
        </div>
        <div className="grid md:grid-cols-[1fr_auto_1fr] gap-3 items-start">
          <CharsetSelect
            label="A: 元の文字コード"
            items={pickerItems}
            value={entryA.id}
            onChange={(id) => { setUrlNotice(null); setAId(id); }}
            searchPlaceholder="名前・ID・出典で検索"
            showingText={showingText}
            selectedMeta={entryMeta(entryA)}
          />
          <button
            type="button"
            onClick={() => {
              setAId(entryB.id);
              setBId(entryA.id);
            }}
            className="tg-swap-btn md:self-center border border-neutral-300 dark:border-neutral-600 rounded-sm hover:bg-neutral-50 dark:hover:bg-neutral-800 justify-self-center"
            title="AとBを入れ替え"
            aria-label="AとBを入れ替え"
          >
            <ArrowLeftRight aria-hidden /> 入替
          </button>
          <CharsetSelect
            label="B: 誤読する文字コード"
            items={pickerItems}
            value={entryB.id}
            onChange={(id) => { setUrlNotice(null); setBId(id); }}
            searchPlaceholder="名前・ID・出典で検索"
            showingText={showingText}
            selectedMeta={entryMeta(entryB)}
          />
        </div>
        {urlNotice && (
          <div className="text-xs text-amber-700 dark:text-amber-300 break-words" role="status">
            {urlNotice}
          </div>
        )}
        <div className="flex flex-wrap items-center gap-2 text-xs">
          {level !== null && (
            <span className="border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-1 font-mono">
              可逆性レベル A→B: {level}
              {level === 0
                ? '（壊れる入力が存在）'
                : level === 1
                  ? '（バイト列は無欠損）'
                  : level === 2
                    ? '（無欠損＋制御位置に化けない）'
                    : '（制御位置・意味まで一致）'}
            </span>
          )}
          <button
            type="button"
            onClick={() =>
              copyText(
                'url',
                `${window.location.origin}${window.location.pathname}${buildConverterQuery({
                  text: inputText,
                  aId: entryA.id,
                  bId: entryB.id,
                })}`,
              )
            }
            className="border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-1 inline-flex items-center gap-1 hover:bg-neutral-50 dark:hover:bg-neutral-800"
          >
            <Link2 className="w-3 h-3" />
            {copied === 'url' ? 'コピー済み' : '共有URLをコピー'}
          </button>
          {(entryA.kind !== 'encoding' || entryB.kind !== 'encoding') && (
            <span className="text-amber-700 dark:text-amber-300">
              近似モデル／文字集合表／ゲームフォント表を含むため、実機の符号化とは異なる場合があります
            </span>
          )}
        </div>
      </div>

      {loadError ? (
        <div className="bg-rose-50 dark:bg-rose-950 border border-rose-200 dark:border-rose-800 rounded-sm p-4 text-sm text-rose-900 dark:text-rose-100">
          変換表の読み込みエラー: {loadError}
        </div>
      ) : !result ? (
        loadingPanel
      ) : (
        <>
          <ResultSummary label="文字化け結果" text={cpsToVisible(result.mojibakeCps)} emptyLabel="（空）"
            copied={copied} onCopy={copyText} copyId="mojibake" copyValue={cpsToText(result.mojibakeCps)}
            copyLabel="コピー" copiedLabel="コピー済み" jumpLabel="結果へ" active={active} />
          <VerdictBanner tone={result.bytesEqual ? 'ok' : 'ng'}>
            この入力では{result.bytesEqual ? 'バイト列が完全に戻ります' : 'バイト列が変わります'}
            {result.firstDiff >= 0 ? `（最初の相違: ${result.firstDiff}バイト目）` : ''}
            。戻したテキストは入力と{result.recoveredEqual ? '一致' : '不一致'}です。
            {level !== null && level >= 1 && !result.bytesEqual
              ? ' レベルが1以上でも、表に無い文字の置換などでこの入力が壊れることがあります。'
              : ''}
            {level === 0 && result.bytesEqual
              ? ' レベル0でも、この入力に限れば戻ります。'
              : ''}
          </VerdictBanner>

          <ConversionStages copied={copied} onCopy={copyText} copyLabel="コピー" copiedLabel="コピー済み"
            emptyLabel="（空）" density="compact" stages={[
              { title: `A（${entryA.name}）でバイト列にする`, kind: 'hex', bytes: result.originalBytes,
                note: result.unmappedInput.length > 0 ? errNote(
                  `Aに無い文字 ${result.unmappedInput.length}件を '?' に置換: `
                  + result.unmappedInput.map((cp) => `U+${cp.toString(16).toUpperCase().padStart(4, '0')}`).join(' ')) : undefined,
                copyLabel: 'hexA', copyValue: bytesToHex(result.originalBytes) },
              { title: `B（${entryB.name}）で読む（文字化け）`, kind: 'text', text: cpsToVisible(result.mojibakeCps),
                note: result.decodeErrors > 0 ? errNote(`Bで読めないバイト ${result.decodeErrors}件を置換文字（U+FFFD）に置換`) : undefined,
                copyLabel: 'mojibake', copyValue: cpsToText(result.mojibakeCps) },
              { title: `B（${entryB.name}）で保存し直す`, kind: 'hex', bytes: result.resavedBytes, diffAt: result.firstDiff,
                note: result.unmappedResave.length > 0 ? errNote(`Bに無い文字 ${result.unmappedResave.length}件を '?' に置換`) : undefined,
                copyLabel: 'hexB', copyValue: bytesToHex(result.resavedBytes) },
              { title: `A（${entryA.name}）で読み直す（復元）`, kind: 'text', text: cpsToVisible(result.recoveredCps),
                note: result.recoverErrors > 0 ? errNote(`Aで読めないバイト ${result.recoverErrors}件を置換文字（U+FFFD）に置換`) : undefined,
                copyLabel: 'recovered', copyValue: cpsToText(result.recoveredCps) },
            ]} />
          <details className="border border-neutral-200 dark:border-neutral-700 rounded-sm">
            <summary className="text-xs font-semibold text-neutral-600 dark:text-neutral-300 px-3 py-2.5 cursor-pointer rounded-sm focus:outline-none">
              変換仕様（詳細）
            </summary>
            <p className="text-xs text-neutral-600 dark:text-neutral-300 leading-relaxed px-3 pb-3">
              表に無い文字は '?' に、読めないバイトは置換文字（U+FFFD）に置き換えて数えます。
              この画面の変換仕様では、符号化には往復語彙（|0）と符号化専用（|1/|4）の対応だけを使い、
              復号は最長一致です。状態遷移系（ISO-2022等）は専用ドライバで処理し、
              補助表は Python codecs 等から生成しています。
            </p>
          </details>
        </>
      )}
    </div>
  );
};

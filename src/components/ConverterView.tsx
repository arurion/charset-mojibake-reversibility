import React, { useEffect, useId, useMemo, useRef, useState } from 'react';
import { ArrowRight, CheckCircle2, Copy, Link2, XCircle } from 'lucide-react';
import type { CanonicalCharset } from '../types/charset';
import {
  STATEFUL_DRIVERS,
  buildConverterQuery,
  bytesToHex,
  compileAux,
  compileTable,
  cpsToText,
  cpsToVisible,
  parseConverterQuery,
  runConversion,
  type AuxTables,
  type CompiledTable,
  type ConverterEntry,
  type ConverterIndex,
  type ResolvedCharset,
  type TableData,
} from '../lib/converterEngine';

interface ConverterViewProps {
  charsets: CanonicalCharset[];
  matrixRows?: string[];
}

async function fetchJsonGz(url: string): Promise<unknown> {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`${url} HTTP ${res.status}`);
  if (!url.endsWith('.gz')) return res.json();
  if (typeof DecompressionStream === 'undefined') {
    throw new Error('このブラウザは gzip 展開 (DecompressionStream) に対応していません');
  }
  const stream = res.body!.pipeThrough(new DecompressionStream('gzip'));
  return new Response(stream).json();
}

const tableCache = new Map<string, Promise<CompiledTable>>();
function loadTable(entry: ConverterEntry): Promise<CompiledTable> {
  let p = tableCache.get(entry.id);
  if (!p) {
    p = fetchJsonGz(`./converter/${entry.file}`).then((raw) =>
      compileTable(raw as TableData),
    );
    tableCache.set(entry.id, p);
  }
  return p;
}

let auxPromise: Promise<AuxTables> | null = null;
function loadAux(index: ConverterIndex): Promise<AuxTables> {
  if (!auxPromise) {
    auxPromise = fetchJsonGz(`./converter/${index.aux!.file}`).then((raw) =>
      compileAux(raw as Record<string, TableData>),
    );
  }
  return auxPromise;
}

const needsAux = (e: ConverterEntry | undefined) =>
  !!e?.driver && STATEFUL_DRIVERS.has(e.driver);

function CharsetPicker({
  label,
  entries,
  value,
  onChange,
}: {
  label: string;
  entries: ConverterEntry[];
  value: string;
  onChange: (id: string) => void;
}) {
  const [filter, setFilter] = useState('');
  const uid = useId();
  const searchId = `${uid}-search`;
  const selectId = `${uid}-select`;
  const selected = entries.find((e) => e.id === value);
  const { options, total, selectedForced } = useMemo(() => {
    const q = filter.trim().toLowerCase();
    const list = q
      ? entries.filter(
          (e) =>
            e.id.toLowerCase().includes(q) ||
            e.name.toLowerCase().includes(q) ||
            e.source.toLowerCase().includes(q) ||
            e.aliases.some((a) => a.toLowerCase().includes(q)),
        )
      : entries;
    const head = list.slice(0, 80);
    if (selected && !head.some((e) => e.id === selected.id)) {
      return {
        options: [selected, ...head.slice(0, 79)],
        total: list.length,
        selectedForced: true,
      };
    }
    return { options: head, total: list.length, selectedForced: false };
  }, [entries, filter, selected]);
  return (
    <div className="space-y-1.5 min-w-0">
      <label htmlFor={selectId} className="text-xs font-semibold text-slate-700 break-words">
        {label}
      </label>
      <input
        id={searchId}
        aria-label={`${label}を名前・ID・出典で検索`}
        type="search"
        value={filter}
        onChange={(ev) => setFilter(ev.target.value)}
        placeholder="名前・ID・出典で検索"
        className="w-full border border-slate-300 rounded px-2.5 py-1.5 text-sm bg-white"
      />
      <select
        id={selectId}
        value={value}
        onChange={(ev) => onChange(ev.target.value)}
        className="w-full min-w-0 border border-slate-300 rounded px-2.5 py-1.5 text-sm bg-white font-mono"
      >
        {options.map((e) => (
          <option key={e.id} value={e.id}>
            {e.name} ({e.id})
          </option>
        ))}
      </select>
      <div className="text-[11px] text-slate-500" aria-live="polite">
        全{total.toLocaleString()}件中{options.length.toLocaleString()}件表示
        {total > options.length ? '（検索で絞り込めます）' : ''}
        {selectedForced ? '（選択中の1件を含む）' : ''}
        {total === 0 ? '。該当する文字コードがありません' : ''}
      </div>
      {selected && (
        <div className="text-[11px] text-slate-500 font-mono break-all">
          {selected.model_type} · {selected.source} · 定義 {selected.defined_count.toLocaleString()}
          {selected.driver ? ` · ドライバ ${selected.driver}` : ''}
          {selected.kind !== 'encoding' ? ` · ${selected.kind}` : ''}
          {selected.aliases.length > 1 ? ` · 別名 ${selected.aliases.length}件` : ''}
        </div>
      )}
    </div>
  );
}

export const ConverterView: React.FC<ConverterViewProps> = ({ charsets, matrixRows }) => {
  const [index, setIndex] = useState<ConverterIndex | null>(null);
  const [indexError, setIndexError] = useState<string | null>(null);
  const urlState = useMemo(
    () => (typeof window !== 'undefined' ? parseConverterQuery(window.location.search) : {}),
    [],
  );
  const [inputText, setInputText] = useState(urlState.text ?? 'こんにちは世界');
  const [aId, setAId] = useState(urlState.aId ?? 'std:utf-8');
  const [bId, setBId] = useState(urlState.bId ?? 'unicode:VENDORS/MICSFT/WINDOWS/CP932');
  const [resolved, setResolved] = useState<Record<string, ResolvedCharset>>({});
  const [aux, setAux] = useState<AuxTables | null>(null);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [copied, setCopied] = useState<string | null>(null);
  const [urlNotice, setUrlNotice] = useState<string | null>(null);
  const copyTimer = useRef<number | undefined>(undefined);

  useEffect(() => {
    let cancelled = false;
    fetch('./converter/index.json')
      .then((res) => {
        if (!res.ok) throw new Error(`converter/index.json HTTP ${res.status}`);
        return res.json();
      })
      .then((data: ConverterIndex) => {
        if (!cancelled) setIndex(data);
      })
      .catch((err) => {
        if (!cancelled) {
          setIndexError(
            err instanceof Error
              ? err.message
              : '変換表インデックスの読込に失敗しました',
          );
        }
      });
    return () => {
      cancelled = true;
    };
  }, []);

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

  // Follow ?a=&b=&text= changes that arrive while mounted (back/forward
  // or a link from another tab that only pushes a new URL). The sync
  // effect below uses replaceState, so this cannot loop.
  useEffect(() => {
    if (typeof window === 'undefined') return;
    const onPopState = () => {
      const next = parseConverterQuery(window.location.search);
      if (next.text !== undefined) setInputText(next.text);
      const missing: string[] = [];
      if (next.aId) {
        if (entries.length === 0 || entries.some((e) => e.id === next.aId)) {
          setAId(next.aId);
        } else {
          missing.push(next.aId);
        }
      }
      if (next.bId) {
        if (entries.length === 0 || entries.some((e) => e.id === next.bId)) {
          setBId(next.bId);
        } else {
          missing.push(next.bId);
        }
      }
      setUrlNotice(
        missing.length > 0
          ? `URLで指定された文字コード（${missing.join('、')}）は変換表にないため、現在の表のままにしました。`
          : null,
      );
    };
    window.addEventListener('popstate', onPopState);
    return () => window.removeEventListener('popstate', onPopState);
  }, [entries]);

  useEffect(() => {
    if (typeof window === 'undefined' || !entryA || !entryB) return;
    const q = buildConverterQuery({ text: inputText, aId: entryA.id, bId: entryB.id });
    window.history.replaceState(null, '', `${window.location.pathname}${q}`);
  }, [inputText, entryA, entryB]);

  // Lazy-load the selected tables (and aux for stateful drivers).
  useEffect(() => {
    if (!index || !entryA || !entryB) return;
    let cancelled = false;
    setLoadError(null);
    const jobs: Array<Promise<void>> = [];
    for (const entry of [entryA, entryB]) {
      if (entry.driver || resolved[entry.id]) continue;
      jobs.push(
        loadTable(entry).then((table) => {
          if (!cancelled) {
            setResolved((prev) => ({ ...prev, [entry.id]: { entry, table } }));
          }
        }),
      );
    }
    if ((needsAux(entryA) || needsAux(entryB)) && !aux && index.aux) {
      jobs.push(
        loadAux(index).then((loaded) => {
          if (!cancelled) setAux(loaded);
        }),
      );
    }
    Promise.all(jobs).catch((err) => {
      if (!cancelled) {
        setLoadError(err instanceof Error ? err.message : '変換表の読込に失敗しました');
      }
    });
    return () => {
      cancelled = true;
    };
    // resolved/aux are outputs of this effect; entry ids drive it.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [index, entryA?.id, entryB?.id]);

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

  const copyText = async (label: string, value: string) => {
    try {
      await navigator.clipboard.writeText(value);
    } catch {
      const ta = document.createElement('textarea');
      ta.value = value;
      document.body.appendChild(ta);
      ta.select();
      document.execCommand('copy');
      ta.remove();
    }
    setCopied(label);
    window.clearTimeout(copyTimer.current);
    copyTimer.current = window.setTimeout(() => setCopied(null), 1600);
  };

  if (indexError) {
    return (
      <div className="bg-rose-50 border border-rose-200 rounded p-5 text-sm text-rose-900 space-y-1">
        <div>変換表インデックスを読めませんでした: {indexError}</div>
        <div className="text-xs">
          データ生成後に <code className="font-mono">python3 scripts/export_converter_data.py</code>{' '}
          を実行すると <code className="font-mono">public/converter/</code> が作られます。
        </div>
      </div>
    );
  }
  if (!index || !entryA || !entryB) {
    return (
      <div className="bg-white border border-slate-200 rounded p-8 text-center text-sm text-slate-600">
        変換表インデックスを読込中...
      </div>
    );
  }

  const stage = (
    n: number,
    title: string,
    body: React.ReactNode,
    copyLabel?: string,
    copyValue?: string,
  ) => (
    <div className="bg-white border border-slate-200 rounded p-3.5 space-y-2 min-w-0">
      <div className="flex items-center justify-between gap-2">
        <div className="text-xs font-semibold text-slate-700 break-words min-w-0">
          {n}. {title}
        </div>
        {copyLabel && copyValue !== undefined && (
          <button
            type="button"
            onClick={() => copyText(copyLabel, copyValue)}
            className="text-[11px] border border-slate-300 rounded px-2 py-0.5 inline-flex items-center gap-1 hover:bg-slate-50"
          >
            <Copy className="w-3 h-3" />
            {copied === copyLabel ? 'コピー済み' : 'コピー'}
          </button>
        )}
      </div>
      {body}
    </div>
  );

  const hexBlock = (bytes: number[], diffAt = -1) => (
    <div className="font-mono text-xs break-all leading-relaxed text-slate-800">
      {bytes.length === 0
        ? '(空)'
        : bytes.map((b, i) => (
            <span key={i} className={i === diffAt ? 'bg-rose-200 rounded px-0.5' : ''}>
              {b.toString(16).toUpperCase().padStart(2, '0')}
              {i + 1 < bytes.length ? ' ' : ''}
            </span>
          ))}
    </div>
  );

  const textBlock = (cps: number[]) => (
    <div className="text-sm break-all whitespace-pre-wrap leading-relaxed text-slate-900">
      {cps.length === 0 ? '(空)' : cpsToVisible(cps)}
    </div>
  );

  return (
    <div className="space-y-4">
      <div className="bg-white border border-slate-200 rounded p-4 space-y-3">
        <div className="flex flex-wrap items-baseline gap-x-3 gap-y-1">
          <h2 className="text-base font-bold text-slate-900">全表相互変換</h2>
          <span className="text-xs text-slate-500">
            canonical {index.canonical_total.toLocaleString()}表中{' '}
            {index.exported.toLocaleString()}表対応
            {index.partial ? '（部分エクスポート）' : ''}
            {index.missing_count > 0 ? ` · 未対応 ${index.missing_count}表` : ''}
          </span>
        </div>
        <div className="grid md:grid-cols-[1fr_auto_1fr] gap-3 items-start">
          <CharsetPicker
            label="A: 元の文字コード"
            entries={entries}
            value={entryA.id}
            onChange={(id) => {
              setUrlNotice(null);
              setAId(id);
            }}
          />
          <button
            type="button"
            onClick={() => {
              setAId(entryB.id);
              setBId(entryA.id);
            }}
            className="md:mt-7 border border-slate-300 rounded px-2.5 py-1.5 text-xs hover:bg-slate-50 inline-flex items-center gap-1 justify-self-center"
            title="AとBを入れ替え"
            aria-label="AとBを入れ替え"
          >
            <ArrowRight className="w-3.5 h-3.5" /> 入替
          </button>
          <CharsetPicker
            label="B: 誤読する文字コード"
            entries={entries}
            value={entryB.id}
            onChange={(id) => {
              setUrlNotice(null);
              setBId(id);
            }}
          />
        </div>
        {urlNotice && (
          <div className="text-xs text-amber-700 break-words" role="status">
            {urlNotice}
          </div>
        )}
        <div className="space-y-1.5">
          <label htmlFor="converter-input-text" className="text-xs font-semibold text-slate-700">
            入力テキスト（Aで書かれたつもり）
          </label>
          <textarea
            id="converter-input-text"
            value={inputText}
            onChange={(ev) => setInputText(ev.target.value)}
            rows={3}
            className="w-full border border-slate-300 rounded px-2.5 py-1.5 text-sm bg-white"
          />
        </div>
        <div className="flex flex-wrap items-center gap-2 text-xs">
          {level !== null && (
            <span className="border border-slate-300 rounded px-2 py-1 font-mono">
              行列 Level A→B: {level}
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
            className="border border-slate-300 rounded px-2 py-1 inline-flex items-center gap-1 hover:bg-slate-50"
          >
            <Link2 className="w-3 h-3" />
            {copied === 'url' ? 'コピー済み' : '共有URLをコピー'}
          </button>
          {(entryA.kind !== 'encoding' || entryB.kind !== 'encoding') && (
            <span className="text-amber-700">
              近似モデル／文字集合表／ゲームフォント表を含むため、実機の符号化とは異なる場合があります
            </span>
          )}
        </div>
      </div>

      {loadError ? (
        <div className="bg-rose-50 border border-rose-200 rounded p-4 text-sm text-rose-900">
          変換表の読込エラー: {loadError}
        </div>
      ) : !result ? (
        <div className="bg-white border border-slate-200 rounded p-6 text-center text-sm text-slate-600">
          変換表を読込中...
        </div>
      ) : (
        <>
          <div
            className={`border rounded p-3.5 text-sm flex items-start gap-2 ${
              result.bytesEqual
                ? 'bg-emerald-50 border-emerald-200 text-emerald-900'
                : 'bg-rose-50 border-rose-200 text-rose-900'
            }`}
          >
            {result.bytesEqual ? (
              <CheckCircle2 className="w-4 h-4 mt-0.5 shrink-0" />
            ) : (
              <XCircle className="w-4 h-4 mt-0.5 shrink-0" />
            )}
            <div>
              この入力では{result.bytesEqual ? 'バイト列が完全に戻ります' : 'バイト列が変わります'}
              {result.firstDiff >= 0 ? `（最初の相違: ${result.firstDiff}バイト目）` : ''}
              。復元テキストは入力と{result.recoveredEqual ? '一致' : '不一致'}です。
              {level !== null && level >= 1 && !result.bytesEqual
                ? ' 行列Levelが1以上でも、未定義文字の置換などでこの入力が壊れることがあります。'
                : ''}
              {level === 0 && result.bytesEqual
                ? ' 行列Level 0でも、この入力に限れば戻ります。'
                : ''}
            </div>
          </div>

          <div className="grid md:grid-cols-2 gap-3">
            {stage(
              1,
              `A (${entryA.name}) でエンコード`,
              <>
                {hexBlock(result.originalBytes)}
                {result.unmappedInput.length > 0 && (
                  <div className="text-xs text-rose-700">
                    Aに無い文字 {result.unmappedInput.length}件を '?' に置換:{' '}
                    {result.unmappedInput
                      .map((cp) => `U+${cp.toString(16).toUpperCase().padStart(4, '0')}`)
                      .join(' ')}
                  </div>
                )}
              </>,
              'hexA',
              bytesToHex(result.originalBytes),
            )}
            {stage(
              2,
              `B (${entryB.name}) でデコード（文字化け）`,
              <>
                {textBlock(result.mojibakeCps)}
                {result.decodeErrors > 0 && (
                  <div className="text-xs text-rose-700">
                    Bで読めないバイト {result.decodeErrors}件を U+FFFD に置換
                  </div>
                )}
              </>,
              'mojibake',
              cpsToText(result.mojibakeCps),
            )}
            {stage(
              3,
              `B (${entryB.name}) で再エンコード（再保存）`,
              <>
                {hexBlock(result.resavedBytes, result.firstDiff)}
                {result.unmappedResave.length > 0 && (
                  <div className="text-xs text-rose-700">
                    Bに無い文字 {result.unmappedResave.length}件を '?' に置換
                  </div>
                )}
              </>,
              'hexB',
              bytesToHex(result.resavedBytes),
            )}
            {stage(
              4,
              `A (${entryA.name}) で復元`,
              <>
                {textBlock(result.recoveredCps)}
                {result.recoverErrors > 0 && (
                  <div className="text-xs text-rose-700">
                    Aで読めないバイト {result.recoverErrors}件を U+FFFD に置換
                  </div>
                )}
              </>,
              'recovered',
              cpsToText(result.recoveredCps),
            )}
          </div>
          <p className="text-[11px] text-slate-500 leading-relaxed">
            変換は行列モデルと同じ規約です: エンコードは往復語彙（|0）とエンコード専用（|1/|4）のみ、
            デコードは最長一致。未定義文字は '?'、未定義バイトは U+FFFD に置換して数えます。
            状態遷移系（ISO-2022等）はドライバ実装で、補助表は Python codecs 等から生成しています。
          </p>
        </>
      )}
    </div>
  );
};

import React, { useEffect, useMemo, useRef, useState } from 'react';
import { Search, Grid3X3, Layers, AlertTriangle, X, CheckCircle2 } from 'lucide-react';
import type { AnalysisStats, CanonicalCharset, ModelType } from '../types/charset';
import { cpDisplay, isControlCp, controlName, slotCps } from '../lib/mojibakeEngine';
import { getCharsetPurpose } from '../lib/charsetPurpose';

interface CatalogViewProps {
  stats: AnalysisStats;
  charsets: CanonicalCharset[];
  onSelectForCheck: (charsetId: string) => void;
  onSelectForSim: (charsetId: string) => void;
  /** ジェネレータへ遷移する（App側で ?tab=generator&a=<id> に同期） */
  onSelectForGenerator: (charsetId: string) => void;
  /** 全表相互変換へ遷移する（App側で ?tab=converter&a=<id> に同期） */
  onSelectForConverter: (charsetId: string) => void;
}

// 画面に出す名前は平易に。元の分類名は詳細の折りたたみに残す
const MODEL_LABELS: Record<ModelType, string> = {
  SBCS_8BIT: '1バイト文字（8ビット）',
  SBCS_7BIT: '1バイト文字（7ビット）',
  EBCDIC_SBCS: 'EBCDIC系 1バイト文字',
  MBCS: '可変長マルチバイト',
  STATEFUL_7BIT: '切替式 7ビット',
  UTF: 'Unicode（UTF）',
  EBCDIC_DBCS: 'EBCDIC系 2バイト文字',
  EBCDIC_STATEFUL: 'EBCDIC系 切替式',
  ISO2022_ARIB: '放送用（ARIB）',
};

export const CatalogView: React.FC<CatalogViewProps> = ({
  stats,
  charsets,
  onSelectForCheck,
  onSelectForSim,
  onSelectForGenerator,
  onSelectForConverter,
}) => {
  const [query, setQuery] = useState('');
  const [sourceFilter, setSourceFilter] = useState<string>('ALL');
  const [modelFilter, setModelFilter] = useState<string>('ALL');
  const [anomalyFilter, setAnomalyFilter] = useState<string>('ALL');
  const [page, setPage] = useState(0);
  const [inspected, setInspected] = useState<CanonicalCharset | null>(null);
  // 行選択（操作は上部の集約バーで選択中1件に対して行う）
  const [selectedId, setSelectedId] = useState<string | null>(null);

  const purposeMap = useMemo(() => {
    const m = new Map<string, string | null>();
    for (const c of charsets) {
      m.set(c.id, getCharsetPurpose(c));
    }
    return m;
  }, [charsets]);

  const sources = useMemo(() => Object.keys(stats.source_counts).sort(), [stats]);
  const models = useMemo(() => Object.keys(stats.model_counts).sort(), [stats]);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return charsets.filter((c) => {
      if (sourceFilter !== 'ALL') {
        const hasSource = c.source === sourceFilter || c.aliases.some((a) => a.source === sourceFilter);
        if (!hasSource) return false;
      }
      if (modelFilter !== 'ALL' && c.model_type !== modelFilter) return false;
      if (anomalyFilter === 'HOLES' && c.hole_count === 0) return false;
      if (anomalyFilter === 'C0_HIJACK' && c.c0_hijacked.length === 0) return false;
      if (anomalyFilter === 'HYBRID_C1' && !(c.c1_graphic.length > 0 && c.c1_count > 0)) return false;
      if (anomalyFilter === 'CTRL_ZERO' && !c.ctrl_zero) return false;
      if (anomalyFilter === 'SELF_UNSAFE' && c.self_roundtrip_safe) return false;
      if (q) {
        const purpose = (purposeMap.get(c.id) ?? '').toLowerCase();
        const hit =
          c.id.toLowerCase().includes(q) ||
          c.name.toLowerCase().includes(q) ||
          purpose.includes(q) ||
          c.aliases.some((a) => a.name.toLowerCase().includes(q) || a.id.toLowerCase().includes(q));
        if (!hit) return false;
      }
      return true;
    });
  }, [charsets, query, sourceFilter, modelFilter, anomalyFilter, purposeMap]);

  const pageSize = 50;
  const totalPages = Math.max(1, Math.ceil(filtered.length / pageSize));
  const safePage = Math.min(page, totalPages - 1);
  const pageItems = filtered.slice(safePage * pageSize, (safePage + 1) * pageSize);

  const inspectedPurpose = inspected ? purposeMap.get(inspected.id) ?? null : null;
  const selected = useMemo(
    () => charsets.find((c) => c.id === selectedId) ?? pageItems[0] ?? null,
    [charsets, selectedId, pageItems],
  );

  // 行のキーボード操作: Enter/Spaceで選択、上下で選択とフォーカスを移動
  const handleRowKeyDown = (e: React.KeyboardEvent<HTMLElement>, c: CanonicalCharset) => {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      setSelectedId(c.id);
      return;
    }
    if (e.key !== 'ArrowDown' && e.key !== 'ArrowUp') return;
    e.preventDefault();
    const idx = pageItems.findIndex((x) => x.id === c.id);
    const next = pageItems[idx + (e.key === 'ArrowDown' ? 1 : -1)];
    if (!next) return;
    setSelectedId(next.id);
    const rows = e.currentTarget.closest('[data-catalog-rows]')?.querySelectorAll<HTMLElement>('[data-row-id]');
    rows?.forEach((row) => { if (row.dataset.rowId === next.id) row.focus(); });
  };

  const resetFilters = () => {
    setQuery('');
    setSourceFilter('ALL');
    setModelFilter('ALL');
    setAnomalyFilter('ALL');
    setPage(0);
  };

  // 詳細モーダル: 開いたら閉じるボタンへフォーカス、Escapeで閉じ、閉じたら元の要素へ戻す
  const inspectorCloseRef = useRef<HTMLButtonElement | null>(null);
  const inspectedId = inspected?.id ?? null;
  useEffect(() => {
    if (!inspectedId) return;
    const previouslyFocused =
      document.activeElement instanceof HTMLElement ? document.activeElement : null;
    inspectorCloseRef.current?.focus();
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setInspected(null);
    };
    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      previouslyFocused?.focus();
    };
  }, [inspectedId]);

  const levelCounts = [0, 1, 2, 3].map((lv) => stats.pair_counts_directed[String(lv)] ?? 0);
  const directedPairTotal = levelCounts.reduce((a, b) => a + b, 0);
  const l0Percent = directedPairTotal > 0 ? ((levelCounts[0] / directedPairTotal) * 100).toFixed(2) : '0.00';

  return (
    <div className="space-y-4 sm:space-y-6 min-w-0">
      {/* Filter Bar */}
      <div className="bg-white border border-neutral-200 rounded-sm p-3 sm:p-4 space-y-3">
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-5 gap-2.5 sm:gap-3">
          <div className="relative md:col-span-2 min-w-0">
            <Search className="w-4 h-4 text-neutral-400 absolute left-3 top-1/2 -tranneutral-y-1/2 pointer-events-none" />
            <input
              type="text"
              aria-label="文字コード名・ID・用途で検索"
              value={query}
              onChange={(e) => {
                setQuery(e.target.value);
                setPage(0);
              }}
              placeholder="名前・ID・用途で検索（例: CP1252）"
              className="w-full pl-9 pr-3 py-2 text-sm border border-neutral-300 rounded-sm bg-white text-neutral-900 focus:outline-none focus:border-neutral-500"
            />
          </div>
          <select
            aria-label="情報源で絞り込む"
            value={sourceFilter}
            onChange={(e) => {
              setSourceFilter(e.target.value);
              setPage(0);
            }}
            className="w-full min-w-0 px-3 py-2 text-sm border border-neutral-300 rounded-sm bg-white text-neutral-800 focus:outline-none focus:border-neutral-500"
          >
            <option value="ALL">すべての情報源 ({sources.length})</option>
            {sources.map((s) => (
              <option key={s} value={s}>
                {s} ({stats.source_counts[s]})
              </option>
            ))}
          </select>
          <select
            aria-label="文字の仕組みで絞り込む"
            value={modelFilter}
            onChange={(e) => {
              setModelFilter(e.target.value);
              setPage(0);
            }}
            className="w-full min-w-0 px-3 py-2 text-sm border border-neutral-300 rounded-sm bg-white text-neutral-800 focus:outline-none focus:border-neutral-500"
          >
            <option value="ALL">すべての文字の仕組み</option>
            {models.map((m) => (
              <option key={m} value={m}>
                {MODEL_LABELS[m as ModelType] ?? m} ({stats.model_counts[m]})
              </option>
            ))}
          </select>
          {/* Characteristic filter is one-of-many like source/model,
              so it is a select in the same row, not a row of pills. */}
          <select
            aria-label="特性で絞り込む"
            value={anomalyFilter}
            onChange={(e) => {
              setAnomalyFilter(e.target.value);
              setPage(0);
            }}
            className="w-full min-w-0 px-3 py-2 text-sm border border-neutral-300 rounded-sm bg-white text-neutral-800 focus:outline-none focus:border-neutral-500"
          >
            <option value="ALL">すべての特性</option>
            <option value="HOLES">未定義穴あり</option>
            <option value="C0_HIJACK">制御領域に図形文字</option>
            <option value="HYBRID_C1">C1領域に混在</option>
            <option value="CTRL_ZERO">制御文字なし</option>
            <option value="SELF_UNSAFE">往復で欠ける</option>
          </select>
        </div>

        <div className="flex items-center justify-end gap-2 pt-2 border-t border-neutral-100">
          <div className="text-xs text-neutral-500 font-mono tabular-nums" aria-live="polite">
            表示: {filtered.length.toLocaleString()} / {charsets.length.toLocaleString()} 件
          </div>
        </div>
      </div>

      {/* 選択中1件の操作集約バー（一覧をスクロールしても逃げない） */}
      <div className="sticky top-[var(--sticky-header-h)] z-20 bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm px-3 py-2.5 flex flex-wrap items-center gap-x-3 gap-y-2">
        <div className="min-w-0 flex-1 basis-48">
          <div className="hidden sm:block text-[11px] font-medium text-neutral-500 dark:text-neutral-400">選択中（行をクリック／上下キーで変更）</div>
          {selected ? (
            <div className="truncate text-sm font-semibold text-neutral-900 dark:text-neutral-50" title={`${selected.name}（${selected.id}）`}>
              {selected.name}
              <span className="ml-2 text-xs font-mono font-normal text-neutral-500 dark:text-neutral-400">{selected.id}</span>
            </div>
          ) : (
            <div className="text-sm text-neutral-500 dark:text-neutral-400">該当する文字コードがありません</div>
          )}
        </div>
        <div className="flex flex-wrap items-center gap-1.5 shrink-0">
          <button type="button" disabled={!selected} onClick={() => selected && setInspected(selected)}
            className="px-2.5 py-1.5 text-xs border border-neutral-300 dark:border-neutral-600 rounded-sm bg-white dark:bg-neutral-900 hover:bg-neutral-100 dark:hover:bg-neutral-800 text-neutral-700 dark:text-neutral-100 inline-flex items-center gap-1 disabled:opacity-40">
            <Grid3X3 className="w-3.5 h-3.5" /> 詳細
          </button>
          <button type="button" disabled={!selected} onClick={() => selected && onSelectForCheck(selected.id)}
            title="可逆性判定で開く"
            className="px-2.5 py-1.5 text-xs border border-neutral-300 dark:border-neutral-600 bg-neutral-100 dark:bg-neutral-800 hover:bg-neutral-200 dark:hover:bg-neutral-700 text-neutral-800 dark:text-neutral-200 rounded-sm disabled:opacity-40">
            判定
          </button>
          <button type="button" disabled={!selected} onClick={() => selected && onSelectForGenerator(selected.id)}
            title="この文字コードをAとしてジェネレータで開く"
            className="px-2.5 py-1.5 text-xs border border-neutral-200 dark:border-neutral-600 bg-neutral-50 dark:bg-neutral-800 hover:bg-neutral-100 dark:hover:bg-neutral-700 text-neutral-800 dark:text-neutral-100 rounded-sm disabled:opacity-40">
            生成
          </button>
          <button type="button" disabled={!selected} onClick={() => selected && onSelectForSim(selected.id)}
            title="シミュレータで開く"
            className="px-2.5 py-1.5 text-xs border border-neutral-200 dark:border-neutral-600 bg-neutral-50 dark:bg-neutral-800 hover:bg-neutral-100 dark:hover:bg-neutral-700 text-neutral-800 dark:text-neutral-100 rounded-sm disabled:opacity-40">
            模擬
          </button>
          <button type="button" disabled={!selected} onClick={() => selected && onSelectForConverter(selected.id)}
            title="この文字コードをAとして全表相互変換で開く"
            className="px-2.5 py-1.5 text-xs border border-neutral-200 dark:border-neutral-600 bg-neutral-50 dark:bg-neutral-800 hover:bg-neutral-100 dark:hover:bg-neutral-700 text-neutral-800 dark:text-neutral-100 rounded-sm disabled:opacity-40">
            変換
          </button>
        </div>
      </div>

      {/* Responsive Catalog List: Cards on Mobile, Table on Desktop */}
      <div className="bg-white border border-neutral-200 rounded-sm overflow-hidden min-w-0 max-w-full">
        {filtered.length === 0 && (
          <div className="p-8 sm:p-12 text-center space-y-3">
            <p className="text-sm text-neutral-700">
              条件に一致する文字コードがありません。検索語や絞り込み条件を変えるか、条件をリセットしてください。
            </p>
            <button
              type="button"
              onClick={resetFilters}
              className="px-3 py-1.5 text-xs border border-neutral-300 bg-neutral-100 hover:bg-neutral-200 text-neutral-800 rounded-sm"
            >
              検索条件をリセット
            </button>
          </div>
        )}
        {/* Mobile Card Layout (< md) */}
        <div className="md:hidden divide-y divide-neutral-200 dark:divide-neutral-700" data-catalog-rows>
          {pageItems.map((c) => {
            const purpose = purposeMap.get(c.id);
            const isSelected = selected?.id === c.id;
            return (
              <div
                key={c.id}
                data-row-id={c.id}
                role="button"
                tabIndex={0}
                aria-pressed={isSelected}
                aria-label={`${c.name} を選択`}
                onClick={() => setSelectedId(c.id)}
                onKeyDown={(e) => handleRowKeyDown(e, c)}
                className={`p-3.5 space-y-2 cursor-pointer ${isSelected ? 'bg-neutral-100 dark:bg-neutral-800 shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]' : 'hover:bg-neutral-50 dark:hover:bg-neutral-800'}`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="min-w-0">
                    <div className="font-semibold text-sm text-neutral-900 dark:text-neutral-50 break-words">
                      {c.name}
                      {isSelected && <span className="ml-2 align-middle text-[10px] font-semibold px-1.5 py-0.5 rounded-sm bg-[#b8dcff] text-[#0f2a4d]">選択中</span>}
                    </div>
                    <div className="text-xs font-mono text-neutral-500 break-all">
                      {c.id}
                      {c.alias_count > 1 && (
                        <span className="ml-1.5 text-neutral-700">· 同じ表の別名 {c.alias_count}件</span>
                      )}
                    </div>
                    {purpose && (
                      <div className="mt-1 text-xs text-neutral-700 leading-snug break-words">
                        <span className="font-semibold text-neutral-500">用途:</span> {purpose}
                      </div>
                    )}
                  </div>
                </div>

                <div className="flex flex-wrap items-center gap-x-3 gap-y-1 text-[11px] font-mono text-neutral-600 tabular-nums pt-0.5">
                  <span className="break-all">{c.source} · {MODEL_LABELS[c.model_type] ?? c.model_type}</span>
                  <span>定義 {c.defined_count.toLocaleString()}</span>
                  <span className={c.hole_count > 0 ? 'text-amber-700 font-semibold' : ''}>穴 {c.hole_count}</span>
                  <span>制御文字 {c.c0_count}/{c.c1_count}</span>
                </div>

                <div className="flex flex-wrap items-center gap-2 pt-1.5 border-t border-neutral-100 dark:border-neutral-700">
                  <div className="flex flex-wrap gap-1.5 items-center text-[11px] font-mono">
                    {c.self_roundtrip_safe ? (
                      <span className="text-emerald-700 inline-flex items-center gap-1">
                        <CheckCircle2 className="w-3.5 h-3.5" /> 往復可逆
                      </span>
                    ) : (
                      <span className="text-rose-700 inline-flex items-center gap-1 font-medium">
                        <AlertTriangle className="w-3.5 h-3.5" /> 往復で欠ける({c.fallback_count + c.many_to_one_count})
                      </span>
                    )}
                    {c.c0_hijacked.length > 0 && (
                      <span className="text-amber-700">· 制御領域に図形文字({c.c0_hijacked.length})</span>
                    )}
                    {c.c1_graphic.length > 0 && c.c1_count > 0 && (
                      <span className="text-neutral-700">· C1領域に混在({c.c1_graphic.length})</span>
                    )}
                    {c.ctrl_zero && <span className="text-neutral-600">· 制御文字なし</span>}
                  </div>

                </div>
              </div>
            );
          })}
        </div>

        {/* Desktop Table Layout (>= md) */}
        <div className="hidden md:block overflow-x-auto max-w-full" data-catalog-rows>
          <table className="w-full min-w-[620px] text-left border-collapse">
            <thead>
              <tr className="bg-neutral-50 border-b border-neutral-200 text-[11px] font-semibold uppercase tracking-wider text-neutral-600">
                <th className="py-2.5 px-3">代表名 / ID / 用途</th>
                <th className="py-2.5 px-3">情報源 / モデル</th>
                <th className="py-2.5 px-3 text-right">定義数</th>
                <th className="py-2.5 px-3 text-right">穴</th>
                <th className="py-2.5 px-3 text-right whitespace-nowrap">制御文字 C0 / C1</th>
                <th className="py-2.5 px-3">往復の可否・特記事項</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-neutral-100 text-sm">
              {pageItems.map((c) => {
                const purpose = purposeMap.get(c.id);
                const isSelected = selected?.id === c.id;
                return (
                  <tr
                    key={c.id}
                    data-row-id={c.id}
                    tabIndex={0}
                    aria-label={`${c.name} を選択${isSelected ? '（選択中）' : ''}`}
                    onClick={() => setSelectedId(c.id)}
                    onKeyDown={(e) => handleRowKeyDown(e, c)}
                    className={`cursor-pointer transition-colors ${isSelected ? 'bg-neutral-100 dark:bg-neutral-800 shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]' : 'hover:bg-neutral-50/80 dark:hover:bg-neutral-800'}`}
                  >
                    <td className="py-2.5 px-3 align-top max-w-md min-w-[220px]">
                      <div className="font-medium text-neutral-900 dark:text-neutral-50 break-words">
                        {c.name}
                        {isSelected && <span className="ml-2 align-middle text-[10px] font-semibold px-1.5 py-0.5 rounded-sm bg-[#b8dcff] text-[#0f2a4d]">選択中</span>}
                      </div>
                      <div className="text-xs font-mono text-neutral-500 break-all">
                        {c.id}
                        {c.alias_count > 1 && (
                          <span className="ml-2 text-neutral-700">· 同じ表の別名 {c.alias_count}件</span>
                        )}
                      </div>
                      {purpose && (
                        <div className="mt-0.5 text-xs text-neutral-700 leading-snug break-words">
                          <span className="text-neutral-500 font-medium">用途:</span> {purpose}
                        </div>
                      )}
                    </td>
                    <td className="py-2.5 px-3 align-top">
                      <div className="text-xs font-mono text-neutral-700 [overflow-wrap:anywhere]">
                        {c.source} · {MODEL_LABELS[c.model_type] ?? c.model_type}
                      </div>
                      <div className="text-[11px] text-neutral-500 font-mono tabular-nums break-all">
                        {c.charset_family} · {c.mb_cur_min}–{c.mb_cur_max}B
                      </div>
                    </td>
                    <td className="py-2.5 px-3 text-right font-mono tabular-nums text-neutral-800 align-top">
                      {c.defined_count.toLocaleString()}
                    </td>
                    <td className="py-2.5 px-3 text-right font-mono tabular-nums align-top">
                      <span className={c.hole_count > 0 ? 'text-amber-700 font-semibold' : 'text-neutral-400'}>
                        {c.hole_count}
                      </span>
                    </td>
                    <td className="py-2.5 px-3 text-right font-mono tabular-nums text-xs text-neutral-700 align-top whitespace-nowrap">
                      {c.c0_count} / {c.c1_count}
                    </td>
                    <td className="py-2.5 px-3 align-top text-xs">
                      <div className="flex flex-wrap gap-1.5 items-center font-mono">
                        {c.self_roundtrip_safe ? (
                          <span className="text-emerald-700 inline-flex items-center gap-1">
                            <CheckCircle2 className="w-3.5 h-3.5" /> 往復可逆
                          </span>
                        ) : (
                          <span className="text-rose-700 inline-flex items-center gap-1 font-medium">
                            <AlertTriangle className="w-3.5 h-3.5" /> 往復で欠ける({c.fallback_count + c.many_to_one_count})
                          </span>
                        )}
                        {c.c0_hijacked.length > 0 && (
                          <span className="text-amber-700">· 制御領域に図形文字({c.c0_hijacked.length})</span>
                        )}
                        {c.c1_graphic.length > 0 && c.c1_count > 0 && (
                          <span className="text-neutral-700">· C1領域に混在({c.c1_graphic.length})</span>
                        )}
                        {c.ctrl_zero && <span className="text-neutral-600">· 制御文字なし</span>}
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>

        {/* Pagination */}
        {filtered.length > 0 && (
        <div className="px-3 sm:px-4 py-3 bg-neutral-50 border-t border-neutral-200 flex flex-wrap items-center justify-between gap-2 text-xs text-neutral-600">
          <div className="font-mono tabular-nums">
            ページ {safePage + 1} / {totalPages}
          </div>
          <div className="flex items-center gap-1.5">
            <button
              type="button"
              disabled={safePage === 0}
              onClick={() => setPage((p) => Math.max(0, p - 1))}
              className="px-3 py-1.5 sm:py-1 border border-neutral-300 rounded-sm bg-white disabled:opacity-40 hover:bg-neutral-100"
            >
              前へ
            </button>
            <button
              type="button"
              disabled={safePage + 1 >= totalPages}
              onClick={() => setPage((p) => Math.min(totalPages - 1, p + 1))}
              className="px-3 py-1.5 sm:py-1 border border-neutral-300 rounded-sm bg-white disabled:opacity-40 hover:bg-neutral-100"
            >
              次へ
            </button>
          </div>
        </div>
        )}
      </div>

      {/* 統計は一覧の後。まず検索・選択・一覧が使える順序にする */}
      {/* KPI Telemetry Strip */}
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-2.5 sm:gap-3">
        <div className="bg-white border border-neutral-200 rounded-sm p-3 sm:p-3.5 min-w-0">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">収集生テーブル数</div>
          <div className="mt-1 text-xl sm:text-2xl font-semibold text-neutral-900 font-mono tabular-nums">
            {stats.raw_total.toLocaleString()}
          </div>
          <div className="mt-0.5 text-[11px] sm:text-xs text-neutral-500">{sources.length}系統から抽出</div>
        </div>
        <div className="bg-white border border-neutral-200 rounded-sm p-3 sm:p-3.5 min-w-0">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">正規化コード数</div>
          <div className="mt-1 text-xl sm:text-2xl font-semibold text-neutral-900 font-mono tabular-nums">
            {stats.canonical_total.toLocaleString()}
          </div>
          <div className="mt-0.5 text-[11px] sm:text-xs text-neutral-500">実体同一群: {stats.exact_merged_groups}</div>
        </div>
        <div className="bg-white border border-neutral-200 rounded-sm p-3 sm:p-3.5 min-w-0">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">総検証ペア数</div>
          <div className="mt-1 text-xl sm:text-2xl font-semibold text-neutral-900 font-mono tabular-nums">
            {(stats.canonical_total * stats.canonical_total).toLocaleString()}
          </div>
          <div className="mt-0.5 text-[11px] sm:text-xs text-neutral-500">A × B 有向マトリクス</div>
        </div>
        <div className="bg-white border border-neutral-200 rounded-sm p-3 sm:p-3.5 min-w-0">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">L3 制御含め完全一致</div>
          <div className="mt-1 text-xl sm:text-2xl font-semibold text-neutral-900 font-mono tabular-nums">
            {(stats.pair_counts_directed['3'] ?? 0).toLocaleString()}
          </div>
          <div className="mt-0.5 text-[11px] sm:text-xs text-neutral-500">双方向クラスタ: {stats.bidir_cliques.level3}個</div>
        </div>
        <div className="bg-white border border-neutral-200 rounded-sm p-3 sm:p-3.5 min-w-0">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">L1+L2+L3 可逆保存合計</div>
          <div className="mt-1 text-xl sm:text-2xl font-semibold text-neutral-900 font-mono tabular-nums">
            {(
              (stats.pair_counts_directed['1'] ?? 0) +
              (stats.pair_counts_directed['2'] ?? 0) +
              (stats.pair_counts_directed['3'] ?? 0)
            ).toLocaleString()}
          </div>
          <div className="mt-0.5 text-[11px] sm:text-xs text-neutral-500">片方向のみ可逆: {stats.one_way_count.toLocaleString()}</div>
        </div>
        <div className="bg-white border border-neutral-200 rounded-sm p-3 sm:p-3.5 min-w-0">
          <div className="text-[11px] font-medium text-neutral-500 uppercase tracking-wider">L0 欠損・破壊ペア</div>
          <div className="mt-1 text-xl sm:text-2xl font-semibold text-neutral-900 font-mono tabular-nums">
            {(stats.pair_counts_directed['0'] ?? 0).toLocaleString()}
          </div>
          <div className="mt-0.5 text-[11px] sm:text-xs text-neutral-500">全体の{l0Percent}%が非可逆</div>
        </div>
      </div>

      {/* Inspector Modal for 256-byte grid & Aliases */}
      {inspected && (
        <div
          className="fixed inset-0 z-50 bg-neutral-900/50 flex items-center justify-center p-2.5 sm:p-4"
          onClick={() => setInspected(null)}
        >
          <div
            role="dialog"
            aria-modal="true"
            aria-label={`${inspected.name} の詳細`}
            onClick={(e) => e.stopPropagation()}
            className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm max-w-4xl w-full max-h-[92vh] flex flex-col overflow-hidden"
          >
            <div className="px-4 sm:px-5 py-3.5 border-b border-neutral-200 flex items-start justify-between gap-3 bg-neutral-50 dark:bg-neutral-800">
              <div className="min-w-0">
                <div className="text-base font-semibold text-neutral-900 break-words">{inspected.name}</div>
                <div className="text-xs font-mono text-neutral-500 dark:text-neutral-400 break-all">
                  {inspected.id} · {inspected.source} · {MODEL_LABELS[inspected.model_type] ?? inspected.model_type}
                </div>
                <details className="mt-1 text-xs text-neutral-600 dark:text-neutral-300">
                  <summary className="cursor-pointer text-neutral-500 dark:text-neutral-400">技術的な詳細（分類名・表の指紋）</summary>
                  <div className="mt-1 font-mono break-all">
                    分類名: {inspected.model_type} / 表の指紋（decode_sig）: {inspected.decode_sig}
                  </div>
                </details>
                {inspectedPurpose && (
                  <div className="mt-1 text-xs text-neutral-800 break-words">
                    <span className="font-semibold text-neutral-500">用途:</span> {inspectedPurpose}
                  </div>
                )}
              </div>
              <button
                ref={inspectorCloseRef}
                type="button"
                aria-label="閉じる"
                onClick={() => setInspected(null)}
                className="p-1.5 rounded-sm hover:bg-neutral-200 text-neutral-600 shrink-0"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="p-4 sm:p-5 overflow-y-auto space-y-5">
              {/* Summary properties */}
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5 sm:gap-3 text-xs">
                <div className="p-2.5 border border-neutral-200 rounded-sm bg-neutral-50">
                  <div className="text-neutral-500">定義文字数</div>
                  <div className="font-mono font-semibold text-neutral-900 text-sm tabular-nums">
                    {inspected.defined_count.toLocaleString()}
                  </div>
                </div>
                <div className="p-2.5 border border-neutral-200 rounded-sm bg-neutral-50">
                  <div className="text-neutral-500">未定義の穴（読めない位置）</div>
                  <div className="font-mono font-semibold text-amber-700 text-sm tabular-nums">
                    {inspected.hole_count}
                  </div>
                </div>
                <div className="p-2.5 border border-neutral-200 rounded-sm bg-neutral-50">
                  <div className="text-neutral-500">制御文字（C0 / C1）</div>
                  <div className="font-mono font-semibold text-neutral-900 text-sm tabular-nums">
                    {inspected.c0_count} / {inspected.c1_count}
                  </div>
                </div>
                <div className="p-2.5 border border-neutral-200 rounded-sm bg-neutral-50">
                  <div className="text-neutral-500">代替置換 / 多対一の合流</div>
                  <div className="font-mono font-semibold text-neutral-900 text-sm tabular-nums">
                    代替 {inspected.fallback_count}件 · 合流 {inspected.many_to_one_count}件
                  </div>
                </div>
              </div>

              {/* Equivalent Aliases */}
              <div>
                <h4 className="text-xs font-semibold uppercase tracking-wider text-neutral-600 mb-2 flex items-center gap-1.5">
                  <Layers className="w-3.5 h-3.5" /> まったく同じ表として統合された別名（{inspected.aliases.length}件）
                </h4>
                <div className="border border-neutral-200 rounded-sm divide-y divide-neutral-100 max-h-40 overflow-y-auto text-xs">
                  {inspected.aliases.map((al) => (
                    <div key={al.id} className="px-3 py-1.5 flex flex-col sm:flex-row sm:items-center justify-between gap-0.5 sm:gap-3">
                      <span className="font-mono font-medium text-neutral-800 break-all">{al.name}</span>
                      <span className="font-mono text-neutral-500 text-[11px] break-all">
                        {al.source} · {al.source_file}
                      </span>
                    </div>
                  ))}
                </div>
              </div>

              {/* 256-Byte Heatmap Grid if SBCS */}
              {inspected.slots && inspected.slots.length === 256 ? (
                <div>
                  <div className="flex flex-wrap items-center justify-between gap-2 mb-2">
                    <h4 className="text-xs font-semibold uppercase tracking-wider text-neutral-600">
                      256バイトの対応表（0x00 – 0xFF）
                    </h4>
                    <div className="text-[11px] font-mono text-neutral-600 flex flex-wrap gap-2.5">
                      <span>[水色] 制御文字</span>
                      <span>[白] 図形文字</span>
                      <span>[黄] 未定義（⊥）</span>
                      <span>[赤] 往復で欠ける(|1)</span>
                    </div>
                  </div>
                  <div className="grid grid-cols-8 sm:grid-cols-16 gap-0.5 border border-neutral-200 p-1 sm:p-1.5 bg-neutral-100 rounded-sm text-center font-mono">
                    {inspected.slots.map((slot, byteVal) => {
                      const seq = slotCps(slot);
                      const cp = seq.length > 0 ? seq[0] : -1;
                      const flag = inspected.slot_flags?.[byteVal] ?? 0;
                      const isHole = seq.length === 0;
                      const isCtrl = seq.length === 1 && isControlCp(cp);
                      const isFallback = flag === 1 || flag === 3;
                      let cellCls = 'bg-white text-neutral-900 border-neutral-200';
                      if (isHole) cellCls = 'bg-amber-100 text-amber-800 border-amber-300';
                      else if (isFallback) cellCls = 'bg-rose-100 text-rose-800 border-rose-300';
                      else if (isCtrl) cellCls = 'bg-neutral-100 text-neutral-800 border-neutral-300';
                      const hex = byteVal.toString(16).toUpperCase().padStart(2, '0');
                      const uStr = isHole ? 'UNMAPPED' : seq.map((c) => `U+${c.toString(16).toUpperCase().padStart(4, '0')}`).join(' ');
                      const cellLabel = `Byte 0x${hex} → ${uStr} (${isCtrl ? controlName(cp) : cpDisplay(cp)})`;
                      return (
                        <div
                          key={byteVal}
                          title={cellLabel}
                          aria-label={cellLabel}
                          tabIndex={0}
                          className={`border rounded-[2px] py-1 px-0.5 leading-tight ${cellCls}`}
                        >
                          <div className="text-[9px] text-neutral-400">{hex}</div>
                          <div className="text-[11px] font-medium truncate">
                            {isHole ? '⊥' : isCtrl ? controlName(cp).slice(0, 3) : seq.map((c) => cpDisplay(c)).join('')}
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </div>
              ) : (
                <div className="p-4 border border-neutral-200 dark:border-neutral-700 rounded-sm bg-neutral-50 dark:bg-neutral-800 text-xs text-neutral-600 dark:text-neutral-300">
                  この文字コードは1バイト固定ではないため、256バイトの対応表ではなく、バイト列の読み方全体として検証されています。
                  <details className="mt-1.5">
                    <summary className="cursor-pointer text-neutral-500 dark:text-neutral-400">技術的な詳細</summary>
                    <div className="mt-1 font-mono break-all">分類名: {inspected.model_type}（状態遷移・範囲モデル）</div>
                  </details>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

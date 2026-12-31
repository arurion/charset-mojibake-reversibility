import React, { useMemo, useState } from 'react';
import { ArrowLeftRight, ArrowRight, Layers, Search, ShieldCheck } from 'lucide-react';
import type { CanonicalCharset, ExplorerBundle } from '../types/charset';
import { cpDisplay, isControlCp, controlName, slotCps } from '../lib/mojibakeEngine';
import { getCharsetPurpose } from '../lib/charsetPurpose';

interface CompatibilityViewProps {
  bundle: ExplorerBundle;
  initialCharsetId?: string;
  onSimulatePair: (aId: string, bId: string) => void;
  /** ジェネレータへ遷移する（App側で ?tab=generator&a=<aId>&b=<bId> に同期） */
  onGeneratePair: (aId: string, bId: string) => void;
  /** 全表相互変換へ遷移する（App側で ?tab=converter&a=<aId>&b=<bId> に同期） */
  onConvertPair: (aId: string, bId: string) => void;
}

const PRESETS = [
  { label: 'UTF-8', id: 'std:utf-8' },
  { label: 'US-ASCII', id: 'std:us-ascii' },
  { label: 'ISO-8859-1', id: 'std:iso-8859-1' },
  { label: 'Windows-1252 (MS)', id: 'unicode:VENDORS/MICSFT/WINDOWS/CP1252' },
  { label: 'MacRoman', id: 'whatwg:macintosh' },
  { label: 'KOI8-R', id: 'whatwg:koi8-r' },
  { label: 'Shift_JIS (CP932)', id: 'unicode:VENDORS/MICSFT/WINDOWS/CP932' },
  { label: 'EUC-JP', id: 'glibc:EUC-JP' },
  { label: 'ISO-2022-JP', id: 'std:iso-2022-jp' },
  { label: 'VISCII', id: 'ucm:glibc-VISCII-2.3.3' },
  { label: 'GSM 03.38', id: 'unicode:ETSI/GSM0338' },
  { label: 'IBM-037 (EBCDIC)', id: 'unicode:VENDORS/MICSFT/EBCDIC/CP037' },
];

function levelBadge(lv: number) {
  if (lv === 3) return { text: '完全一致（制御文字まで）', cls: 'text-emerald-700 bg-emerald-50 border-emerald-200' };
  if (lv === 2) return { text: '戻せる（制御文字に化けない）', cls: 'text-teal-800 bg-teal-50 border-teal-200' };
  if (lv === 1) return { text: '戻せるが制御文字に注意', cls: 'text-amber-700 bg-amber-50 border-amber-200' };
  return { text: '欠ける・壊れる', cls: 'text-rose-700 bg-rose-50 border-rose-200' };
}

// 画面に出す仕組み名は平易に（元の分類名は詳細の折りたたみへ）
const MODEL_LABELS: Record<string, string> = {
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
const modelLabel = (t: string) => MODEL_LABELS[t] ?? t;

export const CompatibilityView: React.FC<CompatibilityViewProps> = ({
  bundle,
  initialCharsetId,
  onSimulatePair,
  onGeneratePair,
  onConvertPair,
}) => {
  const { charsets, matrix_rows, bidir_clusters, mbcs_pair_reasons } = bundle;

  const idToIdx = useMemo(() => {
    const m = new Map<string, number>();
    charsets.forEach((c, i) => m.set(c.id, i));
    return m;
  }, [charsets]);

  const purposeMap = useMemo(() => {
    const m = new Map<string, string | null>();
    for (const c of charsets) {
      m.set(c.id, getCharsetPurpose(c));
    }
    return m;
  }, [charsets]);

  const [subTab, setSubTab] = useState<'lookup' | 'cliques'>('lookup');
  const [selectedId, setSelectedId] = useState<string>(() =>
    initialCharsetId && idToIdx.has(initialCharsetId)
      ? initialCharsetId
      : idToIdx.has('std:iso-8859-1')
        ? 'std:iso-8859-1'
        : charsets[0]?.id ?? ''
  );
  const [charsetSearch, setCharsetSearch] = useState('');
  const [partnerQuery, setPartnerQuery] = useState('');
  const [filterMode, setFilterMode] = useState<'ALL_SAFE' | 'BIDIR' | 'ONEWAY_OUT' | 'ONEWAY_IN' | 'BROKEN'>('ALL_SAFE');
  const [inspectedPartnerIdx, setInspectedPartnerIdx] = useState<number | null>(null);

  const [cliqueLevel, setCliqueLevel] = useState<'level3' | 'level2' | 'level1'>('level3');
  const [cliqueSearch, setCliqueSearch] = useState('');

  // 一覧の表示件数（切り詰め時は「全N件中M件表示」＋もっと見るで増やす）
  const [selectorLimit, setSelectorLimit] = useState(80);
  const [partnerLimit, setPartnerLimit] = useState(150);
  const [cliqueLimit, setCliqueLimit] = useState(60);
  const [byteLimit, setByteLimit] = useState(80);

  const idxA = idToIdx.get(selectedId) ?? 0;
  const charsetA = charsets[idxA];
  const purposeA = purposeMap.get(charsetA.id) ?? null;

  const matchingSelectorsAll = useMemo(() => {
    const q = charsetSearch.trim().toLowerCase();
    if (!q) return charsets;
    return charsets.filter(
      (c) =>
        c.name.toLowerCase().includes(q) ||
        c.id.toLowerCase().includes(q) ||
        (purposeMap.get(c.id) ?? '').toLowerCase().includes(q) ||
        c.aliases.some((a) => a.name.toLowerCase().includes(q))
    );
  }, [charsets, charsetSearch, purposeMap]);
  // Pin the current A into the select options even when it falls
  // outside the shown head / search results; otherwise the select
  // displays its first option while A is something else.
  const matchingSelectors = useMemo(() => {
    const head = matchingSelectorsAll.slice(0, selectorLimit);
    if (head.some((c) => c.id === charsetA.id)) return head;
    return [charsetA, ...head.slice(0, Math.max(0, selectorLimit - 1))];
  }, [matchingSelectorsAll, selectorLimit, charsetA]);

  const partnerStats = useMemo(() => {
    const rowA = matrix_rows[idxA] ?? '';
    let bidir3 = 0;
    let bidir2 = 0;
    let bidir1 = 0;
    let oneWayOut = 0;
    let oneWayIn = 0;
    let broken = 0;
    const rows: Array<{
      idx: number;
      charset: CanonicalCharset;
      ab: number;
      ba: number;
      kind: 'BIDIR' | 'ONEWAY_OUT' | 'ONEWAY_IN' | 'BROKEN';
    }> = [];

    for (let j = 0; j < charsets.length; j++) {
      if (j === idxA) continue;
      const ab = rowA.charCodeAt(j) - 48;
      const ba = (matrix_rows[j]?.charCodeAt(idxA) ?? 48) - 48;
      let kind: 'BIDIR' | 'ONEWAY_OUT' | 'ONEWAY_IN' | 'BROKEN' = 'BROKEN';
      if (ab > 0 && ba > 0) {
        kind = 'BIDIR';
        const minLv = Math.min(ab, ba);
        if (minLv === 3) bidir3++;
        else if (minLv === 2) bidir2++;
        else bidir1++;
      } else if (ab > 0 && ba === 0) {
        kind = 'ONEWAY_OUT';
        oneWayOut++;
      } else if (ab === 0 && ba > 0) {
        kind = 'ONEWAY_IN';
        oneWayIn++;
      } else {
        broken++;
      }
      rows.push({ idx: j, charset: charsets[j], ab, ba, kind });
    }
    return { bidir3, bidir2, bidir1, oneWayOut, oneWayIn, broken, rows };
  }, [charsets, matrix_rows, idxA]);

  const filteredPartners = useMemo(() => {
    const q = partnerQuery.trim().toLowerCase();
    return partnerStats.rows
      .filter((r) => {
        if (filterMode === 'ALL_SAFE' && r.ab === 0 && r.ba === 0) return false;
        if (filterMode === 'BIDIR' && r.kind !== 'BIDIR') return false;
        if (filterMode === 'ONEWAY_OUT' && r.kind !== 'ONEWAY_OUT') return false;
        if (filterMode === 'ONEWAY_IN' && r.kind !== 'ONEWAY_IN') return false;
        if (filterMode === 'BROKEN' && r.kind !== 'BROKEN') return false;
        if (q) {
          return (
            r.charset.name.toLowerCase().includes(q) ||
            r.charset.id.toLowerCase().includes(q) ||
            (purposeMap.get(r.charset.id) ?? '').toLowerCase().includes(q) ||
            r.charset.aliases.some((a) => a.name.toLowerCase().includes(q))
          );
        }
        return true;
      })
      .sort((x, y) => Math.min(y.ab, y.ba) - Math.min(x.ab, x.ba) || y.ab - x.ab);
  }, [partnerStats.rows, filterMode, partnerQuery, purposeMap]);

  const pairComparisonDetail = useMemo(() => {
    if (inspectedPartnerIdx === null) return null;
    const charsetB = charsets[inspectedPartnerIdx];
    if (!charsetB) return null;
    const ab = (matrix_rows[idxA]?.charCodeAt(inspectedPartnerIdx) ?? 48) - 48;
    const ba = (matrix_rows[inspectedPartnerIdx]?.charCodeAt(idxA) ?? 48) - 48;

    const reasonAB = mbcs_pair_reasons[`${idxA}:${inspectedPartnerIdx}`];
    const reasonBA = mbcs_pair_reasons[`${inspectedPartnerIdx}:${idxA}`];

    const byteFindings: Array<{ byte: number; aCp: number; bCp: number; issue: string }> = [];
    if (charsetA.slots && charsetB.slots) {
      const bEncCounts = new Map<string, number>();
      for (let i = 0; i < 256; i++) {
        const seq = slotCps(charsetB.slots[i]);
        // Only |0 slots are encoder output; |3 slots never roundtrip.
        if (seq.length > 0 && (charsetB.slot_flags?.[i] ?? 0) === 0) {
          const key = seq.join(',');
          bEncCounts.set(key, (bEncCounts.get(key) ?? 0) + 1);
        }
      }
      for (let b = 0; b < 256; b++) {
        const aSeq = slotCps(charsetA.slots[b]);
        const bSeq = slotCps(charsetB.slots[b]);
        const aCp = aSeq.length > 0 ? aSeq[0] : -1;
        const bCp = bSeq.length > 0 ? bSeq[0] : -1;
        const bFlag = charsetB.slot_flags?.[b] ?? 0;
        if (aSeq.length === 0) continue;
        if (bSeq.length === 0) {
          byteFindings.push({ byte: b, aCp, bCp, issue: '相手側に未定義（読めない）' });
        } else if (bFlag !== 0 || (bEncCounts.get(bSeq.join(',')) ?? 0) > 1) {
          byteFindings.push({ byte: b, aCp, bCp, issue: '相手側で同じ文字に合流（戻せない）' });
        } else if (!isControlCp(aCp) && isControlCp(bCp)) {
          byteFindings.push({ byte: b, aCp, bCp, issue: `見える文字が制御文字(${controlName(bCp)})になる` });
        } else if (isControlCp(aCp) !== isControlCp(bCp) || (isControlCp(aCp) && aCp !== bCp)) {
          byteFindings.push({ byte: b, aCp, bCp, issue: '制御文字の位置・意味がずれる' });
        }
      }
    }

    return { charsetB, ab, ba, reasonAB, reasonBA, byteFindings };
  }, [inspectedPartnerIdx, charsets, matrix_rows, idxA, charsetA, mbcs_pair_reasons]);

  const activeCliques = useMemo(() => {
    const list = bidir_clusters[cliqueLevel] ?? [];
    const q = cliqueSearch.trim().toLowerCase();
    if (!q) return list;
    return list.filter((grp) => grp.some((id) => id.toLowerCase().includes(q)));
  }, [bidir_clusters, cliqueLevel, cliqueSearch]);

  const renderDetailCardContent = () => {
    if (!pairComparisonDetail) return null;
    const bPurpose = purposeMap.get(pairComparisonDetail.charsetB.id) ?? null;
    return (
      <div className="space-y-3 text-xs">
        <div>
          <div className="font-semibold text-sm text-neutral-900 break-words">
            {charsetA.name} ⇄ {pairComparisonDetail.charsetB.name}
          </div>
          <div className="font-mono text-neutral-500 mt-0.5 break-all">
            {pairComparisonDetail.charsetB.id}
          </div>
          {bPurpose && (
            <div className="mt-1 text-neutral-700 leading-snug break-words">
              <span className="font-semibold text-neutral-500">相手用途:</span> {bPurpose}
            </div>
          )}
        </div>

        <div className="space-y-1.5 border border-neutral-200 rounded-sm p-2.5 bg-neutral-50">
          <div className="flex flex-wrap items-center justify-between gap-1">
            <span className="font-mono text-neutral-600 inline-flex items-center gap-1">
              <ArrowRight className="w-3.5 h-3.5" /> A → B (誤解釈・保存)
            </span>
            <span className={`px-2 py-0.5 rounded-sm border font-mono ${levelBadge(pairComparisonDetail.ab).cls}`}>
              {levelBadge(pairComparisonDetail.ab).text}
            </span>
          </div>
          {pairComparisonDetail.reasonAB && (
            <details className="text-[11px] text-neutral-600 dark:text-neutral-300">
              <summary className="cursor-pointer text-neutral-500 dark:text-neutral-400">判定理由の詳細</summary>
              <div className="mt-1 font-mono [overflow-wrap:anywhere]">
                {pairComparisonDetail.reasonAB[1]} — {pairComparisonDetail.reasonAB[2]}
              </div>
            </details>
          )}
          <div className="flex flex-wrap items-center justify-between gap-1 pt-1.5 border-t border-neutral-200">
            <span className="font-mono text-neutral-600 inline-flex items-center gap-1">
              <ArrowLeftRight className="w-3.5 h-3.5" /> B → A (逆方向)
            </span>
            <span className={`px-2 py-0.5 rounded-sm border font-mono ${levelBadge(pairComparisonDetail.ba).cls}`}>
              {levelBadge(pairComparisonDetail.ba).text}
            </span>
          </div>
          {pairComparisonDetail.reasonBA && (
            <details className="text-[11px] text-neutral-600 dark:text-neutral-300">
              <summary className="cursor-pointer text-neutral-500 dark:text-neutral-400">判定理由の詳細</summary>
              <div className="mt-1 font-mono [overflow-wrap:anywhere]">
                {pairComparisonDetail.reasonBA[1]} — {pairComparisonDetail.reasonBA[2]}
              </div>
            </details>
          )}
        </div>

        <button
          type="button"
          onClick={() => onSimulatePair(charsetA.id, pairComparisonDetail.charsetB.id)}
          className="w-full py-2.5 sm:py-2 px-3 bg-black hover:bg-neutral-800 text-white border border-black dark:border-neutral-400 font-medium rounded-sm text-xs transition-colors"
        >
          このペア (A → B) をシミュレータで試す
        </button>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
          <button
            type="button"
            onClick={() => onGeneratePair(charsetA.id, pairComparisonDetail.charsetB.id)}
            className="py-2.5 sm:py-2 px-3 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800 font-medium rounded-sm text-xs transition-colors"
          >
            ジェネレータで生成・復元
          </button>
          <button
            type="button"
            onClick={() => onConvertPair(charsetA.id, pairComparisonDetail.charsetB.id)}
            className="py-2.5 sm:py-2 px-3 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800 font-medium rounded-sm text-xs transition-colors"
          >
            全表相互変換で過程確認
          </button>
        </div>

        {charsetA.slots && pairComparisonDetail.charsetB.slots && (
          <div>
            <div className="font-semibold text-neutral-700 mb-1.5">
              A → B で問題になるバイト ({pairComparisonDetail.byteFindings.length}件)
            </div>
            {pairComparisonDetail.byteFindings.length === 0 ? (
              <div className="p-2.5 bg-emerald-50 border border-emerald-200 rounded-sm text-emerald-800 inline-flex items-center gap-1.5 w-full">
                <ShieldCheck className="w-4 h-4 shrink-0" /> 256バイトすべてで欠けも制御文字の混入もありません
              </div>
            ) : (
              <>
              <div className="flex flex-wrap items-center justify-between gap-2 mb-1.5">
                <span className="text-[11px] text-neutral-500 dark:text-neutral-400 font-mono tabular-nums">
                  全{pairComparisonDetail.byteFindings.length.toLocaleString()}件中
                  {Math.min(byteLimit, pairComparisonDetail.byteFindings.length).toLocaleString()}件表示
                </span>
                {byteLimit < pairComparisonDetail.byteFindings.length && (
                  <button
                    type="button"
                    onClick={() => setByteLimit((l) => l + 80)}
                    className="px-2.5 py-1 text-[11px] border border-neutral-300 dark:border-neutral-600 rounded-sm bg-white dark:bg-neutral-900 hover:bg-neutral-100 dark:hover:bg-neutral-800 text-neutral-700 dark:text-neutral-100"
                  >
                    もっと見る（+80件）
                  </button>
                )}
              </div>
              <div className="max-h-56 overflow-y-auto border border-neutral-200 rounded-sm divide-y divide-neutral-100 font-mono text-[11px] bg-white">
                {pairComparisonDetail.byteFindings.slice(0, byteLimit).map((f) => (
                  <div key={f.byte} className="px-2.5 py-1.5 flex items-center justify-between gap-2">
                    <span className="font-semibold text-neutral-900 shrink-0">
                      0x{f.byte.toString(16).toUpperCase().padStart(2, '0')} ({cpDisplay(f.aCp)})
                    </span>
                    <span className="text-neutral-600 text-right break-words" title={f.issue}>
                      → {f.bCp >= 0 ? cpDisplay(f.bCp) : '⊥'} · {f.issue}
                    </span>
                  </div>
                ))}
              </div>
              </>
            )}
          </div>
        )}
      </div>
    );
  };

  return (
    <div className="space-y-4 sm:space-y-5">
      {/* Sub-navigation */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2.5 bg-white border border-neutral-200 rounded-sm p-3">
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600" role="group" aria-label="可逆性判定の表示切替">
          <button
            type="button"
            aria-pressed={subTab === 'lookup'}
            onClick={() => setSubTab('lookup')}
            className={`px-3 py-2 sm:py-1.5 text-xs sm:text-sm break-words text-left focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2] ${
              subTab === 'lookup'
                ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 font-medium hover:bg-neutral-50 dark:hover:bg-neutral-800'
            }`}
          >
            ペア可逆性判定 (A → B)
          </button>
          <button
            type="button"
            aria-pressed={subTab === 'cliques'}
            onClick={() => setSubTab('cliques')}
            className={`px-3 py-2 sm:py-1.5 text-xs sm:text-sm break-words text-left focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2] ${
              subTab === 'cliques'
                ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 font-medium hover:bg-neutral-50 dark:hover:bg-neutral-800'
            }`}
          >
            互いに完全に戻せる組み合わせ ({bidir_clusters.level3.length} / {bidir_clusters.level2.length} / {bidir_clusters.level1.length})
          </button>
        </div>
        <div className="text-[11px] sm:text-xs text-neutral-500 font-mono">
          判定の見方: 完全一致 ＞ 制御文字に化けない ＞ 戻せるが注意 ＞ 欠ける・壊れる
        </div>
      </div>

      {subTab === 'lookup' ? (
        <div className="space-y-4">
          {/* Charset A Selector + Quick Presets */}
          <div className="bg-white border border-neutral-200 rounded-sm p-3.5 sm:p-4 space-y-3">
            <div className="flex flex-col sm:flex-row sm:items-start justify-between gap-2">
              <div className="min-w-0">
                <div className="text-xs font-medium text-neutral-500 uppercase tracking-wider">検証元文字コード A</div>
                <div className="text-base sm:text-lg font-semibold text-neutral-900 break-words">
                  {charsetA.name}{' '}
                  <span className="text-xs font-mono text-neutral-500 break-all">({charsetA.id})</span>
                </div>
                {purposeA && (
                  <div className="mt-1 text-xs text-neutral-700 leading-snug break-words">
                    <span className="font-semibold text-neutral-500">用途:</span> {purposeA}
                  </div>
                )}
              </div>
              <div className="text-xs font-mono text-neutral-600 tabular-nums shrink-0 break-all">
                {charsetA.source} · {modelLabel(charsetA.model_type)} · 定義 {charsetA.defined_count} · 未定義 {charsetA.hole_count}
              </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-2.5 sm:gap-3">
              <div className="relative">
                <label htmlFor="compat-charset-search" className="sr-only">
                  検証元文字コードAの候補を絞り込む
                </label>
                <Search className="w-4 h-4 text-neutral-400 absolute left-3 top-1/2 -tranneutral-y-1/2 pointer-events-none" />
                <input
                  id="compat-charset-search"
                  type="text"
                  value={charsetSearch}
                  onChange={(e) => {
                    setCharsetSearch(e.target.value);
                    setSelectorLimit(80);
                  }}
                  placeholder="Aの候補を絞り込む (例: UTF-8, タイ語, IBM)..."
                  className="w-full pl-9 pr-3 py-2 text-sm border border-neutral-300 rounded-sm focus:outline-none focus:border-neutral-500"
                />
              </div>
              <div className="min-w-0">
                <label htmlFor="compat-charset-select" className="sr-only">
                  検証元文字コードAを選択
                </label>
                <select
                  id="compat-charset-select"
                  value={selectedId}
                  onChange={(e) => {
                    setSelectedId(e.target.value);
                    setInspectedPartnerIdx(null);
                    setPartnerLimit(150);
                    setByteLimit(80);
                  }}
                  className="w-full min-w-0 px-3 py-2 text-sm border border-neutral-300 rounded-sm bg-white text-neutral-900 font-mono focus:outline-none focus:border-neutral-500"
                >
                  {matchingSelectors.map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.name} [{c.id}]
                    </option>
                  ))}
                </select>
              </div>
            </div>

            <div className="flex flex-wrap items-center gap-2 text-[11px] text-neutral-500">
              {matchingSelectorsAll.length === 0 ? (
                <>
                  <span>候補がありません。検索語を変えるか、検索をクリアしてください。</span>
                  <button
                    type="button"
                    onClick={() => {
                      setCharsetSearch('');
                      setSelectorLimit(80);
                    }}
                    className="px-2.5 py-1 border border-neutral-300 bg-neutral-100 hover:bg-neutral-200 text-neutral-800 rounded-sm"
                  >
                    検索をクリア
                  </button>
                </>
              ) : (
                <>
                  <span className="font-mono tabular-nums">
                    候補 全{Math.max(matchingSelectorsAll.length, matchingSelectors.length).toLocaleString()}件中
                    {matchingSelectors.length.toLocaleString()}件表示
                  </span>
                  {selectorLimit < matchingSelectorsAll.length && (
                    <button
                      type="button"
                      onClick={() => setSelectorLimit((l) => l + 80)}
                      className="px-2.5 py-1 border border-neutral-300 rounded-sm bg-white hover:bg-neutral-100 text-neutral-700"
                    >
                      もっと見る（+80件）
                    </button>
                  )}
                </>
              )}
            </div>

            {/* Major charsets: ruled grid cells, not pills. */}
            <div>
              <div className="text-xs font-semibold text-neutral-600 dark:text-neutral-300 mb-1.5">主要</div>
              <ul className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-4 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600" aria-label="主要な検証元文字コードA">
                {PRESETS.filter((p) => idToIdx.has(p.id)).map((p) => (
                  <li key={p.id} className="min-w-0">
                    <button
                      type="button"
                      aria-pressed={selectedId === p.id}
                      onClick={() => {
                        setSelectedId(p.id);
                        setInspectedPartnerIdx(null);
                        setPartnerLimit(150);
                        setByteLimit(80);
                      }}
                      className={`w-full h-full px-2.5 py-2 text-xs font-mono break-words text-left focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2] ${
                        selectedId === p.id
                          ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                          : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 hover:bg-neutral-50 dark:hover:bg-neutral-800'
                      }`}
                    >
                      {p.label}
                    </button>
                  </li>
                ))}
              </ul>
            </div>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-3 gap-4 items-start">
            {/* Partner List */}
            <div className="lg:col-span-2 min-w-0 bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm overflow-hidden">
              <div className="p-3 bg-neutral-50 border-b border-neutral-200 flex flex-col gap-2">
                {/* Partner filter: joined segmented switch (one of five),
                    cells divided by rules instead of separate pills. */}
                <div className="grid grid-cols-2 sm:grid-cols-5 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600" role="group" aria-label="相手文字コードの絞り込み">
                  {[
                    { k: 'ALL_SAFE', label: '戻せる相手すべて' },
                    { k: 'BIDIR', label: '双方向' },
                    { k: 'ONEWAY_OUT', label: 'A→Bのみ' },
                    { k: 'ONEWAY_IN', label: 'B→Aのみ' },
                    { k: 'BROKEN', label: '戻せない' },
                  ].map((m) => (
                    <button
                      key={m.k}
                      type="button"
                      aria-pressed={filterMode === m.k}
                      onClick={() => {
                        setFilterMode(m.k as typeof filterMode);
                        setPartnerLimit(150);
                      }}
                      className={`px-2.5 py-2 sm:py-1.5 text-xs break-words text-left focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2] ${
                        filterMode === m.k
                          ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                          : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 font-medium hover:bg-neutral-50 dark:hover:bg-neutral-800'
                      }`}
                    >
                      {m.label}
                    </button>
                  ))}
                </div>
                <label htmlFor="compat-partner-query" className="sr-only">
                  相手文字コードB・用途を検索
                </label>
                <div className="flex flex-wrap items-center gap-2">
                  <span className="text-[11px] text-neutral-500 dark:text-neutral-400 font-mono tabular-nums" aria-live="polite">
                    全{filteredPartners.length.toLocaleString()}件中
                    {Math.min(partnerLimit, filteredPartners.length).toLocaleString()}件表示
                  </span>
                  {partnerLimit < filteredPartners.length && (
                    <button
                      type="button"
                      onClick={() => setPartnerLimit((l) => l + 150)}
                      className="px-2.5 py-1.5 text-[11px] border border-neutral-300 dark:border-neutral-600 rounded-sm bg-white dark:bg-neutral-900 hover:bg-neutral-100 dark:hover:bg-neutral-800 text-neutral-700 dark:text-neutral-100 whitespace-nowrap"
                    >
                      もっと見る（+150件）
                    </button>
                  )}
                </div>
                <input
                  id="compat-partner-query"
                  type="text"
                  value={partnerQuery}
                  onChange={(e) => {
                    setPartnerQuery(e.target.value);
                    setPartnerLimit(150);
                  }}
                  placeholder="相手 B・用途を検索..."
                  className="px-2.5 py-1.5 text-xs border border-neutral-300 rounded-sm bg-white w-full sm:w-64 focus:outline-none focus:border-neutral-500"
                />
              </div>

              <div className="max-h-[560px] overflow-y-auto divide-y divide-neutral-100">
                {filteredPartners.slice(0, partnerLimit).map((row) => {
                  const abBadge = levelBadge(row.ab);
                  const baBadge = levelBadge(row.ba);
                  const active = inspectedPartnerIdx === row.idx;
                  const bPurpose = purposeMap.get(row.charset.id);
                  return (
                    <div key={row.charset.id} className={active ? 'bg-neutral-100 dark:bg-neutral-800 shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]' : ''}>
                      <button
                        type="button"
                        aria-expanded={active}
                        onClick={() => {
                          setInspectedPartnerIdx(active ? null : row.idx);
                          setByteLimit(80);
                        }}
                        className="w-full text-left px-3.5 py-2.5 flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs hover:bg-neutral-50/80 transition-colors"
                      >
                        <span className="min-w-0">
                          <span className="block font-medium text-neutral-900 dark:text-neutral-50 break-words">
                            {row.charset.name}
                            {active && <span className="ml-2 align-middle text-[10px] font-semibold px-1.5 py-0.5 rounded-sm bg-[#b8dcff] text-[#0f2a4d]">選択中</span>}
                          </span>
                          <span className="block font-mono text-neutral-500 text-[11px] break-all">
                            {row.charset.id} · {modelLabel(row.charset.model_type)}
                          </span>
                          {bPurpose && (
                            <span className="block mt-0.5 text-[11px] text-neutral-600 leading-snug break-words">
                              用途: {bPurpose}
                            </span>
                          )}
                        </span>
                        <span className="flex flex-wrap items-center gap-1.5 shrink-0 max-w-full">
                          <span className={`px-2 py-0.5 rounded-sm border text-[11px] break-words ${abBadge.cls}`}>
                            A→B: {levelBadge(row.ab).text}
                          </span>
                          <span className={`px-2 py-0.5 rounded-sm border text-[11px] break-words ${baBadge.cls}`}>
                            B→A: {levelBadge(row.ba).text}
                          </span>
                        </span>
                      </button>

                      {/* Mobile Inline Deep-Compare Expansion (< lg) */}
                      {active && (
                        <div className="lg:hidden px-3.5 pb-3.5 pt-2 border-t border-neutral-300 bg-white">
                          {renderDetailCardContent()}
                        </div>
                      )}
                    </div>
                  );
                })}
                {filteredPartners.length === 0 && (
                  <div className="p-8 text-center space-y-3">
                    <p className="text-sm text-neutral-500">
                      該当するペアがありません。検索語や絞り込みを変えるか、条件をリセットしてください。
                    </p>
                    <button
                      type="button"
                      onClick={() => {
                        setPartnerQuery('');
                        setFilterMode('ALL_SAFE');
                        setPartnerLimit(150);
                      }}
                      className="px-3 py-1.5 text-xs border border-neutral-300 bg-neutral-100 hover:bg-neutral-200 text-neutral-800 rounded-sm"
                    >
                      検索条件をリセット
                    </button>
                  </div>
                )}
              </div>
            </div>

            {/* Desktop Pair Deep-Compare Panel (>= lg) */}
            <div className="hidden lg:block bg-white border border-neutral-200 rounded-sm p-4 space-y-4 sticky top-[var(--sticky-header-h)]">
              <div className="text-xs font-semibold uppercase tracking-wider text-neutral-600">
                ペア詳細検証パネル
              </div>
              {pairComparisonDetail ? (
                renderDetailCardContent()
              ) : (
                <div className="py-12 text-center text-xs text-neutral-500">
                  左の一覧から相手文字コード B をクリックすると、具体的な欠損バイト位置や制御文字衝突の内訳を表示します。
                </div>
              )}
            </div>
          </div>
          {/* Partner Breakdown KPI */}
          <div className="grid grid-cols-2 sm:grid-cols-5 gap-2.5 sm:gap-3">
            <div className="bg-white border border-neutral-200 rounded-sm p-3">
              <div className="text-[11px] text-neutral-500">双方向・完全一致</div>
              <div className="text-xl font-semibold text-neutral-900 font-mono tabular-nums">
                {partnerStats.bidir3}
              </div>
            </div>
            <div className="bg-white border border-neutral-200 rounded-sm p-3">
              <div className="text-[11px] text-neutral-500">双方向・レベル1〜2</div>
              <div className="text-xl font-semibold text-neutral-900 font-mono tabular-nums">
                {partnerStats.bidir2 + partnerStats.bidir1}
              </div>
            </div>
            <div className="bg-white border border-neutral-200 rounded-sm p-3">
              <div className="text-[11px] text-neutral-500">A→Bのみ可逆</div>
              <div className="text-xl font-semibold text-neutral-900 font-mono tabular-nums">
                {partnerStats.oneWayOut}
              </div>
            </div>
            <div className="bg-white border border-neutral-200 rounded-sm p-3">
              <div className="text-[11px] text-neutral-500">B→Aのみ可逆</div>
              <div className="text-xl font-semibold text-neutral-800 font-mono tabular-nums">
                {partnerStats.oneWayIn}
              </div>
            </div>
            <div className="bg-white border border-neutral-200 rounded-sm p-3 col-span-2 sm:col-span-1">
              <div className="text-[11px] text-neutral-500">互いに欠ける</div>
              <div className="text-xl font-semibold text-neutral-900 font-mono tabular-nums">
                {partnerStats.broken}
              </div>
            </div>
          </div>

        </div>
      ) : (
        /* Bidirectional Cliques Tab */
        <div className="space-y-4">
          <div className="bg-white border border-neutral-200 rounded-sm p-3.5 sm:p-4 flex flex-col md:flex-row md:items-center justify-between gap-3">
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600 flex-1" role="group" aria-label="組み合わせの可逆性レベル">
              {[
                { key: 'level3', label: `制御文字まで完全一致 (${bidir_clusters.level3.length}組)` },
                { key: 'level2', label: `制御文字に化けない (${bidir_clusters.level2.length}組)` },
                { key: 'level1', label: `戻せるのみ (${bidir_clusters.level1.length}組)` },
              ].map((t) => (
                <button
                  key={t.key}
                  type="button"
                  aria-pressed={cliqueLevel === t.key}
                  onClick={() => {
                    setCliqueLevel(t.key as typeof cliqueLevel);
                    setCliqueLimit(60);
                  }}
                  className={`px-3 py-2 text-xs break-words text-left focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2] ${
                    cliqueLevel === t.key
                      ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                      : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 font-medium hover:bg-neutral-50 dark:hover:bg-neutral-800'
                  }`}
                >
                  {t.label}
                </button>
              ))}
            </div>
            <label htmlFor="compat-clique-search" className="sr-only">
              組み合わせ内のID検索
            </label>
            <input
              id="compat-clique-search"
              type="text"
              value={cliqueSearch}
              onChange={(e) => {
                setCliqueSearch(e.target.value);
                setCliqueLimit(60);
              }}
              placeholder="組み合わせ内のID検索 (例: iso-8859, macintosh, ibm)..."
              className="px-3 py-1.5 text-xs border border-neutral-300 rounded-sm w-full md:w-64 focus:outline-none focus:border-neutral-500"
            />
          </div>

          {activeCliques.length === 0 ? (
            <div className="bg-white border border-neutral-200 rounded-sm p-8 sm:p-12 text-center space-y-3">
              <p className="text-sm text-neutral-700">
                条件に一致する組み合わせがありません。検索語を変えるか、検索をクリアしてください。
              </p>
              <button
                type="button"
                onClick={() => {
                  setCliqueSearch('');
                  setCliqueLimit(60);
                }}
                className="px-3 py-1.5 text-xs border border-neutral-300 bg-neutral-100 hover:bg-neutral-200 text-neutral-800 rounded-sm"
              >
                検索をクリア
              </button>
            </div>
          ) : (
          <>
          <div className="sticky top-[var(--sticky-header-h)] z-20 bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm px-3 py-2 flex flex-wrap items-center justify-between gap-2">
            <span className="text-[11px] text-neutral-500 dark:text-neutral-400 font-mono tabular-nums" aria-live="polite">
              全{activeCliques.length.toLocaleString()}件中
              {Math.min(cliqueLimit, activeCliques.length).toLocaleString()}件表示
            </span>
            {cliqueLimit < activeCliques.length && (
              <button
                type="button"
                onClick={() => setCliqueLimit((l) => l + 60)}
                className="px-2.5 py-1.5 text-[11px] border border-neutral-300 dark:border-neutral-600 rounded-sm bg-white dark:bg-neutral-900 hover:bg-neutral-100 dark:hover:bg-neutral-800 text-neutral-700 dark:text-neutral-100"
              >
                もっと見る（+60件）
              </button>
            )}
          </div>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            {activeCliques.slice(0, cliqueLimit).map((group, idx) => (
              <div key={idx} className="bg-white border border-neutral-200 rounded-sm p-3.5 space-y-2">
                <div className="flex flex-wrap items-center justify-between gap-1">
                  <span className="text-xs font-semibold text-neutral-700 inline-flex items-center gap-1.5">
                    <Layers className="w-3.5 h-3.5 text-neutral-700" /> 組み合わせ #{idx + 1}
                  </span>
                  <span className="text-xs font-mono text-neutral-500 tabular-nums">
                    サイズ {group.length} ({group.length * (group.length - 1)} 有向ペア)
                  </span>
                </div>
                {/* Members are candidates for A: a scrollable row list
                    with purpose shown, not a wrap of ID pills. */}
                <ul className="max-h-44 overflow-y-auto border border-neutral-200 dark:border-neutral-700 divide-y divide-neutral-100 dark:divide-neutral-700">
                  {group.map((cid) => (
                    <li key={cid}>
                      <button
                        type="button"
                        onClick={() => {
                          setSelectedId(cid);
                          setInspectedPartnerIdx(null);
                          setPartnerLimit(150);
                          setByteLimit(80);
                          setSubTab('lookup');
                        }}
                        aria-label={
                          purposeMap.get(cid)
                            ? `${cid}（用途: ${purposeMap.get(cid)}）を検証元Aに設定`
                            : `${cid} を検証元Aに設定`
                        }
                        className="w-full px-2.5 py-1.5 text-left bg-white dark:bg-neutral-900 hover:bg-neutral-100 dark:hover:bg-neutral-800 focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2]"
                      >
                        <span className="block text-[11px] font-mono text-neutral-800 dark:text-neutral-100 break-all">{cid}</span>
                        {purposeMap.get(cid) && (
                          <span className="block text-[11px] text-neutral-500 dark:text-neutral-400 break-words">{purposeMap.get(cid)}</span>
                        )}
                      </button>
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
          </>
          )}
        </div>
      )}
    </div>
  );
};

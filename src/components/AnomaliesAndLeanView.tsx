import React, { useMemo, useState } from 'react';
import { AlertTriangle, CheckCircle2, FileCode2, ShieldCheck, Terminal } from 'lucide-react';
import type { AnomaliesAndProofsBundle, CanonicalCharset } from '../types/charset';
import { getCharsetPurpose } from '../lib/charsetPurpose';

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

interface AnomaliesAndLeanViewProps {
  data: AnomaliesAndProofsBundle | null;
  charsets: CanonicalCharset[];
}

export const AnomaliesAndLeanView: React.FC<AnomaliesAndLeanViewProps> = ({ data, charsets }) => {
  const [subTab, setSubTab] = useState<'anomalies' | 'lean'>('anomalies');
  const [anomalySection, setAnomalySection] = useState<
    'c0' | 'ctrl_zero' | 'hybrid_c1' | 'self_unsafe' | 'spec_drift'
  >('c0');
  const [selectedFileIdx, setSelectedFileIdx] = useState(0);
  const [expandedSamples, setExpandedSamples] = useState<ReadonlySet<string>>(new Set());
  const toggleSample = (id: string) =>
    setExpandedSamples((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });

  const purposeById = useMemo(() => {
    const m = new Map<string, string | null>();
    for (const c of charsets) {
      m.set(c.id, getCharsetPurpose(c));
    }
    return m;
  }, [charsets]);

  if (!data) {
    return (
      <div className="bg-white border border-neutral-200 rounded-sm p-8 text-center text-sm text-neutral-500">
        特異ケース＆Lean 4証明データを読み込み中です...
      </div>
    );
  }

  const { anomalies, lean_proofs } = data;
  const activeFile = lean_proofs.files[selectedFileIdx] ?? lean_proofs.files[0];

  const getPurpose = (id: string, name: string) =>
    purposeById.get(id) ?? getCharsetPurpose({ id, name, source: '', aliases: [] });

  return (
    <div className="space-y-4 sm:space-y-5">
      {/* Sub-navigation */}
      <div className="bg-white border border-neutral-200 rounded-sm p-3 flex flex-col sm:flex-row sm:items-center justify-between gap-2.5">
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600" role="group" aria-label="特異ケースとLean証明の表示切替">
          <button
            type="button"
            onClick={() => setSubTab('anomalies')}
            aria-pressed={subTab === 'anomalies'}
            className={`px-3 py-2 sm:py-1.5 text-xs sm:text-sm break-words text-left focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2] ${
              subTab === 'anomalies'
                ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 font-medium hover:bg-neutral-50 dark:hover:bg-neutral-800'
            }`}
          >
            特異ケースの実測一覧
          </button>
          <button
            type="button"
            onClick={() => setSubTab('lean')}
            aria-pressed={subTab === 'lean'}
            className={`px-3 py-2 sm:py-1.5 text-xs sm:text-sm break-words text-left focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2] ${
              subTab === 'lean'
                ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 font-medium hover:bg-neutral-50 dark:hover:bg-neutral-800'
            }`}
          >
            Lean 4 形式証明（旧1,210表限定） ({lean_proofs.theorems.length}定理 · {lean_proofs.toolchain})
          </button>
        </div>
        <div className="text-[11px] sm:text-xs font-mono text-emerald-700 inline-flex items-center gap-1.5">
          <ShieldCheck className="w-4 h-4 shrink-0" /> 未証明の仮定なし · 標準の前提のみで検証済み
        </div>
      </div>

      {subTab === 'anomalies' ? (
        <div className="space-y-4">
          {/* Anomaly Summary Cards */}
          <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-2.5 sm:gap-3">
            {[
              {
                key: 'c0',
                title: '制御領域に図形文字（C0）',
                count: anomalies.summary_counts.c0_hijackers,
                desc: '0x00..0x1F に図形文字',
              },
              {
                key: 'ctrl_zero',
                title: '制御文字なし',
                count: anomalies.summary_counts.ctrl_zeros,
                desc: '制御文字を一切持たない',
              },
              {
                key: 'hybrid_c1',
                title: 'C1領域に混在',
                count: anomalies.summary_counts.hybrid_c1,
                desc: '制御文字と図形文字が混在',
              },
              {
                key: 'self_unsafe',
                title: '自己往復非可逆',
                count: anomalies.summary_counts.self_unsafe,
                desc: '同一コード内で復元欠損',
              },
              {
                key: 'spec_drift',
                title: '同名規格の実装乖離',
                count: 4,
                desc: 'MS vs WHATWG vs ICU等',
              },
            ].map((card) => (
              <button
                key={card.key}
                type="button"
                onClick={() => setAnomalySection(card.key as typeof anomalySection)}
                aria-pressed={anomalySection === card.key}
                className={`text-left border rounded-sm p-3 transition-colors focus:outline-none focus:shadow-[0_0_0_2px_#ffffff,0_0_0_5px_#308af2] ${
                  anomalySection === card.key
                    ? 'bg-neutral-100 dark:bg-neutral-800 border-neutral-500 shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                    : 'bg-white dark:bg-neutral-900 border-neutral-200 dark:border-neutral-700 hover:bg-neutral-50 dark:hover:bg-neutral-800'
                }`}
              >
                <div className="text-xs font-medium text-neutral-600 dark:text-neutral-300 break-words">
                  {card.title}
                  {anomalySection === card.key && <span className="ml-2 font-bold text-neutral-800 dark:text-neutral-200">選択中</span>}
                </div>
                <div className="mt-1 text-xl font-semibold font-mono tabular-nums text-neutral-900">
                  {card.count}
                </div>
                <div className="text-[11px] text-neutral-500 mt-0.5 break-words">{card.desc}</div>
              </button>
            ))}
          </div>

          {anomalySection === 'c0' && (
            <div className="bg-white border border-neutral-200 rounded-sm overflow-hidden">
              <div className="p-3.5 sm:p-4 border-b border-neutral-200 bg-neutral-50">
                <h3 className="text-sm font-semibold text-neutral-900">
                  C0 制御領域 (0x00–0x1F, 0x7F) に図形文字を割り当てる文字コード
                </h3>
                <p className="text-xs text-neutral-600 mt-1 leading-relaxed">
                  ASCIIでNUL(0x00)・STX(0x02)・HT(0x09)等に相当するバイト位置へ可視文字を配置するため、他コードで解釈すると改行/区切り/文字列終端として誤動作する危険性（条件2違反）を持ちます。代表例：VISCII、ETSI GSM 03.38、8点点字 ISO_11548-1、Apple Keyboard、DOS CP437/850。
                </p>
              </div>
              <div className="px-3.5 sm:px-4 py-2 text-[11px] text-neutral-500 border-b border-neutral-100" aria-live="polite">
                全{anomalies.summary_counts.c0_hijackers.toLocaleString()}件中{anomalies.c0_hijackers.length.toLocaleString()}件表示
                {anomalies.c0_hijackers.length < anomalies.summary_counts.c0_hijackers ? '（抜粋）' : ''}
              </div>
              {anomalies.c0_hijackers.length === 0 && (
                <div className="p-4 text-sm text-neutral-600">該当する文字コードがありません。</div>
              )}
              <div className={anomalies.c0_hijackers.length === 0 ? 'hidden' : 'md:hidden divide-y divide-neutral-100 text-xs'}>
                {anomalies.c0_hijackers.map((item) => {
                  const p = getPurpose(item.id, item.name);
                  return (
                    <div key={item.id} className="p-3.5 space-y-1">
                      <div className="flex items-start justify-between gap-2">
                        <div className="font-mono font-semibold text-neutral-900 break-words">{item.name}</div>
                        <span className="font-mono font-semibold text-amber-700 shrink-0 tabular-nums">
                          {item.count}箇所
                        </span>
                      </div>
                      <div className="font-mono text-[11px] text-neutral-500 break-all">
                        {item.id} · {item.source}
                      </div>
                      {p && (
                        <div className="text-neutral-700">
                          <span className="font-semibold text-neutral-500">用途:</span> {p}
                        </div>
                      )}
                      <div className="font-mono text-[11px] text-neutral-800 pt-1">
<span className="flex flex-wrap items-center gap-2 mb-1">
                          <span className="text-neutral-500 dark:text-neutral-400">
                            全{item.count.toLocaleString()}箇所中
                            {Math.min(expandedSamples.has(item.id) ? item.sample.length : 6, item.sample.length).toLocaleString()}
                            件表示
                          </span>
                          {item.sample.length > 6 && (
                            <button type="button" onClick={() => toggleSample(item.id)} aria-expanded={expandedSamples.has(item.id)} className="px-1.5 py-0.5 border border-neutral-300 dark:border-neutral-600 rounded-sm bg-white dark:bg-neutral-900 hover:bg-neutral-50 dark:hover:bg-neutral-800 font-sans whitespace-nowrap">
                              {expandedSamples.has(item.id) ? '閉じる' : 'もっと見る'}
                            </button>
                          )}
                        </span>
                                                {item.sample
                          .slice(0, expandedSamples.has(item.id) ? item.sample.length : 6)
                          .map((b, i, arr) => (<span key={i} className="whitespace-nowrap">{`0x${b.toString(16).toUpperCase().padStart(2, '0')}`}{i + 1 < arr.length ? ' · ' : ''}</span>))}
                      </div>
                    </div>
                  );
                })}
              </div>
              <div className={anomalies.c0_hijackers.length === 0 ? 'hidden' : 'hidden md:block overflow-x-auto'}>
                <table className="w-full text-left border-collapse text-xs">
                  <thead>
                    <tr className="bg-neutral-50 border-b border-neutral-200 text-neutral-600">
                      <th className="py-2 px-3">文字コード / ID / 用途</th>
                      <th className="py-2 px-3">情報源</th>
                      <th className="py-2 px-3 text-right whitespace-nowrap">C0内図形数</th>
                      <th className="py-2 px-3">代表的な割り当てバイト</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-neutral-100 font-mono">
                    {anomalies.c0_hijackers.map((item) => {
                      const p = getPurpose(item.id, item.name);
                      return (
                        <tr key={item.id} className="hover:bg-neutral-50">
                          <td className="py-2 px-3">
                            <div className="font-semibold text-neutral-900 break-words">{item.name}</div>
                            <div className="text-[11px] text-neutral-500 break-all">{item.id}</div>
                            {p && <div className="font-sans text-neutral-700 mt-0.5 break-words">用途: {p}</div>}
                          </td>
                          <td className="py-2 px-3 text-neutral-600 break-words">{item.source}</td>
                          <td className="py-2 px-3 text-right font-semibold text-amber-700 tabular-nums">
                            {item.count}
                          </td>
                          <td className="py-2 px-3 text-neutral-800">
<span className="flex flex-wrap items-center gap-2 mb-1">
                              <span className="text-neutral-500 dark:text-neutral-400">
                                全{item.count.toLocaleString()}箇所中
                                {Math.min(expandedSamples.has(item.id) ? item.sample.length : 6, item.sample.length).toLocaleString()}
                                件表示
                              </span>
                              {item.sample.length > 6 && (
                                <button type="button" onClick={() => toggleSample(item.id)} aria-expanded={expandedSamples.has(item.id)} className="px-1.5 py-0.5 border border-neutral-300 dark:border-neutral-600 rounded-sm bg-white dark:bg-neutral-900 hover:bg-neutral-50 dark:hover:bg-neutral-800 font-sans whitespace-nowrap">
                                  {expandedSamples.has(item.id) ? '閉じる' : 'もっと見る'}
                                </button>
                              )}
                            </span>
                                                        {item.sample
                              .slice(0, expandedSamples.has(item.id) ? item.sample.length : 6)
                              .map((b, i, arr) => (<span key={i} className="whitespace-nowrap">{`0x${b.toString(16).toUpperCase().padStart(2, '0')}`}{i + 1 < arr.length ? ' · ' : ''}</span>))}
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          )}

          {anomalySection === 'ctrl_zero' && (
            <div className="bg-white border border-neutral-200 rounded-sm overflow-hidden">
              <div className="p-3.5 sm:p-4 border-b border-neutral-200 bg-neutral-50">
                <h3 className="text-sm font-semibold text-neutral-900">
                  制御文字を一切持たない文字コード（{anomalies.summary_counts.ctrl_zeros}件)
                </h3>
                <p className="text-xs text-neutral-600 mt-1 leading-relaxed">
                  JIS X 0208、JIS X 0212、BIG5、KSC5601、ARIB STD-B24、メインフレームDBCS (FUJITSU_JEF, HITACHI_KEIS78/83, NEC_JIPS)、8点点字 ISO_11548-1 等は定義内に制御文字を含みません。制御文字ゼロ同士であれば条件3の「両者とも制御文字を持たない」定義を満たしえます。
                </p>
              </div>
              <div className="px-3.5 sm:px-4 py-2 text-[11px] text-neutral-500 border-b border-neutral-100" aria-live="polite">
                全{anomalies.summary_counts.ctrl_zeros.toLocaleString()}件中{anomalies.ctrl_zeros.length.toLocaleString()}件表示
                {anomalies.ctrl_zeros.length < anomalies.summary_counts.ctrl_zeros ? '（抜粋）' : ''}
              </div>
              {anomalies.ctrl_zeros.length === 0 && (
                <div className="p-4 text-sm text-neutral-600">該当する文字コードがありません。</div>
              )}
              <div className={anomalies.ctrl_zeros.length === 0 ? 'hidden' : 'md:hidden divide-y divide-neutral-100 text-xs'}>
                {anomalies.ctrl_zeros.map((item) => {
                  const p = getPurpose(item.id, item.name);
                  return (
                    <div key={item.id} className="p-3.5 space-y-1">
                      <div className="font-mono font-semibold text-neutral-900 break-words">{item.name}</div>
                      <div className="font-mono text-[11px] text-neutral-500 break-all">
                        {item.id} · {item.source} · {modelLabel(item.model_type)}
                      </div>
                      {p && <div className="text-neutral-700 break-words">用途: {p}</div>}
                      <div className="font-mono text-[11px] text-neutral-600 tabular-nums">
                        定義 {item.defined_count.toLocaleString()} · 穴 {item.hole_count}
                      </div>
                    </div>
                  );
                })}
              </div>
              <div className={anomalies.ctrl_zeros.length === 0 ? 'hidden' : 'hidden md:block overflow-x-auto'}>
                <table className="w-full text-left border-collapse text-xs">
                  <thead>
                    <tr className="bg-neutral-50 border-b border-neutral-200 text-neutral-600">
                      <th className="py-2 px-3">文字コード / ID / 用途</th>
                      <th className="py-2 px-3">情報源</th>
                      <th className="py-2 px-3">モデル</th>
                      <th className="py-2 px-3 text-right">定義文字数</th>
                      <th className="py-2 px-3 text-right">穴</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-neutral-100 font-mono">
                    {anomalies.ctrl_zeros.map((item) => {
                      const p = getPurpose(item.id, item.name);
                      return (
                        <tr key={item.id} className="hover:bg-neutral-50">
                          <td className="py-2 px-3">
                            <div className="font-semibold text-neutral-900 break-words">{item.name}</div>
                            <div className="text-[11px] text-neutral-500 break-all">{item.id}</div>
                            {p && <div className="font-sans text-neutral-700 mt-0.5 break-words">用途: {p}</div>}
                          </td>
                          <td className="py-2 px-3 text-neutral-600 break-words">{item.source}</td>
                          <td className="py-2 px-3 text-neutral-600 dark:text-neutral-300 break-words">{modelLabel(item.model_type)}</td>
                          <td className="py-2 px-3 text-right tabular-nums">{item.defined_count.toLocaleString()}</td>
                          <td className="py-2 px-3 text-right tabular-nums text-neutral-500">{item.hole_count}</td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          )}

          {anomalySection === 'hybrid_c1' && (
            <div className="bg-white border border-neutral-200 rounded-sm overflow-hidden">
              <div className="p-3.5 sm:p-4 border-b border-neutral-200 bg-neutral-50">
                <h3 className="text-sm font-semibold text-neutral-900">
                  C1領域に図形文字と制御文字が混在（0x80–0x9F · {anomalies.summary_counts.hybrid_c1}件)
                </h3>
                <p className="text-xs text-neutral-600 mt-1 leading-relaxed">
                  例：ブラウザ標準 WHATWG Windows-1252 は 27個の図形文字（€, ‚, ƒ 等）と 5個のC1制御文字（0x81, 0x8D, 0x8F, 0x90, 0x9D）を混在させます。純粋なISO-8859系(C1=32)とも完全図形C1(MacRoman/KOI8-R, C1=0)とも衝突します。
                </p>
              </div>
              <div className="px-3.5 sm:px-4 py-2 text-[11px] text-neutral-500 border-b border-neutral-100" aria-live="polite">
                全{anomalies.summary_counts.hybrid_c1.toLocaleString()}件中{anomalies.hybrid_c1.length.toLocaleString()}件表示
                {anomalies.hybrid_c1.length < anomalies.summary_counts.hybrid_c1 ? '（抜粋）' : ''}
              </div>
              {anomalies.hybrid_c1.length === 0 && (
                <div className="p-4 text-sm text-neutral-600">該当する文字コードがありません。</div>
              )}
              <div className={anomalies.hybrid_c1.length === 0 ? 'hidden' : 'md:hidden divide-y divide-neutral-100 text-xs'}>
                {anomalies.hybrid_c1.map((item) => {
                  const p = getPurpose(item.id, item.name);
                  return (
                    <div key={item.id} className="p-3.5 space-y-1">
                      <div className="font-mono font-semibold text-neutral-900 break-words">{item.name}</div>
                      <div className="font-mono text-[11px] text-neutral-500 break-all">
                        {item.id} · {item.source}
                      </div>
                      {p && <div className="text-neutral-700 break-words">用途: {p}</div>}
                      <div className="font-mono text-[11px] tabular-nums flex gap-3 pt-0.5">
                        <span className="text-neutral-700">C1制御 {item.c1_count}</span>
                        <span className="text-emerald-700">C1図形 {item.c1_graphic_count}</span>
                        <span className="text-amber-700">穴 {item.hole_count}</span>
                      </div>
                    </div>
                  );
                })}
              </div>
              <div className={anomalies.hybrid_c1.length === 0 ? 'hidden' : 'hidden md:block overflow-x-auto'}>
                <table className="w-full text-left border-collapse text-xs">
                  <thead>
                    <tr className="bg-neutral-50 border-b border-neutral-200 text-neutral-600">
                      <th className="py-2 px-3">文字コード / ID / 用途</th>
                      <th className="py-2 px-3">情報源</th>
                      <th className="py-2 px-3 text-right">C1制御数</th>
                      <th className="py-2 px-3 text-right">C1領域図形数</th>
                      <th className="py-2 px-3 text-right">穴</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-neutral-100 font-mono">
                    {anomalies.hybrid_c1.map((item) => {
                      const p = getPurpose(item.id, item.name);
                      return (
                        <tr key={item.id} className="hover:bg-neutral-50">
                          <td className="py-2 px-3">
                            <div className="font-semibold text-neutral-900 break-words">{item.name}</div>
                            <div className="text-[11px] text-neutral-500 break-all">{item.id}</div>
                            {p && <div className="font-sans text-neutral-700 mt-0.5 break-words">用途: {p}</div>}
                          </td>
                          <td className="py-2 px-3 text-neutral-600 break-words">{item.source}</td>
                          <td className="py-2 px-3 text-right tabular-nums text-neutral-700">{item.c1_count}</td>
                          <td className="py-2 px-3 text-right tabular-nums text-emerald-700">
                            {item.c1_graphic_count}
                          </td>
                          <td className="py-2 px-3 text-right tabular-nums text-amber-700">{item.hole_count}</td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          )}

          {anomalySection === 'self_unsafe' && (
            <div className="bg-white border border-neutral-200 rounded-sm overflow-hidden">
              <div className="p-3.5 sm:p-4 border-b border-neutral-200 bg-neutral-50">
                <h3 className="text-sm font-semibold text-neutral-900">
                  単一文字コード内での自己往復欠損 (A = B でさえ元バイトに戻らない · {anomalies.summary_counts.self_unsafe}件)
                </h3>
                <p className="text-xs text-neutral-600 mt-1 leading-relaxed">
                  保存時に別の文字へ置き換わる定義や、読み取り専用の重複定義、半角カナの全角への畳み込み（CP50220）、拡張文字の重複（CP932）、メインフレーム外字の重複定義（FUJITSU_JEF 1,770件）により、他の文字コードへ化けさせなくても「読み取り→即保存」だけでバイト列が変化・欠損します。
                </p>
                <details className="mt-1.5 text-[11px] text-neutral-600 dark:text-neutral-300">
                  <summary className="cursor-pointer text-neutral-500 dark:text-neutral-400">元の定義ファイルでの記法</summary>
                  <div className="mt-1 font-mono break-words">代替置換 = |1（保存時のフォールバック）／ 読み取り専用重複 = |3 ／ 多対一の合流 = M2O（.ucm 形式）</div>
                </details>
              </div>
              <div className="px-3.5 sm:px-4 py-2 text-[11px] text-neutral-500 border-b border-neutral-100" aria-live="polite">
                全{anomalies.summary_counts.self_unsafe.toLocaleString()}件中{anomalies.self_unsafe.length.toLocaleString()}件表示
                {anomalies.self_unsafe.length < anomalies.summary_counts.self_unsafe ? '（抜粋）' : ''}
              </div>
              {anomalies.self_unsafe.length === 0 && (
                <div className="p-4 text-sm text-neutral-600">該当する文字コードがありません。</div>
              )}
              <div className={anomalies.self_unsafe.length === 0 ? 'hidden' : 'md:hidden divide-y divide-neutral-100 text-xs'}>
                {anomalies.self_unsafe.map((item) => {
                  const p = getPurpose(item.id, item.name);
                  return (
                    <div key={item.id} className="p-3.5 space-y-1">
                      <div className="font-mono font-semibold text-neutral-900 break-words">{item.name}</div>
                      <div className="font-mono text-[11px] text-neutral-500 break-all">
                        {item.id} · {modelLabel(item.model_type)}
                      </div>
                      {p && <div className="text-neutral-700 break-words">用途: {p}</div>}
                      <div className="font-mono text-[11px] tabular-nums flex gap-3 pt-0.5">
                        <span className="text-amber-700">代替置換 {item.fallback_count}件</span>
                        <span className="text-rose-700">読み取り専用重複 {item.rev_fallback_count}件</span>
                        <span className="text-rose-800 font-semibold">多対一の合流 {item.many_to_one_count}件</span>
                      </div>
                    </div>
                  );
                })}
              </div>
              <div className={anomalies.self_unsafe.length === 0 ? 'hidden' : 'hidden md:block overflow-x-auto'}>
                <table className="w-full text-left border-collapse text-xs">
                  <thead>
                    <tr className="bg-neutral-50 border-b border-neutral-200 text-neutral-600">
                      <th className="py-2 px-3">文字コード / ID / 用途</th>
                      <th className="py-2 px-3">モデル</th>
                      <th className="py-2 px-3 text-right">代替置換</th>
                      <th className="py-2 px-3 text-right">読み取り専用重複</th>
                      <th className="py-2 px-3 text-right">多対一合流</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-neutral-100 font-mono">
                    {anomalies.self_unsafe.map((item) => {
                      const p = getPurpose(item.id, item.name);
                      return (
                        <tr key={item.id} className="hover:bg-neutral-50">
                          <td className="py-2 px-3">
                            <div className="font-semibold text-neutral-900 break-words">{item.name}</div>
                            <div className="text-[11px] text-neutral-500 break-all">{item.id}</div>
                            {p && <div className="font-sans text-neutral-700 mt-0.5 break-words">用途: {p}</div>}
                          </td>
                          <td className="py-2 px-3 text-neutral-600 dark:text-neutral-300 break-words">{modelLabel(item.model_type)}</td>
                          <td className="py-2 px-3 text-right tabular-nums text-amber-700">{item.fallback_count}</td>
                          <td className="py-2 px-3 text-right tabular-nums text-rose-700">{item.rev_fallback_count}</td>
                          <td className="py-2 px-3 text-right tabular-nums text-rose-800 font-semibold">
                            {item.many_to_one_count}
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          )}

          {anomalySection === 'spec_drift' && (
            <div className="bg-white border border-neutral-200 rounded-sm p-4 sm:p-5 space-y-4 text-xs leading-relaxed text-neutral-700">
              <h3 className="text-sm font-semibold text-neutral-900 break-words">
                同一名称・同一規格でありながら情報源によってテーブル実体が乖離する典型事例
              </h3>
              <div className="text-[11px] text-neutral-500">全4件中4件表示</div>
              <div className="grid grid-cols-1 md:grid-cols-2 gap-3 sm:gap-4">
                <div className="border border-neutral-200 rounded-sm p-3.5 space-y-1.5">
                  <div className="font-semibold text-neutral-900 font-mono">1. Windows-1252 (CP1252) の 3〜4分裂</div>
                  <p>
                    ・<code className="text-neutral-800 break-all">unicode:VENDORS/MICSFT/WINDOWS/CP1252</code>: 厳格Microsoft版。0x81, 0x8D, 0x8F, 0x90, 0x9D の <strong>5穴</strong> があり、C1制御は0個。
                  </p>
                  <p>
                    ・<code className="text-neutral-800 break-all">whatwg:windows-1252</code>: ブラウザ標準。上記5穴をC1制御U+0081..U+009Dとして透過するため <strong>未定義0個・C1領域に混在</strong>。
                  </p>
                  <p>
                    ・<code className="text-neutral-800 break-all">ucm:ibm-1252_P100-2000</code>: 0x80〜0x9Fに <strong>8個のC1制御文字</strong> を持つIBM独自定義。
                  </p>
                </div>
                <div className="border border-neutral-200 rounded-sm p-3.5 space-y-1.5">
                  <div className="font-semibold text-neutral-900 font-mono">2. MacRoman の歴史的欠損修正</div>
                  <p>
                    ・<code className="text-neutral-800 break-all">ucm:glibc-MACINTOSH-2.1.2</code>: 古いglibc実装では <strong>0xF6 (ˆ), 0xF7 (˜) に2つの穴</strong> が存在し完全単射ではない。
                  </p>
                  <p>
                    ・<code className="text-neutral-800 break-all">whatwg:macintosh</code> / <code className="text-neutral-800 break-all">glibc-MACINTOSH-2.3.3</code>: 256バイト全単射に修正され、UTF-8→MacRoman 100%可逆性の基盤となった。
                  </p>
                </div>
                <div className="border border-neutral-200 rounded-sm p-3.5 space-y-1.5">
                  <div className="font-semibold text-neutral-900 font-mono">3. EBCDIC 改行コード NL(0x15) ⇄ LF(0x25) の揺れ</div>
                  <p>
                    ・<code className="text-neutral-800 break-all">unicode:VENDORS/MICSFT/EBCDIC/CP037</code> は 0x15→U+0085(NEL), 0x25→U+000A(LF) だが、AIX/OpenEdition系 (<code className="text-neutral-800">IBM-1047</code> のUnix変種) では 0x15 と 0x25 をスワップするテーブルが存在し、条件3の制御意味一致判定で明確に別クラスタへ分離される。
                  </p>
                </div>
                <div className="border border-neutral-200 rounded-sm p-3.5 space-y-1.5">
                  <div className="font-semibold text-neutral-900 font-mono">4. BestFit テーブルのフォールバック罠</div>
                  <p>
                    ・Unicode Consortium <code className="text-neutral-800 break-all">WindowsBestFit/bestfit*.txt</code> は「˜→~」「ā→a」等の大量の代替置換を含むため、元の規格テーブルと名前が似ていても自己往復で文字が化ける。
                  </p>
                </div>
              </div>
            </div>
          )}
        </div>
      ) : (
        /* Lean 4 Formal Proof Viewer */
        <div className="space-y-4">
          {/* Lean Source Viewer + Execution Log */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            <div className="bg-white border border-neutral-200 rounded-sm overflow-hidden flex flex-col">
              <div className="p-3 bg-neutral-50 border-b border-neutral-200 flex flex-wrap items-center justify-between gap-2">
                <label
                  htmlFor="lean-file-select"
                  className="text-xs font-semibold text-neutral-700 inline-flex items-center gap-1.5"
                >
                  <FileCode2 className="w-4 h-4 text-neutral-700" /> Lean 4 証明コード
                </label>
                <select
                  id="lean-file-select"
                  value={selectedFileIdx}
                  onChange={(e) => setSelectedFileIdx(Number(e.target.value))}
                  className="px-2.5 py-1 text-xs font-mono border border-neutral-300 rounded-sm bg-white w-full sm:w-auto min-w-0 max-w-full"
                >
                  {lean_proofs.files.map((f, i) => (
                    <option key={f.path} value={i}>
                      {f.path} ({f.lines}行)
                    </option>
                  ))}
                </select>
              </div>
              <pre className="p-3.5 sm:p-4 bg-neutral-900 text-neutral-100 text-[11px] font-mono overflow-auto max-h-[360px] lg:max-h-[540px] leading-relaxed">
                {activeFile?.content ?? '該当する証明ファイルがありません。'}
              </pre>
            </div>

            <div className="bg-white border border-neutral-200 rounded-sm overflow-hidden flex flex-col">
              <div className="p-3 bg-neutral-50 border-b border-neutral-200 flex items-center justify-between">
                <span className="text-xs font-semibold text-neutral-700 inline-flex items-center gap-1.5">
                  <Terminal className="w-4 h-4 text-emerald-700" /> コンパイルと公理監査のログ
                </span>
                <span className="text-[11px] font-mono text-neutral-500">0 sorry</span>
              </div>
              <pre className="p-3.5 sm:p-4 bg-neutral-950 text-emerald-200 text-[11px] font-mono overflow-auto max-h-[360px] lg:max-h-[540px] leading-relaxed whitespace-pre-wrap break-words">
                {lean_proofs.proof_log || 'ログがありません。'}
              </pre>
            </div>
          </div>

          {/* Theorem Inventory */}
          <div className="bg-white border border-neutral-200 rounded-sm overflow-hidden">
            <div className="p-3.5 bg-neutral-50 border-b border-neutral-200 flex flex-wrap items-center justify-between gap-2">
              <div className="text-xs font-semibold uppercase tracking-wider text-neutral-700">
                形式証明済み定理一覧（旧1,210表限定、{lean_proofs.theorems.length}件 · Lean 4.16.0 標準カーネル検証）
              </div>
              <span className="text-xs font-mono text-emerald-700 inline-flex items-center gap-1">
                <CheckCircle2 className="w-3.5 h-3.5" /> すべて `lake build` & `#print axioms` 合格
              </span>
            </div>
            <div className="divide-y divide-neutral-100 text-xs">
              {lean_proofs.theorems.length === 0 && (
                <div className="px-3.5 sm:px-4 py-3 text-sm text-neutral-600">
                  該当する定理がありません。
                </div>
              )}
              {lean_proofs.theorems.map((t) => (
                <div key={t.name} className="px-3.5 sm:px-4 py-2.5 flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                  <div className="min-w-0">
                    <div className="font-mono font-semibold text-neutral-900 break-all">{t.name}</div>
                    <div className="text-neutral-600 mt-0.5 leading-relaxed break-words">{t.summary}</div>
                  </div>
                  <span className="px-2 py-0.5 border border-neutral-200 bg-neutral-50 rounded-sm font-mono text-[11px] text-neutral-700 self-start sm:self-center break-words max-w-full">
                    {t.category}
                  </span>
                </div>
              ))}
            </div>
          </div>

          <div className="p-3.5 bg-emerald-50 dark:bg-emerald-950 border border-emerald-200 dark:border-emerald-800 rounded-sm text-xs text-emerald-950 dark:text-emerald-50 flex items-start gap-2 leading-relaxed">
            <CheckCircle2 className="w-4 h-4 shrink-0 mt-0.5 text-emerald-700 dark:text-emerald-300" />
            <div className="space-y-1.5 min-w-0">
              <div>
                <strong>証明の方法:</strong> 未証明の仮定（sorry等）を使わず、Lean 4 の標準カーネルで検証しています。
              </div>
              <div>
                <strong>証明の範囲（旧1,210表・1,464,100ペア）:</strong> Lean証明は全表拡張前の1,210表に対するものです。現在の2,249表・5,058,001ペアはPython判定であり、Lean証明の対象外です。旧集合でも一部はPython判定に依ります（詳細はREPORT 6.2節）。
              </div>
              <details>
                <summary className="cursor-pointer text-emerald-800 dark:text-emerald-200">技術的な詳細（手法・公理・内訳）</summary>
                <div className="mt-1.5 space-y-1 break-words">
                  <div>
                    <code className="font-mono">native_decide</code> によるコンパイラ信頼公理 (<code className="font-mono">Lean.ofReduceBool</code>) や <code className="font-mono">sorryAx</code> は一切使用せず、16×16ニブル網羅・ビットマスク付き単射逆写像検証 (<code className="font-mono">FastSBCS.lean</code>) および構造帰納による状態遷移モデル (<code className="font-mono">Algorithmic.lean</code> / <code className="font-mono">MBCSModel.lean</code>) により、Lean 4.16.0 標準カーネルのみ（<code className="font-mono">[propext, Classical.choice, Quot.sound]</code>）で検証しています。
                  </div>
                  <div>
                    代表定理 (<code className="font-mono">MojibakeProofs</code>) に加え、<code className="font-mono">MojibakeComplete</code>（129ファイル / <code className="font-mono">CompleteAudit.lean</code>）にて旧1,210規格（1バイト表 853・アルゴリズム型 20・多バイト表 337）の分類別集計をカーネル検証しています。
                  </div>
                </div>
              </details>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

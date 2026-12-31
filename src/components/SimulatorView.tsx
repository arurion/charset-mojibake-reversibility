import React, { useEffect, useMemo, useRef, useState } from 'react';
import { ArrowRight, CheckCircle2, Copy, Dices, Link2, RotateCcw, ShieldAlert, XCircle } from 'lucide-react';
import type { CanonicalCharset, CjkTablesMap } from '../types/charset';
import { formatHex, resolveDriver, resolveDriverInfo, runMojibakeSimulation, controlName } from '../lib/mojibakeEngine';
import { getCharsetPurpose } from '../lib/charsetPurpose';
import { buildGeneratorQuery, firstDiffIndex, parseGeneratorQuery, pickRandomPair } from '../lib/generatorState';

interface SimulatorViewProps {
  charsets: CanonicalCharset[];
  cjkTables: CjkTablesMap | null;
  matrixRows?: string[];
  initialAId?: string;
  initialBId?: string;
}

interface SimPreset {
  label: string;
  text: string;
  aId: string;
  bId: string;
  note: string;
}

export const SIM_PRESETS: SimPreset[] = [
  {
    label: 'UTF-8 → Shift_JIS(CP932) [この入力では戻る]',
    text: 'こんにちは世界',
    aId: 'std:utf-8',
    bId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932',
    note: '行列判定はL0（壊れる入力が存在する）だが、この文字列のUTF-8バイト列はCP932として読めて再保存でも一致するため復元できる',
  },
  {
    label: 'Shift_JIS(CP932) → UTF-8 [壊れる]',
    text: 'こんにちは世界',
    aId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932',
    bId: 'std:utf-8',
    note: 'CP932の2バイト列はUTF-8として不正な並びが多く、置換文字に化けて復元できない',
  },
  {
    label: 'EUC-JP → Shift_JIS(CP932) [壊れる]',
    text: '漢字とひらがな',
    aId: 'glibc:EUC-JP',
    bId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932',
    note: 'EUC-JPのバイト列はCP932でも読めてしまうが、別の文字に化けて再保存でバイト列が変わる',
  },
  {
    label: 'UTF-8 → windows-1252 [戻る]',
    text: '日本語テスト',
    aId: 'std:utf-8',
    bId: 'whatwg:windows-1252',
    note: 'WHATWG windows-1252は256バイト全単射のため、文字化けしても再保存で完全に戻る（行列L1: 制御位置の扱いが異なる）',
  },
  {
    label: 'UTF-8 → MacRoman [安全復元]',
    text: '日本語の文字化け復元テスト Café € 100%',
    aId: 'std:utf-8',
    bId: 'whatwg:macintosh',
    note: 'MacRomanは256バイト全単射かつ0x80..0xFFが全て図形文字のため、UTF-8の全バイト列が無欠損通過',
  },
  {
    label: 'UTF-8 → CP1252(MS) [U+0081穴]',
    text: 'Control\u0081Text 日本語',
    aId: 'std:utf-8',
    bId: 'unicode:VENDORS/MICSFT/WINDOWS/CP1252',
    note: 'Windows-1252厳格版は0x81, 0x8D, 0x8F, 0x90, 0x9Dが未定義穴のためU+0081(0xC2 0x81)等で欠損',
  },
  {
    label: 'ISO-8859-1 ↔ 8859-2 [L3]',
    text: 'Café naïve résumé £100 ©2026',
    aId: 'std:iso-8859-1',
    bId: 'whatwg:iso-8859-2',
    note: 'C0/C1制御位置・意味が完全一致し、256バイト全単射のため100%無欠損復元可能',
  },
  {
    label: 'CP932 → ISO-8859-1 [C1汚染]',
    text: '文字化け検証テスト 2026年',
    aId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932',
    bId: 'std:iso-8859-1',
    note: 'CP932第1バイト(0x81..0x9F)がISO-8859-1のC1制御文字領域と衝突（L1可逆だがL2違反）',
  },
  {
    label: 'EUC-JP → CP1252(MS)',
    text: '漢字とひらがな EUC-JP 試験',
    aId: 'glibc:EUC-JP',
    bId: 'unicode:VENDORS/MICSFT/WINDOWS/CP1252',
    note: 'JIS X 0208のEUC-JPバイト(0xA1..0xFE)は0x80..0x9Fの5穴を避けるため全文字無欠損通過',
  },
  {
    label: 'VISCII → ISO-8859-1 [C0]',
    text: 'Tiếng Việt Ẳ',
    aId: 'ucm:glibc-VISCII-2.3.3',
    bId: 'std:iso-8859-1',
    note: 'VISCIIは0x02(Ẳ)など6箇所のC0制御位置を図形文字に割当済み。ISO-8859-1ではSTXに化ける',
  },
  {
    label: 'GSM 03.38 → 8859-1 ["@"→NUL]',
    text: 'user@example.com ç',
    aId: 'unicode:ETSI/GSM0338',
    bId: 'std:iso-8859-1',
    note: '未パックのセプテット列モデルでは"@"が0x00、"ç"が0x09(HT)に割り当てられるためC文字列やCSVを破壊（実機の7ビットパックとは別のモデル値）',
  },
  {
    label: 'UTF-16LE → UTF-16BE [破綻]',
    text: 'Ø ABC',
    aId: 'std:utf-16le',
    bId: 'std:utf-16be',
    note: 'UTF-16LEの"Ø"(D8 00)をUTF-16BEで読むと孤立上位サロゲートU+D800となり即座に破綻',
  },
  {
    label: 'IBM-037 ↔ IBM-1047 [EBCDIC]',
    text: 'HELLO MAINFRAME [2026]',
    aId: 'unicode:VENDORS/MICSFT/EBCDIC/CP037',
    bId: 'ucm:ibm-1047_P100-1995',
    note: 'EBCDIC制御体系が完全一致し、括弧類([ ])が入れ替わっても無欠損復元可能',
  },
];

export const SimulatorView: React.FC<SimulatorViewProps> = ({
  charsets,
  cjkTables,
  matrixRows,
  initialAId,
  initialBId,
}) => {
  const supportedCharsets = useMemo(
    () => charsets.filter((c) => resolveDriver(c) !== 'unsupported'),
    [charsets]
  );

  const idSet = useMemo(() => new Set(supportedCharsets.map((c) => c.id)), [supportedCharsets]);

  const urlState = useMemo(
    () => (typeof window !== 'undefined' ? parseGeneratorQuery(window.location.search) : {}),
    []
  );
  const [inputText, setInputText] = useState(urlState.text ?? SIM_PRESETS[0].text);
  const [aId, setAId] = useState(() =>
    urlState.aId && idSet.has(urlState.aId)
      ? urlState.aId
      : initialAId && idSet.has(initialAId)
        ? initialAId
        : SIM_PRESETS[0].aId
  );
  const [bId, setBId] = useState(() =>
    urlState.bId && idSet.has(urlState.bId)
      ? urlState.bId
      : initialBId && idSet.has(initialBId)
        ? initialBId
        : SIM_PRESETS[0].bId
  );
  const [copied, setCopied] = useState<string | null>(null);
  const copyTimer = useRef<number | undefined>(undefined);

  // Keep the URL shareable: state <-> query parameters.
  useEffect(() => {
    if (typeof window === 'undefined') return;
    const q = buildGeneratorQuery({ text: inputText, aId, bId });
    window.history.replaceState(null, '', `${window.location.pathname}${q}`);
  }, [inputText, aId, bId]);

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
  const [filterA, setFilterA] = useState('');
  const [filterB, setFilterB] = useState('');

  const charsetA = useMemo(
    () => supportedCharsets.find((c) => c.id === aId) ?? supportedCharsets[0],
    [supportedCharsets, aId]
  );
  const charsetB = useMemo(
    () => supportedCharsets.find((c) => c.id === bId) ?? supportedCharsets[1] ?? supportedCharsets[0],
    [supportedCharsets, bId]
  );

  const purposeA = charsetA ? getCharsetPurpose(charsetA) : null;
  const purposeB = charsetB ? getCharsetPurpose(charsetB) : null;

  const makeOpts = (filter: string, selected: CanonicalCharset | undefined) => {
    const q = filter.trim().toLowerCase();
    const list = q
      ? supportedCharsets.filter((c) => c.name.toLowerCase().includes(q) || c.id.toLowerCase().includes(q))
      : supportedCharsets;
    if (selected && !list.slice(0, 80).some((c) => c.id === selected.id)) {
      return { options: [selected, ...list.slice(0, 79)], total: list.length, selectedForced: true };
    }
    return { options: list.slice(0, 80), total: list.length, selectedForced: false };
  };
  // eslint-disable-next-line react-hooks/exhaustive-deps
  const optsA = useMemo(() => makeOpts(filterA, charsetA), [supportedCharsets, filterA, charsetA]);
  // eslint-disable-next-line react-hooks/exhaustive-deps
  const optsB = useMemo(() => makeOpts(filterB, charsetB), [supportedCharsets, filterB, charsetB]);

  const [byteLimit, setByteLimit] = useState(120);
  useEffect(() => {
    setByteLimit(120);
  }, [inputText, aId, bId]);

  const sim = useMemo(() => {
    if (!charsetA || !charsetB) return null;
    return runMojibakeSimulation(inputText, charsetA, charsetB, cjkTables);
  }, [inputText, charsetA, charsetB, cjkTables]);

  const driverA = charsetA ? resolveDriverInfo(charsetA) : null;
  const driverB = charsetB ? resolveDriverInfo(charsetB) : null;
  const matrixLevel = useMemo(() => {
    if (!matrixRows || !charsetA || !charsetB) return null;
    const ia = charsets.findIndex((c) => c.id === charsetA.id);
    const ib = charsets.findIndex((c) => c.id === charsetB.id);
    if (ia < 0 || ib < 0) return null;
    const ch = matrixRows[ia]?.charAt(ib);
    return ch === undefined ? null : Number(ch);
  }, [matrixRows, charsets, charsetA, charsetB]);

  const suggestPair = (kind: 'safe' | 'danger') => {
    if (!matrixRows) return;
    const supportedIdx = charsets
      .map((c, i) => (resolveDriver(c) !== 'unsupported' ? i : -1))
      .filter((i) => i >= 0);
    const picked = pickRandomPair(matrixRows, supportedIdx, kind);
    if (!picked) return;
    setAId(charsets[picked.aIdx].id);
    setBId(charsets[picked.bIdx].id);
  };

  const applyPreset = (p: SimPreset) => {
    setInputText(p.text);
    if (idSet.has(p.aId)) setAId(p.aId);
    if (idSet.has(p.bId)) setBId(p.bId);
  };

  return (
    <div className="space-y-4 sm:space-y-5">
      {/* Experiment Presets */}
      <div className="bg-white border border-slate-200 rounded p-3.5 sm:p-4 space-y-2.5">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-1">
          <div className="text-xs font-semibold uppercase tracking-wider text-slate-600">
            代表実験シナリオ (ワンクリック読込)
          </div>
          <div className="text-[11px] sm:text-xs text-slate-500 font-mono">
            対応 {supportedCharsets.length} 規格 / 未対応 {charsets.length - supportedCharsets.length} 規格は選択不可
          </div>
        </div>
        <div className="flex flex-wrap gap-1.5 items-center">
          {matrixRows && (
            <>
              <button
                type="button"
                onClick={() => suggestPair('safe')}
                className="px-2.5 py-1.5 sm:py-1 text-xs font-medium rounded border bg-emerald-50 text-emerald-900 border-emerald-200 hover:bg-emerald-100 inline-flex items-center gap-1"
              >
                <Dices className="w-3.5 h-3.5" /> ランダムな安全ペア
              </button>
              <button
                type="button"
                onClick={() => suggestPair('danger')}
                className="px-2.5 py-1.5 sm:py-1 text-xs font-medium rounded border bg-rose-50 text-rose-900 border-rose-200 hover:bg-rose-100 inline-flex items-center gap-1"
              >
                <Dices className="w-3.5 h-3.5" /> ランダムな危険ペア
              </button>
            </>
          )}
          {SIM_PRESETS.map((p) => (
            <button
              key={p.label}
              type="button"
              onClick={() => applyPreset(p)}
              title={p.note}
              aria-label={`${p.label}：${p.note}`}
              aria-pressed={aId === p.aId && bId === p.bId && inputText === p.text}
              className={`px-2.5 py-1.5 sm:py-1 text-xs font-medium rounded border transition-colors max-w-full break-words text-left ${
                aId === p.aId && bId === p.bId && inputText === p.text
                  ? 'bg-sky-700 text-white border-sky-700'
                  : 'bg-slate-50 text-slate-700 border-slate-200 hover:bg-slate-100'
              }`}
            >
              {p.label}
            </button>
          ))}
        </div>
      </div>

      {/* Controls */}
      <div className="bg-white border border-slate-200 rounded p-3.5 sm:p-4 space-y-4">
        <div>
          <label
            htmlFor="simulator-input-text"
            className="block text-xs font-semibold uppercase tracking-wider text-slate-600 mb-1.5"
          >
            入力テキスト (元のデータ)
          </label>
          <textarea
            id="simulator-input-text"
            value={inputText}
            onChange={(e) => setInputText(e.target.value)}
            rows={2}
            className="w-full px-3 py-2 text-sm border border-slate-300 rounded font-mono bg-white focus:outline-none focus:border-sky-600"
            placeholder="文字化けさせたい文字列を入力してください..."
          />
          <div className="flex flex-wrap gap-1.5 mt-1.5">
            <button
              type="button"
              onClick={() => sim && copyText('mojibake', sim.mojibakeText)}
              className="px-2.5 py-1 text-xs rounded border bg-slate-50 border-slate-200 hover:bg-slate-100 inline-flex items-center gap-1"
            >
              <Copy className="w-3.5 h-3.5" /> {copied === 'mojibake' ? 'コピー済み' : '文字化け結果をコピー'}
            </button>
            <button
              type="button"
              onClick={() => sim && copyText('hex', formatHex(sim.originalBytes))}
              className="px-2.5 py-1 text-xs rounded border bg-slate-50 border-slate-200 hover:bg-slate-100 inline-flex items-center gap-1"
            >
              <Copy className="w-3.5 h-3.5" /> {copied === 'hex' ? 'コピー済み' : 'バイト列hexをコピー'}
            </button>
            <button
              type="button"
              onClick={() =>
                copyText('url', `${window.location.origin}${window.location.pathname}${buildGeneratorQuery({ text: inputText, aId, bId })}`)
              }
              className="px-2.5 py-1 text-xs rounded border bg-slate-50 border-slate-200 hover:bg-slate-100 inline-flex items-center gap-1"
            >
              <Link2 className="w-3.5 h-3.5" /> {copied === 'url' ? 'コピー済み' : '共有URLをコピー'}
            </button>
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-11 gap-3 items-start">
          <div className="md:col-span-5 space-y-1.5">
            <label htmlFor="simulator-select-a" className="block text-xs font-semibold text-slate-700">
              元文字コード A (出力側)
            </label>
            <input
              id="simulator-filter-a"
              aria-label="元文字コード Aを検索"
              type="text"
              value={filterA}
              onChange={(e) => setFilterA(e.target.value)}
              placeholder="Aの検索..."
              className="w-full px-2.5 py-1.5 sm:py-1 text-xs border border-slate-300 rounded focus:outline-none focus:border-sky-600"
            />
            <select
              id="simulator-select-a"
              value={aId}
              onChange={(e) => setAId(e.target.value)}
              className="w-full min-w-0 px-2.5 py-2 text-xs font-mono border border-slate-300 rounded bg-white focus:outline-none focus:border-sky-600"
            >
              {optsA.options.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.name} [{c.id}]
                </option>
              ))}
            </select>
            <div className="text-[11px] text-slate-500" aria-live="polite">
              全{optsA.total.toLocaleString()}件中{optsA.options.length.toLocaleString()}件表示
              {optsA.total > optsA.options.length ? '（検索で絞り込めます）' : ''}
              {optsA.selectedForced ? '（選択中の1件を含む）' : ''}
              {optsA.total === 0 ? '。該当する文字コードがありません' : ''}
            </div>
            {driverA?.approximate && (
              <div className="text-[11px] text-amber-800 bg-amber-50 border border-amber-200 rounded px-2 py-1 break-words">
                近似表で代用中: {driverA.note}
              </div>
            )}
            {purposeA && (
              <div className="text-[11px] text-slate-600 leading-snug pt-0.5 break-words">
                <span className="font-semibold text-slate-500">用途:</span> {purposeA}
              </div>
            )}
          </div>

          <div className="md:col-span-1 flex items-center justify-center md:pt-8">
            <button
              type="button"
              onClick={() => {
                setAId(bId);
                setBId(aId);
              }}
              title="A と B を入れ替える"
              aria-label="A と B を入れ替える"
              className="w-full md:w-auto py-1.5 px-3 md:p-2 border border-slate-300 rounded hover:bg-slate-100 text-slate-700 inline-flex items-center justify-center gap-1.5 text-xs"
            >
              <RotateCcw className="w-4 h-4" />
              <span className="md:hidden">A ⇄ B 入替</span>
            </button>
          </div>

          <div className="md:col-span-5 space-y-1.5">
            <label htmlFor="simulator-select-b" className="block text-xs font-semibold text-slate-700">
              誤解釈＆上書き保存 B
            </label>
            <input
              id="simulator-filter-b"
              aria-label="誤解釈＆上書き保存 Bを検索"
              type="text"
              value={filterB}
              onChange={(e) => setFilterB(e.target.value)}
              placeholder="Bの検索..."
              className="w-full px-2.5 py-1.5 sm:py-1 text-xs border border-slate-300 rounded focus:outline-none focus:border-sky-600"
            />
            <select
              id="simulator-select-b"
              value={bId}
              onChange={(e) => setBId(e.target.value)}
              className="w-full min-w-0 px-2.5 py-2 text-xs font-mono border border-slate-300 rounded bg-white focus:outline-none focus:border-sky-600"
            >
              {optsB.options.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.name} [{c.id}]
                </option>
              ))}
            </select>
            <div className="text-[11px] text-slate-500" aria-live="polite">
              全{optsB.total.toLocaleString()}件中{optsB.options.length.toLocaleString()}件表示
              {optsB.total > optsB.options.length ? '（検索で絞り込めます）' : ''}
              {optsB.selectedForced ? '（選択中の1件を含む）' : ''}
              {optsB.total === 0 ? '。該当する文字コードがありません' : ''}
            </div>
            {driverB?.approximate && (
              <div className="text-[11px] text-amber-800 bg-amber-50 border border-amber-200 rounded px-2 py-1 break-words">
                近似表で代用中: {driverB.note}
              </div>
            )}
            {purposeB && (
              <div className="text-[11px] text-slate-600 leading-snug pt-0.5 break-words">
                <span className="font-semibold text-slate-500">用途:</span> {purposeB}
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Simulation Pipeline Output */}
      {!sim && (
        <div className="bg-white border border-slate-200 rounded p-6 text-center text-sm text-slate-600">
          対応する文字コードがありません。シミュレーションを実行できません。
        </div>
      )}
      {sim && (
        <div className="space-y-4">
          {/* Verdict Banner */}
          <div
            className={`border rounded p-3.5 sm:p-4 flex flex-col sm:flex-row sm:items-start justify-between gap-2.5 ${
              sim.verdictLevel === 3
                ? 'bg-emerald-50 border-emerald-200 text-emerald-950'
                : sim.verdictLevel === 2
                  ? 'bg-sky-50 border-sky-200 text-sky-950'
                  : sim.verdictLevel === 1
                    ? 'bg-amber-50 border-amber-200 text-amber-950'
                    : 'bg-rose-50 border-rose-200 text-rose-950'
            }`}
          >
            <div className="flex items-start gap-2.5">
              {sim.verdictLevel >= 2 ? (
                <CheckCircle2 className="w-5 h-5 shrink-0 mt-0.5" />
              ) : sim.verdictLevel === 1 ? (
                <ShieldAlert className="w-5 h-5 shrink-0 mt-0.5" />
              ) : (
                <XCircle className="w-5 h-5 shrink-0 mt-0.5" />
              )}
              <div>
                <div className="font-semibold text-sm font-mono">
                  この入力での結果: {sim.verdictLabel}
                </div>
                <div className="text-xs mt-1 leading-relaxed">{sim.verdictDetail}</div>
                {matrixLevel !== null && (
                  <div className="text-xs mt-1 leading-relaxed">
                    行列のペア判定（全入力に対する保証）: Level {matrixLevel}
                    {sim.verdictLevel !== matrixLevel &&
                      (sim.verdictLevel > matrixLevel
                        ? ' — この入力には、ペア判定を下げる反例バイトが含まれていません。'
                        : ' — 入力依存の結果が行列より低くなっています。近似ドライバやモデル約束事の差が原因の可能性があります。')}
                  </div>
                )}
                {!sim.bytesEqual && (
                  <div className="text-xs mt-1 leading-relaxed">
                    壊れた箇所: 最初の不一致はバイト位置 {firstDiffIndex(sim.originalBytes, sim.resavedBytes)}
                    （欠損/置換 {sim.decodeErrors} 件、再符号化で落ちた文字 {sim.encodeDrops} 件、
                    バイト変化 {sim.byteDiffs.filter((d) => d.status === 'changed' || d.status === 'dropped').length} 箇所）
                  </div>
                )}
                {sim.unmappedInputChars.length > 0 && (
                  <div className="text-xs mt-1 font-mono text-amber-800 break-words">
                    注意: 元文字コード A ({charsetA.name}) で表現できない文字はスキップされました: {sim.unmappedInputChars.join(', ')}
                  </div>
                )}
              </div>
            </div>
            <div className="text-xs font-mono tabular-nums sm:text-right shrink-0 flex sm:block gap-4">
              <div>元バイト長: {sim.originalBytes.length} B</div>
              <div>再保存後: {sim.resavedBytes.length} B</div>
            </div>
          </div>

          {/* 4-Step Transformation Cards */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-3 sm:gap-4">
            <div className="bg-white border border-slate-200 rounded p-3.5 sm:p-4 space-y-2">
              <div className="text-xs font-semibold text-slate-600 uppercase tracking-wider break-words">
                Step 1 · 元バイト列 x ∈ L_out({charsetA.name})
              </div>
              <div className="p-2.5 bg-slate-900 text-slate-100 rounded font-mono text-xs break-all tabular-nums">
                {sim.originalBytes.length > 0 ? formatHex(sim.originalBytes) : '(空)'}
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded p-3.5 sm:p-4 space-y-2">
              <div className="text-xs font-semibold text-slate-600 uppercase tracking-wider break-words">
                Step 2 · 誤解釈テキスト dec_B(x) [文字化け表示]
              </div>
              <div className="p-2.5 bg-slate-50 border border-slate-200 rounded font-mono text-sm text-slate-900 break-all min-h-[42px]">
                {sim.mojibakeText || '(空)'}
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded p-3.5 sm:p-4 space-y-2">
              <div className="text-xs font-semibold text-slate-600 uppercase tracking-wider break-words">
                Step 3 · Bで上書き再保存 enc_B(dec_B(x))
              </div>
              <div className="p-2.5 bg-slate-900 text-slate-100 rounded font-mono text-xs break-all tabular-nums">
                {sim.resavedBytes.length > 0 ? formatHex(sim.resavedBytes) : '(空)'}
              </div>
            </div>

            <div className="bg-white border border-slate-200 rounded p-3.5 sm:p-4 space-y-2">
              <div className="text-xs font-semibold text-slate-600 uppercase tracking-wider flex flex-wrap items-center justify-between gap-1">
                <span>Step 4 · Aで逆復元 dec_A(resave_B(x))</span>
                <span className={`font-mono ${sim.recoveredEqual ? 'text-emerald-700' : 'text-rose-700'}`}>
                  {sim.recoveredEqual ? '100%復元一致' : '不一致・欠損'}
                </span>
              </div>
              <div className="p-2.5 bg-slate-50 border border-slate-200 rounded font-mono text-sm text-slate-900 break-all min-h-[42px]">
                {sim.recoveredText || '(空)'}
              </div>
            </div>
          </div>

          {/* Byte-by-byte inspection strip */}
          <div className="bg-white border border-slate-200 rounded p-3.5 sm:p-4 space-y-3">
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-1.5">
              <div className="text-xs font-semibold uppercase tracking-wider text-slate-600">
                バイト単位の透過・汚染トレース ({sim.byteDiffs.length} bytes)
              </div>
              {(sim.c0Corruptions.length > 0 || sim.c1Corruptions.length > 0) && (
                <div className="text-xs font-mono text-amber-800 break-words">
                  制御汚染検出（全
                  {(sim.c0Corruptions.length + sim.c1Corruptions.length).toLocaleString()}件中
                  {(
                    Math.min(4, sim.c0Corruptions.length) + Math.min(4, sim.c1Corruptions.length)
                  ).toLocaleString()}
                  件表示）:
                  {sim.c0Corruptions
                    .slice(0, 4)
                    .map((c) => ` [idx=${c.index}: 0x${c.byte.toString(16).toUpperCase()}→${controlName(c.newCp)}]`)
                    .join('')}
                  {sim.c1Corruptions
                    .slice(0, 4)
                    .map((c) => ` [idx=${c.index}: 0x${c.byte.toString(16).toUpperCase()}→${controlName(c.newCp)}]`)
                    .join('')}
                </div>
              )}
            </div>

            <div className="text-[11px] text-slate-500" aria-live="polite">
              全{sim.byteDiffs.length.toLocaleString()}件中
              {Math.min(byteLimit, sim.byteDiffs.length).toLocaleString()}件表示
            </div>
            {sim.byteDiffs.length === 0 ? (
              <div className="text-sm text-slate-600">該当するバイトがありません（入力が空です）。</div>
            ) : (
            <div className="grid grid-cols-3 sm:flex sm:flex-wrap gap-1.5 font-mono text-xs tabular-nums">
              {sim.byteDiffs.slice(0, byteLimit).map((d) => {
                const cls =
                  d.status === 'match'
                    ? 'bg-emerald-50 border-emerald-200 text-emerald-900'
                    : d.status === 'ctrl_corrupt'
                      ? 'bg-amber-50 border-amber-300 text-amber-900'
                      : 'bg-rose-50 border-rose-300 text-rose-900';
                return (
                  <div key={d.index} className={`border rounded px-2 py-1 ${cls}`} title={d.note}>
                    <div className="text-[10px] text-slate-500">#{d.index}</div>
                    <div className="font-semibold inline-flex items-center gap-1">
                      <span>{d.origByte >= 0 ? d.origByte.toString(16).toUpperCase().padStart(2, '0') : '--'}</span>
                      <ArrowRight className="w-3 h-3 opacity-60" />
                      <span>
                        {d.resavedByte !== null ? d.resavedByte.toString(16).toUpperCase().padStart(2, '0') : '⊥'}
                      </span>
                    </div>
                    <div className="text-[10px] break-words">{d.note}</div>
                  </div>
                );
              })}
            </div>
            )}
            {sim.byteDiffs.length > byteLimit && (
              <button
                type="button"
                onClick={() => setByteLimit((n) => n + 120)}
                className="px-2.5 py-1 text-xs rounded border bg-slate-50 border-slate-200 hover:bg-slate-100"
              >
                もっと見る（残り{(sim.byteDiffs.length - byteLimit).toLocaleString()}件）
              </button>
            )}
            {byteLimit > 120 && sim.byteDiffs.length > 120 && (
              <button
                type="button"
                onClick={() => setByteLimit(120)}
                className="px-2.5 py-1 text-xs rounded border bg-slate-50 border-slate-200 hover:bg-slate-100 ml-1.5"
              >
                折りたたむ
              </button>
            )}
          </div>
        </div>
      )}
    </div>
  );
};

import React, { useEffect, useMemo, useRef, useState } from 'react';
import { ArrowRight, Copy, Dices, Link2, RotateCcw } from 'lucide-react';
import type { CanonicalCharset, CjkTablesMap } from '../types/charset';
import { formatHex, resolveDriver, resolveDriverInfo, runMojibakeSimulation, controlName } from '../lib/mojibakeEngine';
import { getCharsetPurpose } from '../lib/charsetPurpose';
import { buildGeneratorQuery, firstDiffIndex, parseGeneratorQuery, pickRandomPair } from '../lib/generatorState';
import {
  CharsetSelect, ConversionStages, VerdictBanner,
  readSessionState, useCopyFeedback, useHistorySync,
  type CharsetOptionItem,
} from './ConversionShared';

const SESSION_KEY = 'charset-lab:simulator';

interface SimulatorSession {
  text: string; aId: string; bId: string;
  filterA: string; filterB: string;
  /** Last initialAId/initialBId props seen, to tell a fresh navigation
   *  intent from a stale prop on tab-switch remount. */
  propAId?: string; propBId?: string;
}

interface SimulatorViewProps {
  charsets: CanonicalCharset[];
  cjkTables: CjkTablesMap | null;
  matrixRows?: string[];
  initialAId?: string;
  initialBId?: string;
  active: boolean;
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
    label: 'UTF-8 → MacRoman [無欠損で復元]',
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
    label: 'CP932 → ISO-8859-1 [C1制御文字に化ける]',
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
  active,
}) => {
  const supportedCharsets = useMemo(
    () => charsets.filter((c) => resolveDriver(c) !== 'unsupported'),
    [charsets]
  );

  const idSet = useMemo(() => new Set(supportedCharsets.map((c) => c.id)), [supportedCharsets]);

  // Initial state: URL wins; a fresh initialAId/initialBId prop (new
  // navigation from catalog/compatibility) wins over the session;
  // otherwise the previous session, then the first preset.
  const urlState = useMemo(
    () => (typeof window !== 'undefined' ? parseGeneratorQuery(window.location.search) : {}),
    []
  );
  const session = useMemo(
    () => (typeof window !== 'undefined' ? readSessionState<SimulatorSession>(SESSION_KEY) : null),
    []
  );
  const freshPropA = initialAId && idSet.has(initialAId) && session?.propAId !== initialAId
    ? initialAId : undefined;
  const freshPropB = initialBId && idSet.has(initialBId) && session?.propBId !== initialBId
    ? initialBId : undefined;
  const [inputText, setInputText] = useState(
    urlState.text ?? (typeof session?.text === 'string' ? session.text : SIM_PRESETS[0].text));
  const [aId, setAId] = useState(() =>
    urlState.aId && idSet.has(urlState.aId)
      ? urlState.aId
      : freshPropA
        ?? (typeof session?.aId === 'string' && idSet.has(session.aId) ? session.aId : SIM_PRESETS[0].aId)
  );
  const [bId, setBId] = useState(() =>
    urlState.bId && idSet.has(urlState.bId)
      ? urlState.bId
      : freshPropB
        ?? (typeof session?.bId === 'string' && idSet.has(session.bId) ? session.bId : SIM_PRESETS[0].bId)
  );
  const [copied, copyText] = useCopyFeedback();
  const [filterA, setFilterA] = useState(typeof session?.filterA === 'string' ? session.filterA : '');
  const [filterB, setFilterB] = useState(typeof session?.filterB === 'string' ? session.filterB : '');
  const [urlNotice, setUrlNotice] = useState<string | null>(null);

  useHistorySync({
    query: buildGeneratorQuery({ text: inputText, aId, bId }),
    sessionKey: SESSION_KEY,
    sessionValue: {
      text: inputText, aId, bId, filterA, filterB,
      propAId: initialAId, propBId: initialBId,
    } satisfies SimulatorSession,
    enabled: idSet.has(aId) && idSet.has(bId),
    active,
    tab: 'simulator',
    onPopState: (search) => {
      const next = parseGeneratorQuery(search);
      if (next.text !== undefined) setInputText(next.text);
      const missing: string[] = [];
      if (next.aId) {
        if (idSet.has(next.aId)) setAId(next.aId);
        else missing.push(next.aId);
      }
      if (next.bId) {
        if (idSet.has(next.bId)) setBId(next.bId);
        else missing.push(next.bId);
      }
      setUrlNotice(missing.length > 0
        ? `URLで指定された文字コード（${missing.join('、')}）はシミュレータ未対応のため、現在の表のままにしました。`
        : null);
    },
  });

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

  const pickerItems: CharsetOptionItem[] = useMemo(() => supportedCharsets.map((c) => ({
    id: c.id,
    label: `${c.name} [${c.id}]`,
    searchText: `${c.name} ${c.id}`.toLowerCase(),
  })), [supportedCharsets]);
  const showingText = (shown: number, total: number, forced: boolean) =>
    `全${total.toLocaleString()}件中${shown.toLocaleString()}件表示`
    + (total > shown ? '（検索で絞り込めます）' : '')
    + (forced ? '（選択中の1件を含む）' : '')
    + (total === 0 ? '。該当する文字コードがありません' : '');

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
      <div>
        <h2 className="text-base font-bold text-neutral-900 dark:text-neutral-50">シミュレータ</h2>
      </div>
      {/* Controls */}
      <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-3.5 sm:p-4 space-y-4">
        <div>
          <label
            htmlFor="simulator-input-text"
            className="block text-xs font-semibold uppercase tracking-wider text-neutral-600 dark:text-neutral-300 mb-1.5"
          >
            入力テキスト（元のデータ）
          </label>
          <textarea
            id="simulator-input-text"
            value={inputText}
            onChange={(e) => setInputText(e.target.value)}
            rows={2}
            className="w-full px-3 py-2 text-sm border border-neutral-300 dark:border-neutral-600 rounded-sm font-mono bg-white dark:bg-neutral-900 focus:outline-none focus:border-neutral-500"
            placeholder="文字化けさせたい文字列を入力してください..."
          />
          <div className="flex flex-wrap gap-1.5 mt-1.5">
            <button
              type="button"
              onClick={() => sim && copyText('mojibake', sim.mojibakeText)}
              className="px-2.5 py-1 text-xs rounded-sm border bg-neutral-50 dark:bg-neutral-800 border-neutral-200 dark:border-neutral-700 hover:bg-neutral-100 dark:hover:bg-neutral-700 inline-flex items-center gap-1"
            >
              <Copy className="w-3.5 h-3.5" /> {copied === 'mojibake' ? 'コピー済み' : '文字化け結果をコピー'}
            </button>
            <button
              type="button"
              onClick={() => sim && copyText('hex', formatHex(sim.originalBytes))}
              className="px-2.5 py-1 text-xs rounded-sm border bg-neutral-50 dark:bg-neutral-800 border-neutral-200 dark:border-neutral-700 hover:bg-neutral-100 dark:hover:bg-neutral-700 inline-flex items-center gap-1"
            >
              <Copy className="w-3.5 h-3.5" /> {copied === 'hex' ? 'コピー済み' : 'バイト列（16進数）をコピー'}
            </button>
            <button
              type="button"
              onClick={() =>
                copyText('url', `${window.location.origin}${window.location.pathname}${buildGeneratorQuery({ text: inputText, aId, bId })}`)
              }
              className="px-2.5 py-1 text-xs rounded-sm border bg-neutral-50 dark:bg-neutral-800 border-neutral-200 dark:border-neutral-700 hover:bg-neutral-100 dark:hover:bg-neutral-700 inline-flex items-center gap-1"
            >
              <Link2 className="w-3.5 h-3.5" /> {copied === 'url' ? 'コピー済み' : '共有URLをコピー'}
            </button>
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-11 gap-3 items-start">
          <div className="md:col-span-5">
            <CharsetSelect
              label="元の文字コード A"
              items={pickerItems}
              value={aId}
              onChange={(id) => { setUrlNotice(null); setAId(id); }}
              searchPlaceholder="名前・IDで検索"
              showingText={showingText}
              searchValue={filterA}
              onSearchChange={setFilterA}
              selectedMeta={(
                <>
                  {driverA?.approximate && (
                    <div className="text-[11px] text-amber-800 dark:text-amber-200 bg-amber-50 dark:bg-amber-950 border border-amber-200 dark:border-amber-800 rounded-sm px-2 py-1 break-words">
                      近い表で代用しています：{driverA.note}
                    </div>
                  )}
                  {purposeA && (
                    <div className="text-[11px] text-neutral-600 dark:text-neutral-300 leading-snug break-words">
                      <span className="font-semibold text-neutral-500 dark:text-neutral-400">用途：</span>{purposeA}
                    </div>
                  )}
                </>
              )}
            />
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
              className="w-full md:w-auto py-1.5 px-3 md:p-2 border border-neutral-300 dark:border-neutral-600 rounded-sm hover:bg-neutral-100 dark:hover:bg-neutral-700 text-neutral-700 dark:text-neutral-200 inline-flex items-center justify-center gap-1.5 text-xs"
            >
              <RotateCcw className="w-4 h-4" />
              <span className="md:hidden">A ⇄ B 入替</span>
            </button>
          </div>

          <div className="md:col-span-5">
            <CharsetSelect
              label="誤って読んで上書き保存する文字コード B"
              items={pickerItems}
              value={bId}
              onChange={(id) => { setUrlNotice(null); setBId(id); }}
              searchPlaceholder="名前・IDで検索"
              showingText={showingText}
              searchValue={filterB}
              onSearchChange={setFilterB}
              selectedMeta={(
                <>
                  {driverB?.approximate && (
                    <div className="text-[11px] text-amber-800 dark:text-amber-200 bg-amber-50 dark:bg-amber-950 border border-amber-200 dark:border-amber-800 rounded-sm px-2 py-1 break-words">
                      近い表で代用しています：{driverB.note}
                    </div>
                  )}
                  {purposeB && (
                    <div className="text-[11px] text-neutral-600 dark:text-neutral-300 leading-snug break-words">
                      <span className="font-semibold text-neutral-500 dark:text-neutral-400">用途：</span>{purposeB}
                    </div>
                  )}
                </>
              )}
            />
          </div>
        </div>
      </div>

      {urlNotice && (
        <div className="text-xs text-amber-700 dark:text-amber-300 break-words" role="status">{urlNotice}</div>
      )}

      {/* Simulation Pipeline Output */}
      {!sim && (
        <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-6 text-center text-sm text-neutral-600 dark:text-neutral-300">
          対応する文字コードがありません。シミュレーションを実行できません。
        </div>
      )}
      {sim && (
        <div className="space-y-4">
          <VerdictBanner
            tone={sim.verdictLevel >= 3 ? 'ok' : sim.verdictLevel === 2 ? 'info' : sim.verdictLevel === 1 ? 'warn' : 'ng'}
            aside={(
              <div className="text-xs font-mono tabular-nums sm:text-right shrink-0 flex sm:block gap-4">
                <div>元のバイト列：{sim.originalBytes.length}バイト</div>
                <div>保存し直した後：{sim.resavedBytes.length}バイト</div>
              </div>
            )}
          >
            <div className="font-semibold text-sm">
              この入力での結果：{sim.verdictLabel}
            </div>
            <div className="text-xs mt-1 leading-relaxed">{sim.verdictDetail}</div>
            {matrixLevel !== null && (
              <div className="text-xs mt-1 leading-relaxed">
                全入力に対する可逆性レベル：{matrixLevel}
                {sim.verdictLevel !== matrixLevel &&
                  (sim.verdictLevel > matrixLevel
                    ? ' — この入力には、レベルを下げる壊れ方が含まれていません。'
                    : ' — この入力での結果が可逆性レベルより低くなっています。近い表での代用や、変換仕様の違いが原因の可能性があります。')}
              </div>
            )}
            {!sim.bytesEqual && (
              <div className="text-xs mt-1 leading-relaxed">
                壊れた箇所：最初に食い違うのは{firstDiffIndex(sim.originalBytes, sim.resavedBytes)}バイト目
                （Bで読めなかった箇所 {sim.decodeErrors}件、保存し直すときに落ちた文字 {sim.encodeDrops}件、
                変わった・消えたバイト {sim.byteDiffs.filter((d) => d.status === 'changed' || d.status === 'dropped').length}箇所）
              </div>
            )}
            {sim.unmappedInputChars.length > 0 && (
              <div className="text-xs mt-1 text-amber-800 dark:text-amber-200 break-words">
                注意：元の文字コード A（{charsetA.name}）に無い文字は除かれました：{sim.unmappedInputChars.join(', ')}
              </div>
            )}
          </VerdictBanner>

          <ConversionStages copied={copied} onCopy={copyText} copyLabel="コピー" copiedLabel="コピー済み"
            emptyLabel="(空)" density="detailed" stages={[
              { title: `A（${charsetA.name}）で保存したバイト列`, kind: 'hex', bytes: sim.originalBytes },
              { title: `B（${charsetB.name}）で読んだ表示（文字化け）`, kind: 'text', text: sim.mojibakeText },
              { title: `B（${charsetB.name}）で保存し直したバイト列`, kind: 'hex', bytes: sim.resavedBytes,
                diffAt: firstDiffIndex(sim.originalBytes, sim.resavedBytes) },
              { title: `A（${charsetA.name}）で読み直した結果`, kind: 'text', text: sim.recoveredText,
                badge: (
                  <span className={`font-mono normal-case tracking-normal ${sim.recoveredEqual ? 'text-emerald-700 dark:text-emerald-300' : 'text-rose-700 dark:text-rose-300'}`}>
                    {sim.recoveredEqual ? '完全に戻りました' : '戻りきっていません'}
                  </span>
                ) },
            ]} />
          <details className="border border-neutral-200 dark:border-neutral-700 rounded-sm">
            <summary className="text-xs font-semibold text-neutral-600 dark:text-neutral-300 px-3 py-2.5 cursor-pointer rounded-sm focus:outline-none focus:shadow-[0_0_0_2px_#ffffff,0_0_0_5px_#308af2]">
              記号で書くと（詳しい説明）
            </summary>
            <p className="text-xs text-neutral-600 dark:text-neutral-300 leading-relaxed px-3 pb-3 font-mono break-words">
              1. 元バイト列 x ∈ L_out({charsetA.name}) ／ 2. 誤解釈テキスト dec_B(x) ／
              3. Bで上書き再保存 enc_B(dec_B(x)) ／ 4. Aで逆復元 dec_A(resave_B(x))
            </p>
          </details>

          {/* Byte-by-byte inspection. The show-more controls live in a
              sticky bar at the top of the list, so they stay reachable
              however far the list is expanded/scrolled. */}
          <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-3.5 sm:p-4 space-y-3">
            <div className="sticky top-[var(--sticky-header-h)] z-10 -mx-1 px-1 py-1.5 bg-white dark:bg-neutral-900 flex flex-wrap items-center gap-x-3 gap-y-1.5">
              <div className="text-xs font-semibold uppercase tracking-wider text-neutral-600 dark:text-neutral-300">
                バイトごとの変化（全{sim.byteDiffs.length.toLocaleString()}バイト）
              </div>
              <div className="text-[11px] text-neutral-500 dark:text-neutral-400" aria-live="polite">
                {Math.min(byteLimit, sim.byteDiffs.length).toLocaleString()}件表示中
              </div>
              <div className="flex gap-1.5 ml-auto">
                {sim.byteDiffs.length > byteLimit && (
                  <button
                    type="button"
                    onClick={() => setByteLimit((n) => n + 120)}
                    className="px-2.5 py-1 text-xs rounded-sm border bg-neutral-50 dark:bg-neutral-800 border-neutral-200 dark:border-neutral-700 hover:bg-neutral-100 dark:hover:bg-neutral-700 focus:outline-none focus:shadow-[0_0_0_2px_#ffffff,0_0_0_5px_#308af2]"
                  >
                    もっと見る（残り{(sim.byteDiffs.length - byteLimit).toLocaleString()}件）
                  </button>
                )}
                {byteLimit > 120 && sim.byteDiffs.length > 120 && (
                  <button
                    type="button"
                    onClick={() => setByteLimit(120)}
                    className="px-2.5 py-1 text-xs rounded-sm border bg-neutral-50 dark:bg-neutral-800 border-neutral-200 dark:border-neutral-700 hover:bg-neutral-100 dark:hover:bg-neutral-700 focus:outline-none focus:shadow-[0_0_0_2px_#ffffff,0_0_0_5px_#308af2]"
                  >
                    折りたたむ
                  </button>
                )}
              </div>
            </div>
            {(sim.c0Corruptions.length > 0 || sim.c1Corruptions.length > 0) && (
              <div className="text-xs text-amber-800 dark:text-amber-200 break-words">
                制御文字に化けた箇所（全
                {(sim.c0Corruptions.length + sim.c1Corruptions.length).toLocaleString()}件中
                {(
                  Math.min(4, sim.c0Corruptions.length) + Math.min(4, sim.c1Corruptions.length)
                ).toLocaleString()}
                件表示）：
                {sim.c0Corruptions
                  .slice(0, 4)
                  .map((c) => `［${c.index}バイト目: 0x${c.byte.toString(16).toUpperCase()} → ${controlName(c.newCp)}］`)
                  .join('')}
                {sim.c1Corruptions
                  .slice(0, 4)
                  .map((c) => `［${c.index}バイト目: 0x${c.byte.toString(16).toUpperCase()} → ${controlName(c.newCp)}］`)
                  .join('')}
              </div>
            )}

            {sim.byteDiffs.length === 0 ? (
              <div className="text-sm text-neutral-600 dark:text-neutral-300">該当するバイトがありません（入力が空です）。</div>
            ) : (
            <div className="grid grid-cols-3 sm:flex sm:flex-wrap gap-1.5 font-mono text-xs tabular-nums">
              {sim.byteDiffs.slice(0, byteLimit).map((d) => {
                const cls =
                  d.status === 'match'
                    ? 'bg-emerald-50 dark:bg-emerald-950 border-emerald-200 dark:border-emerald-800 text-emerald-900 dark:text-emerald-100'
                    : d.status === 'ctrl_corrupt'
                      ? 'bg-amber-50 dark:bg-amber-950 border-amber-300 dark:border-amber-700 text-amber-900 dark:text-amber-100'
                      : 'bg-rose-50 dark:bg-rose-950 border-rose-300 dark:border-rose-700 text-rose-900 dark:text-rose-100';
                return (
                  <div key={d.index} className={`border rounded-sm px-2 py-1 ${cls}`} title={d.note}>
                    <div className="text-[10px] text-neutral-500 dark:text-neutral-400">{d.index}バイト目</div>
                    <div className="font-semibold inline-flex items-center gap-1">
                      <span>{d.origByte >= 0 ? d.origByte.toString(16).toUpperCase().padStart(2, '0') : '--'}</span>
                      <ArrowRight className="w-3 h-3 opacity-60" />
                      <span>
                        {d.resavedByte !== null ? d.resavedByte.toString(16).toUpperCase().padStart(2, '0') : '消失'}
                      </span>
                    </div>
                    <div className="text-[10px] break-words">{d.note}</div>
                  </div>
                );
              })}
            </div>
            )}
          </div>
        </div>
      )}
        <p className="text-xs text-neutral-600 dark:text-neutral-300 mt-0.5">
          バイト列と、どこで壊れるかを1バイトずつ確認する画面です。
        </p>
      {/* Experiment Presets */}
      <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-3.5 sm:p-4 space-y-2.5">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-1">
          <div className="text-xs font-semibold uppercase tracking-wider text-neutral-600 dark:text-neutral-300">
            代表的な実験シナリオ（クリックで読み込み）
          </div>
          <div className="text-[11px] sm:text-xs text-neutral-500 dark:text-neutral-400 font-mono">
            対応 {supportedCharsets.length} 規格 / 未対応 {charsets.length - supportedCharsets.length} 規格は選択不可
          </div>
        </div>
        {matrixRows && (
          <div className="flex flex-wrap gap-2">
            <button
              type="button"
              onClick={() => suggestPair('safe')}
              className="px-3 py-2 text-xs font-medium rounded-sm border bg-emerald-50 dark:bg-emerald-950 text-emerald-900 dark:text-emerald-100 border-emerald-200 dark:border-emerald-800 hover:bg-emerald-100 dark:hover:bg-emerald-900 inline-flex items-center gap-1 focus:outline-none focus:shadow-[0_0_0_2px_#ffffff,0_0_0_5px_#308af2]"
            >
              <Dices className="w-3.5 h-3.5" /> ランダム抽選（レベル2以上）
            </button>
            <button
              type="button"
              onClick={() => suggestPair('danger')}
              className="px-3 py-2 text-xs font-medium rounded-sm border bg-rose-50 dark:bg-rose-950 text-rose-900 dark:text-rose-100 border-rose-200 dark:border-rose-800 hover:bg-rose-100 dark:hover:bg-rose-900 inline-flex items-center gap-1 focus:outline-none focus:shadow-[0_0_0_2px_#ffffff,0_0_0_5px_#308af2]"
            >
              <Dices className="w-3.5 h-3.5" /> ランダム抽選（レベル0）
            </button>
          </div>
        )}
        {/* Scenarios are a candidate list: ruled grid cells with the
            explanation visible, not a wrap of pills with title-only notes. */}
        <ul className="grid sm:grid-cols-2 lg:grid-cols-3 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600" aria-label="代表的な実験シナリオ">
          {SIM_PRESETS.map((p) => {
            const selected = aId === p.aId && bId === p.bId && inputText === p.text;
            return (
              <li key={p.label} className="min-w-0">
                <button
                  type="button"
                  onClick={() => applyPreset(p)}
                  aria-label={`${p.label}：${p.note}`}
                  aria-pressed={selected}
                  className={`w-full h-full px-2.5 py-2 break-words text-left focus:outline-none focus:shadow-[inset_0_0_0_2px_#ffffff,inset_0_0_0_5px_#308af2] ${
                    selected
                      ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 shadow-[inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(68,148,238,0.82)]'
                      : 'bg-white dark:bg-neutral-900 text-neutral-700 dark:text-neutral-200 hover:bg-neutral-50 dark:hover:bg-neutral-800'
                  }`}
                >
                  <span className={`block text-xs ${selected ? 'font-bold' : 'font-medium'}`}>{p.label}</span>
                  <span className={`block text-[11px] leading-snug mt-0.5 ${selected ? 'text-neutral-700' : 'text-neutral-500 dark:text-neutral-400'}`}>{p.note}</span>
                </button>
              </li>
            );
          })}
        </ul>
      </div>

    </div>
  );
};

import React, { useEffect, useRef, useState } from 'react';
import { Database, ExternalLink, X } from 'lucide-react';
import type { AnomaliesAndProofsBundle, CjkTablesMap, ExplorerBundle } from './types/charset';
import { CatalogView } from './components/CatalogView';
import { CompatibilityView } from './components/CompatibilityView';
import { SimulatorView } from './components/SimulatorView';
import { GeneratorView } from './components/GeneratorView';
import { ConverterView } from './components/ConverterView';
import { AnomaliesAndLeanView } from './components/AnomaliesAndLeanView';

type TabKey = 'catalog' | 'compatibility' | 'simulator' | 'converter' | 'anomalies' | 'generator';

const TAB_KEYS: TabKey[] = ['catalog', 'compatibility', 'generator', 'simulator', 'converter', 'anomalies'];

function parseTabFromUrl(): TabKey {
  if (typeof window === 'undefined') return 'catalog';
  const tab = new URLSearchParams(window.location.search).get('tab');
  return TAB_KEYS.includes(tab as TabKey) ? (tab as TabKey) : 'catalog';
}

// 変換系3タブの役割（実態: ジェネレータ/相互変換は全2,249表、シミュレータは対応1,669表）
const TAB_ROLE_TEXT: Partial<Record<TabKey, string>> = {
  generator: '文字化けジェネレータ：全2,249表で、文字化けの生成と復元（元のテキストへ戻す）を行います。',
  simulator: 'シミュレータ：対応1,669表で、バイト列や欠損箇所まで含めた詳細な文字化け模擬を行います。',
  converter: '全表相互変換：全2,249表で、A→Bの変換過程（バイト列と誤読結果）を確認します。',
};

const REPO_URL = 'https://github.com/arurion/charset-mojibake-reversibility';

export default function App() {
  const [activeTab, setActiveTabState] = useState<TabKey>(parseTabFromUrl);
  const [bundle, setBundle] = useState<ExplorerBundle | null>(null);
  const [cjkTables, setCjkTables] = useState<CjkTablesMap | null>(null);
  const [anomaliesBundle, setAnomaliesBundle] = useState<AnomaliesAndProofsBundle | null>(null);
  const [loadError, setLoadError] = useState<string | null>(null);

  const [checkCharsetId, setCheckCharsetId] = useState<string | undefined>(undefined);
  const [simAId, setSimAId] = useState<string | undefined>(undefined);
  const [simBId, setSimBId] = useState<string | undefined>(undefined);
  const [showDataModal, setShowDataModal] = useState(false);
  const desktopNavRef = useRef<HTMLElement | null>(null);
  const mobileNavRef = useRef<HTMLElement | null>(null);
  const modalCloseRef = useRef<HTMLButtonElement | null>(null);
  const mainRef = useRef<HTMLElement | null>(null);
  const prevTabRef = useRef<TabKey>(activeTab);

  // タブ遷移でフォーカス先が消えた場合（単独シェル切替や行ボタンからの遷移）は main へ移す。
  // フォーカスが残っている通常のタブ操作では奪わない。
  useEffect(() => {
    if (prevTabRef.current === activeTab) return;
    prevTabRef.current = activeTab;
    if (document.activeElement === document.body) {
      mainRef.current?.focus();
    }
  }, [activeTab]);

  // 全タブ共通の遷移: 状態とURL (?tab=、必要なら a=/b=) を replaceState で同期する。
  // a/b を渡さない遷移では前回の a/b を残さない。
  const setActiveTab = (tab: TabKey, params?: { a?: string; b?: string }) => {
    setActiveTabState(tab);
    if (typeof window === 'undefined') return;
    const url = new URL(window.location.href);
    url.searchParams.set('tab', tab);
    url.searchParams.delete('a');
    url.searchParams.delete('b');
    if (params?.a) url.searchParams.set('a', params.a);
    if (params?.b) url.searchParams.set('b', params.b);
    window.history.replaceState(null, '', url);
  };

  // ブラウザの戻る/進む等でURLが変わったらタブも追従する
  useEffect(() => {
    const onPopState = () => setActiveTabState(parseTabFromUrl());
    window.addEventListener('popstate', onPopState);
    return () => window.removeEventListener('popstate', onPopState);
  }, []);

  // tab パラメータが無い/不正なURLで来たら、表示中タブに合わせて正規化する
  useEffect(() => {
    const tab = new URLSearchParams(window.location.search).get('tab');
    if (!TAB_KEYS.includes(tab as TabKey)) {
      const url = new URL(window.location.href);
      url.searchParams.set('tab', 'catalog');
      window.history.replaceState(null, '', url);
    }
  }, []);

  // データモーダル: 開いたら閉じるボタンへフォーカス、Escapeで閉じ、閉じたら元の要素へ戻す
  useEffect(() => {
    if (!showDataModal) return;
    const previouslyFocused =
      document.activeElement instanceof HTMLElement ? document.activeElement : null;
    modalCloseRef.current?.focus();
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setShowDataModal(false);
    };
    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      previouslyFocused?.focus();
    };
  }, [showDataModal]);

  const navItems: Array<{ key: TabKey; label: string; shortLabel: string }> = [
    { key: 'catalog', label: 'カタログ＆検索', shortLabel: 'カタログ' },
    { key: 'compatibility', label: '相性チェッカー', shortLabel: '相性判定' },
    { key: 'generator', label: '文字化けジェネレータ', shortLabel: '生成' },
    { key: 'simulator', label: 'シミュレータ', shortLabel: '模擬' },
    { key: 'converter', label: '全表相互変換', shortLabel: '相互変換' },
    { key: 'anomalies', label: '特異ケースとLean 4', shortLabel: '珍種·Lean4' },
  ];

  // タブの左右/Home/Endキー移動（移動先をそのまま選択する自動アクティベーション）
  const handleTabKeyDown = (e: React.KeyboardEvent<HTMLButtonElement>, index: number) => {
    let next: number | null = null;
    if (e.key === 'ArrowRight') next = (index + 1) % navItems.length;
    else if (e.key === 'ArrowLeft') next = (index - 1 + navItems.length) % navItems.length;
    else if (e.key === 'Home') next = 0;
    else if (e.key === 'End') next = navItems.length - 1;
    if (next === null) return;
    e.preventDefault();
    const tabs = e.currentTarget
      .closest('[role="tablist"]')
      ?.querySelectorAll<HTMLElement>('[role="tab"]');
    tabs?.[next]?.focus();
    setActiveTab(navItems[next].key);
  };

  // 横スクロールするタブ列では、現在タブが隠れていたら見える位置まで寄せる
  useEffect(() => {
    for (const nav of [desktopNavRef.current, mobileNavRef.current]) {
      if (!nav || nav.scrollWidth <= nav.clientWidth) continue;
      const btn = nav.querySelector<HTMLElement>(`[data-tab="${activeTab}"]`);
      if (!btn) continue;
      const navRect = nav.getBoundingClientRect();
      const btnRect = btn.getBoundingClientRect();
      if (btnRect.left >= navRect.left && btnRect.right <= navRect.right) continue;
      nav.scrollTo({
        left: nav.scrollLeft + (btnRect.left - navRect.left) - (nav.clientWidth - btnRect.width) / 2,
        behavior: 'smooth',
      });
    }
  }, [activeTab]);

  useEffect(() => {
    let cancelled = false;
    async function loadAll() {
      try {
        const res = await fetch('./data/explorer_bundle.json');
        if (!res.ok) throw new Error(`explorer_bundle.json HTTP ${res.status}`);
        const mainData: ExplorerBundle = await res.json();
        if (!cancelled) setBundle(mainData);

        const [cjkRes, anomRes] = await Promise.all([
          fetch('./data/simulator_cjk_tables.json'),
          fetch('./data/anomalies_and_proofs.json'),
        ]);
        if (cjkRes.ok && !cancelled) setCjkTables(await cjkRes.json());
        if (anomRes.ok && !cancelled) setAnomaliesBundle(await anomRes.json());
      } catch (err) {
        if (!cancelled) setLoadError(err instanceof Error ? err.message : 'データ読込に失敗しました');
      }
    }
    loadAll();
    return () => {
      cancelled = true;
    };
  }, []);

  if (activeTab === 'generator') {
    return (
      <div className="min-h-screen flex flex-col bg-slate-50 text-slate-900">
        <header className="bg-white border-b border-slate-200">
          <div className="max-w-5xl mx-auto px-3 sm:px-6 h-11 flex items-center justify-between gap-3">
            <span className="text-sm font-bold tracking-tight">Mojibake Generator</span>
            <button
              type="button"
              onClick={() => setActiveTab('catalog')}
              className="text-xs text-sky-700 hover:underline"
            >
              検証ラボ全体へ / Full lab
            </button>
          </div>
        </header>
        <main ref={mainRef} tabIndex={-1} className="flex-1 max-w-5xl w-full mx-auto px-3 sm:px-6 py-4 sm:py-6 focus:outline-none">
          <p className="text-xs text-slate-600 mb-3">{TAB_ROLE_TEXT.generator}</p>
          {loadError ? (
            <div className="bg-rose-50 border border-rose-200 rounded p-5 text-sm text-rose-900">データ読込エラー: {loadError}</div>
          ) : !bundle ? (
            <div className="bg-white border border-slate-200 rounded p-8 text-center text-sm" aria-live="polite">読込中… / Loading…</div>
          ) : (
            <GeneratorView charsets={bundle.charsets} matrixRows={bundle.matrix_rows} standalone />
          )}
        </main>
        <footer className="border-t border-slate-200 bg-white py-3 px-3 text-xs text-slate-500 text-center">
          Mojibake Reversibility Project · <a className="text-sky-700 hover:underline" href={REPO_URL} target="_blank" rel="noreferrer">GitHub</a>
        </footer>
      </div>
    );
  }

  return (
    <div className="min-h-screen flex flex-col bg-slate-50 text-slate-900">
      {/* Top Bar: 1段目=ブランド＋注記＋データボタン、2段目=タブ（重なり・横溢れ防止） */}
      <header className="sticky top-0 z-30 bg-white border-b border-slate-200">
        <div className="max-w-7xl mx-auto px-3 sm:px-6">
          <div className="h-12 sm:h-14 flex items-center justify-between gap-3 min-w-0">
            <div className="flex items-baseline gap-2.5 min-w-0">
              <span className="text-sm sm:text-base font-bold tracking-tight text-slate-900 whitespace-nowrap">
                Mojibake Reversibility Lab
              </span>
              <span className="hidden lg:inline text-xs font-mono text-slate-500 whitespace-nowrap">
                2,249規格 · 5,058,001ペア検証（現行はPython判定）
              </span>
            </div>
            <button
              type="button"
              onClick={() => setShowDataModal(true)}
              className="px-2.5 sm:px-3 py-1.5 text-xs font-medium border border-slate-300 bg-white hover:bg-slate-50 text-slate-800 rounded inline-flex items-center gap-1.5 whitespace-nowrap shrink-0"
            >
              <Database className="w-3.5 h-3.5 text-sky-700" />
              <span className="hidden sm:inline">公開データ / GitHub</span>
              <span className="sm:hidden">データ</span>
            </button>
          </div>

          {/* Desktop Navigation（中間幅では列内だけ横スクロールし、ページは溢れさせない） */}
          <nav
            ref={desktopNavRef}
            role="tablist"
            aria-label="メインメニュー"
            className="hidden md:flex items-center gap-1 overflow-x-auto pb-2.5 min-w-0"
          >
            {navItems.map((item, index) => (
              <button
                key={item.key}
                type="button"
                role="tab"
                data-tab={item.key}
                aria-selected={activeTab === item.key}
                tabIndex={activeTab === item.key ? 0 : -1}
                onKeyDown={(e) => handleTabKeyDown(e, index)}
                onClick={() => setActiveTab(item.key)}
                className={`px-3 py-1.5 text-sm font-medium rounded whitespace-nowrap shrink-0 transition-colors ${
                  activeTab === item.key
                    ? 'bg-sky-700 text-white'
                    : 'text-slate-600 hover:text-slate-900 hover:bg-slate-100'
                }`}
              >
                {item.label}
              </button>
            ))}
          </nav>
        </div>

        {/* Mobile Navigation Strip（横スクロール可。現在タブは上の effect で見える位置へ） */}
        <nav
          ref={mobileNavRef}
          role="tablist"
          aria-label="メインメニュー"
          className="md:hidden border-t border-slate-100 flex overflow-x-auto bg-slate-50/90"
        >
          {navItems.map((item, index) => (
            <button
              key={item.key}
              type="button"
              role="tab"
              data-tab={item.key}
              aria-selected={activeTab === item.key}
              tabIndex={activeTab === item.key ? 0 : -1}
              onKeyDown={(e) => handleTabKeyDown(e, index)}
              onClick={() => setActiveTab(item.key)}
              className={`flex-1 shrink-0 py-2.5 px-3 text-xs font-medium text-center border-b-2 whitespace-nowrap transition-colors ${
                activeTab === item.key
                  ? 'border-sky-700 text-sky-800 bg-white font-semibold'
                  : 'border-transparent text-slate-600 hover:text-slate-900'
              }`}
            >
              {item.shortLabel}
            </button>
          ))}
        </nav>
      </header>

      {/* Main Content */}
      <main ref={mainRef} tabIndex={-1} className="flex-1 max-w-7xl w-full min-w-0 mx-auto px-3 sm:px-6 py-4 sm:py-6 focus:outline-none">
        {TAB_ROLE_TEXT[activeTab] && (
          <p className="text-xs text-slate-600 mb-3">{TAB_ROLE_TEXT[activeTab]}</p>
        )}
        {loadError ? (
          <div className="bg-rose-50 border border-rose-200 rounded p-5 text-sm text-rose-900">
            データ読込エラー: {loadError}
          </div>
        ) : !bundle ? (
          <div className="bg-white border border-slate-200 rounded p-8 sm:p-12 text-center space-y-2">
            <div className="text-sm font-medium text-slate-800">
              文字コード変換テーブル・全ペア検証データを読込中...
            </div>
            <div className="text-xs font-mono text-slate-500">
              3,961規格 → 2,249正規化エンコーディング / 5,058,001ペア行列
            </div>
          </div>
        ) : (
          <>
            {activeTab === 'catalog' && (
              <CatalogView
                stats={bundle.stats}
                charsets={bundle.charsets}
                onSelectForCheck={(cid) => {
                  setCheckCharsetId(cid);
                  setActiveTab('compatibility');
                }}
                onSelectForSim={(cid) => {
                  setSimAId(cid);
                  setActiveTab('simulator');
                }}
                onSelectForGenerator={(cid) => setActiveTab('generator', { a: cid })}
                onSelectForConverter={(cid) => setActiveTab('converter', { a: cid })}
              />
            )}
            {activeTab === 'compatibility' && (
              <CompatibilityView
                bundle={bundle}
                initialCharsetId={checkCharsetId}
                onSimulatePair={(aId, bId) => {
                  setSimAId(aId);
                  setSimBId(bId);
                  setActiveTab('simulator');
                }}
                onGeneratePair={(aId, bId) => setActiveTab('generator', { a: aId, b: bId })}
                onConvertPair={(aId, bId) => setActiveTab('converter', { a: aId, b: bId })}
              />
            )}
            {activeTab === 'simulator' && (
              <SimulatorView
                charsets={bundle.charsets}
                cjkTables={cjkTables}
                matrixRows={bundle.matrix_rows}
                initialAId={simAId}
                initialBId={simBId}
              />
            )}
            {activeTab === 'converter' && (
              <ConverterView charsets={bundle.charsets} matrixRows={bundle.matrix_rows} />
            )}
            {activeTab === 'anomalies' && <AnomaliesAndLeanView data={anomaliesBundle} charsets={bundle.charsets} />}
          </>
        )}
      </main>

      <footer className="border-t border-slate-200 bg-white py-4 px-3 sm:px-6 text-xs text-slate-500">
        <div className="max-w-7xl mx-auto flex flex-col sm:flex-row sm:items-center justify-between gap-2 font-mono">
          <span className="leading-relaxed">
            Mojibake Reversibility Project（現行2,249表はPython判定、Lean 4証明は旧1,210表のみ） · ICU / Unicode / glibc / libiconv / WHATWG / KreativeKorp / .NET / OpenJDK / Microsoft / Ruby / PHP / Perl / Emacs / recode / Kermit / DB各実装ほか全40系統（出典は THIRD_PARTY_NOTICES.md）
          </span>
          <a
            href={REPO_URL}
            target="_blank"
            rel="noreferrer"
            className="text-sky-700 hover:underline inline-flex items-center gap-1 shrink-0"
          >
            GitHub Repository <ExternalLink className="w-3 h-3" />
          </a>
        </div>
      </footer>

      {/* Data & Repo Modal */}
      {showDataModal && (
        <div
          className="fixed inset-0 z-50 bg-slate-900/50 flex items-center justify-center p-3 sm:p-4"
          onClick={() => setShowDataModal(false)}
        >
          <div
            role="dialog"
            aria-modal="true"
            aria-labelledby="data-modal-title"
            onClick={(e) => e.stopPropagation()}
            className="bg-white border border-slate-200 rounded shadow-xl max-w-xl w-full max-h-[90vh] flex flex-col overflow-hidden"
          >
            <div className="px-4 sm:px-5 py-3.5 border-b border-slate-200 bg-slate-50 flex items-center justify-between">
              <div id="data-modal-title" className="font-semibold text-sm text-slate-900">データセット ＆ リポジトリ情報</div>
              <button
                ref={modalCloseRef}
                type="button"
                aria-label="閉じる"
                onClick={() => setShowDataModal(false)}
                className="p-1.5 rounded hover:bg-slate-200 text-slate-600"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <div className="p-4 sm:p-5 overflow-y-auto space-y-4 text-xs text-slate-700 leading-relaxed">
              <p>
                全検証スクリプト、機械可読データセット（JSON / CSV / SQLite）、詳細な日本語分析レポート（<code className="font-mono">REPORT.md</code>）、および Lean 4 形式証明プロジェクトは下記 GitHub リポジトリにすべて格納されています。
              </p>
              <div className="border border-slate-200 rounded divide-y divide-slate-100 font-mono text-[11px]">
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/charsets_canonical.csv · .json</span>
                  <span className="text-slate-500">2,249 正規化定義</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/equivalence_groups.json</span>
                  <span className="text-slate-500">589 実体同一統合群</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/bidirectional_clusters.json</span>
                  <span className="text-slate-500">L1(207) / L2(228) / L3(224)</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/one_way_pairs.csv.gz</span>
                  <span className="text-slate-500">1,372,141 片方向安全ペア</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/charset_reversibility.sqlite</span>
                  <span className="text-slate-500">全5,058,001ペア行列DB</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>lean4/MojibakeProofs/*.lean</span>
                  <span className="text-slate-500">Lean 4.16.0 形式証明群（旧1,210表のみ）</span>
                </div>
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <a
                  href={REPO_URL}
                  target="_blank"
                  rel="noreferrer"
                  className="px-4 py-2 bg-sky-700 hover:bg-sky-800 text-white font-medium rounded inline-flex items-center gap-1.5"
                >
                  GitHub を開く <ExternalLink className="w-3.5 h-3.5" />
                </a>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

import React, { useEffect, useRef, useState } from 'react';
import { Database, ExternalLink, Moon, Sun, X } from 'lucide-react';
import type { AnomaliesAndProofsBundle, CjkTablesMap, ExplorerBundle } from './types/charset';
import { CatalogView } from './components/CatalogView';
import { CompatibilityView } from './components/CompatibilityView';
import { SimulatorView } from './components/SimulatorView';
import { GeneratorView } from './components/GeneratorView';
import { ConverterView } from './components/ConverterView';
import { AnomaliesAndLeanView } from './components/AnomaliesAndLeanView';

type TabKey = 'catalog' | 'compatibility' | 'simulator' | 'converter' | 'anomalies' | 'generator';

const TAB_KEYS: TabKey[] = ['catalog', 'compatibility', 'generator', 'simulator', 'converter', 'anomalies'];

function isGeneratorShell(tab: TabKey): boolean { return tab === 'generator'; }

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

const THEME_KEY = 'charset-mojibake-theme';
const GLASS_KEY = 'charset-mojibake-glass';
type Theme = 'light' | 'dark';

function initialTheme(): Theme {
  if (typeof document !== 'undefined' && document.documentElement.dataset.theme) {
    return document.documentElement.dataset.theme === 'dark' ? 'dark' : 'light';
  }
  try {
    const stored = window.localStorage.getItem(THEME_KEY);
    if (stored === 'dark' || stored === 'light') return stored;
  } catch { /* 保存領域が使えない環境ではOS設定へ */ }
  return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
}

interface HistoryState { tab: TabKey; scrollY: number }

export default function App() {
  const [activeTab, setActiveTabState] = useState<TabKey>(parseTabFromUrl);
  // 単体ジェネレータの外枠言語（中身の言語切替に追従する）
  const [generatorLang, setGeneratorLang] = useState<'ja' | 'en'>(() => {
    if (typeof window === 'undefined') return 'ja';
    const q = new URLSearchParams(window.location.search).get('lang');
    if (q === 'ja' || q === 'en') return q;
    return (navigator.languages ?? [navigator.language]).some((l) => l.toLowerCase().startsWith('ja')) ? 'ja' : 'en';
  });
  const [theme, setTheme] = useState<Theme>(initialTheme);
  // ガラス効果（透け）のオン/オフ。好みが分かれるので設定で変えられる形にする。
  const [glass, setGlass] = useState<boolean>(() => {
    try { return window.localStorage.getItem(GLASS_KEY) !== 'off'; } catch { return true; }
  });
  // 一度開いたタブはアンマウントせず隠す。選択・絞り込み・内側スクロールが残る。
  const [visitedTabs, setVisitedTabs] = useState<TabKey[]>(() => [parseTabFromUrl()]);
  // 選択付き遷移（カタログ→相性など）では宛先を作り直して新しい選択を反映する
  const [mountKeys, setMountKeys] = useState<Record<TabKey, number>>({
    catalog: 0, compatibility: 0, simulator: 0, converter: 0, anomalies: 0, generator: 0,
  });
  const [bundle, setBundle] = useState<ExplorerBundle | null>(null);
  const [cjkTables, setCjkTables] = useState<CjkTablesMap | null>(null);
  const [anomaliesBundle, setAnomaliesBundle] = useState<AnomaliesAndProofsBundle | null>(null);
  const [loadError, setLoadError] = useState<string | null>(null);
  // 読込進捗は「ダウンロード（通信量）」と「展開（ブラウザ内作業）」を分けて持つ。
  // 圧縮転送では通信量は約1.1MBでも展開後は17.4MBになるため、同じ数字列に
  // 混ぜると大量に通信しているように見えてしまう。
  const [loadProgress, setLoadProgress] = useState<{
    subject: string;
    stage: 'download' | 'expand' | 'parse';
    /** バー用バイト数（圧縮転送時は展開済み量、非圧縮時は受信量） */
    loaded: number;
    total: number | null;
    /** 圧縮後の通信量（Content-Length）。分からない場合はnull */
    wireTotal: number | null;
    /** 圧縮転送でブラウザが展開済みの量。通信量ではない */
    expanded: number | null;
  } | null>(null);
  const [loadAttempt, setLoadAttempt] = useState(0);
  const loadAbortRef = useRef<AbortController | null>(null);

  const [checkCharsetId, setCheckCharsetId] = useState<string | undefined>(undefined);
  const [simAId, setSimAId] = useState<string | undefined>(undefined);
  const [simBId, setSimBId] = useState<string | undefined>(undefined);
  const [showDataModal, setShowDataModal] = useState(false);
  const desktopNavRef = useRef<HTMLElement | null>(null);
  const mobileNavRef = useRef<HTMLElement | null>(null);
  const modalCloseRef = useRef<HTMLButtonElement | null>(null);
  const mainRef = useRef<HTMLElement | null>(null);
  const prevTabRef = useRef<TabKey>(activeTab);
  const activeTabRef = useRef<TabKey>(activeTab);
  activeTabRef.current = activeTab;
  // タブごとのスクロール位置（アンマウント前に保存し、復帰時に復元する）
  const scrollByTabRef = useRef<Partial<Record<TabKey, number>>>({});
  const pendingScrollRef = useRef<number | null>(null);

  // テーマ: html class / data-theme へ反映。保存は切替操作のときだけ行う。
  useEffect(() => {
    document.documentElement.classList.toggle('dark', theme === 'dark');
    document.documentElement.dataset.theme = theme;
    document.documentElement.style.colorScheme = theme;
  }, [theme]);

  // 保存済みの選択が無い間だけ、OS設定の変更に追従する
  useEffect(() => {
    const mq = window.matchMedia('(prefers-color-scheme: dark)');
    const onChange = (e: MediaQueryListEvent) => {
      let stored: string | null = null;
      try { stored = window.localStorage.getItem(THEME_KEY); } catch { /* noop */ }
      if (stored !== 'dark' && stored !== 'light') setTheme(e.matches ? 'dark' : 'light');
    };
    mq.addEventListener('change', onChange);
    return () => mq.removeEventListener('change', onChange);
  }, []);

  useEffect(() => {
    document.documentElement.classList.toggle('glass-off', !glass);
  }, [glass]);

  const toggleGlass = () => {
    setGlass((prev) => {
      const next = !prev;
      try { window.localStorage.setItem(GLASS_KEY, next ? 'on' : 'off'); } catch { /* noop */ }
      return next;
    });
  };

  const toggleTheme = () => {
    setTheme((prev) => {
      const next: Theme = prev === 'dark' ? 'light' : 'dark';
      try { window.localStorage.setItem(THEME_KEY, next); } catch { /* noop */ }
      return next;
    });
  };

  const shellEn = isGeneratorShell(activeTab) && generatorLang === 'en';
  const themeButton = (
    <>
    <button
      type="button"
      onClick={toggleGlass}
      aria-pressed={glass}
      aria-label={shellEn ? 'Toggle glass effect' : 'ガラス効果を切り替える'}
      title={shellEn ? 'Glass effect' : 'ガラス効果'}
      className="px-2.5 py-1.5 text-xs font-medium border border-neutral-500 bg-black hover:bg-neutral-800 text-white inline-flex items-center gap-1.5 whitespace-nowrap shrink-0"
    >
      <span>{shellEn ? 'Glass' : 'ガラス'}{glass ? '' : (shellEn ? ' off' : 'なし')}</span>
    </button>
    <button
      type="button"
      onClick={toggleTheme}
      aria-pressed={theme === 'dark'}
      aria-label={shellEn ? (theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode') : (theme === 'dark' ? 'ライトモードに切り替える' : 'ダークモードに切り替える')}
      title={shellEn ? (theme === 'dark' ? 'Light mode' : 'Dark mode') : (theme === 'dark' ? 'ライトモード' : 'ダークモード')}
      className="px-2.5 py-1.5 text-xs font-medium border border-neutral-500 bg-black hover:bg-neutral-800 text-white inline-flex items-center gap-1.5 whitespace-nowrap shrink-0"
    >
      {theme === 'dark' ? <Sun className="w-3.5 h-3.5" /> : <Moon className="w-3.5 h-3.5" />}
      <span className="hidden sm:inline">{shellEn ? (theme === 'dark' ? 'Light' : 'Dark') : (theme === 'dark' ? 'ライト' : 'ダーク')}</span>
    </button>
    </>
  );

  // タブ遷移でフォーカス先が消えた場合（単独シェル切替や行ボタンからの遷移）は main へ移す。
  // フォーカスが残っている通常のタブ操作では奪わない。
  useEffect(() => {
    if (prevTabRef.current === activeTab) return;
    prevTabRef.current = activeTab;
    if (document.activeElement === document.body) {
      mainRef.current?.focus({ preventScroll: true });
    }
  }, [activeTab]);

  // 復帰時のスクロール復元（描画後に2フレーム待ってから位置を戻す）
  useEffect(() => {
    const y = pendingScrollRef.current;
    if (y === null) return;
    pendingScrollRef.current = null;
    const raf = requestAnimationFrame(() =>
      requestAnimationFrame(() => window.scrollTo(0, y)),
    );
    return () => cancelAnimationFrame(raf);
  }, [activeTab, bundle]);

  // スクロール位置を現在タブ分として保存し、履歴エントリにも書き戻す
  // （ブラウザの戻るで元タブ・元位置へ戻れるように。同一タブ内なので replaceState）
  useEffect(() => {
    let timer: number | undefined;
    const onScroll = () => {
      scrollByTabRef.current[activeTabRef.current] = window.scrollY;
      window.clearTimeout(timer);
      timer = window.setTimeout(() => {
        const state: HistoryState = { tab: activeTabRef.current, scrollY: window.scrollY };
        window.history.replaceState(state, '', window.location.href);
      }, 200);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      window.removeEventListener('scroll', onScroll);
      window.clearTimeout(timer);
    };
  }, []);

  /*
   * 全タブ共通の遷移。
   * - 別タブへの遷移は pushState（戻るで元タブへ戻れる）
   * - 同一タブ内のパラメータ更新は replaceState（履歴を増やさない）
   * - 離れるタブのスクロール位置は保存し、宛先は保存位置（無ければ先頭）へ
   */
  const setActiveTab = (
    tab: TabKey,
    params?: { a?: string; b?: string },
    options?: { resetScroll?: boolean },
  ) => {
    const current = activeTabRef.current;
    scrollByTabRef.current[current] = window.scrollY;
    const destScroll = options?.resetScroll ? 0 : (scrollByTabRef.current[tab] ?? 0);
    if (options?.resetScroll) scrollByTabRef.current[tab] = 0;
    pendingScrollRef.current = destScroll;
    setVisitedTabs((prev) => (prev.includes(tab) ? prev : [...prev, tab]));
    setActiveTabState(tab);
    const url = new URL(window.location.href);
    // 前タブの text/mode/lang 等を残さない。残すと宛先タブが
    // 自分の入力として読み取り、履歴エントリも汚染される。
    // 宛先の状態は各タブの履歴同期がこの裸のエントリへ書き戻す。
    url.search = '';
    url.searchParams.set('tab', tab);
    if (params?.a) url.searchParams.set('a', params.a);
    if (params?.b) url.searchParams.set('b', params.b);
    const state: HistoryState = { tab, scrollY: destScroll };
    if (tab === current) {
      window.history.replaceState(state, '', url);
    } else {
      // 現在の履歴エントリへ離脱位置を確定してから積む
      window.history.replaceState(
        { tab: current, scrollY: window.scrollY } satisfies HistoryState,
        '',
        window.location.href,
      );
      window.history.pushState(state, '', url);
    }
  };

  // 選択を持って別タブへ行く遷移: 宛先を作り直し、先頭から表示する
  const goWithSelection = (tab: TabKey, params?: { a?: string; b?: string }) => {
    setMountKeys((prev) => ({ ...prev, [tab]: prev[tab] + 1 }));
    setActiveTab(tab, params, { resetScroll: true });
  };

  // ブラウザの戻る/進む: URLと履歴状態からタブとスクロール位置を同期する
  useEffect(() => {
    const onPopState = (e: PopStateEvent) => {
      scrollByTabRef.current[activeTabRef.current] = window.scrollY;
      const tab = parseTabFromUrl();
      const state = e.state as HistoryState | null;
      const y = state && state.tab === tab && typeof state.scrollY === 'number'
        ? state.scrollY
        : (scrollByTabRef.current[tab] ?? 0);
      scrollByTabRef.current[tab] = y;
      pendingScrollRef.current = y;
      setVisitedTabs((prev) => (prev.includes(tab) ? prev : [...prev, tab]));
      setActiveTabState(tab);
    };
    window.addEventListener('popstate', onPopState);
    return () => window.removeEventListener('popstate', onPopState);
  }, []);

  // 初期URLの正規化と、最初の履歴エントリへの状態付け（replaceState）
  useEffect(() => {
    const url = new URL(window.location.href);
    if (!TAB_KEYS.includes(url.searchParams.get('tab') as TabKey)) {
      url.searchParams.set('tab', 'catalog');
    }
    window.history.replaceState(
      { tab: parseTabFromUrl(), scrollY: window.scrollY } satisfies HistoryState,
      '',
      url,
    );
    if ('scrollRestoration' in window.history) window.history.scrollRestoration = 'manual';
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
    { key: 'compatibility', label: '可逆性判定', shortLabel: '可逆性判定' },
    { key: 'generator', label: '文字化けジェネレータ', shortLabel: '生成' },
    { key: 'simulator', label: 'シミュレータ', shortLabel: '模擬' },
    { key: 'converter', label: '全表相互変換', shortLabel: '相互変換' },
    { key: 'anomalies', label: '特異ケースとLean 4', shortLabel: '特異·Lean4' },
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
    const controller = new AbortController();
    loadAbortRef.current = controller;
    let cancelled = false;
    // 圧縮転送では展開後総量がヘッダから分からず、バーが固定幅になって
    // 「動いていない」ように見えた。バー用にだけ既知の展開後サイズ
    // （public/data の実ファイルサイズ。データ再生成時に更新）を使い、
    // 展開済み量の割合で幅を変える。数値表示は実測のまま分ける。
    const EXPECTED_EXPANDED: Record<string, number> = {
      './data/explorer_bundle.json': 18253609,
      './data/simulator_cjk_tables.json': 1382825,
      './data/anomalies_and_proofs.json': 191528,
    };
    async function fetchJsonWithProgress<T>(url: string, subject: string): Promise<T> {
      const res = await fetch(url, { signal: controller.signal });
      if (!res.ok) throw new Error(`${url} HTTP ${res.status}`);
      // Content-Encoding (gzip/br等) がある場合、Content-Length は圧縮後の
      // 通信量だが reader が返すのは展開後のバイト列。両者を同じ進捗に
      // 混ぜると「14.6 MB / 1.2 MB」になるうえ、展開後の大きな数字が
      // 通信量に見えてしまう。そこでダウンロードは通信量（約1.1MB）で、
      // 展開はブラウザ内作業として分けて表示する。展開後サイズは
      // ヘッダからは分からないため、展開側に分母は付けない。
      const encoding = res.headers.get('content-encoding')?.toLowerCase();
      const wireCompressed = !!encoding && encoding !== 'identity';
      const totalHeader = Number(res.headers.get('content-length'));
      const headerBytes = Number.isFinite(totalHeader) && totalHeader > 0 ? totalHeader : null;
      const wireTotal = wireCompressed ? headerBytes : null;
      const total = wireCompressed ? (EXPECTED_EXPANDED[url] ?? null) : headerBytes;
      if (!res.body) {
        setLoadProgress({ subject, stage: 'download', loaded: 0, total, wireTotal, expanded: wireCompressed ? 0 : null });
        return await res.json() as T;
      }
      const reader = res.body.getReader();
      const chunks: Uint8Array[] = [];
      let loaded = 0;
      let lastYield = performance.now();
      for (;;) {
        const { done, value } = await reader.read();
        if (done) break;
        if (value) { chunks.push(value); loaded += value.byteLength; }
        // 表示上の分子は分母を超えさせない（ヘッダが実サイズと食い違う場合の保険）
        setLoadProgress({
          subject, stage: 'download',
          loaded: total ? Math.min(loaded, wireCompressed ? Math.floor(total * 0.99) : total) : loaded,
          total, wireTotal, expanded: wireCompressed ? loaded : null,
        });
        // 大きな読込でも画面が固まらないよう定期的に描画へ譲る
        if (performance.now() - lastYield > 16) {
          await new Promise((r) => setTimeout(r, 0));
          lastYield = performance.now();
        }
      }
      if (wireCompressed) {
        // 展開完了を独立フェーズとして一度見せてから読み取りへ移る
        setLoadProgress({ subject, stage: 'expand', loaded, total: loaded, wireTotal, expanded: loaded });
        await new Promise((r) => setTimeout(r, 0));
      }
      setLoadProgress({ subject, stage: 'parse', loaded, total: loaded, wireTotal, expanded: wireCompressed ? loaded : null });
      await new Promise((r) => setTimeout(r, 0));
      const buf = new Uint8Array(loaded);
      let off = 0;
      for (const c of chunks) { buf.set(c, off); off += c.byteLength; }
      return JSON.parse(new TextDecoder().decode(buf)) as T;
    }
    async function loadAll() {
      try {
        setLoadError(null);
        const mainData = await fetchJsonWithProgress<ExplorerBundle>('./data/explorer_bundle.json', '検証データ');
        if (!cancelled) setBundle(mainData);
        const [cjk, anom] = await Promise.all([
          fetchJsonWithProgress<CjkTablesMap>('./data/simulator_cjk_tables.json', '追加の変換表').catch(() => null),
          fetchJsonWithProgress<AnomaliesAndProofsBundle>('./data/anomalies_and_proofs.json', '特異ケースのデータ').catch(() => null),
        ]);
        if (cjk && !cancelled) setCjkTables(cjk);
        if (anom && !cancelled) setAnomaliesBundle(anom);
        if (!cancelled) setLoadProgress(null);
      } catch (err) {
        if (cancelled) return;
        if (err instanceof DOMException && err.name === 'AbortError') {
          setLoadError('読み込みを中止しました。再試行するには下のボタンを押してください。');
        } else {
          setLoadError(err instanceof Error ? err.message : 'データの読み込みに失敗しました');
        }
        setLoadProgress(null);
      }
    }
    loadAll();
    return () => { cancelled = true; controller.abort(); };
  }, [loadAttempt]);

  const isGenerator = activeTab === 'generator';

  // 開いたことのあるタブは隠して保持する（選択・入力・内側スクロールの保持基盤）
  const renderPanel = (tab: TabKey) => {
    if (!bundle || !visitedTabs.includes(tab)) return null;
    const panel = (() => {
      switch (tab) {
        case 'catalog':
          return (
            <CatalogView
              stats={bundle.stats}
              charsets={bundle.charsets}
              onSelectForCheck={(cid) => { setCheckCharsetId(cid); goWithSelection('compatibility'); }}
              onSelectForSim={(cid) => { setSimAId(cid); setSimBId(undefined); goWithSelection('simulator'); }}
              onSelectForGenerator={(cid) => goWithSelection('generator', { a: cid })}
              onSelectForConverter={(cid) => goWithSelection('converter', { a: cid })}
            />
          );
        case 'compatibility':
          return (
            <CompatibilityView
              bundle={bundle}
              initialCharsetId={checkCharsetId}
              onSimulatePair={(aId, bId) => { setSimAId(aId); setSimBId(bId); goWithSelection('simulator'); }}
              onGeneratePair={(aId, bId) => goWithSelection('generator', { a: aId, b: bId })}
              onConvertPair={(aId, bId) => goWithSelection('converter', { a: aId, b: bId })}
            />
          );
        case 'simulator':
          return (
            <SimulatorView
              charsets={bundle.charsets}
              cjkTables={cjkTables}
              matrixRows={bundle.matrix_rows}
              initialAId={simAId}
              initialBId={simBId}
              active={activeTab === 'simulator'}
            />
          );
        case 'converter':
          return <ConverterView charsets={bundle.charsets} matrixRows={bundle.matrix_rows} active={activeTab === 'converter'} />;
        case 'anomalies':
          return <AnomaliesAndLeanView data={anomaliesBundle} charsets={bundle.charsets} />;
        case 'generator':
          return <GeneratorView charsets={bundle.charsets} matrixRows={bundle.matrix_rows} standalone active={activeTab === 'generator'} onLangChange={setGeneratorLang} />;
      }
    })();
    return (
      <div key={`${tab}-${mountKeys[tab]}`} hidden={activeTab !== tab}>
        {panel}
      </div>
    );
  };

  return (
    <div className="min-h-screen flex flex-col bg-white text-neutral-900 dark:bg-[#1c1c1c] dark:text-neutral-100">
      {isGenerator ? (
        <header className="bg-black text-white border-b border-neutral-700">
          <div className="max-w-5xl mx-auto px-3 sm:px-6 h-11 flex items-center justify-between gap-3">
            <span className="text-sm font-bold tracking-tight truncate min-w-0">
              Mojibake Generator
              <span className="hidden md:inline ml-3 text-[11px] font-mono font-normal text-neutral-300">2,249表 · 5,058,001組 · 更新 2026-12-31</span>
            </span>
            <div className="flex items-center gap-2 shrink-0">
              {themeButton}
              <button
                type="button"
                onClick={() => setActiveTab('catalog')}
                className="text-xs text-white underline underline-offset-2 hover:bg-neutral-800 whitespace-nowrap"
              >
                {generatorLang === 'en' ? 'All tools' : '検証機能一覧へ'}
              </button>
            </div>
          </div>
        </header>
      ) : (
      <header className="sticky top-0 z-30 bg-white dark:bg-[#1c1c1c] border-b-2 border-black dark:border-neutral-100">
        <div className="bg-black text-white">
          <div className="max-w-7xl mx-auto px-3 sm:px-6 h-12 sm:h-14 flex items-center justify-between gap-3 min-w-0">
            <div className="flex items-baseline gap-2.5 min-w-0">
              <span className="text-sm sm:text-base font-bold tracking-tight whitespace-nowrap">
                Mojibake Reversibility
              </span>
              <span className="hidden md:inline text-[11px] lg:text-xs font-mono text-neutral-300 whitespace-nowrap">
                2,249表 · 5,058,001組 · 更新 2026-12-31
              </span>
              <span className="hidden xl:inline text-xs font-mono text-neutral-400 whitespace-nowrap">
                （現行はPython判定）
              </span>
            </div>
            <div className="flex items-center gap-2 shrink-0">
              {themeButton}
              <button
                type="button"
                onClick={() => setShowDataModal(true)}
                className="px-2.5 sm:px-3 py-1.5 text-xs font-medium border border-neutral-500 bg-black hover:bg-neutral-800 text-white inline-flex items-center gap-1.5 whitespace-nowrap shrink-0"
              >
                <Database className="w-3.5 h-3.5" />
                <span className="hidden sm:inline">公開データ / GitHub</span>
                <span className="sm:hidden">データ</span>
              </button>
            </div>
          </div>
        </div>
        <div className="max-w-7xl mx-auto px-3 sm:px-6">
          <nav
            ref={desktopNavRef}
            role="tablist"
            aria-label="メインメニュー"
            className="hidden md:flex items-center gap-1 overflow-x-auto no-scrollbar pt-2 pb-2 min-w-0"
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
                className={`px-3 py-1.5 text-sm font-medium border whitespace-nowrap shrink-0 transition-colors ${
                  activeTab === item.key
                    ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold border-neutral-400 dark:border-neutral-500 shadow-[inset_0_-3px_0_#308af2]'
                    : 'border-transparent text-neutral-600 dark:text-neutral-300 hover:text-neutral-900 dark:hover:text-white hover:bg-neutral-100 dark:hover:bg-neutral-800'
                }`}
              >
                <span aria-hidden className="font-mono text-[11px] mr-1.5">{String(index + 1).padStart(2, '0')}</span>{item.label}
              </button>
            ))}
          </nav>
        </div>

        <nav
          ref={mobileNavRef}
          role="tablist"
          aria-label="メインメニュー"
          className="md:hidden flex overflow-x-auto no-scrollbar bg-white dark:bg-[#1c1c1c]"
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
                  ? 'border-transparent bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 font-bold shadow-[inset_0_-3px_0_#308af2]'
                  : 'border-transparent text-neutral-600 dark:text-neutral-300 hover:text-neutral-900 dark:hover:text-white'
              }`}
            >
              {item.shortLabel}
            </button>
          ))}
        </nav>
      </header>
      )}

      <main
        ref={mainRef}
        tabIndex={-1}
        className={`flex-1 w-full min-w-0 mx-auto px-3 sm:px-6 py-4 sm:py-6 focus:outline-none ${isGenerator ? 'max-w-5xl' : 'max-w-7xl'}`}
      >
        {loadError && !bundle ? (
          <div className="bg-rose-50 dark:bg-rose-950 border border-rose-200 dark:border-rose-800 rounded-sm p-5 text-sm text-rose-900 dark:text-rose-100 space-y-3">
            <div>{loadError}</div>
            <button type="button" onClick={() => setLoadAttempt((n) => n + 1)} className="px-3 py-1.5 bg-black hover:bg-neutral-800 text-white border border-black dark:border-neutral-400 rounded-sm text-xs font-medium">もう一度読み込む</button>
          </div>
        ) : !bundle ? (
          <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-8 sm:p-12 text-center space-y-2" aria-live="polite">
            <div className="text-sm font-medium text-neutral-800 dark:text-neutral-100">
              {isGenerator ? (generatorLang === 'en' ? 'Loading…' : '読み込み中…') : '文字コード変換テーブル・全ペア検証データを読み込み中...'}
            </div>
            {!isGenerator && (
              <div className="text-xs font-mono text-neutral-500 dark:text-neutral-400">
                3,961規格 → 2,249正規化エンコーディング / 5,058,001ペア行列
              </div>
            )}
            {loadProgress && (
              <div className="max-w-md mx-auto space-y-2 pt-2">
                <div className="text-xs text-neutral-600 dark:text-neutral-300 space-y-1" aria-live="polite">
                  {(() => {
                    const mb = (n: number) => (n / 1048576).toFixed(1);
                    const p = loadProgress;
                    if (p.stage === 'download') {
                      return (
                        <>
                          <div>
                            {p.wireTotal
                              ? `${p.subject}をダウンロードしています（通信量 約${mb(p.wireTotal)} MB）`
                              : p.expanded !== null
                                ? `${p.subject}をダウンロードしています（圧縮転送）`
                                : p.total
                                  ? `${p.subject}をダウンロードしています：${mb(Math.min(p.loaded, p.total))} MB / ${mb(p.total)} MB（${Math.min(100, Math.round(p.loaded / p.total * 100))}%）`
                                  : `${p.subject}をダウンロードしています：${mb(p.loaded)} MB`}
                          </div>
                          {p.expanded !== null && (
                            <div className="text-neutral-500 dark:text-neutral-400">
                              ブラウザ内で展開中：{mb(p.expanded)} MB まで展開済み（この分は通信していません）
                            </div>
                          )}
                        </>
                      );
                    }
                    if (p.stage === 'expand') {
                      return (
                        <>
                          <div>{p.subject}を展開しています：{mb(p.loaded)} MB / {mb(p.loaded)} MB（100%）</div>
                          {p.wireTotal && (
                            <div className="text-neutral-500 dark:text-neutral-400">通信量は約{mb(p.wireTotal)} MBでした</div>
                          )}
                        </>
                      );
                    }
                    return (
                      <>
                        <div>{p.subject}を読み取っています…</div>
                        {p.expanded !== null && p.wireTotal && (
                          <div className="text-neutral-500 dark:text-neutral-400">
                            展開後 {mb(p.expanded)} MB（通信量は約{mb(p.wireTotal)} MB）
                          </div>
                        )}
                      </>
                    );
                  })()}
                </div>
                <div className="h-2.5 bg-white dark:bg-neutral-800 border border-black dark:border-neutral-400 overflow-hidden" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={loadProgress.total ? Math.min(100, Math.round(loadProgress.loaded/loadProgress.total*100)) : undefined}>
                  <div className={`h-full bg-black dark:bg-neutral-100 transition-[width] duration-150 ${loadProgress.total ? '' : 'w-1/3 progress-indeterminate'}`} style={loadProgress.total ? {width: `${Math.min(100, loadProgress.loaded/loadProgress.total*100)}%`} : undefined} />
                </div>
                <button type="button" onClick={() => loadAbortRef.current?.abort()} className="px-3 py-1.5 border border-neutral-300 dark:border-neutral-600 rounded-sm text-xs hover:bg-neutral-50 dark:hover:bg-neutral-800">読み込みを中止</button>
              </div>
            )}
          </div>
        ) : (
          TAB_KEYS.map((tab) => renderPanel(tab))
        )}
        {bundle && TAB_ROLE_TEXT[activeTab] && (
          <p className="text-xs text-neutral-600 dark:text-neutral-300 mt-4">
            {isGenerator && generatorLang === 'en'
              ? 'Mojibake Generator: create and undo mojibake across all 2,249 tables.'
              : TAB_ROLE_TEXT[activeTab]}
          </p>
        )}
      </main>

      {isGenerator ? (
        <footer className="border-t-2 border-black dark:border-neutral-100 bg-white dark:bg-[#1c1c1c] py-3 px-3 text-xs text-neutral-600 dark:text-neutral-400 text-center font-mono">
          Mojibake Reversibility Project · 2,249表 · 5,058,001組 · 更新 2026-12-31 · <a className="text-neutral-900 dark:text-neutral-100 underline underline-offset-2" href={REPO_URL} target="_blank" rel="noreferrer">GitHub</a>
        </footer>
      ) : (
      <footer className="border-t-2 border-black dark:border-neutral-100 bg-white dark:bg-[#1c1c1c] py-4 px-3 sm:px-6 text-xs text-neutral-600 dark:text-neutral-400">
        <div className="max-w-7xl mx-auto font-mono">
          <h2 className="text-xs font-bold text-neutral-900 dark:text-neutral-100 mb-1.5">
            更新履歴
            <span className="ml-3 text-neutral-500 dark:text-neutral-400">2,249表 · 5,058,001組 · 最終更新 2026-12-31</span>
          </h2>
          <ul className="space-y-0.5 leading-relaxed mb-3">
            <li>2026-12-31 配色を変更（白黒＋蛍光黄）。候補列挙は格子のまま</li>
            <li>2026-12-31 UI整理：作業順の並べ替え、ダークモード、読込進捗の分離表示</li>
            <li>2026-12-31 判定マスクを修正し、全5,058,001組を再計算</li>
            <li>2026-12-31 全40系統・2,249表へ拡張。全表相互変換と単独ジェネレータを公開</li>
            <li>2026-12-28 検証開始（旧1,210表。Lean 4証明はこの範囲）</li>
          </ul>
        </div>
        <div className="max-w-7xl mx-auto flex flex-col sm:flex-row sm:items-center justify-between gap-2 font-mono">
          <span className="leading-relaxed min-w-0 break-words">
            Mojibake Reversibility Project（現行2,249表はPython判定、Lean 4証明は旧1,210表のみ） · ICU / Unicode / glibc / libiconv / WHATWG / KreativeKorp / .NET / OpenJDK / Microsoft / Ruby / PHP / Perl / Emacs / recode / Kermit / DB各実装ほか全40系統（出典は THIRD_PARTY_NOTICES.md）
          </span>
          <a
            href={REPO_URL}
            target="_blank"
            rel="noreferrer"
            className="text-neutral-900 dark:text-neutral-100 underline underline-offset-2 inline-flex items-center gap-1 shrink-0"
          >
            GitHub Repository <ExternalLink className="w-3 h-3" />
          </a>
        </div>
      </footer>
      )}

      {/* Data & Repo Modal */}
      {showDataModal && (
        <div
          className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-3 sm:p-4"
          onClick={() => setShowDataModal(false)}
        >
          <div
            role="dialog"
            aria-modal="true"
            aria-labelledby="data-modal-title"
            onClick={(e) => e.stopPropagation()}
            className="bg-white dark:bg-neutral-900 border-2 border-black dark:border-neutral-100 max-w-xl w-full max-h-[90vh] flex flex-col overflow-hidden"
          >
            <div className="px-4 sm:px-5 py-3.5 border-b border-neutral-700 bg-black text-white flex items-center justify-between">
              <div id="data-modal-title" className="font-semibold text-sm text-white">データセット ＆ リポジトリ情報</div>
              <button
                ref={modalCloseRef}
                type="button"
                aria-label="閉じる"
                onClick={() => setShowDataModal(false)}
                className="p-1.5 hover:bg-neutral-800 text-white"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <div className="p-4 sm:p-5 overflow-y-auto space-y-4 text-xs text-neutral-700 leading-relaxed">
              <p>
                全検証スクリプト、機械可読データセット（JSON / CSV / SQLite）、詳細な日本語分析レポート（<code className="font-mono">REPORT.md</code>）、および Lean 4 形式証明プロジェクトは下記 GitHub リポジトリにすべて格納されています。
              </p>
              <div className="border border-neutral-200 rounded-sm divide-y divide-neutral-100 font-mono text-[11px]">
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/charsets_canonical.csv · .json</span>
                  <span className="text-neutral-500">2,249 正規化定義</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/equivalence_groups.json</span>
                  <span className="text-neutral-500">589 実体同一統合群</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/bidirectional_clusters.json</span>
                  <span className="text-neutral-500">L1(207) / L2(228) / L3(224)</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/one_way_pairs.csv.gz</span>
                  <span className="text-neutral-500">1,372,141 片方向のみ可逆ペア</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>data/charset_reversibility.sqlite</span>
                  <span className="text-neutral-500">全5,058,001ペア行列DB</span>
                </div>
                <div className="px-3 py-2 flex flex-wrap justify-between gap-1">
                  <span>lean4/MojibakeProofs/*.lean</span>
                  <span className="text-neutral-500">Lean 4.16.0 形式証明群（旧1,210表のみ）</span>
                </div>
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <a
                  href={REPO_URL}
                  target="_blank"
                  rel="noreferrer"
                  className="px-4 py-2 bg-black hover:bg-neutral-800 text-white border border-black dark:border-neutral-400 font-medium rounded-sm inline-flex items-center gap-1.5"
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

import React, { useEffect, useId, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { ArrowDown, CheckCircle2, Copy, ShieldAlert, XCircle } from 'lucide-react';
import type { LoadProgress } from '../lib/converterEngine';

/**
 * Shared pieces for the three conversion tabs.
 * Roles: Generator = create / undo mojibake, Simulator = detailed
 * byte-level simulation, Converter = inspect the conversion process
 * across all tables. The 4-stage display, charset picker, verdict
 * banner, copy feedback, progress/cancel panel and URL+session state
 * sync live here so the three screens cannot drift apart.
 */

// ------------------------------------------------------------ copy feedback

export function useCopyFeedback(): [string | null, (label: string, value: string) => Promise<void>] {
  const [copied, setCopied] = useState<string | null>(null);
  const timer = useRef<number | undefined>(undefined);
  useEffect(() => () => window.clearTimeout(timer.current), []);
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
    window.clearTimeout(timer.current);
    timer.current = window.setTimeout(() => setCopied(null), 1600);
  };
  return [copied, copyText];
}

// ------------------------------------------------------------ progress panel

export interface ProgressLabels {
  download: string;
  expand: string;
  parse: string;
  compile: string;
  search: string;
  /** Prefix for estimated sizes, e.g. 約 / "approx. ". */
  approx: string;
}

function formatBytes(n: number): string {
  if (n < 1024) return `${n} B`;
  if (n < 1024 * 1024) return `${(n / 1024).toFixed(0)} KB`;
  return `${(n / (1024 * 1024)).toFixed(1)} MB`;
}

/** Plain-language progress line: what is happening, how far, how much left. */
export function describeProgress(p: LoadProgress, labels: ProgressLabels): string {
  const phase = labels[p.phase];
  const subject = p.label ? `${p.label}：` : '';
  if (p.total !== null && p.total > 0) {
    const approx = p.approx ? labels.approx : '';
    // Estimated total with no measurable progress yet: show the size
    // alone instead of a stuck-looking "0 B / 約X（0%）".
    if (p.approx && p.done <= 0) {
      return `${subject}${phase}… ${approx}${formatBytes(p.total)}`;
    }
    const pct = Math.min(100, Math.floor((p.done / p.total) * 100));
    const shownDone = Math.min(p.done, p.total);
    const counts = p.unit === 'bytes'
      ? `${approx}${formatBytes(shownDone)} / ${approx}${formatBytes(p.total)}`
      : `${shownDone.toLocaleString()} / ${p.total.toLocaleString()}件`;
    return `${subject}${phase}… ${counts}（${pct}%）`;
  }
  if (p.done > 0) {
    const counts = p.unit === 'bytes' ? formatBytes(p.done) : `${p.done.toLocaleString()}件`;
    return `${subject}${phase}… ${counts}まで完了`;
  }
  return `${subject}${phase}…`;
}

export function ProgressPanel({ progress, labels, cancelLabel, onCancel }: {
  progress: LoadProgress | null;
  labels: ProgressLabels;
  cancelLabel: string;
  onCancel?: () => void;
}) {
  const pct = progress && progress.total !== null && progress.total > 0
    && !(progress.approx && progress.done <= 0)
    ? Math.min(100, Math.floor((progress.done / progress.total) * 100))
    : null;
  return (
    <div className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-4 space-y-2.5" aria-live="polite">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <span className="text-sm text-neutral-700 dark:text-neutral-200 break-words min-w-0">
          {progress ? describeProgress(progress, labels) : `${labels.download}…`}
        </span>
        {onCancel && (
          <button type="button" onClick={onCancel}
            className="text-sm border border-neutral-300 dark:border-neutral-600 rounded-sm px-3 py-1.5 shrink-0 hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none">
            {cancelLabel}
          </button>
        )}
      </div>
      <div className="h-2 rounded-sm bg-neutral-200 dark:bg-neutral-700 overflow-hidden" role="progressbar"
        aria-valuemin={0} aria-valuemax={100} aria-valuenow={pct ?? undefined}
        aria-label={progress ? describeProgress(progress, labels) : labels.download}>
        <div className={`h-full bg-neutral-600 dark:bg-neutral-300 transition-[width] duration-150 ${pct === null ? 'w-1/3 progress-indeterminate' : ''}`}
          style={pct === null ? undefined : { width: `${pct}%` }} />
      </div>
    </div>
  );
}

// ------------------------------------------------------------ verdict banner

export function VerdictBanner({ tone, children, aside }: {
  tone: 'ok' | 'ng' | 'warn' | 'info';
  children: React.ReactNode;
  aside?: React.ReactNode;
}) {
  const cls = tone === 'ok'
    ? 'bg-emerald-50 dark:bg-emerald-950 border-emerald-300 dark:border-emerald-800 text-emerald-950 dark:text-emerald-100'
    : tone === 'warn'
      ? 'bg-amber-50 dark:bg-amber-950 border-amber-300 dark:border-amber-800 text-amber-950 dark:text-amber-100'
      : tone === 'info'
        ? 'bg-neutral-100 dark:bg-neutral-800 border-neutral-300 dark:border-neutral-600 text-neutral-950 dark:text-neutral-300'
        : 'bg-rose-50 dark:bg-rose-950 border-rose-300 dark:border-rose-800 text-rose-950 dark:text-rose-100';
  const Icon = tone === 'ok' ? CheckCircle2 : tone === 'warn' ? ShieldAlert : XCircle;
  return (
    <div role="status" className={`border rounded-sm p-3.5 sm:p-4 text-sm flex flex-col sm:flex-row sm:items-start justify-between gap-2.5 ${cls}`}>
      <div className="flex items-start gap-2.5 min-w-0">
        <Icon className="w-5 h-5 mt-0.5 shrink-0" aria-hidden />
        <div className="min-w-0">{children}</div>
      </div>
      {aside}
    </div>
  );
}

// ------------------------------------------------------------ result summary

/**
 * The main conversion result, placed immediately after input/selection
 * so it is the first thing read after operating the controls. When it
 * sits below the viewport (mobile: stacked A/B selectors push it off
 * screen), a compact fixed bar at the bottom shows the same result
 * with copy and a jump button; the bar disappears once the summary
 * itself is reached. No auto-scroll: jumping is user-initiated only.
 */
export function ResultSummary({ label, text, emptyLabel, copied, onCopy, copyId, copyValue, copyLabel, copiedLabel, jumpLabel, active, large, aside }: {
  label: string;
  text: string;
  emptyLabel: string;
  copied: string | null;
  onCopy: (label: string, value: string) => void;
  copyId: string;
  copyValue: string;
  copyLabel: string;
  copiedLabel: string;
  jumpLabel: string;
  active: boolean;
  large?: boolean;
  aside?: React.ReactNode;
}) {
  const ref = useRef<HTMLElement | null>(null);
  const [belowViewport, setBelowViewport] = useState(false);
  useEffect(() => {
    if (!active) { setBelowViewport(false); return; }
    const check = () => {
      const el = ref.current;
      if (!el) { setBelowViewport(false); return; }
      // Only while the summary is still below the fold: once reached
      // or scrolled past, the in-flow result/stages are the display.
      setBelowViewport(el.getBoundingClientRect().top > window.innerHeight - 140);
    };
    check();
    window.addEventListener('scroll', check, { passive: true });
    window.addEventListener('resize', check);
    return () => {
      window.removeEventListener('scroll', check);
      window.removeEventListener('resize', check);
    };
  }, [active, text]);
  const jump = () => {
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    ref.current?.scrollIntoView({ behavior: reduced ? 'auto' : 'smooth', block: 'center' });
  };
  const copyBtn = (cls: string) => (
    <button type="button" aria-label={`${label}: ${copyLabel}`} onClick={() => onCopy(copyId, copyValue)}
      className={cls}>
      <Copy className="w-3.5 h-3.5" aria-hidden />{copied === copyId ? copiedLabel : copyLabel}
    </button>
  );
  return (
    <>
      <section ref={ref} data-result-summary aria-label={label}
        className="bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm p-3 sm:p-4 space-y-2">
        <div className="flex flex-wrap items-center gap-2">
          <h3 className="text-sm font-bold text-neutral-900 dark:text-neutral-50">{label}</h3>
          {aside}
          <span className="ml-auto">
            {copyBtn('text-xs border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-1 inline-flex items-center gap-1 hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none')}
          </span>
        </div>
        <div className={`p-2.5 bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 rounded-sm font-mono ${large ? 'text-2xl' : 'text-lg'} leading-relaxed text-neutral-900 dark:text-neutral-50 break-words whitespace-pre-wrap min-h-[44px]`}>
          {text ? text : emptyLabel}
        </div>
      </section>
      {/* Portal to body: the sheet's backdrop-filter would otherwise
          become the containing block and pin the bar to the sheet's
          bottom instead of the viewport's. */}
      {active && belowViewport && createPortal(
        <div data-result-sticky role="status" aria-label={label}
          className="tg-result-sticky fixed z-20 left-2 right-2 sm:left-4 sm:right-4 mx-auto max-w-[80rem] flex items-center gap-2 px-3 py-2">
          <span className="text-xs font-bold shrink-0 whitespace-nowrap">{label}</span>
          <span className="font-mono text-base leading-snug break-words line-clamp-2 min-w-0 flex-1">
            {text ? text : emptyLabel}
          </span>
          {copyBtn('text-xs border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-1 inline-flex items-center gap-1 shrink-0 hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none')}
          <button type="button" onClick={jump}
            className="text-xs border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-1 inline-flex items-center gap-1 shrink-0 hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none">
            <ArrowDown className="w-3.5 h-3.5" aria-hidden />{jumpLabel}
          </button>
        </div>, document.body)}
    </>
  );
}

// ------------------------------------------------------------ 4-stage display

export interface StageSpec {
  title: string;
  kind: 'hex' | 'text';
  bytes?: number[];
  /** Byte index to highlight in a hex stage (first difference). */
  diffAt?: number;
  text?: string;
  note?: React.ReactNode;
  badge?: React.ReactNode;
  copyLabel?: string;
  copyValue?: string;
}

export function ConversionStages({ stages, copied, onCopy, copyLabel, copiedLabel, emptyLabel, large, density = 'comfortable' }: {
  stages: StageSpec[];
  copied: string | null;
  onCopy: (label: string, value: string) => void;
  copyLabel: string;
  copiedLabel: string;
  emptyLabel: string;
  large?: boolean;
  /** comfortable = Generator, compact = Converter, detailed = Simulator */
  density?: 'comfortable' | 'compact' | 'detailed';
}) {
  // 4工程UIは3画面で統一する（densityは互換のため受けるが見た目は変えない）
  void density;
  const titleCls = 'text-sm font-semibold text-neutral-800 dark:text-neutral-100';
  const textCls = large ? 'text-xl leading-relaxed' : 'text-base leading-relaxed';
  return (
    <div className={'grid grid-cols-1 md:grid-cols-2 gap-3'}>
      {stages.map((s, i) => (
        <section key={i} aria-label={s.title}
          className={'bg-white dark:bg-neutral-900 border border-neutral-200 dark:border-neutral-700 rounded-sm space-y-2 min-w-0 p-4'}>
          <div className="flex items-center justify-between gap-2">
            <h3 className={`${titleCls} break-words min-w-0 flex flex-wrap items-center gap-x-2 gap-y-0.5`}>
              <span>{i + 1}. {s.title}</span>
              {s.badge}
            </h3>
            {s.copyLabel && s.copyValue !== undefined && (
              <button type="button" aria-label={`${s.title}: ${copyLabel}`} onClick={() => onCopy(s.copyLabel!, s.copyValue!)}
                className="text-xs border border-neutral-300 dark:border-neutral-600 rounded-sm px-2 py-1 inline-flex items-center gap-1 shrink-0 hover:bg-neutral-50 dark:hover:bg-neutral-800 focus:outline-none">
                <Copy className="w-3.5 h-3.5" aria-hidden />{copied === s.copyLabel ? copiedLabel : copyLabel}
              </button>
            )}
          </div>
          {s.kind === 'hex' ? (
            <div className="tg-hex p-2.5 bg-neutral-900 dark:bg-neutral-900 text-neutral-100 rounded-sm font-mono text-sm tabular-nums leading-relaxed">
              {!s.bytes || s.bytes.length === 0 ? emptyLabel : s.bytes.map((b, j) => (
                <React.Fragment key={j}>
                  <span className={`tg-byte ${j === s.diffAt
                    ? 'bg-rose-200 dark:bg-rose-800 rounded-sm px-0.5 font-bold'
                    : ''}`}>
                    {b.toString(16).toUpperCase().padStart(2, '0')}
                  </span>{j + 1 < s.bytes!.length ? ' ' : ''}
                </React.Fragment>
              ))}
            </div>
          ) : (
            <div className={`p-2.5 bg-neutral-50 dark:bg-neutral-800 border border-neutral-200 dark:border-neutral-700 rounded-sm font-mono ${textCls} text-neutral-900 dark:text-neutral-50 break-words whitespace-pre-wrap min-h-[44px]`}>
              {s.text ? s.text : emptyLabel}
            </div>
          )}
          {s.note}
        </section>
      ))}
    </div>
  );
}

// ------------------------------------------------------------ charset picker

export interface CharsetOptionItem {
  id: string;
  label: string;
  searchText: string;
}

export interface MajorOptions {
  label: string;
  showMoreLabel: string;
  showLessLabel: string;
  /** Toggle for the initially collapsed major grid. */
  openLabel?: string;
  closeLabel?: string;
  commonIds: ReadonlySet<string>;
  options: Array<{ id: string; label: string; note?: string; ariaLabel?: string }>;
}

export function CharsetSelect({ label, items, value, onChange, searchPlaceholder, showingText, cap = 80, major, searchValue, onSearchChange, selectMono = true, selectedMeta }: {
  label: string;
  items: CharsetOptionItem[];
  value: string;
  onChange: (id: string) => void;
  searchPlaceholder: string;
  showingText: (shown: number, total: number, selectedForced: boolean) => string;
  cap?: number;
  major?: MajorOptions;
  searchValue?: string;
  onSearchChange?: (q: string) => void;
  selectMono?: boolean;
  /** Detail line for the current selection, shown under the select. */
  selectedMeta?: React.ReactNode;
}) {
  const [internalQ, setInternalQ] = useState('');
  const q = searchValue ?? internalQ;
  const setQ = onSearchChange ?? setInternalQ;
  const [majorExpanded, setMajorExpanded] = useState(false);
  // The major grid starts collapsed: expanded, it pushes the
  // conversion result below the fold (mobile especially). The
  // toggle row stays in the selection area, one tap away.
  const [majorOpen, setMajorOpen] = useState(false);
  const uid = useId().replace(/[^a-zA-Z0-9_-]/g, '');
  const searchId = `charset-search-${uid}`;
  const selectId = `charset-select-${uid}`;
  const selected = items.find((e) => e.id === value);
  const { options, total, selectedForced } = useMemo(() => {
    const query = q.trim().toLowerCase();
    const list = query ? items.filter((e) => e.searchText.includes(query)) : items;
    const head = list.slice(0, cap);
    if (selected && !head.some((e) => e.id === selected.id)) {
      return {
        options: [selected, ...head.slice(0, cap - 1)],
        // The pinned current selection is shown even when filtered out;
        // count it so "shown of total" stays consistent.
        total: list.length + (list.some((e) => e.id === selected.id) ? 0 : 1),
        selectedForced: true,
      };
    }
    return { options: head, total: list.length, selectedForced: false };
  }, [items, q, selected, cap]);
  const visibleOptions = major
    ? (majorExpanded ? major.options : major.options.filter((c) => major.commonIds.has(c.id) || c.id === value))
    : [];
  const hiddenOptionCount = major ? major.options.length - visibleOptions.length : 0;
  return (
    <fieldset className="space-y-2 min-w-0 border-0 p-0 m-0">
      <legend className="text-sm font-semibold text-neutral-800 dark:text-neutral-100 break-words">{label}</legend>
      <div>
        <label htmlFor={searchId} className="sr-only">{`${label}: ${searchPlaceholder}`}</label>
        <input id={searchId} type="search" value={q} onChange={(ev) => setQ(ev.target.value)}
          placeholder={searchPlaceholder} aria-label={`${label}: ${searchPlaceholder}`}
          className="w-full border border-neutral-300 dark:border-neutral-600 rounded-sm px-3 py-1.5 text-sm bg-white dark:bg-neutral-900 text-neutral-900 dark:text-neutral-50 focus:outline-none" />
      </div>
      <div>
        <label htmlFor={selectId} className="sr-only">{label}</label>
        <select id={selectId} aria-label={label} value={value} onChange={(ev) => onChange(ev.target.value)} size={1}
          className={`w-full min-w-0 border border-neutral-300 dark:border-neutral-600 rounded-sm px-3 py-1.5 text-sm bg-white dark:bg-neutral-900 text-neutral-900 dark:text-neutral-50 focus:outline-none ${selectMono ? 'font-mono' : ''}`}>
          {options.map((e) => <option key={e.id} value={e.id}>{e.label}</option>)}
        </select>
        <div className="text-xs text-neutral-500 dark:text-neutral-400 mt-1" aria-live="polite">
          {showingText(options.length, total, selectedForced)}
        </div>
      </div>
      {selectedMeta}
      {major && (
        <div className="space-y-1.5">
          {/* The expand toggle sits above the option grid, not after it,
              so it stays reachable however many options are shown.
              Major charsets are a fixed candidate set, so they are a
              ruled grid of cells (name + note), not a row of pills. */}
          <div className="flex flex-wrap items-center justify-between gap-2">
            <span className="text-xs font-semibold text-neutral-600 dark:text-neutral-300">{major.label}</span>
            <span className="flex gap-1.5">
              {majorOpen && (hiddenOptionCount > 0 || majorExpanded) && (
                <button type="button" aria-expanded={majorExpanded} onClick={() => setMajorExpanded(!majorExpanded)}
                  className="px-2 py-1 text-xs rounded-sm border border-neutral-300 dark:border-neutral-600 bg-neutral-50 dark:bg-neutral-800 text-neutral-800 dark:text-neutral-200 hover:bg-neutral-100 dark:hover:bg-neutral-700 focus:outline-none">
                  {majorExpanded ? major.showLessLabel : `${major.showMoreLabel} (+${hiddenOptionCount})`}
                </button>
              )}
              <button type="button" aria-expanded={majorOpen} onClick={() => setMajorOpen(!majorOpen)}
                className="px-2 py-1 text-xs rounded-sm border border-neutral-300 dark:border-neutral-600 bg-neutral-50 dark:bg-neutral-800 text-neutral-800 dark:text-neutral-200 hover:bg-neutral-100 dark:hover:bg-neutral-700 focus:outline-none">
                {majorOpen ? (major.closeLabel ?? major.showLessLabel) : (major.openLabel ?? major.showMoreLabel)}
              </button>
            </span>
          </div>
          {majorOpen && (
          <div className="grid grid-cols-2 gap-px border border-neutral-300 dark:border-neutral-600 bg-neutral-300 dark:bg-neutral-600" role="group" aria-label={`${label}: ${major.label}`}>
            {visibleOptions.map((c) => (
              <button key={c.id} type="button" onClick={() => onChange(c.id)} aria-pressed={value === c.id}
                aria-label={c.ariaLabel}
                className={`px-2.5 py-2 text-left break-words min-w-0 focus:outline-none ${value === c.id
                  ? 'bg-neutral-100 dark:bg-neutral-800 text-neutral-900 dark:text-neutral-50 tg-selected'
                  : 'bg-white dark:bg-neutral-900 text-neutral-800 dark:text-neutral-100 hover:bg-neutral-50 dark:hover:bg-neutral-800'}`}>
                <span className={`block text-xs ${value === c.id ? 'font-bold' : 'font-medium'}`}>{c.label}</span>
                {c.note && (
                  <span className={`block text-[11px] mt-0.5 ${value === c.id ? 'text-neutral-700' : 'text-neutral-500 dark:text-neutral-400'}`}>{c.note}</span>
                )}
              </button>
            ))}
          </div>
          )}
        </div>
      )}
    </fieldset>
  );
}

// ------------------------------------------------------------ URL + session state

export function readSessionState<T>(key: string): Partial<T> | null {
  try {
    const raw = window.sessionStorage.getItem(key);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as unknown;
    return parsed && typeof parsed === 'object' ? (parsed as Partial<T>) : null;
  } catch {
    return null;
  }
}

/**
 * Keep input/selection in the URL and sessionStorage, symmetrically for
 * all three tabs:
 * - every change is saved to sessionStorage immediately, so leaving
 *   to another tab and coming back restores it;
 * - once changes settle, one pushState entry with the new state is
 *   added to the URL (no history spam while typing, and no
 *   replaceState overwriting the entry back should return to), so the
 *   browser back button returns to the previous input/selection;
 * - popstate hands the restored query string to `onPopState`.
 *
 * Visited tabs stay mounted but hidden, so only the active tab may
 * touch history: a hidden tab must not react to popstate meant for
 * another tab, nor overwrite the visible tab's URL when its async
 * loading finishes. History writes also preserve the existing
 * history state (App's { tab, scrollY }) instead of passing null,
 * which would erase the scroll position back should restore.
 */
export function useHistorySync(opts: {
  query: string;
  sessionKey: string;
  sessionValue: unknown;
  enabled: boolean;
  /** Whether this tab is the one currently shown. */
  active: boolean;
  /** This tab's `tab` query value, to ignore foreign popstate. */
  tab: string;
  onPopState: (search: string) => void;
}): void {
  const { query, sessionKey, sessionValue, enabled, active, tab } = opts;
  const onPopRef = useRef(opts.onPopState);
  onPopRef.current = opts.onPopState;
  const lastPushedRef = useRef<string | null>(null);
  const suppressPushUntilRef = useRef(0);
  const prevActiveRef = useRef(active);
  const activationSyncRef = useRef(false);

  // Becoming visible again needs one normalization pass (below), not
  // a push: the entry App just pushed for this tab is bare (?tab=…)
  // and should be completed in place with this tab's saved query.
  useEffect(() => {
    if (active && !prevActiveRef.current) activationSyncRef.current = true;
    prevActiveRef.current = active;
  }, [active]);

  useEffect(() => {
    if (typeof window === 'undefined' || !active) return;
    const onPopState = () => {
      // Ignore entries for other tabs: App switches the active tab
      // from the same event, but this listener still belongs to the
      // previously shown tab at dispatch time.
      if (new URLSearchParams(window.location.search).get('tab') !== tab) return;
      // The state applied from this popstate must not push a new entry.
      suppressPushUntilRef.current = Date.now() + 300;
      lastPushedRef.current = window.location.search;
      onPopRef.current(window.location.search);
    };
    window.addEventListener('popstate', onPopState);
    return () => window.removeEventListener('popstate', onPopState);
  }, [active, tab]);

  const sessionJson = JSON.stringify(sessionValue);
  useEffect(() => {
    if (typeof window === 'undefined' || !enabled) return;
    try {
      window.sessionStorage.setItem(sessionKey, sessionJson);
    } catch {
      // Storage full/blocked: URL sync below still applies.
    }
    if (!active) return;
    // Preserve App's { tab, scrollY } (and any other fields) instead
    // of erasing it with null. On replace, keep the entry's saved
    // scrollY; on push, record where the user currently is.
    const mergedState = (forPush: boolean) => {
      const cur: unknown = window.history.state;
      const base = cur && typeof cur === 'object' ? (cur as Record<string, unknown>) : {};
      const keepScroll = !forPush && base.tab === tab && typeof base.scrollY === 'number';
      return { ...base, tab, scrollY: keepScroll ? base.scrollY : window.scrollY };
    };
    const replaceQuery = () => {
      if (window.location.search !== query) {
        window.history.replaceState(mergedState(false), '', `${window.location.pathname}${query}`);
      }
      lastPushedRef.current = query;
    };
    if (activationSyncRef.current) {
      activationSyncRef.current = false;
      const params = new URLSearchParams(window.location.search);
      if (params.get('tab') !== tab) return;
      const bare = ![...params.keys()].some((k) => k !== 'tab' && k !== 'a' && k !== 'b');
      if (bare) {
        // Tab-click / selection navigation entry: complete it in
        // place with this tab's query, no extra back-button stop.
        // The in-memory (edited) state wins here.
        replaceQuery();
      } else {
        // Entry already carries this tab's state: we arrived via
        // back/forward while this tab was hidden, so its popstate
        // listener was not registered and never applied the URL.
        // Apply it now, exactly like a popstate for the visible tab,
        // and never overwrite the entry with the in-memory state.
        suppressPushUntilRef.current = Date.now() + 300;
        lastPushedRef.current = window.location.search;
        if (window.location.search !== query) {
          onPopRef.current(window.location.search);
        }
      }
      return;
    }
    if (lastPushedRef.current === null) {
      // First sync after mount only normalizes the URL (session restore /
      // deep link); it is not a user navigation, so no back-button stop.
      replaceQuery();
      return;
    }
    if (Date.now() < suppressPushUntilRef.current) {
      // State just applied from popstate: normalize in place, never push
      // (pushing here would destroy the forward history).
      replaceQuery();
      return;
    }
    if (query === lastPushedRef.current) return;
    // Do NOT replaceState on every keystroke: that would overwrite the
    // sealed history entry the back button should return to. Instead,
    // once changes settle, push exactly one entry with the new state.
    // sessionStorage above is already up to date for tab switches.
    // The timer is cleared if the tab is hidden before it fires, and
    // re-checks the visible tab before pushing.
    const timer = window.setTimeout(() => {
      if (query === lastPushedRef.current) return;
      if (new URLSearchParams(window.location.search).get('tab') !== tab) return;
      window.history.pushState(mergedState(true), '', `${window.location.pathname}${query}`);
      lastPushedRef.current = query;
    }, 900);
    return () => window.clearTimeout(timer);
  }, [query, sessionKey, sessionJson, enabled, active, tab]);
}

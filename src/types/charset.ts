export type ModelType =
  | 'SBCS_7BIT'
  | 'SBCS_8BIT'
  | 'EBCDIC_SBCS'
  | 'MBCS'
  | 'STATEFUL_7BIT'
  | 'UTF'
  | 'EBCDIC_DBCS'
  | 'EBCDIC_STATEFUL'
  | 'ISO2022_ARIB';

export interface CharsetAlias {
  id: string;
  name: string;
  source: string;
  source_file: string;
}

export interface CanonicalCharset {
  id: string;
  name: string;
  source: string;
  source_file: string;
  model_type: ModelType;
  charset_family: string;
  mb_cur_min: number;
  mb_cur_max: number;
  is_7bit: boolean;
  decode_sig: string;
  exact_sig: string;
  defined_count: number;
  hole_count: number;
  holes: number[];
  slots?: Array<number | number[] | null>; // 256 slots: codepoint, codepoint sequence, or null (hole)
  slot_flags?: number[]; // 0=roundtrip(|0), 1=fallback(|1), 3=reverse-fallback(|3)
  fallback_count: number;
  rev_fallback_count: number;
  many_to_one_count: number;
  self_roundtrip_safe: boolean;
  c0_count: number;
  c1_count: number;
  c0_hijacked: [number, number][]; // [byte, unicode]
  c1_graphic: [number, number][]; // [byte, unicode]
  ctrl_zero: boolean;
  ctrl_map?: Record<string, number>;
  aliases: CharsetAlias[];
  alias_count: number;
}

export interface AnalysisStats {
  raw_total: number;
  canonical_total: number;
  decode_distinct_total: number;
  exact_merged_groups: number;
  source_counts: Record<string, number>;
  model_counts: Record<string, number>;
  pair_counts_directed: Record<string, number>;
  one_way_count: number;
  bidir_cliques: {
    level1: number;
    level2: number;
    level3: number;
  };
}

export interface OneWayPairSummary {
  from_id: string;
  from_name: string;
  to_id: string;
  to_name: string;
  level: number;
  pass_code: string;
  reverse_fail_code: string;
  reverse_fail_detail: string;
}

export interface ExplorerBundle {
  stats: AnalysisStats;
  charsets: CanonicalCharset[];
  matrix_rows: string[];
  bidir_clusters: {
    level1: string[][];
    level2: string[][];
    level3: string[][];
  };
  one_way_pairs_summary: OneWayPairSummary[];
  mbcs_pair_reasons: Record<string, [number, string, string]>;
}

export interface CjkTableData {
  label: string;
  kind: string;
  pairs: [string, number][];
}

export type CjkTablesMap = Record<string, CjkTableData>;

export interface LeanFileEntry {
  path: string;
  content: string;
  lines: number;
}

export interface LeanTheoremEntry {
  name: string;
  category: string;
  summary: string;
}

export interface AnomaliesAndProofsBundle {
  anomalies: {
    c0_hijackers: Array<{
      id: string;
      name: string;
      source: string;
      count: number;
      sample: [number, number][];
      c0_count: number;
      c1_count: number;
    }>;
    ctrl_zeros: Array<{
      id: string;
      name: string;
      source: string;
      model_type: string;
      defined_count: number;
      hole_count: number;
    }>;
    hybrid_c1: Array<{
      id: string;
      name: string;
      source: string;
      c1_count: number;
      c1_graphic_count: number;
      hole_count: number;
      sample_graphic: [number, number][];
    }>;
    self_unsafe: Array<{
      id: string;
      name: string;
      source: string;
      model_type: string;
      fallback_count: number;
      rev_fallback_count: number;
      many_to_one_count: number;
    }>;
    many_holes: Array<{
      id: string;
      name: string;
      source: string;
      hole_count: number;
      holes: number[];
    }>;
    summary_counts: {
      c0_hijackers: number;
      ctrl_zeros: number;
      hybrid_c1: number;
      self_unsafe: number;
      with_holes: number;
    };
  };
  lean_proofs: {
    toolchain: string;
    theorems: LeanTheoremEntry[];
    files: LeanFileEntry[];
    proof_log: string;
  };
}

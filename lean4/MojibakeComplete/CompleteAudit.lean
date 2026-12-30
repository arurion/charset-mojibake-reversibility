/-
  MojibakeComplete.CompleteAudit
  Global aggregation and axiom audit across all 1,210 canonical encodings (1,464,100 directed pairs).
  Zero sorryAx, zero native_decide (Lean.ofReduceBool).
-/
import MojibakeComplete.SBCSAll
import MojibakeComplete.SBCSVerified
import MojibakeComplete.SBCSPairs.Shard01
import MojibakeComplete.SBCSPairs.Shard02
import MojibakeComplete.SBCSPairs.Shard03
import MojibakeComplete.SBCSPairs.Shard04
import MojibakeComplete.SBCSPairs.Shard05
import MojibakeComplete.SBCSPairs.Shard06
import MojibakeComplete.SBCSPairs.Shard07
import MojibakeComplete.SBCSPairs.Shard08
import MojibakeComplete.SBCSPairs.Shard09
import MojibakeComplete.SBCSPairs.Shard10
import MojibakeComplete.AlgoAll
import MojibakeComplete.MBCSAll
import MojibakeComplete.CrossPairs.Shard01
import MojibakeComplete.CrossPairs.Shard02
import MojibakeComplete.CrossPairs.Shard03
import MojibakeComplete.CrossPairs.Shard04
import MojibakeComplete.CrossPairs.Shard05
import MojibakeComplete.CrossPairs.Shard06
import MojibakeComplete.CrossPairs.Shard07
import MojibakeComplete.CrossPairs.Shard08
import MojibakeComplete.CrossPairs.Shard09
import MojibakeComplete.CrossPairs.Shard10
import MojibakeComplete.CrossPairs.Shard11
import MojibakeComplete.CrossPairs.Shard12
import MojibakeComplete.SmallMBCSPairs
import MojibakeComplete.MBCSCounterexamples

namespace MojibakeComplete.CompleteAudit

def add4 (a b : Nat × Nat × Nat × Nat) : Nat × Nat × Nat × Nat :=
  (a.1 + b.1, a.2.1 + b.2.1, a.2.2.1 + b.2.2.1, a.2.2.2 + b.2.2.2)

def sum4 (xs : List (Nat × Nat × Nat × Nat)) : Nat × Nat × Nat × Nat :=
  xs.foldl add4 (0, 0, 0, 0)

def sbcsOffTotals : Nat × Nat × Nat × Nat :=
  sum4 [MojibakeComplete.SBCSPairs.Shard01.shardTotal, MojibakeComplete.SBCSPairs.Shard02.shardTotal, MojibakeComplete.SBCSPairs.Shard03.shardTotal, MojibakeComplete.SBCSPairs.Shard04.shardTotal, MojibakeComplete.SBCSPairs.Shard05.shardTotal, MojibakeComplete.SBCSPairs.Shard06.shardTotal, MojibakeComplete.SBCSPairs.Shard07.shardTotal, MojibakeComplete.SBCSPairs.Shard08.shardTotal, MojibakeComplete.SBCSPairs.Shard09.shardTotal, MojibakeComplete.SBCSPairs.Shard10.shardTotal]

def m2sTotals : Nat × Nat × Nat × Nat := sum4 [MojibakeComplete.CrossPairs.Shard01.tallyM2S, MojibakeComplete.CrossPairs.Shard02.tallyM2S, MojibakeComplete.CrossPairs.Shard03.tallyM2S, MojibakeComplete.CrossPairs.Shard04.tallyM2S, MojibakeComplete.CrossPairs.Shard05.tallyM2S, MojibakeComplete.CrossPairs.Shard06.tallyM2S, MojibakeComplete.CrossPairs.Shard07.tallyM2S, MojibakeComplete.CrossPairs.Shard08.tallyM2S, MojibakeComplete.CrossPairs.Shard09.tallyM2S, MojibakeComplete.CrossPairs.Shard10.tallyM2S, MojibakeComplete.CrossPairs.Shard11.tallyM2S, MojibakeComplete.CrossPairs.Shard12.tallyM2S]
def s2mTotals : Nat × Nat × Nat × Nat := sum4 [MojibakeComplete.CrossPairs.Shard01.tallyS2M, MojibakeComplete.CrossPairs.Shard02.tallyS2M, MojibakeComplete.CrossPairs.Shard03.tallyS2M, MojibakeComplete.CrossPairs.Shard04.tallyS2M, MojibakeComplete.CrossPairs.Shard05.tallyS2M, MojibakeComplete.CrossPairs.Shard06.tallyS2M, MojibakeComplete.CrossPairs.Shard07.tallyS2M, MojibakeComplete.CrossPairs.Shard08.tallyS2M, MojibakeComplete.CrossPairs.Shard09.tallyS2M, MojibakeComplete.CrossPairs.Shard10.tallyS2M, MojibakeComplete.CrossPairs.Shard11.tallyS2M, MojibakeComplete.CrossPairs.Shard12.tallyS2M]
def m2aTotals : Nat × Nat × Nat × Nat := sum4 [MojibakeComplete.CrossPairs.Shard01.tallyM2A, MojibakeComplete.CrossPairs.Shard02.tallyM2A, MojibakeComplete.CrossPairs.Shard03.tallyM2A, MojibakeComplete.CrossPairs.Shard04.tallyM2A, MojibakeComplete.CrossPairs.Shard05.tallyM2A, MojibakeComplete.CrossPairs.Shard06.tallyM2A, MojibakeComplete.CrossPairs.Shard07.tallyM2A, MojibakeComplete.CrossPairs.Shard08.tallyM2A, MojibakeComplete.CrossPairs.Shard09.tallyM2A, MojibakeComplete.CrossPairs.Shard10.tallyM2A, MojibakeComplete.CrossPairs.Shard11.tallyM2A, MojibakeComplete.CrossPairs.Shard12.tallyM2A]
def a2mTotals : Nat × Nat × Nat × Nat := sum4 [MojibakeComplete.CrossPairs.Shard01.tallyA2M, MojibakeComplete.CrossPairs.Shard02.tallyA2M, MojibakeComplete.CrossPairs.Shard03.tallyA2M, MojibakeComplete.CrossPairs.Shard04.tallyA2M, MojibakeComplete.CrossPairs.Shard05.tallyA2M, MojibakeComplete.CrossPairs.Shard06.tallyA2M, MojibakeComplete.CrossPairs.Shard07.tallyA2M, MojibakeComplete.CrossPairs.Shard08.tallyA2M, MojibakeComplete.CrossPairs.Shard09.tallyA2M, MojibakeComplete.CrossPairs.Shard10.tallyA2M, MojibakeComplete.CrossPairs.Shard11.tallyA2M, MojibakeComplete.CrossPairs.Shard12.tallyA2M]
def m2mRefuteTotals : Nat × Nat × Nat × Nat := sum4 [MojibakeComplete.CrossPairs.Shard01.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard02.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard03.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard04.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard05.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard06.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard07.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard08.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard09.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard10.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard11.tallyM2MRefute, MojibakeComplete.CrossPairs.Shard12.tallyM2MRefute]

theorem total_canonical_encodings :
    MojibakeComplete.SBCSAll.allSbcsSigs.length + MojibakeComplete.AlgoAll.allAlgoSigs.length + MojibakeComplete.MBCSAll.allMbcsSigs.length = 1210 := by
  rw [MojibakeComplete.SBCSAll.all_sbcs_count, MojibakeComplete.AlgoAll.all_algo_count, MojibakeComplete.MBCSAll.all_mbcs_count]

theorem sbcs_off_totals_ok : sbcsOffTotals = (375366, 181313, 85315, 84762) := by
  unfold sbcsOffTotals; rw [MojibakeComplete.SBCSPairs.Shard01.sbcs_pairs_shard_01, MojibakeComplete.SBCSPairs.Shard02.sbcs_pairs_shard_02, MojibakeComplete.SBCSPairs.Shard03.sbcs_pairs_shard_03, MojibakeComplete.SBCSPairs.Shard04.sbcs_pairs_shard_04, MojibakeComplete.SBCSPairs.Shard05.sbcs_pairs_shard_05, MojibakeComplete.SBCSPairs.Shard06.sbcs_pairs_shard_06, MojibakeComplete.SBCSPairs.Shard07.sbcs_pairs_shard_07, MojibakeComplete.SBCSPairs.Shard08.sbcs_pairs_shard_08, MojibakeComplete.SBCSPairs.Shard09.sbcs_pairs_shard_09, MojibakeComplete.SBCSPairs.Shard10.sbcs_pairs_shard_10]; rfl
theorem m2s_totals_ok : m2sTotals = (149619, 73261, 50369, 14212) := by
  unfold m2sTotals; rw [MojibakeComplete.CrossPairs.Shard01.m2s_ok, MojibakeComplete.CrossPairs.Shard02.m2s_ok, MojibakeComplete.CrossPairs.Shard03.m2s_ok, MojibakeComplete.CrossPairs.Shard04.m2s_ok, MojibakeComplete.CrossPairs.Shard05.m2s_ok, MojibakeComplete.CrossPairs.Shard06.m2s_ok, MojibakeComplete.CrossPairs.Shard07.m2s_ok, MojibakeComplete.CrossPairs.Shard08.m2s_ok, MojibakeComplete.CrossPairs.Shard09.m2s_ok, MojibakeComplete.CrossPairs.Shard10.m2s_ok, MojibakeComplete.CrossPairs.Shard11.m2s_ok, MojibakeComplete.CrossPairs.Shard12.m2s_ok]; rfl
theorem s2m_totals_ok : s2mTotals = (268460, 712, 11508, 6781) := by
  unfold s2mTotals; rw [MojibakeComplete.CrossPairs.Shard01.s2m_ok, MojibakeComplete.CrossPairs.Shard02.s2m_ok, MojibakeComplete.CrossPairs.Shard03.s2m_ok, MojibakeComplete.CrossPairs.Shard04.s2m_ok, MojibakeComplete.CrossPairs.Shard05.s2m_ok, MojibakeComplete.CrossPairs.Shard06.s2m_ok, MojibakeComplete.CrossPairs.Shard07.s2m_ok, MojibakeComplete.CrossPairs.Shard08.s2m_ok, MojibakeComplete.CrossPairs.Shard09.s2m_ok, MojibakeComplete.CrossPairs.Shard10.s2m_ok, MojibakeComplete.CrossPairs.Shard11.s2m_ok, MojibakeComplete.CrossPairs.Shard12.s2m_ok]; rfl
theorem m2a_totals_ok : m2aTotals = (6511, 42, 187, 0) := by
  unfold m2aTotals; rw [MojibakeComplete.CrossPairs.Shard01.m2a_ok, MojibakeComplete.CrossPairs.Shard02.m2a_ok, MojibakeComplete.CrossPairs.Shard03.m2a_ok, MojibakeComplete.CrossPairs.Shard04.m2a_ok, MojibakeComplete.CrossPairs.Shard05.m2a_ok, MojibakeComplete.CrossPairs.Shard06.m2a_ok, MojibakeComplete.CrossPairs.Shard07.m2a_ok, MojibakeComplete.CrossPairs.Shard08.m2a_ok, MojibakeComplete.CrossPairs.Shard09.m2a_ok, MojibakeComplete.CrossPairs.Shard10.m2a_ok, MojibakeComplete.CrossPairs.Shard11.m2a_ok, MojibakeComplete.CrossPairs.Shard12.m2a_ok]; rfl
theorem a2m_totals_ok : a2mTotals = (4296, 1870, 339, 235) := by
  unfold a2mTotals; rw [MojibakeComplete.CrossPairs.Shard01.a2m_ok, MojibakeComplete.CrossPairs.Shard02.a2m_ok, MojibakeComplete.CrossPairs.Shard03.a2m_ok, MojibakeComplete.CrossPairs.Shard04.a2m_ok, MojibakeComplete.CrossPairs.Shard05.a2m_ok, MojibakeComplete.CrossPairs.Shard06.a2m_ok, MojibakeComplete.CrossPairs.Shard07.a2m_ok, MojibakeComplete.CrossPairs.Shard08.a2m_ok, MojibakeComplete.CrossPairs.Shard09.a2m_ok, MojibakeComplete.CrossPairs.Shard10.a2m_ok, MojibakeComplete.CrossPairs.Shard11.a2m_ok, MojibakeComplete.CrossPairs.Shard12.a2m_ok]; rfl
theorem m2m_refute_totals_ok : m2mRefuteTotals = (130, 207, 94600, 18632) := by
  unfold m2mRefuteTotals; rw [MojibakeComplete.CrossPairs.Shard01.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard02.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard03.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard04.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard05.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard06.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard07.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard08.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard09.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard10.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard11.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard12.m2m_refute_ok]; rfl

-- Axiom audit on core & aggregate theorems (must show ONLY [propext, Classical.choice, Quot.sound] / [propext, Quot.sound]):
#print axioms Mojibake.FastSBCS.sbcs_self_sound
#print axioms Mojibake.FastSBCS.sbcs_pair_sound
#print axioms Mojibake.Algorithmic.algoToSbcs_cond1_sound
#print axioms Mojibake.MBCSModel.mbcsToSbcs_cond1_sound
#print axioms MojibakeComplete.SBCS.Shard01.shard_verified
#print axioms MojibakeComplete.SBCSVerified.all_sbcs_shards_verified
#print axioms MojibakeComplete.SBCSPairs.Shard01.sbcs_pairs_shard_01
#print axioms MojibakeComplete.AlgoAll.algo_to_sbcs_all
#print axioms MojibakeComplete.AlgoAll.sbcs_to_algo_all
#print axioms MojibakeComplete.CrossPairs.Shard01.m2s_ok
#print axioms MojibakeComplete.CrossPairs.Shard01.m2m_refute_ok
#print axioms MojibakeComplete.MBCSWords.Shard01.verify_words_5
#print axioms MojibakeComplete.SmallMBCSPairs.small_pair_267_292
#print axioms MojibakeComplete.MBCSCounterexamples.all_mbcs_utf8_witnesses_fail
#print axioms MojibakeComplete.MBCSCounterexamples.key_mbcs_witness_count
#print axioms total_canonical_encodings
#print axioms sbcs_off_totals_ok
#print axioms m2s_totals_ok
#print axioms s2m_totals_ok
#print axioms m2a_totals_ok
#print axioms a2m_totals_ok
#print axioms m2m_refute_totals_ok

end MojibakeComplete.CompleteAudit

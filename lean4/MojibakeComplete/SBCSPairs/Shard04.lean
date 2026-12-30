/- Combined SBCS×SBCS off-diagonal verification shard 04 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard04A
import MojibakeComplete.SBCSPairs.Shard04B

namespace MojibakeComplete.SBCSPairs.Shard04

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard04A.add4 MojibakeComplete.SBCSPairs.Shard04A.partTotal MojibakeComplete.SBCSPairs.Shard04B.partTotal

theorem sbcs_pairs_shard_04 : shardTotal = (23763, 14854, 18287, 16368) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard04A.part_ok, MojibakeComplete.SBCSPairs.Shard04B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard04

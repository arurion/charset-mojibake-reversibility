/- Combined SBCS×SBCS off-diagonal verification shard 05 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard05A
import MojibakeComplete.SBCSPairs.Shard05B

namespace MojibakeComplete.SBCSPairs.Shard05

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard05A.add4 MojibakeComplete.SBCSPairs.Shard05A.partTotal MojibakeComplete.SBCSPairs.Shard05B.partTotal

theorem sbcs_pairs_shard_05 : shardTotal = (40329, 19739, 5214, 7990) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard05A.part_ok, MojibakeComplete.SBCSPairs.Shard05B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard05

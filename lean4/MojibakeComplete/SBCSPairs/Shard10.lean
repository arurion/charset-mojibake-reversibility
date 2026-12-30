/- Combined SBCS×SBCS off-diagonal verification shard 10 (79 × 853). -/
import MojibakeComplete.SBCSPairs.Shard10A
import MojibakeComplete.SBCSPairs.Shard10B

namespace MojibakeComplete.SBCSPairs.Shard10

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard10A.add4 MojibakeComplete.SBCSPairs.Shard10A.partTotal MojibakeComplete.SBCSPairs.Shard10B.partTotal

theorem sbcs_pairs_shard_10 : shardTotal = (38124, 16385, 7170, 5629) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard10A.part_ok, MojibakeComplete.SBCSPairs.Shard10B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard10

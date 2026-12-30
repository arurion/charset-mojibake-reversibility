/- Combined SBCS×SBCS off-diagonal verification shard 09 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard09A
import MojibakeComplete.SBCSPairs.Shard09B

namespace MojibakeComplete.SBCSPairs.Shard09

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard09A.add4 MojibakeComplete.SBCSPairs.Shard09A.partTotal MojibakeComplete.SBCSPairs.Shard09B.partTotal

theorem sbcs_pairs_shard_09 : shardTotal = (40366, 17852, 8085, 6969) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard09A.part_ok, MojibakeComplete.SBCSPairs.Shard09B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard09

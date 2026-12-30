/- Combined SBCS×SBCS off-diagonal verification shard 08 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard08A
import MojibakeComplete.SBCSPairs.Shard08B

namespace MojibakeComplete.SBCSPairs.Shard08

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard08A.add4 MojibakeComplete.SBCSPairs.Shard08A.partTotal MojibakeComplete.SBCSPairs.Shard08B.partTotal

theorem sbcs_pairs_shard_08 : shardTotal = (40860, 18279, 9697, 4436) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard08A.part_ok, MojibakeComplete.SBCSPairs.Shard08B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard08

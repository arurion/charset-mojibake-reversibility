/- Combined SBCS×SBCS off-diagonal verification shard 03 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard03A
import MojibakeComplete.SBCSPairs.Shard03B

namespace MojibakeComplete.SBCSPairs.Shard03

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard03A.add4 MojibakeComplete.SBCSPairs.Shard03A.partTotal MojibakeComplete.SBCSPairs.Shard03B.partTotal

theorem sbcs_pairs_shard_03 : shardTotal = (31209, 18772, 10960, 12331) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard03A.part_ok, MojibakeComplete.SBCSPairs.Shard03B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard03

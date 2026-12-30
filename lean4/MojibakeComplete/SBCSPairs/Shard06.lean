/- Combined SBCS×SBCS off-diagonal verification shard 06 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard06A
import MojibakeComplete.SBCSPairs.Shard06B

namespace MojibakeComplete.SBCSPairs.Shard06

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard06A.add4 MojibakeComplete.SBCSPairs.Shard06A.partTotal MojibakeComplete.SBCSPairs.Shard06B.partTotal

theorem sbcs_pairs_shard_06 : shardTotal = (40284, 16336, 9592, 7060) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard06A.part_ok, MojibakeComplete.SBCSPairs.Shard06B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard06

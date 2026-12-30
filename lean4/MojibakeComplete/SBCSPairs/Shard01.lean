/- Combined SBCS×SBCS off-diagonal verification shard 01 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard01A
import MojibakeComplete.SBCSPairs.Shard01B

namespace MojibakeComplete.SBCSPairs.Shard01

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard01A.add4 MojibakeComplete.SBCSPairs.Shard01A.partTotal MojibakeComplete.SBCSPairs.Shard01B.partTotal

theorem sbcs_pairs_shard_01 : shardTotal = (39394, 21159, 4314, 8405) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard01A.part_ok, MojibakeComplete.SBCSPairs.Shard01B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard01

/- Combined SBCS×SBCS off-diagonal verification shard 02 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard02A
import MojibakeComplete.SBCSPairs.Shard02B

namespace MojibakeComplete.SBCSPairs.Shard02

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard02A.add4 MojibakeComplete.SBCSPairs.Shard02A.partTotal MojibakeComplete.SBCSPairs.Shard02B.partTotal

theorem sbcs_pairs_shard_02 : shardTotal = (40830, 20868, 439, 11135) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard02A.part_ok, MojibakeComplete.SBCSPairs.Shard02B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard02

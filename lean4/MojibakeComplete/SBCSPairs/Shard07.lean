/- Combined SBCS×SBCS off-diagonal verification shard 07 (86 × 853). -/
import MojibakeComplete.SBCSPairs.Shard07A
import MojibakeComplete.SBCSPairs.Shard07B

namespace MojibakeComplete.SBCSPairs.Shard07

def shardTotal : Nat × Nat × Nat × Nat :=
  MojibakeComplete.SBCSPairs.Shard07A.add4 MojibakeComplete.SBCSPairs.Shard07A.partTotal MojibakeComplete.SBCSPairs.Shard07B.partTotal

theorem sbcs_pairs_shard_07 : shardTotal = (40207, 17069, 11557, 4439) := by
  unfold shardTotal; rw [MojibakeComplete.SBCSPairs.Shard07A.part_ok, MojibakeComplete.SBCSPairs.Shard07B.part_ok]; rfl

end MojibakeComplete.SBCSPairs.Shard07

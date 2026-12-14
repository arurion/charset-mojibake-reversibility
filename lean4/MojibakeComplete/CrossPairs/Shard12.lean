/- Combined cross-family verification shard 12 (24 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard12A
import MojibakeComplete.CrossPairs.Shard12B

namespace MojibakeComplete.CrossPairs.Shard12

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyM2S MojibakeComplete.CrossPairs.Shard12B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyS2M MojibakeComplete.CrossPairs.Shard12B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyM2A MojibakeComplete.CrossPairs.Shard12B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyA2M MojibakeComplete.CrossPairs.Shard12B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard12B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (11331, 5122, 3311, 708) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard12A.m2s_ok, MojibakeComplete.CrossPairs.Shard12B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (18462, 91, 1584, 335) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard12A.s2m_ok, MojibakeComplete.CrossPairs.Shard12B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (480, 0, 0, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard12A.m2a_ok, MojibakeComplete.CrossPairs.Shard12B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (220, 200, 48, 12) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard12A.a2m_ok, MojibakeComplete.CrossPairs.Shard12B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (12, 12, 6951, 993) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard12A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard12B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard12

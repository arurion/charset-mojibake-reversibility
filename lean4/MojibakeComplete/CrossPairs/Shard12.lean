/- Combined cross-family verification shard 12 (18 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard12A
import MojibakeComplete.CrossPairs.Shard12B

namespace MojibakeComplete.CrossPairs.Shard12

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyM2S MojibakeComplete.CrossPairs.Shard12B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyS2M MojibakeComplete.CrossPairs.Shard12B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyM2A MojibakeComplete.CrossPairs.Shard12B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyA2M MojibakeComplete.CrossPairs.Shard12B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard12A.add4 MojibakeComplete.CrossPairs.Shard12A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard12B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (8583, 4183, 2008, 580) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard12A.m2s_ok, MojibakeComplete.CrossPairs.Shard12B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (13852, 61, 1108, 333) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard12A.s2m_ok, MojibakeComplete.CrossPairs.Shard12B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (360, 0, 0, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard12A.m2a_ok, MojibakeComplete.CrossPairs.Shard12B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (165, 150, 33, 12) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard12A.a2m_ok, MojibakeComplete.CrossPairs.Shard12B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (9, 9, 5280, 768) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard12A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard12B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard12

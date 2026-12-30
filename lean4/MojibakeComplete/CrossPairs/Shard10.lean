/- Combined cross-family verification shard 10 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard10A
import MojibakeComplete.CrossPairs.Shard10B

namespace MojibakeComplete.CrossPairs.Shard10

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard10A.add4 MojibakeComplete.CrossPairs.Shard10A.tallyM2S MojibakeComplete.CrossPairs.Shard10B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard10A.add4 MojibakeComplete.CrossPairs.Shard10A.tallyS2M MojibakeComplete.CrossPairs.Shard10B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard10A.add4 MojibakeComplete.CrossPairs.Shard10A.tallyM2A MojibakeComplete.CrossPairs.Shard10B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard10A.add4 MojibakeComplete.CrossPairs.Shard10A.tallyA2M MojibakeComplete.CrossPairs.Shard10B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard10A.add4 MojibakeComplete.CrossPairs.Shard10A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard10B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (12598, 5033, 6441, 665) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard10A.m2s_ok, MojibakeComplete.CrossPairs.Shard10B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (22845, 48, 1606, 238) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard10A.s2m_ok, MojibakeComplete.CrossPairs.Shard10B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (550, 0, 30, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard10A.m2a_ok, MojibakeComplete.CrossPairs.Shard10B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (333, 190, 51, 6) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard10A.a2m_ok, MojibakeComplete.CrossPairs.Shard10B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (17, 12, 7672, 2072) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard10A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard10B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard10

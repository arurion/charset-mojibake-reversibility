/- Combined cross-family verification shard 04 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard04A
import MojibakeComplete.CrossPairs.Shard04B

namespace MojibakeComplete.CrossPairs.Shard04

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard04A.add4 MojibakeComplete.CrossPairs.Shard04A.tallyM2S MojibakeComplete.CrossPairs.Shard04B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard04A.add4 MojibakeComplete.CrossPairs.Shard04A.tallyS2M MojibakeComplete.CrossPairs.Shard04B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard04A.add4 MojibakeComplete.CrossPairs.Shard04A.tallyM2A MojibakeComplete.CrossPairs.Shard04B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard04A.add4 MojibakeComplete.CrossPairs.Shard04A.tallyA2M MojibakeComplete.CrossPairs.Shard04B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard04A.add4 MojibakeComplete.CrossPairs.Shard04A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard04B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (13228, 5732, 3676, 2101) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard04A.m2s_ok, MojibakeComplete.CrossPairs.Shard04B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (22149, 89, 1325, 1174) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard04A.s2m_ok, MojibakeComplete.CrossPairs.Shard04B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (577, 2, 1, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard04A.m2a_ok, MojibakeComplete.CrossPairs.Shard04B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (239, 260, 39, 42) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard04A.a2m_ok, MojibakeComplete.CrossPairs.Shard04B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (6, 23, 7778, 1966) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard04A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard04B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard04

/- Combined cross-family verification shard 07 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard07A
import MojibakeComplete.CrossPairs.Shard07B

namespace MojibakeComplete.CrossPairs.Shard07

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard07A.add4 MojibakeComplete.CrossPairs.Shard07A.tallyM2S MojibakeComplete.CrossPairs.Shard07B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard07A.add4 MojibakeComplete.CrossPairs.Shard07A.tallyS2M MojibakeComplete.CrossPairs.Shard07B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard07A.add4 MojibakeComplete.CrossPairs.Shard07A.tallyM2A MojibakeComplete.CrossPairs.Shard07B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard07A.add4 MojibakeComplete.CrossPairs.Shard07A.tallyA2M MojibakeComplete.CrossPairs.Shard07B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard07A.add4 MojibakeComplete.CrossPairs.Shard07A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard07B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (13309, 5548, 3847, 2033) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard07A.m2s_ok, MojibakeComplete.CrossPairs.Shard07B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (22586, 44, 905, 1202) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard07A.s2m_ok, MojibakeComplete.CrossPairs.Shard07B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (579, 0, 1, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard07A.m2a_ok, MojibakeComplete.CrossPairs.Shard07B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (294, 220, 24, 42) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard07A.a2m_ok, MojibakeComplete.CrossPairs.Shard07B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (12, 17, 7252, 2492) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard07A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard07B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard07

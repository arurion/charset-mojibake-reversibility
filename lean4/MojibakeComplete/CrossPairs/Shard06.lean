/- Combined cross-family verification shard 06 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard06A
import MojibakeComplete.CrossPairs.Shard06B

namespace MojibakeComplete.CrossPairs.Shard06

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard06A.add4 MojibakeComplete.CrossPairs.Shard06A.tallyM2S MojibakeComplete.CrossPairs.Shard06B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard06A.add4 MojibakeComplete.CrossPairs.Shard06A.tallyS2M MojibakeComplete.CrossPairs.Shard06B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard06A.add4 MojibakeComplete.CrossPairs.Shard06A.tallyM2A MojibakeComplete.CrossPairs.Shard06B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard06A.add4 MojibakeComplete.CrossPairs.Shard06A.tallyA2M MojibakeComplete.CrossPairs.Shard06B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard06A.add4 MojibakeComplete.CrossPairs.Shard06A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard06B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (13706, 6115, 3282, 1634) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard06A.m2s_ok, MojibakeComplete.CrossPairs.Shard06B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (22146, 84, 1587, 920) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard06A.s2m_ok, MojibakeComplete.CrossPairs.Shard06B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (580, 0, 0, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard06A.m2a_ok, MojibakeComplete.CrossPairs.Shard06B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (240, 260, 47, 33) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard06A.a2m_ok, MojibakeComplete.CrossPairs.Shard06B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (12, 17, 8188, 1556) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard06A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard06B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard06

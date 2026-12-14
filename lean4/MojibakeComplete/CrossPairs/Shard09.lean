/- Combined cross-family verification shard 09 (28 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard09A
import MojibakeComplete.CrossPairs.Shard09B

namespace MojibakeComplete.CrossPairs.Shard09

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyM2S MojibakeComplete.CrossPairs.Shard09B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyS2M MojibakeComplete.CrossPairs.Shard09B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyM2A MojibakeComplete.CrossPairs.Shard09B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyA2M MojibakeComplete.CrossPairs.Shard09B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard09B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (11654, 4930, 6725, 575) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard09A.m2s_ok, MojibakeComplete.CrossPairs.Shard09B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (23288, 16, 322, 258) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard09A.s2m_ok, MojibakeComplete.CrossPairs.Shard09B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (554, 0, 6, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard09A.m2a_ok, MojibakeComplete.CrossPairs.Shard09B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (482, 60, 9, 9) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard09A.a2m_ok, MojibakeComplete.CrossPairs.Shard09B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (14, 14, 6175, 3093) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard09A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard09B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard09

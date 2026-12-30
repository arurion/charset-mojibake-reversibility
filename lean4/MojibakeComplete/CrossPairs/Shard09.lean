/- Combined cross-family verification shard 09 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard09A
import MojibakeComplete.CrossPairs.Shard09B

namespace MojibakeComplete.CrossPairs.Shard09

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyM2S MojibakeComplete.CrossPairs.Shard09B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyS2M MojibakeComplete.CrossPairs.Shard09B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyM2A MojibakeComplete.CrossPairs.Shard09B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyA2M MojibakeComplete.CrossPairs.Shard09B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard09A.add4 MojibakeComplete.CrossPairs.Shard09A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard09B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (12232, 5525, 6478, 502) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard09A.m2s_ok, MojibakeComplete.CrossPairs.Shard09B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (23932, 18, 595, 192) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard09A.s2m_ok, MojibakeComplete.CrossPairs.Shard09B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (544, 0, 36, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard09A.m2a_ok, MojibakeComplete.CrossPairs.Shard09B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (476, 80, 18, 6) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard09A.a2m_ok, MojibakeComplete.CrossPairs.Shard09B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (18, 11, 7235, 2509) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard09A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard09B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard09

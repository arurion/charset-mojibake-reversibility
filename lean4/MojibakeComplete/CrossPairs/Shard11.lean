/- Combined cross-family verification shard 11 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard11A
import MojibakeComplete.CrossPairs.Shard11B

namespace MojibakeComplete.CrossPairs.Shard11

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard11A.add4 MojibakeComplete.CrossPairs.Shard11A.tallyM2S MojibakeComplete.CrossPairs.Shard11B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard11A.add4 MojibakeComplete.CrossPairs.Shard11A.tallyS2M MojibakeComplete.CrossPairs.Shard11B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard11A.add4 MojibakeComplete.CrossPairs.Shard11A.tallyM2A MojibakeComplete.CrossPairs.Shard11B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard11A.add4 MojibakeComplete.CrossPairs.Shard11A.tallyA2M MojibakeComplete.CrossPairs.Shard11B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard11A.add4 MojibakeComplete.CrossPairs.Shard11A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard11B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (13296, 5863, 2782, 2796) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard11A.m2s_ok, MojibakeComplete.CrossPairs.Shard11B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (22216, 75, 1000, 1446) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard11A.s2m_ok, MojibakeComplete.CrossPairs.Shard11B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (578, 0, 2, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard11A.m2a_ok, MojibakeComplete.CrossPairs.Shard11B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (255, 250, 24, 51) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard11A.a2m_ok, MojibakeComplete.CrossPairs.Shard11B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (5, 24, 8140, 1604) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard11A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard11B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard11

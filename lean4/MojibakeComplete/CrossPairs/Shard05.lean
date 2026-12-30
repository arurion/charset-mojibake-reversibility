/- Combined cross-family verification shard 05 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard05A
import MojibakeComplete.CrossPairs.Shard05B

namespace MojibakeComplete.CrossPairs.Shard05

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard05A.add4 MojibakeComplete.CrossPairs.Shard05A.tallyM2S MojibakeComplete.CrossPairs.Shard05B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard05A.add4 MojibakeComplete.CrossPairs.Shard05A.tallyS2M MojibakeComplete.CrossPairs.Shard05B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard05A.add4 MojibakeComplete.CrossPairs.Shard05A.tallyM2A MojibakeComplete.CrossPairs.Shard05B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard05A.add4 MojibakeComplete.CrossPairs.Shard05A.tallyA2M MojibakeComplete.CrossPairs.Shard05B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard05A.add4 MojibakeComplete.CrossPairs.Shard05A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard05B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (11773, 5539, 6052, 1373) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard05A.m2s_ok, MojibakeComplete.CrossPairs.Shard05B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (23483, 38, 539, 677) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard05A.s2m_ok, MojibakeComplete.CrossPairs.Shard05B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (502, 0, 78, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard05A.m2a_ok, MojibakeComplete.CrossPairs.Shard05B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (419, 120, 17, 24) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard05A.a2m_ok, MojibakeComplete.CrossPairs.Shard05B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (3, 26, 8356, 1388) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard05A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard05B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard05

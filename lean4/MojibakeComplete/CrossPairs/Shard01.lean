/- Combined cross-family verification shard 01 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard01A
import MojibakeComplete.CrossPairs.Shard01B

namespace MojibakeComplete.CrossPairs.Shard01

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard01A.add4 MojibakeComplete.CrossPairs.Shard01A.tallyM2S MojibakeComplete.CrossPairs.Shard01B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard01A.add4 MojibakeComplete.CrossPairs.Shard01A.tallyS2M MojibakeComplete.CrossPairs.Shard01B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard01A.add4 MojibakeComplete.CrossPairs.Shard01A.tallyM2A MojibakeComplete.CrossPairs.Shard01B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard01A.add4 MojibakeComplete.CrossPairs.Shard01A.tallyA2M MojibakeComplete.CrossPairs.Shard01B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard01A.add4 MojibakeComplete.CrossPairs.Shard01A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard01B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (13561, 9270, 1733, 173) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard01A.m2s_ok, MojibakeComplete.CrossPairs.Shard01B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (24562, 116, 14, 45) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard01A.s2m_ok, MojibakeComplete.CrossPairs.Shard01B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (579, 0, 1, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard01A.m2a_ok, MojibakeComplete.CrossPairs.Shard01B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (580, 0, 0, 0) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard01A.a2m_ok, MojibakeComplete.CrossPairs.Shard01B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (17, 12, 8922, 822) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard01A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard01B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard01

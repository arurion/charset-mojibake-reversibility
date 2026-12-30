/- Combined cross-family verification shard 02 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard02A
import MojibakeComplete.CrossPairs.Shard02B

namespace MojibakeComplete.CrossPairs.Shard02

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard02A.add4 MojibakeComplete.CrossPairs.Shard02A.tallyM2S MojibakeComplete.CrossPairs.Shard02B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard02A.add4 MojibakeComplete.CrossPairs.Shard02A.tallyS2M MojibakeComplete.CrossPairs.Shard02B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard02A.add4 MojibakeComplete.CrossPairs.Shard02A.tallyM2A MojibakeComplete.CrossPairs.Shard02B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard02A.add4 MojibakeComplete.CrossPairs.Shard02A.tallyA2M MojibakeComplete.CrossPairs.Shard02B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard02A.add4 MojibakeComplete.CrossPairs.Shard02A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard02B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (11393, 9122, 3479, 743) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard02A.m2s_ok, MojibakeComplete.CrossPairs.Shard02B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (24131, 21, 418, 167) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard02A.s2m_ok, MojibakeComplete.CrossPairs.Shard02B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (511, 37, 32, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard02A.m2a_ok, MojibakeComplete.CrossPairs.Shard02B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (500, 60, 14, 6) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard02A.a2m_ok, MojibakeComplete.CrossPairs.Shard02B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (8, 21, 8890, 854) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard02A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard02B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard02

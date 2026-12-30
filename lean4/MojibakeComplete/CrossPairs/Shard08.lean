/- Combined cross-family verification shard 08 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard08A
import MojibakeComplete.CrossPairs.Shard08B

namespace MojibakeComplete.CrossPairs.Shard08

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard08A.add4 MojibakeComplete.CrossPairs.Shard08A.tallyM2S MojibakeComplete.CrossPairs.Shard08B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard08A.add4 MojibakeComplete.CrossPairs.Shard08A.tallyS2M MojibakeComplete.CrossPairs.Shard08B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard08A.add4 MojibakeComplete.CrossPairs.Shard08A.tallyM2A MojibakeComplete.CrossPairs.Shard08B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard08A.add4 MojibakeComplete.CrossPairs.Shard08A.tallyA2M MojibakeComplete.CrossPairs.Shard08B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard08A.add4 MojibakeComplete.CrossPairs.Shard08A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard08B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (12654, 5051, 6782, 250) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard08A.m2s_ok, MojibakeComplete.CrossPairs.Shard08B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (23640, 32, 1030, 35) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard08A.s2m_ok, MojibakeComplete.CrossPairs.Shard08B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (574, 0, 6, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard08A.m2a_ok, MojibakeComplete.CrossPairs.Shard08B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (437, 110, 33, 0) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard08A.a2m_ok, MojibakeComplete.CrossPairs.Shard08B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (9, 20, 7456, 2288) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard08A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard08B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard08

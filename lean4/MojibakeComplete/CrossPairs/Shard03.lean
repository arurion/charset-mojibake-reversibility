/- Combined cross-family verification shard 03 (29 Table-MBCS). -/
import MojibakeComplete.CrossPairs.Shard03A
import MojibakeComplete.CrossPairs.Shard03B

namespace MojibakeComplete.CrossPairs.Shard03

def tallyM2S : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard03A.add4 MojibakeComplete.CrossPairs.Shard03A.tallyM2S MojibakeComplete.CrossPairs.Shard03B.tallyM2S
def tallyS2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard03A.add4 MojibakeComplete.CrossPairs.Shard03A.tallyS2M MojibakeComplete.CrossPairs.Shard03B.tallyS2M
def tallyM2A : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard03A.add4 MojibakeComplete.CrossPairs.Shard03A.tallyM2A MojibakeComplete.CrossPairs.Shard03B.tallyM2A
def tallyA2M : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard03A.add4 MojibakeComplete.CrossPairs.Shard03A.tallyA2M MojibakeComplete.CrossPairs.Shard03B.tallyA2M
def tallyM2MRefute : Nat × Nat × Nat × Nat := MojibakeComplete.CrossPairs.Shard03A.add4 MojibakeComplete.CrossPairs.Shard03A.tallyM2MRefute MojibakeComplete.CrossPairs.Shard03B.tallyM2MRefute

theorem m2s_ok : tallyM2S = (13286, 6280, 3809, 1362) := by
  unfold tallyM2S; rw [MojibakeComplete.CrossPairs.Shard03A.m2s_ok, MojibakeComplete.CrossPairs.Shard03B.m2s_ok]; rfl
theorem s2m_ok : tallyS2M = (22918, 86, 1381, 352) := by
  unfold tallyS2M; rw [MojibakeComplete.CrossPairs.Shard03A.s2m_ok, MojibakeComplete.CrossPairs.Shard03B.s2m_ok]; rfl
theorem m2a_ok : tallyM2A = (577, 3, 0, 0) := by
  unfold tallyM2A; rw [MojibakeComplete.CrossPairs.Shard03A.m2a_ok, MojibakeComplete.CrossPairs.Shard03B.m2a_ok]; rfl
theorem a2m_ok : tallyA2M = (358, 170, 39, 13) := by
  unfold tallyA2M; rw [MojibakeComplete.CrossPairs.Shard03A.a2m_ok, MojibakeComplete.CrossPairs.Shard03B.a2m_ok]; rfl
theorem m2m_refute_ok : tallyM2MRefute = (14, 15, 9431, 313) := by
  unfold tallyM2MRefute; rw [MojibakeComplete.CrossPairs.Shard03A.m2m_refute_ok, MojibakeComplete.CrossPairs.Shard03B.m2m_refute_ok]; rfl

end MojibakeComplete.CrossPairs.Shard03

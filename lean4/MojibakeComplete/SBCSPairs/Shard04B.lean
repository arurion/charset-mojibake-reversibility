/- Directed SBCS×SBCS off-diagonal verification shard 04B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard04B

def add4 (a b : Nat × Nat × Nat × Nat) : Nat × Nat × Nat × Nat :=
  (a.1 + b.1, a.2.1 + b.2.1, a.2.2.1 + b.2.2.1, a.2.2.2 + b.2.2.2)

def sum4 (xs : List (Nat × Nat × Nat × Nat)) : Nat × Nat × Nat × Nat :=
  xs.foldl add4 (0, 0, 0, 0)

def tallyOne (a : SBCSSig) (bs : List SBCSSig) : Nat × Nat × Nat × Nat :=
  bs.foldl (fun (c0, c1, c2, c3) b =>
    if a.idx == b.idx then (c0, c1, c2, c3)
    else
      let l := sbcsToSbcsLevel a b
      if l == 0 then (c0 + 1, c1, c2, c3)
      else if l == 1 then (c0, c1 + 1, c2, c3)
      else if l == 2 then (c0, c1, c2 + 1, c3)
      else (c0, c1, c2, c3 + 1)) (0, 0, 0, 0)

def tallyBatch (srcs bs : List SBCSSig) : Nat × Nat × Nat × Nat :=
  srcs.foldl (fun acc s => add4 acc (tallyOne s bs)) (0, 0, 0, 0)

def tallyShards (srcs : List SBCSSig) (shards : List (List SBCSSig)) : Nat × Nat × Nat × Nat :=
  shards.foldl (fun acc bs => add4 acc (tallyBatch srcs bs)) (0, 0, 0, 0)

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard09.sig_638, MojibakeComplete.SBCS.SigShard09.sig_639, MojibakeComplete.SBCS.SigShard09.sig_640, MojibakeComplete.SBCS.SigShard09.sig_641, MojibakeComplete.SBCS.SigShard09.sig_642, MojibakeComplete.SBCS.SigShard09.sig_643, MojibakeComplete.SBCS.SigShard09.sig_644, MojibakeComplete.SBCS.SigShard09.sig_645, MojibakeComplete.SBCS.SigShard09.sig_646, MojibakeComplete.SBCS.SigShard09.sig_647, MojibakeComplete.SBCS.SigShard09.sig_648, MojibakeComplete.SBCS.SigShard09.sig_649, MojibakeComplete.SBCS.SigShard09.sig_650, MojibakeComplete.SBCS.SigShard09.sig_651, MojibakeComplete.SBCS.SigShard09.sig_652]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard09.sig_653, MojibakeComplete.SBCS.SigShard09.sig_654, MojibakeComplete.SBCS.SigShard09.sig_655, MojibakeComplete.SBCS.SigShard09.sig_656, MojibakeComplete.SBCS.SigShard09.sig_657, MojibakeComplete.SBCS.SigShard09.sig_658, MojibakeComplete.SBCS.SigShard09.sig_659, MojibakeComplete.SBCS.SigShard09.sig_660, MojibakeComplete.SBCS.SigShard10.sig_661, MojibakeComplete.SBCS.SigShard10.sig_662, MojibakeComplete.SBCS.SigShard10.sig_663, MojibakeComplete.SBCS.SigShard10.sig_664, MojibakeComplete.SBCS.SigShard10.sig_665, MojibakeComplete.SBCS.SigShard10.sig_666, MojibakeComplete.SBCS.SigShard10.sig_667]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard10.sig_668, MojibakeComplete.SBCS.SigShard10.sig_669, MojibakeComplete.SBCS.SigShard10.sig_670, MojibakeComplete.SBCS.SigShard10.sig_671, MojibakeComplete.SBCS.SigShard10.sig_672, MojibakeComplete.SBCS.SigShard10.sig_673, MojibakeComplete.SBCS.SigShard10.sig_674, MojibakeComplete.SBCS.SigShard10.sig_675, MojibakeComplete.SBCS.SigShard10.sig_676, MojibakeComplete.SBCS.SigShard10.sig_677, MojibakeComplete.SBCS.SigShard10.sig_678, MojibakeComplete.SBCS.SigShard10.sig_679, MojibakeComplete.SBCS.SigShard10.sig_680]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (967, 1193, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (908, 739, 102, 411) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (464, 240, 603, 838) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (312, 18, 1263, 567) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (240, 30, 1338, 552) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (195, 0, 876, 924) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1044, 1116, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1323, 701, 0, 136) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1065, 334, 380, 366) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (909, 172, 668, 411) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (848, 156, 900, 256) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (503, 153, 847, 492) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (869, 861, 2, 140) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1326, 466, 2, 78) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1171, 443, 152, 93) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1086, 593, 136, 57) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1047, 539, 251, 35) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (592, 777, 291, 69) := rfl

def partTotal : Nat × Nat × Nat × Nat := sum4 [
  tallyShards srcs_1 grp_1,
  tallyShards srcs_1 grp_2,
  tallyShards srcs_1 grp_3,
  tallyShards srcs_1 grp_4,
  tallyShards srcs_1 grp_5,
  tallyShards srcs_1 grp_6,
  tallyShards srcs_2 grp_1,
  tallyShards srcs_2 grp_2,
  tallyShards srcs_2 grp_3,
  tallyShards srcs_2 grp_4,
  tallyShards srcs_2 grp_5,
  tallyShards srcs_2 grp_6,
  tallyShards srcs_3 grp_1,
  tallyShards srcs_3 grp_2,
  tallyShards srcs_3 grp_3,
  tallyShards srcs_3 grp_4,
  tallyShards srcs_3 grp_5,
  tallyShards srcs_3 grp_6
]

theorem part_ok : partTotal = (14869, 8531, 7811, 5425) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard04B

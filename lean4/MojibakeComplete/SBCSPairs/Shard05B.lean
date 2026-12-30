/- Directed SBCS×SBCS off-diagonal verification shard 05B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard05B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard11.sig_724, MojibakeComplete.SBCS.SigShard11.sig_725, MojibakeComplete.SBCS.SigShard11.sig_726, MojibakeComplete.SBCS.SigShard11.sig_727, MojibakeComplete.SBCS.SigShard11.sig_728, MojibakeComplete.SBCS.SigShard11.sig_729, MojibakeComplete.SBCS.SigShard11.sig_730, MojibakeComplete.SBCS.SigShard11.sig_731, MojibakeComplete.SBCS.SigShard11.sig_732, MojibakeComplete.SBCS.SigShard12.sig_733, MojibakeComplete.SBCS.SigShard12.sig_734, MojibakeComplete.SBCS.SigShard12.sig_735, MojibakeComplete.SBCS.SigShard12.sig_736, MojibakeComplete.SBCS.SigShard12.sig_737, MojibakeComplete.SBCS.SigShard12.sig_738]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard12.sig_739, MojibakeComplete.SBCS.SigShard12.sig_740, MojibakeComplete.SBCS.SigShard12.sig_741, MojibakeComplete.SBCS.SigShard12.sig_742, MojibakeComplete.SBCS.SigShard12.sig_743, MojibakeComplete.SBCS.SigShard12.sig_744, MojibakeComplete.SBCS.SigShard12.sig_745, MojibakeComplete.SBCS.SigShard12.sig_746, MojibakeComplete.SBCS.SigShard12.sig_747, MojibakeComplete.SBCS.SigShard12.sig_748, MojibakeComplete.SBCS.SigShard12.sig_749, MojibakeComplete.SBCS.SigShard12.sig_750, MojibakeComplete.SBCS.SigShard12.sig_751, MojibakeComplete.SBCS.SigShard12.sig_752, MojibakeComplete.SBCS.SigShard12.sig_753]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard12.sig_754, MojibakeComplete.SBCS.SigShard12.sig_755, MojibakeComplete.SBCS.SigShard12.sig_756, MojibakeComplete.SBCS.SigShard12.sig_757, MojibakeComplete.SBCS.SigShard12.sig_758, MojibakeComplete.SBCS.SigShard12.sig_759, MojibakeComplete.SBCS.SigShard12.sig_760, MojibakeComplete.SBCS.SigShard12.sig_761, MojibakeComplete.SBCS.SigShard12.sig_762, MojibakeComplete.SBCS.SigShard12.sig_763, MojibakeComplete.SBCS.SigShard12.sig_764, MojibakeComplete.SBCS.SigShard12.sig_765, MojibakeComplete.SBCS.SigShard12.sig_766]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1042, 1047, 71, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1529, 591, 40, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1348, 345, 259, 193) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1217, 463, 264, 216) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1175, 289, 515, 181) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (664, 441, 516, 374) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (997, 910, 6, 247) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1500, 513, 4, 143) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1316, 356, 303, 170) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1181, 451, 318, 210) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1141, 358, 556, 105) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (664, 499, 643, 189) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (829, 71, 21, 951) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1245, 66, 15, 546) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1243, 402, 29, 185) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1087, 688, 46, 51) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1032, 774, 52, 14) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (589, 1053, 71, 16) := rfl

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

theorem part_ok : partTotal = (19799, 9317, 3729, 3791) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard05B

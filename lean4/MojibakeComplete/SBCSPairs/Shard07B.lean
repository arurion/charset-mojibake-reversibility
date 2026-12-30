/- Directed SBCS×SBCS off-diagonal verification shard 07B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard07B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard16.sig_896, MojibakeComplete.SBCS.SigShard16.sig_897, MojibakeComplete.SBCS.SigShard16.sig_898, MojibakeComplete.SBCS.SigShard16.sig_899, MojibakeComplete.SBCS.SigShard16.sig_900, MojibakeComplete.SBCS.SigShard16.sig_901, MojibakeComplete.SBCS.SigShard16.sig_902, MojibakeComplete.SBCS.SigShard16.sig_903, MojibakeComplete.SBCS.SigShard16.sig_904, MojibakeComplete.SBCS.SigShard16.sig_905, MojibakeComplete.SBCS.SigShard16.sig_906, MojibakeComplete.SBCS.SigShard16.sig_907, MojibakeComplete.SBCS.SigShard16.sig_908, MojibakeComplete.SBCS.SigShard16.sig_909, MojibakeComplete.SBCS.SigShard16.sig_910]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard16.sig_911, MojibakeComplete.SBCS.SigShard16.sig_912, MojibakeComplete.SBCS.SigShard17.sig_913, MojibakeComplete.SBCS.SigShard17.sig_914, MojibakeComplete.SBCS.SigShard17.sig_915, MojibakeComplete.SBCS.SigShard17.sig_916, MojibakeComplete.SBCS.SigShard17.sig_917, MojibakeComplete.SBCS.SigShard17.sig_918, MojibakeComplete.SBCS.SigShard17.sig_919, MojibakeComplete.SBCS.SigShard17.sig_920, MojibakeComplete.SBCS.SigShard17.sig_921, MojibakeComplete.SBCS.SigShard17.sig_922, MojibakeComplete.SBCS.SigShard17.sig_923, MojibakeComplete.SBCS.SigShard17.sig_924, MojibakeComplete.SBCS.SigShard17.sig_925]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard17.sig_926, MojibakeComplete.SBCS.SigShard17.sig_927, MojibakeComplete.SBCS.SigShard17.sig_928, MojibakeComplete.SBCS.SigShard17.sig_929, MojibakeComplete.SBCS.SigShard17.sig_930, MojibakeComplete.SBCS.SigShard17.sig_931, MojibakeComplete.SBCS.SigShard17.sig_932, MojibakeComplete.SBCS.SigShard17.sig_933, MojibakeComplete.SBCS.SigShard17.sig_934, MojibakeComplete.SBCS.SigShard17.sig_935, MojibakeComplete.SBCS.SigShard17.sig_936, MojibakeComplete.SBCS.SigShard17.sig_937, MojibakeComplete.SBCS.SigShard17.sig_938]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1088, 1072, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1522, 638, 0, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1373, 333, 354, 100) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1169, 337, 432, 207) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1121, 223, 584, 232) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (641, 293, 857, 204) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1084, 1076, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1522, 638, 0, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1414, 321, 348, 77) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1211, 388, 402, 157) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1141, 218, 550, 238) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (660, 327, 834, 174) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (947, 925, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1325, 547, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1233, 305, 276, 58) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1075, 410, 317, 70) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1020, 202, 576, 61) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (590, 356, 659, 124) := rfl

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

theorem part_ok : partTotal = (20136, 8609, 6189, 1702) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard07B

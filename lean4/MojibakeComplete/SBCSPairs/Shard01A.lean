/- Directed SBCS×SBCS off-diagonal verification shard 01A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard01A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard01.sig_7, MojibakeComplete.SBCS.SigShard01.sig_8, MojibakeComplete.SBCS.SigShard01.sig_9, MojibakeComplete.SBCS.SigShard01.sig_10, MojibakeComplete.SBCS.SigShard01.sig_11, MojibakeComplete.SBCS.SigShard01.sig_12, MojibakeComplete.SBCS.SigShard01.sig_13, MojibakeComplete.SBCS.SigShard01.sig_14, MojibakeComplete.SBCS.SigShard01.sig_15, MojibakeComplete.SBCS.SigShard01.sig_16, MojibakeComplete.SBCS.SigShard01.sig_17, MojibakeComplete.SBCS.SigShard01.sig_18, MojibakeComplete.SBCS.SigShard01.sig_19, MojibakeComplete.SBCS.SigShard01.sig_20, MojibakeComplete.SBCS.SigShard01.sig_21]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard01.sig_22, MojibakeComplete.SBCS.SigShard01.sig_23, MojibakeComplete.SBCS.SigShard01.sig_24, MojibakeComplete.SBCS.SigShard01.sig_25, MojibakeComplete.SBCS.SigShard01.sig_26, MojibakeComplete.SBCS.SigShard01.sig_27, MojibakeComplete.SBCS.SigShard01.sig_28, MojibakeComplete.SBCS.SigShard01.sig_29, MojibakeComplete.SBCS.SigShard01.sig_30, MojibakeComplete.SBCS.SigShard01.sig_31, MojibakeComplete.SBCS.SigShard01.sig_32, MojibakeComplete.SBCS.SigShard01.sig_33, MojibakeComplete.SBCS.SigShard01.sig_34, MojibakeComplete.SBCS.SigShard01.sig_35, MojibakeComplete.SBCS.SigShard01.sig_36]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard01.sig_37, MojibakeComplete.SBCS.SigShard01.sig_38, MojibakeComplete.SBCS.SigShard01.sig_39, MojibakeComplete.SBCS.SigShard01.sig_40, MojibakeComplete.SBCS.SigShard01.sig_41, MojibakeComplete.SBCS.SigShard01.sig_42, MojibakeComplete.SBCS.SigShard02.sig_43, MojibakeComplete.SBCS.SigShard02.sig_44, MojibakeComplete.SBCS.SigShard02.sig_45, MojibakeComplete.SBCS.SigShard02.sig_46, MojibakeComplete.SBCS.SigShard02.sig_47, MojibakeComplete.SBCS.SigShard02.sig_48, MojibakeComplete.SBCS.SigShard02.sig_49]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (912, 0, 1100, 133) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1503, 30, 626, 1) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1338, 595, 227, 0) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1274, 855, 31, 0) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1199, 958, 3, 0) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (681, 1314, 0, 0) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1030, 0, 377, 738) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1517, 30, 213, 400) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1422, 512, 76, 150) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1275, 855, 20, 10) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1204, 953, 1, 2) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (687, 1308, 0, 0) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (941, 0, 13, 905) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1326, 26, 13, 507) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1261, 416, 0, 195) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1105, 741, 13, 13) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1050, 821, 0, 1) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (597, 1132, 0, 0) := rfl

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

theorem part_ok : partTotal = (20322, 10546, 2713, 3055) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard01A

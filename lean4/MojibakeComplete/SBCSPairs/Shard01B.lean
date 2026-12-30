/- Directed SBCS×SBCS off-diagonal verification shard 01B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard01B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard02.sig_50, MojibakeComplete.SBCS.SigShard02.sig_51, MojibakeComplete.SBCS.SigShard02.sig_52, MojibakeComplete.SBCS.SigShard02.sig_53, MojibakeComplete.SBCS.SigShard02.sig_54, MojibakeComplete.SBCS.SigShard02.sig_55, MojibakeComplete.SBCS.SigShard02.sig_56, MojibakeComplete.SBCS.SigShard02.sig_57, MojibakeComplete.SBCS.SigShard02.sig_58, MojibakeComplete.SBCS.SigShard02.sig_59, MojibakeComplete.SBCS.SigShard02.sig_60, MojibakeComplete.SBCS.SigShard02.sig_61, MojibakeComplete.SBCS.SigShard02.sig_62, MojibakeComplete.SBCS.SigShard02.sig_63, MojibakeComplete.SBCS.SigShard02.sig_64]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard02.sig_65, MojibakeComplete.SBCS.SigShard02.sig_66, MojibakeComplete.SBCS.SigShard02.sig_67, MojibakeComplete.SBCS.SigShard02.sig_68, MojibakeComplete.SBCS.SigShard02.sig_69, MojibakeComplete.SBCS.SigShard02.sig_70, MojibakeComplete.SBCS.SigShard02.sig_71, MojibakeComplete.SBCS.SigShard02.sig_72, MojibakeComplete.SBCS.SigShard02.sig_73, MojibakeComplete.SBCS.SigShard02.sig_74, MojibakeComplete.SBCS.SigShard02.sig_75, MojibakeComplete.SBCS.SigShard02.sig_76, MojibakeComplete.SBCS.SigShard02.sig_77, MojibakeComplete.SBCS.SigShard02.sig_78, MojibakeComplete.SBCS.SigShard03.sig_79]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard03.sig_80, MojibakeComplete.SBCS.SigShard03.sig_81, MojibakeComplete.SBCS.SigShard03.sig_82, MojibakeComplete.SBCS.SigShard03.sig_83, MojibakeComplete.SBCS.SigShard03.sig_84, MojibakeComplete.SBCS.SigShard03.sig_85, MojibakeComplete.SBCS.SigShard03.sig_86, MojibakeComplete.SBCS.SigShard03.sig_87, MojibakeComplete.SBCS.SigShard03.sig_88, MojibakeComplete.SBCS.SigShard03.sig_89, MojibakeComplete.SBCS.SigShard03.sig_90, MojibakeComplete.SBCS.SigShard03.sig_91, MojibakeComplete.SBCS.SigShard03.sig_92]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (947, 0, 26, 1172) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1429, 30, 19, 682) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1434, 484, 4, 238) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1254, 859, 15, 32) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1180, 975, 0, 5) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (675, 1320, 0, 0) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (536, 0, 427, 1182) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1158, 30, 254, 718) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1370, 495, 83, 212) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1190, 870, 31, 69) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1100, 1032, 17, 11) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (639, 1350, 6, 0) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (895, 0, 393, 571) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1295, 26, 224, 327) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1255, 418, 79, 120) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1101, 743, 18, 10) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1029, 837, 5, 1) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (585, 1144, 0, 0) := rfl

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

theorem part_ok : partTotal = (19072, 10613, 1601, 5350) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard01B

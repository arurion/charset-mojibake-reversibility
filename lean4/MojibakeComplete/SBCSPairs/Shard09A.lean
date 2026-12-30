/- Directed SBCS×SBCS off-diagonal verification shard 09A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard09A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard20.sig_1025, MojibakeComplete.SBCS.SigShard20.sig_1026, MojibakeComplete.SBCS.SigShard20.sig_1027, MojibakeComplete.SBCS.SigShard20.sig_1028, MojibakeComplete.SBCS.SigShard20.sig_1029, MojibakeComplete.SBCS.SigShard20.sig_1030, MojibakeComplete.SBCS.SigShard20.sig_1031, MojibakeComplete.SBCS.SigShard20.sig_1032, MojibakeComplete.SBCS.SigShard20.sig_1033, MojibakeComplete.SBCS.SigShard20.sig_1034, MojibakeComplete.SBCS.SigShard20.sig_1035, MojibakeComplete.SBCS.SigShard20.sig_1036, MojibakeComplete.SBCS.SigShard20.sig_1037, MojibakeComplete.SBCS.SigShard20.sig_1038, MojibakeComplete.SBCS.SigShard20.sig_1039]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard20.sig_1040, MojibakeComplete.SBCS.SigShard20.sig_1041, MojibakeComplete.SBCS.SigShard20.sig_1042, MojibakeComplete.SBCS.SigShard20.sig_1043, MojibakeComplete.SBCS.SigShard20.sig_1044, MojibakeComplete.SBCS.SigShard20.sig_1045, MojibakeComplete.SBCS.SigShard20.sig_1046, MojibakeComplete.SBCS.SigShard20.sig_1047, MojibakeComplete.SBCS.SigShard20.sig_1048, MojibakeComplete.SBCS.SigShard20.sig_1049, MojibakeComplete.SBCS.SigShard20.sig_1050, MojibakeComplete.SBCS.SigShard20.sig_1051, MojibakeComplete.SBCS.SigShard20.sig_1052, MojibakeComplete.SBCS.SigShard20.sig_1053, MojibakeComplete.SBCS.SigShard20.sig_1054]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard20.sig_1055, MojibakeComplete.SBCS.SigShard20.sig_1056, MojibakeComplete.SBCS.SigShard21.sig_1057, MojibakeComplete.SBCS.SigShard21.sig_1058, MojibakeComplete.SBCS.SigShard21.sig_1059, MojibakeComplete.SBCS.SigShard21.sig_1060, MojibakeComplete.SBCS.SigShard21.sig_1061, MojibakeComplete.SBCS.SigShard21.sig_1062, MojibakeComplete.SBCS.SigShard21.sig_1063, MojibakeComplete.SBCS.SigShard21.sig_1064, MojibakeComplete.SBCS.SigShard21.sig_1065, MojibakeComplete.SBCS.SigShard21.sig_1066, MojibakeComplete.SBCS.SigShard21.sig_1067]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1085, 933, 142, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1524, 556, 80, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1420, 312, 317, 111) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1221, 340, 357, 242) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1126, 244, 601, 174) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (660, 367, 731, 237) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1095, 426, 639, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1530, 270, 360, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1435, 426, 161, 138) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1263, 693, 85, 119) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1096, 662, 166, 221) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (639, 934, 91, 331) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (931, 213, 728, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1314, 146, 411, 1) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1253, 389, 152, 78) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1097, 672, 45, 58) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (904, 697, 77, 192) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (531, 961, 16, 210) := rfl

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

theorem part_ok : partTotal = (20124, 9241, 5159, 2112) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard09A

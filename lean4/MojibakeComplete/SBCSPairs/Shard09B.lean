/- Directed SBCS×SBCS off-diagonal verification shard 09B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard09B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard21.sig_1068, MojibakeComplete.SBCS.SigShard21.sig_1069, MojibakeComplete.SBCS.SigShard21.sig_1070, MojibakeComplete.SBCS.SigShard21.sig_1071, MojibakeComplete.SBCS.SigShard21.sig_1072, MojibakeComplete.SBCS.SigShard21.sig_1073, MojibakeComplete.SBCS.SigShard21.sig_1074, MojibakeComplete.SBCS.SigShard21.sig_1075, MojibakeComplete.SBCS.SigShard21.sig_1076, MojibakeComplete.SBCS.SigShard21.sig_1077, MojibakeComplete.SBCS.SigShard21.sig_1078, MojibakeComplete.SBCS.SigShard21.sig_1079, MojibakeComplete.SBCS.SigShard21.sig_1080, MojibakeComplete.SBCS.SigShard21.sig_1081, MojibakeComplete.SBCS.SigShard21.sig_1082]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard21.sig_1083, MojibakeComplete.SBCS.SigShard21.sig_1084, MojibakeComplete.SBCS.SigShard21.sig_1085, MojibakeComplete.SBCS.SigShard21.sig_1086, MojibakeComplete.SBCS.SigShard21.sig_1087, MojibakeComplete.SBCS.SigShard21.sig_1088, MojibakeComplete.SBCS.SigShard21.sig_1089, MojibakeComplete.SBCS.SigShard21.sig_1090, MojibakeComplete.SBCS.SigShard21.sig_1091, MojibakeComplete.SBCS.SigShard21.sig_1092, MojibakeComplete.SBCS.SigShard22.sig_1093, MojibakeComplete.SBCS.SigShard22.sig_1094, MojibakeComplete.SBCS.SigShard22.sig_1095, MojibakeComplete.SBCS.SigShard22.sig_1096, MojibakeComplete.SBCS.SigShard22.sig_1097]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard22.sig_1098, MojibakeComplete.SBCS.SigShard22.sig_1099, MojibakeComplete.SBCS.SigShard22.sig_1100, MojibakeComplete.SBCS.SigShard22.sig_1101, MojibakeComplete.SBCS.SigShard22.sig_1102, MojibakeComplete.SBCS.SigShard22.sig_1103, MojibakeComplete.SBCS.SigShard22.sig_1104, MojibakeComplete.SBCS.SigShard22.sig_1105, MojibakeComplete.SBCS.SigShard22.sig_1106, MojibakeComplete.SBCS.SigShard22.sig_1107, MojibakeComplete.SBCS.SigShard22.sig_1108, MojibakeComplete.SBCS.SigShard22.sig_1109, MojibakeComplete.SBCS.SigShard22.sig_1110]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1095, 994, 71, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1530, 590, 40, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1409, 375, 55, 321) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1247, 513, 146, 254) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1178, 339, 325, 318) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (653, 519, 138, 670) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1095, 1065, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1415, 352, 13, 380) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1242, 523, 109, 286) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1191, 273, 326, 370) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (666, 459, 52, 803) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (946, 926, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1323, 549, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1194, 219, 169, 290) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1031, 121, 421, 299) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (971, 62, 565, 274) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (526, 102, 496, 592) := rfl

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

theorem part_ok : partTotal = (20242, 8611, 2926, 4857) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard09B

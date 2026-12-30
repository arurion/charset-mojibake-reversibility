/- Directed SBCS×SBCS off-diagonal verification shard 10B (39 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard10B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard23.sig_1151, MojibakeComplete.SBCS.SigShard23.sig_1152, MojibakeComplete.SBCS.SigShard23.sig_1153, MojibakeComplete.SBCS.SigShard23.sig_1154, MojibakeComplete.SBCS.SigShard23.sig_1155, MojibakeComplete.SBCS.SigShard23.sig_1156, MojibakeComplete.SBCS.SigShard23.sig_1157, MojibakeComplete.SBCS.SigShard23.sig_1158, MojibakeComplete.SBCS.SigShard23.sig_1159, MojibakeComplete.SBCS.SigShard23.sig_1160, MojibakeComplete.SBCS.SigShard23.sig_1161, MojibakeComplete.SBCS.SigShard23.sig_1162, MojibakeComplete.SBCS.SigShard23.sig_1163, MojibakeComplete.SBCS.SigShard23.sig_1164, MojibakeComplete.SBCS.SigShard24.sig_1165]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard24.sig_1166, MojibakeComplete.SBCS.SigShard24.sig_1167, MojibakeComplete.SBCS.SigShard24.sig_1168, MojibakeComplete.SBCS.SigShard24.sig_1169, MojibakeComplete.SBCS.SigShard24.sig_1170, MojibakeComplete.SBCS.SigShard24.sig_1171, MojibakeComplete.SBCS.SigShard24.sig_1172, MojibakeComplete.SBCS.SigShard24.sig_1173, MojibakeComplete.SBCS.SigShard24.sig_1174, MojibakeComplete.SBCS.SigShard24.sig_1175, MojibakeComplete.SBCS.SigShard24.sig_1176, MojibakeComplete.SBCS.SigShard24.sig_1177, MojibakeComplete.SBCS.SigShard24.sig_1178, MojibakeComplete.SBCS.SigShard24.sig_1179, MojibakeComplete.SBCS.SigShard24.sig_1180]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard24.sig_1181, MojibakeComplete.SBCS.SigShard24.sig_1182, MojibakeComplete.SBCS.SigShard24.sig_1183, MojibakeComplete.SBCS.SigShard24.sig_1184, MojibakeComplete.SBCS.SigShard24.sig_1185, MojibakeComplete.SBCS.SigShard24.sig_1186, MojibakeComplete.SBCS.SigShard24.sig_1187, MojibakeComplete.SBCS.SigShard24.sig_1188, MojibakeComplete.SBCS.SigShard24.sig_1189]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1095, 1065, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1455, 297, 306, 102) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1275, 241, 389, 255) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1215, 157, 641, 147) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (689, 240, 810, 241) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1095, 1065, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1455, 327, 100, 278) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1275, 483, 156, 246) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1215, 260, 399, 286) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (690, 439, 249, 602) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (657, 639, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (918, 378, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (867, 209, 100, 120) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (761, 315, 128, 92) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (725, 169, 281, 121) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (410, 273, 244, 261) := rfl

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

theorem part_ok : partTotal = (18857, 7817, 3803, 2751) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard10B

/- Directed SBCS×SBCS off-diagonal verification shard 10A (40 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard10A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard22.sig_1111, MojibakeComplete.SBCS.SigShard22.sig_1112, MojibakeComplete.SBCS.SigShard22.sig_1113, MojibakeComplete.SBCS.SigShard22.sig_1114, MojibakeComplete.SBCS.SigShard22.sig_1115, MojibakeComplete.SBCS.SigShard22.sig_1116, MojibakeComplete.SBCS.SigShard22.sig_1117, MojibakeComplete.SBCS.SigShard22.sig_1118, MojibakeComplete.SBCS.SigShard22.sig_1119, MojibakeComplete.SBCS.SigShard22.sig_1120, MojibakeComplete.SBCS.SigShard22.sig_1121, MojibakeComplete.SBCS.SigShard22.sig_1122, MojibakeComplete.SBCS.SigShard22.sig_1123, MojibakeComplete.SBCS.SigShard22.sig_1124, MojibakeComplete.SBCS.SigShard22.sig_1125]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard22.sig_1126, MojibakeComplete.SBCS.SigShard22.sig_1127, MojibakeComplete.SBCS.SigShard22.sig_1128, MojibakeComplete.SBCS.SigShard23.sig_1129, MojibakeComplete.SBCS.SigShard23.sig_1130, MojibakeComplete.SBCS.SigShard23.sig_1131, MojibakeComplete.SBCS.SigShard23.sig_1132, MojibakeComplete.SBCS.SigShard23.sig_1133, MojibakeComplete.SBCS.SigShard23.sig_1134, MojibakeComplete.SBCS.SigShard23.sig_1135, MojibakeComplete.SBCS.SigShard23.sig_1136, MojibakeComplete.SBCS.SigShard23.sig_1137, MojibakeComplete.SBCS.SigShard23.sig_1138, MojibakeComplete.SBCS.SigShard23.sig_1139, MojibakeComplete.SBCS.SigShard23.sig_1140]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard23.sig_1141, MojibakeComplete.SBCS.SigShard23.sig_1142, MojibakeComplete.SBCS.SigShard23.sig_1143, MojibakeComplete.SBCS.SigShard23.sig_1144, MojibakeComplete.SBCS.SigShard23.sig_1145, MojibakeComplete.SBCS.SigShard23.sig_1146, MojibakeComplete.SBCS.SigShard23.sig_1147, MojibakeComplete.SBCS.SigShard23.sig_1148, MojibakeComplete.SBCS.SigShard23.sig_1149, MojibakeComplete.SBCS.SigShard23.sig_1150]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1095, 1065, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1449, 321, 80, 310) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1271, 447, 152, 290) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1210, 240, 388, 322) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (680, 408, 216, 676) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1095, 1065, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1443, 340, 175, 202) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1265, 512, 207, 176) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1206, 266, 479, 209) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (680, 459, 403, 438) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (730, 710, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1020, 420, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (960, 237, 195, 48) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (842, 342, 211, 45) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (804, 185, 399, 52) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (457, 291, 462, 110) := rfl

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

theorem part_ok : partTotal = (19267, 8568, 3367, 2878) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard10A

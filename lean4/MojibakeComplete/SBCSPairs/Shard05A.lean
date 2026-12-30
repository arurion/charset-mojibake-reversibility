/- Directed SBCS×SBCS off-diagonal verification shard 05A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard05A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard10.sig_681, MojibakeComplete.SBCS.SigShard10.sig_682, MojibakeComplete.SBCS.SigShard10.sig_683, MojibakeComplete.SBCS.SigShard10.sig_684, MojibakeComplete.SBCS.SigShard10.sig_685, MojibakeComplete.SBCS.SigShard10.sig_686, MojibakeComplete.SBCS.SigShard10.sig_687, MojibakeComplete.SBCS.SigShard10.sig_688, MojibakeComplete.SBCS.SigShard10.sig_689, MojibakeComplete.SBCS.SigShard10.sig_690, MojibakeComplete.SBCS.SigShard10.sig_691, MojibakeComplete.SBCS.SigShard10.sig_692, MojibakeComplete.SBCS.SigShard10.sig_693, MojibakeComplete.SBCS.SigShard10.sig_694, MojibakeComplete.SBCS.SigShard10.sig_695]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard10.sig_696, MojibakeComplete.SBCS.SigShard11.sig_697, MojibakeComplete.SBCS.SigShard11.sig_698, MojibakeComplete.SBCS.SigShard11.sig_699, MojibakeComplete.SBCS.SigShard11.sig_700, MojibakeComplete.SBCS.SigShard11.sig_701, MojibakeComplete.SBCS.SigShard11.sig_702, MojibakeComplete.SBCS.SigShard11.sig_703, MojibakeComplete.SBCS.SigShard11.sig_704, MojibakeComplete.SBCS.SigShard11.sig_705, MojibakeComplete.SBCS.SigShard11.sig_706, MojibakeComplete.SBCS.SigShard11.sig_707, MojibakeComplete.SBCS.SigShard11.sig_708, MojibakeComplete.SBCS.SigShard11.sig_709, MojibakeComplete.SBCS.SigShard11.sig_710]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard11.sig_711, MojibakeComplete.SBCS.SigShard11.sig_712, MojibakeComplete.SBCS.SigShard11.sig_713, MojibakeComplete.SBCS.SigShard11.sig_714, MojibakeComplete.SBCS.SigShard11.sig_715, MojibakeComplete.SBCS.SigShard11.sig_716, MojibakeComplete.SBCS.SigShard11.sig_717, MojibakeComplete.SBCS.SigShard11.sig_718, MojibakeComplete.SBCS.SigShard11.sig_719, MojibakeComplete.SBCS.SigShard11.sig_720, MojibakeComplete.SBCS.SigShard11.sig_721, MojibakeComplete.SBCS.SigShard11.sig_722, MojibakeComplete.SBCS.SigShard11.sig_723]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1070, 1090, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1529, 631, 0, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1381, 421, 37, 306) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1246, 520, 157, 237) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1191, 374, 310, 285) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (650, 549, 162, 634) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1065, 1024, 1, 70) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1530, 590, 1, 39) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1431, 432, 56, 226) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1275, 638, 84, 163) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1215, 472, 257, 216) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (690, 719, 107, 479) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (949, 923, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1326, 546, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1251, 304, 0, 304) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1097, 485, 55, 235) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1039, 262, 256, 315) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (595, 442, 2, 690) := rfl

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

theorem part_ok : partTotal = (20530, 10422, 1485, 4199) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard05A

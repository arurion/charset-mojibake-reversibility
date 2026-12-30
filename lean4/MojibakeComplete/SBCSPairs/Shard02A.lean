/- Directed SBCS×SBCS off-diagonal verification shard 02A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard02A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard03.sig_93, MojibakeComplete.SBCS.SigShard03.sig_94, MojibakeComplete.SBCS.SigShard03.sig_95, MojibakeComplete.SBCS.SigShard03.sig_96, MojibakeComplete.SBCS.SigShard03.sig_97, MojibakeComplete.SBCS.SigShard03.sig_98, MojibakeComplete.SBCS.SigShard03.sig_99, MojibakeComplete.SBCS.SigShard03.sig_100, MojibakeComplete.SBCS.SigShard03.sig_101, MojibakeComplete.SBCS.SigShard03.sig_102, MojibakeComplete.SBCS.SigShard03.sig_103, MojibakeComplete.SBCS.SigShard03.sig_104, MojibakeComplete.SBCS.SigShard03.sig_105, MojibakeComplete.SBCS.SigShard03.sig_106, MojibakeComplete.SBCS.SigShard03.sig_107]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard03.sig_108, MojibakeComplete.SBCS.SigShard03.sig_109, MojibakeComplete.SBCS.SigShard03.sig_110, MojibakeComplete.SBCS.SigShard03.sig_111, MojibakeComplete.SBCS.SigShard03.sig_112, MojibakeComplete.SBCS.SigShard03.sig_113, MojibakeComplete.SBCS.SigShard03.sig_114, MojibakeComplete.SBCS.SigShard04.sig_115, MojibakeComplete.SBCS.SigShard04.sig_116, MojibakeComplete.SBCS.SigShard04.sig_117, MojibakeComplete.SBCS.SigShard04.sig_118, MojibakeComplete.SBCS.SigShard04.sig_119, MojibakeComplete.SBCS.SigShard04.sig_120, MojibakeComplete.SBCS.SigShard04.sig_121, MojibakeComplete.SBCS.SigShard04.sig_122]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard04.sig_123, MojibakeComplete.SBCS.SigShard04.sig_124, MojibakeComplete.SBCS.SigShard04.sig_125, MojibakeComplete.SBCS.SigShard04.sig_126, MojibakeComplete.SBCS.SigShard04.sig_127, MojibakeComplete.SBCS.SigShard04.sig_128, MojibakeComplete.SBCS.SigShard04.sig_129, MojibakeComplete.SBCS.SigShard04.sig_130, MojibakeComplete.SBCS.SigShard04.sig_131, MojibakeComplete.SBCS.SigShard04.sig_132, MojibakeComplete.SBCS.SigShard04.sig_133, MojibakeComplete.SBCS.SigShard04.sig_134, MojibakeComplete.SBCS.SigShard04.sig_135]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1079, 0, 87, 979) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1521, 30, 56, 553) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1454, 480, 16, 210) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1275, 855, 16, 14) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1207, 953, 0, 0) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (687, 1308, 0, 0) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1059, 0, 19, 1067) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1510, 30, 15, 605) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1452, 480, 3, 225) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1274, 855, 15, 16) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1201, 957, 0, 2) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (686, 1309, 0, 0) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (949, 0, 13, 897) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1326, 26, 13, 507) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1261, 416, 0, 195) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1105, 741, 13, 13) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1053, 819, 0, 0) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (598, 1131, 0, 0) := rfl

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

theorem part_ok : partTotal = (20697, 10390, 266, 5283) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard02A

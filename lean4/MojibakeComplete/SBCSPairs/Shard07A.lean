/- Directed SBCS×SBCS off-diagonal verification shard 07A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard07A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard15.sig_853, MojibakeComplete.SBCS.SigShard15.sig_854, MojibakeComplete.SBCS.SigShard15.sig_855, MojibakeComplete.SBCS.SigShard15.sig_856, MojibakeComplete.SBCS.SigShard15.sig_857, MojibakeComplete.SBCS.SigShard15.sig_858, MojibakeComplete.SBCS.SigShard15.sig_859, MojibakeComplete.SBCS.SigShard15.sig_860, MojibakeComplete.SBCS.SigShard15.sig_861, MojibakeComplete.SBCS.SigShard15.sig_862, MojibakeComplete.SBCS.SigShard15.sig_863, MojibakeComplete.SBCS.SigShard15.sig_864, MojibakeComplete.SBCS.SigShard15.sig_865, MojibakeComplete.SBCS.SigShard15.sig_866, MojibakeComplete.SBCS.SigShard15.sig_867]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard15.sig_868, MojibakeComplete.SBCS.SigShard15.sig_869, MojibakeComplete.SBCS.SigShard15.sig_870, MojibakeComplete.SBCS.SigShard15.sig_871, MojibakeComplete.SBCS.SigShard15.sig_872, MojibakeComplete.SBCS.SigShard15.sig_873, MojibakeComplete.SBCS.SigShard15.sig_874, MojibakeComplete.SBCS.SigShard15.sig_875, MojibakeComplete.SBCS.SigShard15.sig_876, MojibakeComplete.SBCS.SigShard16.sig_877, MojibakeComplete.SBCS.SigShard16.sig_878, MojibakeComplete.SBCS.SigShard16.sig_879, MojibakeComplete.SBCS.SigShard16.sig_880, MojibakeComplete.SBCS.SigShard16.sig_881, MojibakeComplete.SBCS.SigShard16.sig_882]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard16.sig_883, MojibakeComplete.SBCS.SigShard16.sig_884, MojibakeComplete.SBCS.SigShard16.sig_885, MojibakeComplete.SBCS.SigShard16.sig_886, MojibakeComplete.SBCS.SigShard16.sig_887, MojibakeComplete.SBCS.SigShard16.sig_888, MojibakeComplete.SBCS.SigShard16.sig_889, MojibakeComplete.SBCS.SigShard16.sig_890, MojibakeComplete.SBCS.SigShard16.sig_891, MojibakeComplete.SBCS.SigShard16.sig_892, MojibakeComplete.SBCS.SigShard16.sig_893, MojibakeComplete.SBCS.SigShard16.sig_894, MojibakeComplete.SBCS.SigShard16.sig_895]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1029, 1131, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1526, 632, 2, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1292, 322, 299, 247) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1140, 382, 391, 232) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1114, 209, 634, 203) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (615, 341, 605, 434) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1095, 1065, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1435, 320, 284, 121) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1254, 407, 353, 131) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1198, 219, 617, 126) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (673, 352, 701, 269) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (946, 926, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1325, 547, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1230, 263, 203, 176) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1070, 294, 302, 193) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1024, 156, 465, 227) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (575, 264, 512, 378) := rfl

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

theorem part_ok : partTotal = (20071, 8460, 5368, 2737) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard07A

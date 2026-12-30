/- Directed SBCS×SBCS off-diagonal verification shard 06B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard06B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard14.sig_810, MojibakeComplete.SBCS.SigShard14.sig_811, MojibakeComplete.SBCS.SigShard14.sig_812, MojibakeComplete.SBCS.SigShard14.sig_813, MojibakeComplete.SBCS.SigShard14.sig_814, MojibakeComplete.SBCS.SigShard14.sig_815, MojibakeComplete.SBCS.SigShard14.sig_816, MojibakeComplete.SBCS.SigShard14.sig_817, MojibakeComplete.SBCS.SigShard14.sig_818, MojibakeComplete.SBCS.SigShard14.sig_819, MojibakeComplete.SBCS.SigShard14.sig_820, MojibakeComplete.SBCS.SigShard14.sig_821, MojibakeComplete.SBCS.SigShard14.sig_822, MojibakeComplete.SBCS.SigShard14.sig_823, MojibakeComplete.SBCS.SigShard14.sig_824]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard14.sig_825, MojibakeComplete.SBCS.SigShard14.sig_826, MojibakeComplete.SBCS.SigShard14.sig_827, MojibakeComplete.SBCS.SigShard14.sig_828, MojibakeComplete.SBCS.SigShard14.sig_829, MojibakeComplete.SBCS.SigShard14.sig_830, MojibakeComplete.SBCS.SigShard14.sig_831, MojibakeComplete.SBCS.SigShard14.sig_832, MojibakeComplete.SBCS.SigShard14.sig_833, MojibakeComplete.SBCS.SigShard14.sig_834, MojibakeComplete.SBCS.SigShard14.sig_835, MojibakeComplete.SBCS.SigShard14.sig_836, MojibakeComplete.SBCS.SigShard14.sig_837, MojibakeComplete.SBCS.SigShard14.sig_838, MojibakeComplete.SBCS.SigShard14.sig_839]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard14.sig_840, MojibakeComplete.SBCS.SigShard15.sig_841, MojibakeComplete.SBCS.SigShard15.sig_842, MojibakeComplete.SBCS.SigShard15.sig_843, MojibakeComplete.SBCS.SigShard15.sig_844, MojibakeComplete.SBCS.SigShard15.sig_845, MojibakeComplete.SBCS.SigShard15.sig_846, MojibakeComplete.SBCS.SigShard15.sig_847, MojibakeComplete.SBCS.SigShard15.sig_848, MojibakeComplete.SBCS.SigShard15.sig_849, MojibakeComplete.SBCS.SigShard15.sig_850, MojibakeComplete.SBCS.SigShard15.sig_851, MojibakeComplete.SBCS.SigShard15.sig_852]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1087, 1073, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1526, 634, 0, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1416, 257, 376, 111) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1218, 72, 498, 357) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1158, 66, 773, 163) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (672, 87, 1007, 229) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1045, 1115, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1510, 650, 0, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1337, 326, 259, 238) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1113, 329, 416, 287) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1062, 248, 616, 234) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (613, 310, 604, 468) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (948, 924, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1323, 549, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1231, 289, 42, 310) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1064, 415, 130, 250) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1015, 227, 324, 306) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (578, 374, 111, 666) := rfl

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

theorem part_ok : partTotal = (19916, 7945, 5156, 3619) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard06B

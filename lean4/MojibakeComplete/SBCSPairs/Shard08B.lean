/- Directed SBCS×SBCS off-diagonal verification shard 08B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard08B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard18.sig_982, MojibakeComplete.SBCS.SigShard18.sig_983, MojibakeComplete.SBCS.SigShard18.sig_984, MojibakeComplete.SBCS.SigShard19.sig_985, MojibakeComplete.SBCS.SigShard19.sig_986, MojibakeComplete.SBCS.SigShard19.sig_987, MojibakeComplete.SBCS.SigShard19.sig_988, MojibakeComplete.SBCS.SigShard19.sig_989, MojibakeComplete.SBCS.SigShard19.sig_990, MojibakeComplete.SBCS.SigShard19.sig_991, MojibakeComplete.SBCS.SigShard19.sig_992, MojibakeComplete.SBCS.SigShard19.sig_993, MojibakeComplete.SBCS.SigShard19.sig_994, MojibakeComplete.SBCS.SigShard19.sig_995, MojibakeComplete.SBCS.SigShard19.sig_996]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard19.sig_997, MojibakeComplete.SBCS.SigShard19.sig_998, MojibakeComplete.SBCS.SigShard19.sig_999, MojibakeComplete.SBCS.SigShard19.sig_1000, MojibakeComplete.SBCS.SigShard19.sig_1001, MojibakeComplete.SBCS.SigShard19.sig_1002, MojibakeComplete.SBCS.SigShard19.sig_1003, MojibakeComplete.SBCS.SigShard19.sig_1004, MojibakeComplete.SBCS.SigShard19.sig_1005, MojibakeComplete.SBCS.SigShard19.sig_1006, MojibakeComplete.SBCS.SigShard19.sig_1007, MojibakeComplete.SBCS.SigShard19.sig_1008, MojibakeComplete.SBCS.SigShard19.sig_1009, MojibakeComplete.SBCS.SigShard19.sig_1010, MojibakeComplete.SBCS.SigShard19.sig_1011]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard19.sig_1012, MojibakeComplete.SBCS.SigShard19.sig_1013, MojibakeComplete.SBCS.SigShard19.sig_1014, MojibakeComplete.SBCS.SigShard19.sig_1015, MojibakeComplete.SBCS.SigShard19.sig_1016, MojibakeComplete.SBCS.SigShard19.sig_1017, MojibakeComplete.SBCS.SigShard19.sig_1018, MojibakeComplete.SBCS.SigShard19.sig_1019, MojibakeComplete.SBCS.SigShard19.sig_1020, MojibakeComplete.SBCS.SigShard20.sig_1021, MojibakeComplete.SBCS.SigShard20.sig_1022, MojibakeComplete.SBCS.SigShard20.sig_1023, MojibakeComplete.SBCS.SigShard20.sig_1024]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1093, 1067, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1439, 346, 345, 30) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1259, 517, 320, 64) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1198, 274, 437, 236) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (686, 456, 784, 69) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1095, 1065, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1447, 348, 365, 0) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1271, 556, 305, 28) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1193, 295, 393, 264) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (687, 503, 805, 0) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (943, 929, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1323, 549, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1199, 236, 359, 78) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1029, 193, 489, 161) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (960, 103, 539, 257) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (549, 170, 840, 170) := rfl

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

theorem part_ok : partTotal = (20431, 8867, 5981, 1357) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard08B

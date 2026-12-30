/- Directed SBCS×SBCS off-diagonal verification shard 08A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard08A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard17.sig_939, MojibakeComplete.SBCS.SigShard17.sig_940, MojibakeComplete.SBCS.SigShard17.sig_941, MojibakeComplete.SBCS.SigShard17.sig_942, MojibakeComplete.SBCS.SigShard17.sig_943, MojibakeComplete.SBCS.SigShard17.sig_944, MojibakeComplete.SBCS.SigShard17.sig_945, MojibakeComplete.SBCS.SigShard17.sig_946, MojibakeComplete.SBCS.SigShard17.sig_947, MojibakeComplete.SBCS.SigShard17.sig_948, MojibakeComplete.SBCS.SigShard18.sig_949, MojibakeComplete.SBCS.SigShard18.sig_950, MojibakeComplete.SBCS.SigShard18.sig_951, MojibakeComplete.SBCS.SigShard18.sig_952, MojibakeComplete.SBCS.SigShard18.sig_953]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard18.sig_954, MojibakeComplete.SBCS.SigShard18.sig_955, MojibakeComplete.SBCS.SigShard18.sig_956, MojibakeComplete.SBCS.SigShard18.sig_957, MojibakeComplete.SBCS.SigShard18.sig_958, MojibakeComplete.SBCS.SigShard18.sig_959, MojibakeComplete.SBCS.SigShard18.sig_960, MojibakeComplete.SBCS.SigShard18.sig_961, MojibakeComplete.SBCS.SigShard18.sig_962, MojibakeComplete.SBCS.SigShard18.sig_963, MojibakeComplete.SBCS.SigShard18.sig_964, MojibakeComplete.SBCS.SigShard18.sig_965, MojibakeComplete.SBCS.SigShard18.sig_966, MojibakeComplete.SBCS.SigShard18.sig_967, MojibakeComplete.SBCS.SigShard18.sig_968]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard18.sig_969, MojibakeComplete.SBCS.SigShard18.sig_970, MojibakeComplete.SBCS.SigShard18.sig_971, MojibakeComplete.SBCS.SigShard18.sig_972, MojibakeComplete.SBCS.SigShard18.sig_973, MojibakeComplete.SBCS.SigShard18.sig_974, MojibakeComplete.SBCS.SigShard18.sig_975, MojibakeComplete.SBCS.SigShard18.sig_976, MojibakeComplete.SBCS.SigShard18.sig_977, MojibakeComplete.SBCS.SigShard18.sig_978, MojibakeComplete.SBCS.SigShard18.sig_979, MojibakeComplete.SBCS.SigShard18.sig_980, MojibakeComplete.SBCS.SigShard18.sig_981]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1095, 1065, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1530, 630, 0, 0) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1439, 350, 124, 247) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1265, 528, 161, 206) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1199, 280, 401, 265) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (689, 476, 283, 547) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1093, 1067, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1527, 633, 0, 0) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1437, 343, 155, 225) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1255, 524, 178, 203) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1184, 279, 358, 324) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (678, 474, 350, 493) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (939, 862, 1, 70) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1319, 513, 1, 39) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1207, 314, 273, 78) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1035, 430, 302, 105) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (970, 262, 497, 130) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (568, 382, 632, 147) := rfl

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

theorem part_ok : partTotal = (20429, 9412, 3716, 3079) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard08A

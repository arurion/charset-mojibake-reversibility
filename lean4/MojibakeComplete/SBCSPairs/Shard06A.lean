/- Directed SBCS×SBCS off-diagonal verification shard 06A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard06A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard12.sig_767, MojibakeComplete.SBCS.SigShard12.sig_768, MojibakeComplete.SBCS.SigShard13.sig_769, MojibakeComplete.SBCS.SigShard13.sig_770, MojibakeComplete.SBCS.SigShard13.sig_771, MojibakeComplete.SBCS.SigShard13.sig_772, MojibakeComplete.SBCS.SigShard13.sig_773, MojibakeComplete.SBCS.SigShard13.sig_774, MojibakeComplete.SBCS.SigShard13.sig_775, MojibakeComplete.SBCS.SigShard13.sig_776, MojibakeComplete.SBCS.SigShard13.sig_777, MojibakeComplete.SBCS.SigShard13.sig_778, MojibakeComplete.SBCS.SigShard13.sig_779, MojibakeComplete.SBCS.SigShard13.sig_780, MojibakeComplete.SBCS.SigShard13.sig_781]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard13.sig_782, MojibakeComplete.SBCS.SigShard13.sig_783, MojibakeComplete.SBCS.SigShard13.sig_784, MojibakeComplete.SBCS.SigShard13.sig_785, MojibakeComplete.SBCS.SigShard13.sig_786, MojibakeComplete.SBCS.SigShard13.sig_787, MojibakeComplete.SBCS.SigShard13.sig_788, MojibakeComplete.SBCS.SigShard13.sig_789, MojibakeComplete.SBCS.SigShard13.sig_790, MojibakeComplete.SBCS.SigShard13.sig_791, MojibakeComplete.SBCS.SigShard13.sig_792, MojibakeComplete.SBCS.SigShard13.sig_793, MojibakeComplete.SBCS.SigShard13.sig_794, MojibakeComplete.SBCS.SigShard13.sig_795, MojibakeComplete.SBCS.SigShard13.sig_796]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard13.sig_797, MojibakeComplete.SBCS.SigShard13.sig_798, MojibakeComplete.SBCS.SigShard13.sig_799, MojibakeComplete.SBCS.SigShard13.sig_800, MojibakeComplete.SBCS.SigShard13.sig_801, MojibakeComplete.SBCS.SigShard13.sig_802, MojibakeComplete.SBCS.SigShard13.sig_803, MojibakeComplete.SBCS.SigShard13.sig_804, MojibakeComplete.SBCS.SigShard14.sig_805, MojibakeComplete.SBCS.SigShard14.sig_806, MojibakeComplete.SBCS.SigShard14.sig_807, MojibakeComplete.SBCS.SigShard14.sig_808, MojibakeComplete.SBCS.SigShard14.sig_809]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1063, 499, 11, 587) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1508, 311, 9, 332) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1429, 425, 30, 274) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1240, 709, 68, 130) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1179, 648, 160, 173) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (668, 923, 76, 328) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1080, 865, 3, 212) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1523, 513, 3, 121) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1409, 353, 259, 139) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1219, 477, 293, 156) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1167, 360, 473, 160) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (668, 519, 623, 185) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (938, 934, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1324, 548, 0, 0) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1239, 204, 351, 78) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1084, 49, 460, 266) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1039, 20, 692, 121) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (591, 34, 925, 179) := rfl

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

theorem part_ok : partTotal = (20368, 8391, 4436, 3441) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard06A

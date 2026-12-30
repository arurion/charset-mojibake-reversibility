/- Directed SBCS×SBCS off-diagonal verification shard 04A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard04A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard08.sig_595, MojibakeComplete.SBCS.SigShard08.sig_596, MojibakeComplete.SBCS.SigShard08.sig_597, MojibakeComplete.SBCS.SigShard08.sig_598, MojibakeComplete.SBCS.SigShard08.sig_599, MojibakeComplete.SBCS.SigShard08.sig_600, MojibakeComplete.SBCS.SigShard08.sig_601, MojibakeComplete.SBCS.SigShard08.sig_602, MojibakeComplete.SBCS.SigShard08.sig_603, MojibakeComplete.SBCS.SigShard08.sig_604, MojibakeComplete.SBCS.SigShard08.sig_605, MojibakeComplete.SBCS.SigShard08.sig_606, MojibakeComplete.SBCS.SigShard08.sig_607, MojibakeComplete.SBCS.SigShard08.sig_608, MojibakeComplete.SBCS.SigShard08.sig_609]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard08.sig_610, MojibakeComplete.SBCS.SigShard08.sig_611, MojibakeComplete.SBCS.SigShard08.sig_612, MojibakeComplete.SBCS.SigShard08.sig_613, MojibakeComplete.SBCS.SigShard08.sig_614, MojibakeComplete.SBCS.SigShard08.sig_615, MojibakeComplete.SBCS.SigShard08.sig_616, MojibakeComplete.SBCS.SigShard08.sig_617, MojibakeComplete.SBCS.SigShard08.sig_618, MojibakeComplete.SBCS.SigShard08.sig_619, MojibakeComplete.SBCS.SigShard08.sig_620, MojibakeComplete.SBCS.SigShard08.sig_621, MojibakeComplete.SBCS.SigShard08.sig_622, MojibakeComplete.SBCS.SigShard08.sig_623, MojibakeComplete.SBCS.SigShard08.sig_624]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard09.sig_625, MojibakeComplete.SBCS.SigShard09.sig_626, MojibakeComplete.SBCS.SigShard09.sig_627, MojibakeComplete.SBCS.SigShard09.sig_628, MojibakeComplete.SBCS.SigShard09.sig_629, MojibakeComplete.SBCS.SigShard09.sig_630, MojibakeComplete.SBCS.SigShard09.sig_631, MojibakeComplete.SBCS.SigShard09.sig_632, MojibakeComplete.SBCS.SigShard09.sig_633, MojibakeComplete.SBCS.SigShard09.sig_634, MojibakeComplete.SBCS.SigShard09.sig_635, MojibakeComplete.SBCS.SigShard09.sig_636, MojibakeComplete.SBCS.SigShard09.sig_637]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (973, 1187, 0, 0) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (911, 735, 0, 499) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (465, 240, 405, 1050) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (315, 15, 1170, 660) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (240, 30, 1365, 525) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (195, 0, 645, 1155) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (975, 1185, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (914, 735, 0, 496) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (465, 240, 405, 1050) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (315, 15, 1170, 660) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (240, 30, 1365, 525) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (195, 0, 645, 1155) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (845, 1027, 0, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (793, 637, 34, 408) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (403, 208, 417, 831) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (273, 13, 1045, 541) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (208, 26, 1174, 464) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (169, 0, 636, 924) := rfl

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

theorem part_ok : partTotal = (8894, 6323, 10476, 10943) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard04A

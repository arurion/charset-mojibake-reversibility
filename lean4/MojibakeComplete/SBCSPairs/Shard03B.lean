/- Directed SBCS×SBCS off-diagonal verification shard 03B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard03B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard06.sig_222, MojibakeComplete.SBCS.SigShard07.sig_223, MojibakeComplete.SBCS.SigShard07.sig_224, MojibakeComplete.SBCS.SigShard07.sig_225, MojibakeComplete.SBCS.SigShard07.sig_226, MojibakeComplete.SBCS.SigShard07.sig_227, MojibakeComplete.SBCS.SigShard07.sig_228, MojibakeComplete.SBCS.SigShard07.sig_229, MojibakeComplete.SBCS.SigShard07.sig_230, MojibakeComplete.SBCS.SigShard07.sig_561, MojibakeComplete.SBCS.SigShard07.sig_562, MojibakeComplete.SBCS.SigShard07.sig_563, MojibakeComplete.SBCS.SigShard07.sig_564, MojibakeComplete.SBCS.SigShard07.sig_565, MojibakeComplete.SBCS.SigShard07.sig_566]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard07.sig_567, MojibakeComplete.SBCS.SigShard07.sig_568, MojibakeComplete.SBCS.SigShard07.sig_569, MojibakeComplete.SBCS.SigShard07.sig_570, MojibakeComplete.SBCS.SigShard07.sig_571, MojibakeComplete.SBCS.SigShard07.sig_572, MojibakeComplete.SBCS.SigShard07.sig_573, MojibakeComplete.SBCS.SigShard07.sig_574, MojibakeComplete.SBCS.SigShard07.sig_575, MojibakeComplete.SBCS.SigShard07.sig_576, MojibakeComplete.SBCS.SigShard07.sig_577, MojibakeComplete.SBCS.SigShard07.sig_578, MojibakeComplete.SBCS.SigShard07.sig_579, MojibakeComplete.SBCS.SigShard07.sig_580, MojibakeComplete.SBCS.SigShard07.sig_581]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard07.sig_582, MojibakeComplete.SBCS.SigShard07.sig_583, MojibakeComplete.SBCS.SigShard07.sig_584, MojibakeComplete.SBCS.SigShard07.sig_585, MojibakeComplete.SBCS.SigShard07.sig_586, MojibakeComplete.SBCS.SigShard07.sig_587, MojibakeComplete.SBCS.SigShard07.sig_588, MojibakeComplete.SBCS.SigShard08.sig_589, MojibakeComplete.SBCS.SigShard08.sig_590, MojibakeComplete.SBCS.SigShard08.sig_591, MojibakeComplete.SBCS.SigShard08.sig_592, MojibakeComplete.SBCS.SigShard08.sig_593, MojibakeComplete.SBCS.SigShard08.sig_594]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1010, 578, 78, 494) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1255, 393, 155, 342) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1039, 504, 364, 253) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (888, 644, 533, 95) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (821, 709, 560, 70) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (489, 903, 448, 155) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (892, 1268, 0, 0) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (832, 773, 108, 432) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (441, 245, 619, 855) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (300, 25, 1302, 533) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (192, 67, 1481, 420) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (168, 23, 879, 925) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (697, 991, 184, 0) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (620, 611, 208, 420) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (389, 186, 523, 774) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (236, 39, 1110, 487) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (174, 24, 1289, 385) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (148, 0, 732, 849) := rfl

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

theorem part_ok : partTotal = (10591, 7983, 10573, 7489) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard03B

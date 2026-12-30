/- Directed SBCS×SBCS off-diagonal verification shard 02B (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard02B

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard04.sig_136, MojibakeComplete.SBCS.SigShard04.sig_137, MojibakeComplete.SBCS.SigShard04.sig_138, MojibakeComplete.SBCS.SigShard04.sig_139, MojibakeComplete.SBCS.SigShard04.sig_140, MojibakeComplete.SBCS.SigShard04.sig_141, MojibakeComplete.SBCS.SigShard04.sig_142, MojibakeComplete.SBCS.SigShard04.sig_143, MojibakeComplete.SBCS.SigShard04.sig_144, MojibakeComplete.SBCS.SigShard04.sig_145, MojibakeComplete.SBCS.SigShard04.sig_146, MojibakeComplete.SBCS.SigShard04.sig_147, MojibakeComplete.SBCS.SigShard04.sig_148, MojibakeComplete.SBCS.SigShard04.sig_149, MojibakeComplete.SBCS.SigShard04.sig_150]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard05.sig_151, MojibakeComplete.SBCS.SigShard05.sig_152, MojibakeComplete.SBCS.SigShard05.sig_153, MojibakeComplete.SBCS.SigShard05.sig_154, MojibakeComplete.SBCS.SigShard05.sig_155, MojibakeComplete.SBCS.SigShard05.sig_156, MojibakeComplete.SBCS.SigShard05.sig_157, MojibakeComplete.SBCS.SigShard05.sig_158, MojibakeComplete.SBCS.SigShard05.sig_159, MojibakeComplete.SBCS.SigShard05.sig_160, MojibakeComplete.SBCS.SigShard05.sig_161, MojibakeComplete.SBCS.SigShard05.sig_162, MojibakeComplete.SBCS.SigShard05.sig_163, MojibakeComplete.SBCS.SigShard05.sig_164, MojibakeComplete.SBCS.SigShard05.sig_165]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard05.sig_166, MojibakeComplete.SBCS.SigShard05.sig_167, MojibakeComplete.SBCS.SigShard05.sig_168, MojibakeComplete.SBCS.SigShard05.sig_169, MojibakeComplete.SBCS.SigShard05.sig_170, MojibakeComplete.SBCS.SigShard05.sig_171, MojibakeComplete.SBCS.SigShard05.sig_172, MojibakeComplete.SBCS.SigShard05.sig_173, MojibakeComplete.SBCS.SigShard05.sig_174, MojibakeComplete.SBCS.SigShard05.sig_175, MojibakeComplete.SBCS.SigShard05.sig_176, MojibakeComplete.SBCS.SigShard05.sig_177, MojibakeComplete.SBCS.SigShard05.sig_178]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1038, 0, 18, 1089) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1486, 30, 17, 627) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1452, 481, 2, 225) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1264, 856, 15, 25) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1196, 961, 0, 3) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (682, 1313, 0, 0) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (999, 0, 25, 1136) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1447, 28, 22, 648) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1442, 483, 4, 231) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1258, 858, 15, 29) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1192, 964, 0, 4) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (679, 1316, 0, 0) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (833, 0, 22, 1017) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1233, 26, 17, 583) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1251, 418, 3, 200) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1087, 743, 13, 29) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1015, 851, 0, 6) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (579, 1150, 0, 0) := rfl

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

theorem part_ok : partTotal = (20133, 10478, 173, 5852) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard02B

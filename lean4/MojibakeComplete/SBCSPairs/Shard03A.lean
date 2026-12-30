/- Directed SBCS×SBCS off-diagonal verification shard 03A (43 × 853). -/
import MojibakeComplete.SBCSAll

open Mojibake.FastSBCS

namespace MojibakeComplete.SBCSPairs.Shard03A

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

def srcs_1 : List SBCSSig := [MojibakeComplete.SBCS.SigShard05.sig_179, MojibakeComplete.SBCS.SigShard05.sig_180, MojibakeComplete.SBCS.SigShard05.sig_181, MojibakeComplete.SBCS.SigShard05.sig_182, MojibakeComplete.SBCS.SigShard05.sig_183, MojibakeComplete.SBCS.SigShard05.sig_184, MojibakeComplete.SBCS.SigShard05.sig_185, MojibakeComplete.SBCS.SigShard05.sig_186, MojibakeComplete.SBCS.SigShard06.sig_187, MojibakeComplete.SBCS.SigShard06.sig_188, MojibakeComplete.SBCS.SigShard06.sig_189, MojibakeComplete.SBCS.SigShard06.sig_190, MojibakeComplete.SBCS.SigShard06.sig_191, MojibakeComplete.SBCS.SigShard06.sig_192, MojibakeComplete.SBCS.SigShard06.sig_193]
def srcs_2 : List SBCSSig := [MojibakeComplete.SBCS.SigShard06.sig_194, MojibakeComplete.SBCS.SigShard06.sig_195, MojibakeComplete.SBCS.SigShard06.sig_196, MojibakeComplete.SBCS.SigShard06.sig_197, MojibakeComplete.SBCS.SigShard06.sig_198, MojibakeComplete.SBCS.SigShard06.sig_199, MojibakeComplete.SBCS.SigShard06.sig_200, MojibakeComplete.SBCS.SigShard06.sig_201, MojibakeComplete.SBCS.SigShard06.sig_202, MojibakeComplete.SBCS.SigShard06.sig_203, MojibakeComplete.SBCS.SigShard06.sig_204, MojibakeComplete.SBCS.SigShard06.sig_205, MojibakeComplete.SBCS.SigShard06.sig_206, MojibakeComplete.SBCS.SigShard06.sig_207, MojibakeComplete.SBCS.SigShard06.sig_208]
def srcs_3 : List SBCSSig := [MojibakeComplete.SBCS.SigShard06.sig_209, MojibakeComplete.SBCS.SigShard06.sig_210, MojibakeComplete.SBCS.SigShard06.sig_211, MojibakeComplete.SBCS.SigShard06.sig_212, MojibakeComplete.SBCS.SigShard06.sig_213, MojibakeComplete.SBCS.SigShard06.sig_214, MojibakeComplete.SBCS.SigShard06.sig_215, MojibakeComplete.SBCS.SigShard06.sig_216, MojibakeComplete.SBCS.SigShard06.sig_217, MojibakeComplete.SBCS.SigShard06.sig_218, MojibakeComplete.SBCS.SigShard06.sig_219, MojibakeComplete.SBCS.SigShard06.sig_220, MojibakeComplete.SBCS.SigShard06.sig_221]

def grp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def grp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def grp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def grp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def grp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def grp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_1_1 : tallyShards srcs_1 grp_1 = (1070, 74, 88, 928) := rfl
theorem sub_1_2 : tallyShards srcs_1 grp_2 = (1498, 69, 57, 521) := rfl
theorem sub_1_3 : tallyShards srcs_1 grp_3 = (1452, 497, 16, 195) := rfl
theorem sub_1_4 : tallyShards srcs_1 grp_4 = (1271, 858, 16, 15) := rfl
theorem sub_1_5 : tallyShards srcs_1 grp_5 = (1188, 958, 1, 13) := rfl
theorem sub_1_6 : tallyShards srcs_1 grp_6 = (677, 1313, 0, 5) := rfl
theorem sub_2_1 : tallyShards srcs_2 grp_1 = (1095, 142, 82, 841) := rfl
theorem sub_2_2 : tallyShards srcs_2 grp_2 = (1530, 106, 51, 458) := rfl
theorem sub_2_3 : tallyShards srcs_2 grp_3 = (1455, 510, 15, 180) := rfl
theorem sub_2_4 : tallyShards srcs_2 grp_4 = (1275, 857, 16, 12) := rfl
theorem sub_2_5 : tallyShards srcs_2 grp_5 = (1215, 945, 0, 0) := rfl
theorem sub_2_6 : tallyShards srcs_2 grp_6 = (690, 1305, 0, 0) := rfl
theorem sub_3_1 : tallyShards srcs_3 grp_1 = (914, 0, 16, 942) := rfl
theorem sub_3_2 : tallyShards srcs_3 grp_2 = (1299, 26, 14, 520) := rfl
theorem sub_3_3 : tallyShards srcs_3 grp_3 = (1259, 416, 2, 195) := rfl
theorem sub_3_4 : tallyShards srcs_3 grp_4 = (1104, 741, 13, 14) := rfl
theorem sub_3_5 : tallyShards srcs_3 grp_5 = (1037, 832, 0, 3) := rfl
theorem sub_3_6 : tallyShards srcs_3 grp_6 = (589, 1140, 0, 0) := rfl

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

theorem part_ok : partTotal = (20618, 10789, 387, 4842) := by
  unfold partTotal; rw [sub_1_1, sub_1_2, sub_1_3, sub_1_4, sub_1_5, sub_1_6, sub_2_1, sub_2_2, sub_2_3, sub_2_4, sub_2_5, sub_2_6, sub_3_1, sub_3_2, sub_3_3, sub_3_4, sub_3_5, sub_3_6]; rfl

end MojibakeComplete.SBCSPairs.Shard03A

/- Cross-family verification shard 02B (14 Table-MBCS × SBCS/Algo/MBCS-ByteRefute). -/
import MojibakeComplete.SBCSAll
import MojibakeComplete.AlgoAll
import MojibakeComplete.MBCSAll

set_option maxRecDepth 8192

open Mojibake.FastSBCS
open Mojibake.Algorithmic
open Mojibake.MBCSModel

namespace MojibakeComplete.CrossPairs.Shard02B

def add4 (a b : Nat × Nat × Nat × Nat) : Nat × Nat × Nat × Nat :=
  (a.1 + b.1, a.2.1 + b.2.1, a.2.2.1 + b.2.2.1, a.2.2.2 + b.2.2.2)

def sum4 (xs : List (Nat × Nat × Nat × Nat)) : Nat × Nat × Nat × Nat :=
  xs.foldl add4 (0, 0, 0, 0)

def addLvl (c : Nat × Nat × Nat × Nat) (l : Nat) : Nat × Nat × Nat × Nat :=
  if l == 0 then (c.1 + 1, c.2.1, c.2.2.1, c.2.2.2)
  else if l == 1 then (c.1, c.2.1 + 1, c.2.2.1, c.2.2.2)
  else if l == 2 then (c.1, c.2.1, c.2.2.1 + 1, c.2.2.2)
  else (c.1, c.2.1, c.2.2.1, c.2.2.2 + 1)

def batchM2S (ms : List MBCSSig) (ss : List SBCSSig) : Nat × Nat × Nat × Nat :=
  ms.foldl (fun acc m => ss.foldl (fun c s => addLvl c (mbcsToSbcsLevel m s)) acc) (0, 0, 0, 0)

def batchM2SShards (ms : List MBCSSig) (sgs : List (List SBCSSig)) : Nat × Nat × Nat × Nat :=
  sgs.foldl (fun acc ss => add4 acc (batchM2S ms ss)) (0, 0, 0, 0)

def batchS2M (ss : List SBCSSig) (ms : List MBCSSig) : Nat × Nat × Nat × Nat :=
  ss.foldl (fun acc s => ms.foldl (fun c m => addLvl c (sbcsToMbcsLevel s m)) acc) (0, 0, 0, 0)

def batchS2MShards (sgs : List (List SBCSSig)) (ms : List MBCSSig) : Nat × Nat × Nat × Nat :=
  sgs.foldl (fun acc ss => add4 acc (batchS2M ss ms)) (0, 0, 0, 0)

def batchM2A (ms : List MBCSSig) (as : List AlgoSig) : Nat × Nat × Nat × Nat :=
  ms.foldl (fun acc m => as.foldl (fun c a => addLvl c (mbcsToAlgoLevel m a)) acc) (0, 0, 0, 0)

def batchA2M (as : List AlgoSig) (ms : List MBCSSig) : Nat × Nat × Nat × Nat :=
  as.foldl (fun acc a => ms.foldl (fun c m => addLvl c (algoToMbcsLevel a m)) acc) (0, 0, 0, 0)

def batchM2MRefute (ms bs : List MBCSSig) : Nat × Nat × Nat × Nat :=
  ms.foldl (fun acc a => bs.foldl (fun (s0, s3, r0, nw) b =>
    if a.idx == b.idx then (if a.selfRT then (s0, s3 + 1, r0, nw) else (s0 + 1, s3, r0, nw))
    else match mbcsByteRefutes a b with
      | some _ => (s0, s3, r0 + 1, nw)
      | none => (s0, s3, r0, nw + 1)) acc) (0, 0, 0, 0)

def shardMbcs : List MBCSSig := [MojibakeComplete.MBCSDefs1.mbcsSig_268, MojibakeComplete.MBCSDefs1.mbcsSig_269, MojibakeComplete.MBCSDefs1.mbcsSig_270, MojibakeComplete.MBCSDefs1.mbcsSig_271, MojibakeComplete.MBCSDefs1.mbcsSig_272, MojibakeComplete.MBCSDefs1.mbcsSig_273, MojibakeComplete.MBCSDefs1.mbcsSig_274, MojibakeComplete.MBCSDefs1.mbcsSig_275, MojibakeComplete.MBCSDefs1.mbcsSig_276, MojibakeComplete.MBCSDefs1.mbcsSig_277, MojibakeComplete.MBCSDefs1.mbcsSig_278, MojibakeComplete.MBCSDefs1.mbcsSig_279, MojibakeComplete.MBCSDefs1.mbcsSig_280, MojibakeComplete.MBCSDefs1.mbcsSig_281]
def mbcs_1 : List MBCSSig := [MojibakeComplete.MBCSDefs1.mbcsSig_268, MojibakeComplete.MBCSDefs1.mbcsSig_269, MojibakeComplete.MBCSDefs1.mbcsSig_270, MojibakeComplete.MBCSDefs1.mbcsSig_271, MojibakeComplete.MBCSDefs1.mbcsSig_272, MojibakeComplete.MBCSDefs1.mbcsSig_273, MojibakeComplete.MBCSDefs1.mbcsSig_274]
def mbcs_2 : List MBCSSig := [MojibakeComplete.MBCSDefs1.mbcsSig_275, MojibakeComplete.MBCSDefs1.mbcsSig_276, MojibakeComplete.MBCSDefs1.mbcsSig_277, MojibakeComplete.MBCSDefs1.mbcsSig_278, MojibakeComplete.MBCSDefs1.mbcsSig_279, MojibakeComplete.MBCSDefs1.mbcsSig_280, MojibakeComplete.MBCSDefs1.mbcsSig_281]

def sgrp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def sgrp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def sgrp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def sgrp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def sgrp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def sgrp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_m2s_1_1 : batchM2SShards mbcs_1 sgrp_1 = (463, 464, 81, 0) := rfl
theorem sub_s2m_1_1 : batchS2MShards sgrp_1 mbcs_1 = (1008, 0, 0, 0) := rfl
theorem sub_m2s_1_2 : batchM2SShards mbcs_1 sgrp_2 = (622, 346, 40, 0) := rfl
theorem sub_s2m_1_2 : batchS2MShards sgrp_2 mbcs_1 = (752, 4, 197, 55) := rfl
theorem sub_m2s_1_3 : batchM2SShards mbcs_1 sgrp_3 = (469, 316, 176, 47) := rfl
theorem sub_s2m_1_3 : batchS2MShards sgrp_3 mbcs_1 = (876, 4, 100, 28) := rfl
theorem sub_m2s_1_4 : batchM2SShards mbcs_1 sgrp_4 = (431, 287, 232, 58) := rfl
theorem sub_s2m_1_4 : batchS2MShards sgrp_4 mbcs_1 = (1007, 1, 0, 0) := rfl
theorem sub_m2s_1_5 : batchM2SShards mbcs_1 sgrp_5 = (402, 276, 293, 37) := rfl
theorem sub_s2m_1_5 : batchS2MShards sgrp_5 mbcs_1 = (1003, 4, 0, 1) := rfl
theorem sub_m2s_1_6 : batchM2SShards mbcs_1 sgrp_6 = (228, 274, 352, 77) := rfl
theorem sub_s2m_1_6 : batchS2MShards sgrp_6 mbcs_1 = (931, 0, 0, 0) := rfl
theorem sub_m2s_2_1 : batchM2SShards mbcs_2 sgrp_1 = (426, 582, 0, 0) := rfl
theorem sub_s2m_2_1 : batchS2MShards sgrp_1 mbcs_2 = (1008, 0, 0, 0) := rfl
theorem sub_m2s_2_2 : batchM2SShards mbcs_2 sgrp_2 = (569, 361, 78, 0) := rfl
theorem sub_s2m_2_2 : batchS2MShards sgrp_2 mbcs_2 = (944, 1, 63, 0) := rfl
theorem sub_m2s_2_3 : batchM2SShards mbcs_2 sgrp_3 = (366, 255, 355, 32) := rfl
theorem sub_s2m_2_3 : batchS2MShards sgrp_3 mbcs_2 = (975, 1, 32, 0) := rfl
theorem sub_m2s_2_4 : batchM2SShards mbcs_2 sgrp_4 = (324, 295, 361, 28) := rfl
theorem sub_s2m_2_4 : batchS2MShards sgrp_4 mbcs_2 = (1002, 2, 4, 0) := rfl
theorem sub_m2s_2_5 : batchM2SShards mbcs_2 sgrp_5 = (321, 226, 461, 0) := rfl
theorem sub_s2m_2_5 : batchS2MShards sgrp_5 mbcs_2 = (1006, 1, 1, 0) := rfl
theorem sub_m2s_2_6 : batchM2SShards mbcs_2 sgrp_6 = (203, 252, 476, 0) := rfl
theorem sub_s2m_2_6 : batchS2MShards sgrp_6 mbcs_2 = (931, 0, 0, 0) := rfl
theorem sub_m2m_1_1 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs1.partSigs = (4, 3, 651, 133) := rfl
theorem sub_m2m_1_2 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs2.partSigs = (0, 0, 629, 155) := rfl
theorem sub_m2m_1_3 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs3.partSigs = (0, 0, 571, 213) := rfl
theorem sub_m2m_2_1 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs1.partSigs = (0, 7, 709, 75) := rfl
theorem sub_m2m_2_2 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs2.partSigs = (0, 0, 723, 61) := rfl
theorem sub_m2m_2_3 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs3.partSigs = (0, 0, 728, 56) := rfl

def tallyM2S : Nat × Nat × Nat × Nat := sum4 [batchM2SShards mbcs_1 sgrp_1, batchM2SShards mbcs_1 sgrp_2, batchM2SShards mbcs_1 sgrp_3, batchM2SShards mbcs_1 sgrp_4, batchM2SShards mbcs_1 sgrp_5, batchM2SShards mbcs_1 sgrp_6, batchM2SShards mbcs_2 sgrp_1, batchM2SShards mbcs_2 sgrp_2, batchM2SShards mbcs_2 sgrp_3, batchM2SShards mbcs_2 sgrp_4, batchM2SShards mbcs_2 sgrp_5, batchM2SShards mbcs_2 sgrp_6]
def tallyS2M : Nat × Nat × Nat × Nat := sum4 [batchS2MShards sgrp_1 mbcs_1, batchS2MShards sgrp_2 mbcs_1, batchS2MShards sgrp_3 mbcs_1, batchS2MShards sgrp_4 mbcs_1, batchS2MShards sgrp_5 mbcs_1, batchS2MShards sgrp_6 mbcs_1, batchS2MShards sgrp_1 mbcs_2, batchS2MShards sgrp_2 mbcs_2, batchS2MShards sgrp_3 mbcs_2, batchS2MShards sgrp_4 mbcs_2, batchS2MShards sgrp_5 mbcs_2, batchS2MShards sgrp_6 mbcs_2]
def tallyM2A : Nat × Nat × Nat × Nat := batchM2A shardMbcs MojibakeComplete.AlgoAll.allAlgoSigs
def tallyA2M : Nat × Nat × Nat × Nat := batchA2M MojibakeComplete.AlgoAll.allAlgoSigs shardMbcs
def tallyM2MRefute : Nat × Nat × Nat × Nat := sum4 [batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs1.partSigs, batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs2.partSigs, batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs3.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs1.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs2.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs3.partSigs]

theorem m2s_ok : tallyM2S = (4824, 3934, 2905, 279) := by
  unfold tallyM2S; rw [sub_m2s_1_1, sub_m2s_1_2, sub_m2s_1_3, sub_m2s_1_4, sub_m2s_1_5, sub_m2s_1_6, sub_m2s_2_1, sub_m2s_2_2, sub_m2s_2_3, sub_m2s_2_4, sub_m2s_2_5, sub_m2s_2_6]; rfl
theorem s2m_ok : tallyS2M = (11443, 18, 397, 84) := by
  unfold tallyS2M; rw [sub_s2m_1_1, sub_s2m_1_2, sub_s2m_1_3, sub_s2m_1_4, sub_s2m_1_5, sub_s2m_1_6, sub_s2m_2_1, sub_s2m_2_2, sub_s2m_2_3, sub_s2m_2_4, sub_s2m_2_5, sub_s2m_2_6]; rfl
theorem m2a_ok : tallyM2A = (215, 35, 30, 0) := rfl
theorem a2m_ok : tallyA2M = (213, 50, 14, 3) := rfl
theorem m2m_refute_ok : tallyM2MRefute = (4, 10, 4011, 693) := by
  unfold tallyM2MRefute; rw [sub_m2m_1_1, sub_m2m_1_2, sub_m2m_1_3, sub_m2m_2_1, sub_m2m_2_2, sub_m2m_2_3]; rfl

end MojibakeComplete.CrossPairs.Shard02B

/- Cross-family verification shard 05A (14 Table-MBCS × SBCS/Algo/MBCS-ByteRefute). -/
import MojibakeComplete.SBCSAll
import MojibakeComplete.AlgoAll
import MojibakeComplete.MBCSAll

set_option maxRecDepth 8192

open Mojibake.FastSBCS
open Mojibake.Algorithmic
open Mojibake.MBCSModel

namespace MojibakeComplete.CrossPairs.Shard05A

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

def shardMbcs : List MBCSSig := [MojibakeComplete.MBCSDefs2.mbcsSig_336, MojibakeComplete.MBCSDefs2.mbcsSig_337, MojibakeComplete.MBCSDefs2.mbcsSig_338, MojibakeComplete.MBCSDefs2.mbcsSig_339, MojibakeComplete.MBCSDefs2.mbcsSig_340, MojibakeComplete.MBCSDefs2.mbcsSig_341, MojibakeComplete.MBCSDefs2.mbcsSig_342, MojibakeComplete.MBCSDefs2.mbcsSig_343, MojibakeComplete.MBCSDefs2.mbcsSig_344, MojibakeComplete.MBCSDefs2.mbcsSig_345, MojibakeComplete.MBCSDefs2.mbcsSig_346, MojibakeComplete.MBCSDefs2.mbcsSig_347, MojibakeComplete.MBCSDefs2.mbcsSig_348, MojibakeComplete.MBCSDefs2.mbcsSig_349]
def mbcs_1 : List MBCSSig := [MojibakeComplete.MBCSDefs2.mbcsSig_336, MojibakeComplete.MBCSDefs2.mbcsSig_337, MojibakeComplete.MBCSDefs2.mbcsSig_338, MojibakeComplete.MBCSDefs2.mbcsSig_339, MojibakeComplete.MBCSDefs2.mbcsSig_340, MojibakeComplete.MBCSDefs2.mbcsSig_341, MojibakeComplete.MBCSDefs2.mbcsSig_342]
def mbcs_2 : List MBCSSig := [MojibakeComplete.MBCSDefs2.mbcsSig_343, MojibakeComplete.MBCSDefs2.mbcsSig_344, MojibakeComplete.MBCSDefs2.mbcsSig_345, MojibakeComplete.MBCSDefs2.mbcsSig_346, MojibakeComplete.MBCSDefs2.mbcsSig_347, MojibakeComplete.MBCSDefs2.mbcsSig_348, MojibakeComplete.MBCSDefs2.mbcsSig_349]

def sgrp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def sgrp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def sgrp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def sgrp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def sgrp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def sgrp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_m2s_1_1 : batchM2SShards mbcs_1 sgrp_1 = (431, 413, 164, 0) := rfl
theorem sub_s2m_1_1 : batchS2MShards sgrp_1 mbcs_1 = (1008, 0, 0, 0) := rfl
theorem sub_m2s_1_2 : batchM2SShards mbcs_1 sgrp_2 = (619, 228, 161, 0) := rfl
theorem sub_s2m_1_2 : batchS2MShards sgrp_2 mbcs_1 = (944, 1, 8, 55) := rfl
theorem sub_m2s_1_3 : batchM2SShards mbcs_1 sgrp_3 = (422, 124, 391, 71) := rfl
theorem sub_s2m_1_3 : batchS2MShards sgrp_3 mbcs_1 = (975, 1, 4, 28) := rfl
theorem sub_m2s_1_4 : batchM2SShards mbcs_1 sgrp_4 = (408, 158, 378, 64) := rfl
theorem sub_s2m_1_4 : batchS2MShards sgrp_4 mbcs_1 = (1006, 0, 0, 2) := rfl
theorem sub_m2s_1_5 : batchM2SShards mbcs_1 sgrp_5 = (396, 86, 501, 25) := rfl
theorem sub_s2m_1_5 : batchS2MShards sgrp_5 mbcs_1 = (1008, 0, 0, 0) := rfl
theorem sub_m2s_1_6 : batchM2SShards mbcs_1 sgrp_6 = (232, 136, 510, 53) := rfl
theorem sub_s2m_1_6 : batchS2MShards sgrp_6 mbcs_1 = (931, 0, 0, 0) := rfl
theorem sub_m2s_2_1 : batchM2SShards mbcs_2 sgrp_1 = (441, 403, 164, 0) := rfl
theorem sub_s2m_2_1 : batchS2MShards sgrp_1 mbcs_2 = (1008, 0, 0, 0) := rfl
theorem sub_m2s_2_2 : batchM2SShards mbcs_2 sgrp_2 = (619, 226, 163, 0) := rfl
theorem sub_s2m_2_2 : batchS2MShards sgrp_2 mbcs_2 = (880, 2, 71, 55) := rfl
theorem sub_m2s_2_3 : batchM2SShards mbcs_2 sgrp_3 = (446, 115, 389, 58) := rfl
theorem sub_s2m_2_3 : batchS2MShards sgrp_3 mbcs_2 = (942, 2, 36, 28) := rfl
theorem sub_m2s_2_4 : batchM2SShards mbcs_2 sgrp_4 = (420, 152, 384, 52) := rfl
theorem sub_s2m_2_4 : batchS2MShards sgrp_4 mbcs_2 = (1000, 4, 4, 0) := rfl
theorem sub_m2s_2_5 : batchM2SShards mbcs_2 sgrp_5 = (400, 86, 498, 24) := rfl
theorem sub_s2m_2_5 : batchS2MShards sgrp_5 mbcs_2 = (1006, 1, 1, 0) := rfl
theorem sub_m2s_2_6 : batchM2SShards mbcs_2 sgrp_6 = (232, 136, 510, 53) := rfl
theorem sub_s2m_2_6 : batchS2MShards sgrp_6 mbcs_2 = (931, 0, 0, 0) := rfl
theorem sub_m2m_1_1 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs1.partSigs = (0, 0, 529, 248) := rfl
theorem sub_m2m_1_2 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs2.partSigs = (0, 7, 440, 330) := rfl
theorem sub_m2m_1_3 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs3.partSigs = (0, 0, 406, 364) := rfl
theorem sub_m2m_2_1 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs1.partSigs = (0, 0, 553, 224) := rfl
theorem sub_m2m_2_2 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs2.partSigs = (1, 6, 484, 286) := rfl
theorem sub_m2m_2_3 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs3.partSigs = (0, 0, 462, 308) := rfl

def tallyM2S : Nat × Nat × Nat × Nat := sum4 [batchM2SShards mbcs_1 sgrp_1, batchM2SShards mbcs_1 sgrp_2, batchM2SShards mbcs_1 sgrp_3, batchM2SShards mbcs_1 sgrp_4, batchM2SShards mbcs_1 sgrp_5, batchM2SShards mbcs_1 sgrp_6, batchM2SShards mbcs_2 sgrp_1, batchM2SShards mbcs_2 sgrp_2, batchM2SShards mbcs_2 sgrp_3, batchM2SShards mbcs_2 sgrp_4, batchM2SShards mbcs_2 sgrp_5, batchM2SShards mbcs_2 sgrp_6]
def tallyS2M : Nat × Nat × Nat × Nat := sum4 [batchS2MShards sgrp_1 mbcs_1, batchS2MShards sgrp_2 mbcs_1, batchS2MShards sgrp_3 mbcs_1, batchS2MShards sgrp_4 mbcs_1, batchS2MShards sgrp_5 mbcs_1, batchS2MShards sgrp_6 mbcs_1, batchS2MShards sgrp_1 mbcs_2, batchS2MShards sgrp_2 mbcs_2, batchS2MShards sgrp_3 mbcs_2, batchS2MShards sgrp_4 mbcs_2, batchS2MShards sgrp_5 mbcs_2, batchS2MShards sgrp_6 mbcs_2]
def tallyM2A : Nat × Nat × Nat × Nat := batchM2A shardMbcs MojibakeComplete.AlgoAll.allAlgoSigs
def tallyA2M : Nat × Nat × Nat × Nat := batchA2M MojibakeComplete.AlgoAll.allAlgoSigs shardMbcs
def tallyM2MRefute : Nat × Nat × Nat × Nat := sum4 [batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs1.partSigs, batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs2.partSigs, batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs3.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs1.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs2.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs3.partSigs]

theorem m2s_ok : tallyM2S = (5066, 2263, 4213, 400) := by
  unfold tallyM2S; rw [sub_m2s_1_1, sub_m2s_1_2, sub_m2s_1_3, sub_m2s_1_4, sub_m2s_1_5, sub_m2s_1_6, sub_m2s_2_1, sub_m2s_2_2, sub_m2s_2_3, sub_m2s_2_4, sub_m2s_2_5, sub_m2s_2_6]; rfl
theorem s2m_ok : tallyS2M = (11639, 11, 124, 168) := by
  unfold tallyS2M; rw [sub_s2m_1_1, sub_s2m_1_2, sub_s2m_1_3, sub_s2m_1_4, sub_s2m_1_5, sub_s2m_1_6, sub_s2m_2_1, sub_s2m_2_2, sub_s2m_2_3, sub_s2m_2_4, sub_s2m_2_5, sub_s2m_2_6]; rfl
theorem m2a_ok : tallyM2A = (268, 0, 12, 0) := rfl
theorem a2m_ok : tallyA2M = (241, 30, 3, 6) := rfl
theorem m2m_refute_ok : tallyM2MRefute = (1, 13, 2874, 1760) := by
  unfold tallyM2MRefute; rw [sub_m2m_1_1, sub_m2m_1_2, sub_m2m_1_3, sub_m2m_2_1, sub_m2m_2_2, sub_m2m_2_3]; rfl

end MojibakeComplete.CrossPairs.Shard05A

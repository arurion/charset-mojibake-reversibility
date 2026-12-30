/- Cross-family verification shard 11A (15 Table-MBCS × SBCS/Algo/MBCS-ByteRefute). -/
import MojibakeComplete.SBCSAll
import MojibakeComplete.AlgoAll
import MojibakeComplete.MBCSAll

set_option maxRecDepth 8192

open Mojibake.FastSBCS
open Mojibake.Algorithmic
open Mojibake.MBCSModel

namespace MojibakeComplete.CrossPairs.Shard11A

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

def shardMbcs : List MBCSSig := [MojibakeComplete.MBCSDefs3.mbcsSig_514, MojibakeComplete.MBCSDefs3.mbcsSig_515, MojibakeComplete.MBCSDefs3.mbcsSig_516, MojibakeComplete.MBCSDefs3.mbcsSig_517, MojibakeComplete.MBCSDefs3.mbcsSig_518, MojibakeComplete.MBCSDefs3.mbcsSig_519, MojibakeComplete.MBCSDefs3.mbcsSig_520, MojibakeComplete.MBCSDefs3.mbcsSig_521, MojibakeComplete.MBCSDefs3.mbcsSig_522, MojibakeComplete.MBCSDefs3.mbcsSig_523, MojibakeComplete.MBCSDefs3.mbcsSig_524, MojibakeComplete.MBCSDefs3.mbcsSig_525, MojibakeComplete.MBCSDefs3.mbcsSig_526, MojibakeComplete.MBCSDefs3.mbcsSig_527, MojibakeComplete.MBCSDefs3.mbcsSig_528]
def mbcs_1 : List MBCSSig := [MojibakeComplete.MBCSDefs3.mbcsSig_514, MojibakeComplete.MBCSDefs3.mbcsSig_515, MojibakeComplete.MBCSDefs3.mbcsSig_516, MojibakeComplete.MBCSDefs3.mbcsSig_517, MojibakeComplete.MBCSDefs3.mbcsSig_518, MojibakeComplete.MBCSDefs3.mbcsSig_519, MojibakeComplete.MBCSDefs3.mbcsSig_520]
def mbcs_2 : List MBCSSig := [MojibakeComplete.MBCSDefs3.mbcsSig_521, MojibakeComplete.MBCSDefs3.mbcsSig_522, MojibakeComplete.MBCSDefs3.mbcsSig_523, MojibakeComplete.MBCSDefs3.mbcsSig_524, MojibakeComplete.MBCSDefs3.mbcsSig_525, MojibakeComplete.MBCSDefs3.mbcsSig_526, MojibakeComplete.MBCSDefs3.mbcsSig_527]
def mbcs_3 : List MBCSSig := [MojibakeComplete.MBCSDefs3.mbcsSig_528]

def sgrp_1 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard01.shardSigs, MojibakeComplete.SBCS.SigShard02.shardSigs, MojibakeComplete.SBCS.SigShard03.shardSigs, MojibakeComplete.SBCS.SigShard04.shardSigs]
def sgrp_2 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard05.shardSigs, MojibakeComplete.SBCS.SigShard06.shardSigs, MojibakeComplete.SBCS.SigShard07.shardSigs, MojibakeComplete.SBCS.SigShard08.shardSigs]
def sgrp_3 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard09.shardSigs, MojibakeComplete.SBCS.SigShard10.shardSigs, MojibakeComplete.SBCS.SigShard11.shardSigs, MojibakeComplete.SBCS.SigShard12.shardSigs]
def sgrp_4 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard13.shardSigs, MojibakeComplete.SBCS.SigShard14.shardSigs, MojibakeComplete.SBCS.SigShard15.shardSigs, MojibakeComplete.SBCS.SigShard16.shardSigs]
def sgrp_5 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard17.shardSigs, MojibakeComplete.SBCS.SigShard18.shardSigs, MojibakeComplete.SBCS.SigShard19.shardSigs, MojibakeComplete.SBCS.SigShard20.shardSigs]
def sgrp_6 : List (List SBCSSig) := [MojibakeComplete.SBCS.SigShard21.shardSigs, MojibakeComplete.SBCS.SigShard22.shardSigs, MojibakeComplete.SBCS.SigShard23.shardSigs, MojibakeComplete.SBCS.SigShard24.shardSigs]

theorem sub_m2s_1_1 : batchM2SShards mbcs_1 sgrp_1 = (511, 497, 0, 0) := rfl
theorem sub_s2m_1_1 : batchS2MShards sgrp_1 mbcs_1 = (1008, 0, 0, 0) := rfl
theorem sub_m2s_1_2 : batchM2SShards mbcs_1 sgrp_2 = (714, 294, 0, 0) := rfl
theorem sub_s2m_1_2 : batchS2MShards sgrp_2 mbcs_1 = (560, 7, 111, 330) := rfl
theorem sub_m2s_1_3 : batchM2SShards mbcs_1 sgrp_3 = (654, 179, 26, 149) := rfl
theorem sub_s2m_1_3 : batchS2MShards sgrp_3 mbcs_1 = (777, 7, 52, 172) := rfl
theorem sub_m2s_1_4 : batchM2SShards mbcs_1 sgrp_4 = (578, 272, 46, 112) := rfl
theorem sub_s2m_1_4 : batchS2MShards sgrp_4 mbcs_1 = (982, 0, 15, 11) := rfl
theorem sub_m2s_1_5 : batchM2SShards mbcs_1 sgrp_5 = (560, 140, 139, 169) := rfl
theorem sub_s2m_1_5 : batchS2MShards sgrp_5 mbcs_1 = (997, 0, 9, 2) := rfl
theorem sub_m2s_1_6 : batchM2SShards mbcs_1 sgrp_6 = (319, 238, 53, 321) := rfl
theorem sub_s2m_1_6 : batchS2MShards sgrp_6 mbcs_1 = (931, 0, 0, 0) := rfl
theorem sub_m2s_2_1 : batchM2SShards mbcs_2 sgrp_1 = (503, 505, 0, 0) := rfl
theorem sub_s2m_2_1 : batchS2MShards sgrp_1 mbcs_2 = (1008, 0, 0, 0) := rfl
theorem sub_m2s_2_2 : batchM2SShards mbcs_2 sgrp_2 = (673, 301, 0, 34) := rfl
theorem sub_s2m_2_2 : batchS2MShards sgrp_2 mbcs_2 = (624, 6, 103, 275) := rfl
theorem sub_m2s_2_3 : batchM2SShards mbcs_2 sgrp_3 = (576, 164, 66, 202) := rfl
theorem sub_s2m_2_3 : batchS2MShards sgrp_3 mbcs_2 = (810, 6, 52, 140) := rfl
theorem sub_m2s_2_4 : batchM2SShards mbcs_2 sgrp_4 = (506, 196, 166, 140) := rfl
theorem sub_s2m_2_4 : batchS2MShards sgrp_4 mbcs_2 = (1004, 0, 2, 2) := rfl
theorem sub_m2s_2_5 : batchM2SShards mbcs_2 sgrp_5 = (484, 100, 262, 162) := rfl
theorem sub_s2m_2_5 : batchS2MShards sgrp_5 mbcs_2 = (1005, 2, 1, 0) := rfl
theorem sub_m2s_2_6 : batchM2SShards mbcs_2 sgrp_6 = (279, 160, 140, 352) := rfl
theorem sub_s2m_2_6 : batchS2MShards sgrp_6 mbcs_2 = (931, 0, 0, 0) := rfl
theorem sub_m2s_3_1 : batchM2SShards mbcs_3 sgrp_1 = (73, 71, 0, 0) := rfl
theorem sub_s2m_3_1 : batchS2MShards sgrp_1 mbcs_3 = (144, 0, 0, 0) := rfl
theorem sub_m2s_3_2 : batchM2SShards mbcs_3 sgrp_2 = (102, 42, 0, 0) := rfl
theorem sub_s2m_3_2 : batchS2MShards sgrp_2 mbcs_3 = (80, 1, 8, 55) := rfl
theorem sub_m2s_3_3 : batchM2SShards mbcs_3 sgrp_3 = (92, 27, 0, 25) := rfl
theorem sub_s2m_3_3 : batchS2MShards sgrp_3 mbcs_3 = (111, 1, 4, 28) := rfl
theorem sub_m2s_3_4 : batchM2SShards mbcs_3 sgrp_4 = (81, 40, 4, 19) := rfl
theorem sub_s2m_3_4 : batchS2MShards sgrp_4 mbcs_3 = (140, 0, 2, 2) := rfl
theorem sub_m2s_3_5 : batchM2SShards mbcs_3 sgrp_5 = (78, 20, 20, 26) := rfl
theorem sub_s2m_3_5 : batchS2MShards sgrp_5 mbcs_3 = (143, 0, 1, 0) := rfl
theorem sub_m2s_3_6 : batchM2SShards mbcs_3 sgrp_6 = (44, 34, 0, 55) := rfl
theorem sub_s2m_3_6 : batchS2MShards sgrp_6 mbcs_3 = (133, 0, 0, 0) := rfl
theorem sub_m2m_1_1 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs1.partSigs = (0, 0, 758, 33) := rfl
theorem sub_m2m_1_2 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs2.partSigs = (0, 0, 753, 31) := rfl
theorem sub_m2m_1_3 : batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs3.partSigs = (0, 7, 708, 69) := rfl
theorem sub_m2m_2_1 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs1.partSigs = (0, 0, 672, 119) := rfl
theorem sub_m2m_2_2 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs2.partSigs = (0, 0, 634, 150) := rfl
theorem sub_m2m_2_3 : batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs3.partSigs = (0, 7, 585, 192) := rfl
theorem sub_m2m_3_1 : batchM2MRefute mbcs_3 MojibakeComplete.MBCSDefs1.partSigs = (0, 0, 107, 6) := rfl
theorem sub_m2m_3_2 : batchM2MRefute mbcs_3 MojibakeComplete.MBCSDefs2.partSigs = (0, 0, 98, 14) := rfl
theorem sub_m2m_3_3 : batchM2MRefute mbcs_3 MojibakeComplete.MBCSDefs3.partSigs = (0, 1, 96, 15) := rfl

def tallyM2S : Nat × Nat × Nat × Nat := sum4 [batchM2SShards mbcs_1 sgrp_1, batchM2SShards mbcs_1 sgrp_2, batchM2SShards mbcs_1 sgrp_3, batchM2SShards mbcs_1 sgrp_4, batchM2SShards mbcs_1 sgrp_5, batchM2SShards mbcs_1 sgrp_6, batchM2SShards mbcs_2 sgrp_1, batchM2SShards mbcs_2 sgrp_2, batchM2SShards mbcs_2 sgrp_3, batchM2SShards mbcs_2 sgrp_4, batchM2SShards mbcs_2 sgrp_5, batchM2SShards mbcs_2 sgrp_6, batchM2SShards mbcs_3 sgrp_1, batchM2SShards mbcs_3 sgrp_2, batchM2SShards mbcs_3 sgrp_3, batchM2SShards mbcs_3 sgrp_4, batchM2SShards mbcs_3 sgrp_5, batchM2SShards mbcs_3 sgrp_6]
def tallyS2M : Nat × Nat × Nat × Nat := sum4 [batchS2MShards sgrp_1 mbcs_1, batchS2MShards sgrp_2 mbcs_1, batchS2MShards sgrp_3 mbcs_1, batchS2MShards sgrp_4 mbcs_1, batchS2MShards sgrp_5 mbcs_1, batchS2MShards sgrp_6 mbcs_1, batchS2MShards sgrp_1 mbcs_2, batchS2MShards sgrp_2 mbcs_2, batchS2MShards sgrp_3 mbcs_2, batchS2MShards sgrp_4 mbcs_2, batchS2MShards sgrp_5 mbcs_2, batchS2MShards sgrp_6 mbcs_2, batchS2MShards sgrp_1 mbcs_3, batchS2MShards sgrp_2 mbcs_3, batchS2MShards sgrp_3 mbcs_3, batchS2MShards sgrp_4 mbcs_3, batchS2MShards sgrp_5 mbcs_3, batchS2MShards sgrp_6 mbcs_3]
def tallyM2A : Nat × Nat × Nat × Nat := batchM2A shardMbcs MojibakeComplete.AlgoAll.allAlgoSigs
def tallyA2M : Nat × Nat × Nat × Nat := batchA2M MojibakeComplete.AlgoAll.allAlgoSigs shardMbcs
def tallyM2MRefute : Nat × Nat × Nat × Nat := sum4 [batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs1.partSigs, batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs2.partSigs, batchM2MRefute mbcs_1 MojibakeComplete.MBCSDefs3.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs1.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs2.partSigs, batchM2MRefute mbcs_2 MojibakeComplete.MBCSDefs3.partSigs, batchM2MRefute mbcs_3 MojibakeComplete.MBCSDefs1.partSigs, batchM2MRefute mbcs_3 MojibakeComplete.MBCSDefs2.partSigs, batchM2MRefute mbcs_3 MojibakeComplete.MBCSDefs3.partSigs]

theorem m2s_ok : tallyM2S = (6827, 3280, 922, 1766) := by
  unfold tallyM2S; rw [sub_m2s_1_1, sub_m2s_1_2, sub_m2s_1_3, sub_m2s_1_4, sub_m2s_1_5, sub_m2s_1_6, sub_m2s_2_1, sub_m2s_2_2, sub_m2s_2_3, sub_m2s_2_4, sub_m2s_2_5, sub_m2s_2_6, sub_m2s_3_1, sub_m2s_3_2, sub_m2s_3_3, sub_m2s_3_4, sub_m2s_3_5, sub_m2s_3_6]; rfl
theorem s2m_ok : tallyS2M = (11388, 30, 360, 1017) := by
  unfold tallyS2M; rw [sub_s2m_1_1, sub_s2m_1_2, sub_s2m_1_3, sub_s2m_1_4, sub_s2m_1_5, sub_s2m_1_6, sub_s2m_2_1, sub_s2m_2_2, sub_s2m_2_3, sub_s2m_2_4, sub_s2m_2_5, sub_s2m_2_6, sub_s2m_3_1, sub_s2m_3_2, sub_s2m_3_3, sub_s2m_3_4, sub_s2m_3_5, sub_s2m_3_6]; rfl
theorem m2a_ok : tallyM2A = (298, 0, 2, 0) := rfl
theorem a2m_ok : tallyA2M = (118, 140, 6, 36) := rfl
theorem m2m_refute_ok : tallyM2MRefute = (0, 15, 4411, 629) := by
  unfold tallyM2MRefute; rw [sub_m2m_1_1, sub_m2m_1_2, sub_m2m_1_3, sub_m2m_2_1, sub_m2m_2_2, sub_m2m_2_3, sub_m2m_3_1, sub_m2m_3_2, sub_m2m_3_3]; rfl

end MojibakeComplete.CrossPairs.Shard11A

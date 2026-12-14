/- Full word-level verification of all 59 off-diagonal safe pairs among the 33 MBCS tables <= 2,000 words. -/
import MojibakeComplete.MBCSWords.Shard01
import MojibakeComplete.MBCSWords.Shard02
import MojibakeComplete.MBCSWords.Shard03
import MojibakeComplete.MBCSWords.Shard04

set_option maxRecDepth 32768

open Mojibake.MBCSModel

namespace MojibakeComplete.SmallMBCSPairs

theorem small_pair_267_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl
theorem small_pair_267_357 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard03.wordTable_357 (MojibakeComplete.MBCSDefs2.mbcsSig_357) = true := rfl
theorem small_pair_267_376 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard03.wordTable_376 (MojibakeComplete.MBCSDefs2.mbcsSig_376) = true := rfl
theorem small_pair_267_543 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard04.wordTable_543 (MojibakeComplete.MBCSDefs3.mbcsSig_543) = true := rfl
theorem small_pair_268_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_268_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_268_326 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard02.wordTable_326 (MojibakeComplete.MBCSDefs1.mbcsSig_326) = true := rfl
theorem small_pair_268_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_268_334 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_334 (MojibakeComplete.MBCSDefs1.mbcsSig_334) = true := rfl
theorem small_pair_268_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs2.mbcsSig_335) = true := rfl
theorem small_pair_268_360 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_360 (MojibakeComplete.MBCSDefs2.mbcsSig_360) = true := rfl
theorem small_pair_268_385 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard04.wordTable_385 (MojibakeComplete.MBCSDefs2.mbcsSig_385) = true := rfl
theorem small_pair_269_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_269_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_269_326 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard02.wordTable_326 (MojibakeComplete.MBCSDefs1.mbcsSig_326) = true := rfl
theorem small_pair_269_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_269_334 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_334 (MojibakeComplete.MBCSDefs1.mbcsSig_334) = true := rfl
theorem small_pair_269_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs2.mbcsSig_335) = true := rfl
theorem small_pair_269_360 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_360 (MojibakeComplete.MBCSDefs2.mbcsSig_360) = true := rfl
theorem small_pair_269_385 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard04.wordTable_385 (MojibakeComplete.MBCSDefs2.mbcsSig_385) = true := rfl
theorem small_pair_291_543 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_291 MojibakeComplete.MBCSWords.Shard04.wordTable_543 (MojibakeComplete.MBCSDefs3.mbcsSig_543) = true := rfl
theorem small_pair_294_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_294_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_294_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard03.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_294_334 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard03.wordTable_334 (MojibakeComplete.MBCSDefs1.mbcsSig_334) = true := rfl
theorem small_pair_294_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs2.mbcsSig_335) = true := rfl
theorem small_pair_294_360 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard03.wordTable_360 (MojibakeComplete.MBCSDefs2.mbcsSig_360) = true := rfl
theorem small_pair_294_385 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard04.wordTable_385 (MojibakeComplete.MBCSDefs2.mbcsSig_385) = true := rfl
theorem small_pair_297_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_297_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_297_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard03.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_297_334 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard03.wordTable_334 (MojibakeComplete.MBCSDefs1.mbcsSig_334) = true := rfl
theorem small_pair_297_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs2.mbcsSig_335) = true := rfl
theorem small_pair_297_360 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard03.wordTable_360 (MojibakeComplete.MBCSDefs2.mbcsSig_360) = true := rfl
theorem small_pair_297_385 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard04.wordTable_385 (MojibakeComplete.MBCSDefs2.mbcsSig_385) = true := rfl
theorem small_pair_326_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_326_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_326_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard03.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_326_334 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard03.wordTable_334 (MojibakeComplete.MBCSDefs1.mbcsSig_334) = true := rfl
theorem small_pair_326_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs2.mbcsSig_335) = true := rfl
theorem small_pair_326_360 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard03.wordTable_360 (MojibakeComplete.MBCSDefs2.mbcsSig_360) = true := rfl
theorem small_pair_326_385 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard04.wordTable_385 (MojibakeComplete.MBCSDefs2.mbcsSig_385) = true := rfl
theorem small_pair_360_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_360 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_376_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_376 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl
theorem small_pair_376_357 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_376 MojibakeComplete.MBCSWords.Shard03.wordTable_357 (MojibakeComplete.MBCSDefs2.mbcsSig_357) = true := rfl
theorem small_pair_376_543 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_376 MojibakeComplete.MBCSWords.Shard04.wordTable_543 (MojibakeComplete.MBCSDefs3.mbcsSig_543) = true := rfl
theorem small_pair_385_334 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_385 MojibakeComplete.MBCSWords.Shard03.wordTable_334 (MojibakeComplete.MBCSDefs1.mbcsSig_334) = true := rfl
theorem small_pair_388_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_388 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl
theorem small_pair_388_357 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_388 MojibakeComplete.MBCSWords.Shard03.wordTable_357 (MojibakeComplete.MBCSDefs2.mbcsSig_357) = true := rfl
theorem small_pair_388_358 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_388 MojibakeComplete.MBCSWords.Shard03.wordTable_358 (MojibakeComplete.MBCSDefs2.mbcsSig_358) = true := rfl
theorem small_pair_388_376 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_388 MojibakeComplete.MBCSWords.Shard03.wordTable_376 (MojibakeComplete.MBCSDefs2.mbcsSig_376) = true := rfl
theorem small_pair_388_543 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_388 MojibakeComplete.MBCSWords.Shard04.wordTable_543 (MojibakeComplete.MBCSDefs3.mbcsSig_543) = true := rfl
theorem small_pair_470_359 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_470 MojibakeComplete.MBCSWords.Shard03.wordTable_359 (MojibakeComplete.MBCSDefs2.mbcsSig_359) = true := rfl
theorem small_pair_470_471 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_470 MojibakeComplete.MBCSWords.Shard04.wordTable_471 (MojibakeComplete.MBCSDefs3.mbcsSig_471) = true := rfl
theorem small_pair_471_359 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_471 MojibakeComplete.MBCSWords.Shard03.wordTable_359 (MojibakeComplete.MBCSDefs2.mbcsSig_359) = true := rfl
theorem small_pair_471_470 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_471 MojibakeComplete.MBCSWords.Shard04.wordTable_470 (MojibakeComplete.MBCSDefs3.mbcsSig_470) = true := rfl
theorem small_pair_535_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_535 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_535_359 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_535 MojibakeComplete.MBCSWords.Shard03.wordTable_359 (MojibakeComplete.MBCSDefs2.mbcsSig_359) = true := rfl
theorem small_pair_543_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_543 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl

def smallPairCount : Nat := 59

end MojibakeComplete.SmallMBCSPairs

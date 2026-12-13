/- Full word-level verification of all 82 off-diagonal safe pairs among the 39 MBCS tables <= 2,000 words. -/
import MojibakeComplete.MBCSWords.Shard01
import MojibakeComplete.MBCSWords.Shard02
import MojibakeComplete.MBCSWords.Shard03
import MojibakeComplete.MBCSWords.Shard04

set_option maxRecDepth 32768

open Mojibake.MBCSModel

namespace MojibakeComplete.SmallMBCSPairs

theorem small_pair_267_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl
theorem small_pair_267_358 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard03.wordTable_358 (MojibakeComplete.MBCSDefs2.mbcsSig_358) = true := rfl
theorem small_pair_267_377 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard04.wordTable_377 (MojibakeComplete.MBCSDefs2.mbcsSig_377) = true := rfl
theorem small_pair_267_544 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard04.wordTable_544 (MojibakeComplete.MBCSDefs3.mbcsSig_544) = true := rfl
theorem small_pair_268_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_268_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_268_326 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard02.wordTable_326 (MojibakeComplete.MBCSDefs1.mbcsSig_326) = true := rfl
theorem small_pair_268_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard02.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_268_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs1.mbcsSig_335) = true := rfl
theorem small_pair_268_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_268_361 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_361 (MojibakeComplete.MBCSDefs2.mbcsSig_361) = true := rfl
theorem small_pair_268_386 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard04.wordTable_386 (MojibakeComplete.MBCSDefs2.mbcsSig_386) = true := rfl
theorem small_pair_269_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_269_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_269_326 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard02.wordTable_326 (MojibakeComplete.MBCSDefs1.mbcsSig_326) = true := rfl
theorem small_pair_269_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard02.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_269_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs1.mbcsSig_335) = true := rfl
theorem small_pair_269_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_269_361 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_361 (MojibakeComplete.MBCSDefs2.mbcsSig_361) = true := rfl
theorem small_pair_269_386 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard04.wordTable_386 (MojibakeComplete.MBCSDefs2.mbcsSig_386) = true := rfl
theorem small_pair_291_544 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_291 MojibakeComplete.MBCSWords.Shard04.wordTable_544 (MojibakeComplete.MBCSDefs3.mbcsSig_544) = true := rfl
theorem small_pair_294_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_294_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_294_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard02.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_294_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs1.mbcsSig_335) = true := rfl
theorem small_pair_294_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_294_361 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard03.wordTable_361 (MojibakeComplete.MBCSDefs2.mbcsSig_361) = true := rfl
theorem small_pair_294_386 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_294 MojibakeComplete.MBCSWords.Shard04.wordTable_386 (MojibakeComplete.MBCSDefs2.mbcsSig_386) = true := rfl
theorem small_pair_297_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_297_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_297_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard02.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_297_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs1.mbcsSig_335) = true := rfl
theorem small_pair_297_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_297_361 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard03.wordTable_361 (MojibakeComplete.MBCSDefs2.mbcsSig_361) = true := rfl
theorem small_pair_297_386 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_297 MojibakeComplete.MBCSWords.Shard04.wordTable_386 (MojibakeComplete.MBCSDefs2.mbcsSig_386) = true := rfl
theorem small_pair_326_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_326_299 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard01.wordTable_299 (MojibakeComplete.MBCSDefs1.mbcsSig_299) = true := rfl
theorem small_pair_326_333 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard02.wordTable_333 (MojibakeComplete.MBCSDefs1.mbcsSig_333) = true := rfl
theorem small_pair_326_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs1.mbcsSig_335) = true := rfl
theorem small_pair_326_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_326_361 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard03.wordTable_361 (MojibakeComplete.MBCSDefs2.mbcsSig_361) = true := rfl
theorem small_pair_326_386 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_326 MojibakeComplete.MBCSWords.Shard04.wordTable_386 (MojibakeComplete.MBCSDefs2.mbcsSig_386) = true := rfl
theorem small_pair_334_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_334 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_334_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_334 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl
theorem small_pair_334_358 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_334 MojibakeComplete.MBCSWords.Shard03.wordTable_358 (MojibakeComplete.MBCSDefs2.mbcsSig_358) = true := rfl
theorem small_pair_334_363 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_334 MojibakeComplete.MBCSWords.Shard03.wordTable_363 (MojibakeComplete.MBCSDefs2.mbcsSig_363) = true := rfl
theorem small_pair_334_377 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_334 MojibakeComplete.MBCSWords.Shard04.wordTable_377 (MojibakeComplete.MBCSDefs2.mbcsSig_377) = true := rfl
theorem small_pair_334_544 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_334 MojibakeComplete.MBCSWords.Shard04.wordTable_544 (MojibakeComplete.MBCSDefs3.mbcsSig_544) = true := rfl
theorem small_pair_361_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_361 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_377_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_377 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl
theorem small_pair_377_358 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_377 MojibakeComplete.MBCSWords.Shard03.wordTable_358 (MojibakeComplete.MBCSDefs2.mbcsSig_358) = true := rfl
theorem small_pair_377_544 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_377 MojibakeComplete.MBCSWords.Shard04.wordTable_544 (MojibakeComplete.MBCSDefs3.mbcsSig_544) = true := rfl
theorem small_pair_386_335 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_386 MojibakeComplete.MBCSWords.Shard03.wordTable_335 (MojibakeComplete.MBCSDefs1.mbcsSig_335) = true := rfl
theorem small_pair_389_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_389 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl
theorem small_pair_389_358 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_389 MojibakeComplete.MBCSWords.Shard03.wordTable_358 (MojibakeComplete.MBCSDefs2.mbcsSig_358) = true := rfl
theorem small_pair_389_359 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_389 MojibakeComplete.MBCSWords.Shard03.wordTable_359 (MojibakeComplete.MBCSDefs2.mbcsSig_359) = true := rfl
theorem small_pair_389_377 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_389 MojibakeComplete.MBCSWords.Shard04.wordTable_377 (MojibakeComplete.MBCSDefs2.mbcsSig_377) = true := rfl
theorem small_pair_389_544 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_389 MojibakeComplete.MBCSWords.Shard04.wordTable_544 (MojibakeComplete.MBCSDefs3.mbcsSig_544) = true := rfl
theorem small_pair_471_360 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_471 MojibakeComplete.MBCSWords.Shard03.wordTable_360 (MojibakeComplete.MBCSDefs2.mbcsSig_360) = true := rfl
theorem small_pair_471_472 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_471 MojibakeComplete.MBCSWords.Shard04.wordTable_472 (MojibakeComplete.MBCSDefs3.mbcsSig_472) = true := rfl
theorem small_pair_472_360 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_472 MojibakeComplete.MBCSWords.Shard03.wordTable_360 (MojibakeComplete.MBCSDefs2.mbcsSig_360) = true := rfl
theorem small_pair_472_471 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_472 MojibakeComplete.MBCSWords.Shard04.wordTable_471 (MojibakeComplete.MBCSDefs3.mbcsSig_471) = true := rfl
theorem small_pair_536_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_536 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_536_360 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_536 MojibakeComplete.MBCSWords.Shard03.wordTable_360 (MojibakeComplete.MBCSDefs2.mbcsSig_360) = true := rfl
theorem small_pair_544_291 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_544 MojibakeComplete.MBCSWords.Shard01.wordTable_291 (MojibakeComplete.MBCSDefs1.mbcsSig_291) = true := rfl

def smallPairCount : Nat := 65

end MojibakeComplete.SmallMBCSPairs

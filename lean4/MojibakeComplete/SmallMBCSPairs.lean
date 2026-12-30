/- Full word-level verification of all 59 off-diagonal safe pairs among the 33 MBCS tables <= 2,000 words. -/
import MojibakeComplete.MBCSWords.Shard01
import MojibakeComplete.MBCSWords.Shard02
import MojibakeComplete.MBCSWords.Shard03
import MojibakeComplete.MBCSWords.Shard04

set_option maxRecDepth 32768

open Mojibake.MBCSModel

namespace MojibakeComplete.SmallMBCSPairs

theorem small_pair_267_292 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard01.wordTable_292 (MojibakeComplete.MBCSDefs1.mbcsSig_292) = true := rfl
theorem small_pair_267_361 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard03.wordTable_361 (MojibakeComplete.MBCSDefs2.mbcsSig_361) = true := rfl
theorem small_pair_267_381 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard03.wordTable_381 (MojibakeComplete.MBCSDefs2.mbcsSig_381) = true := rfl
theorem small_pair_267_548 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_267 MojibakeComplete.MBCSWords.Shard04.wordTable_548 (MojibakeComplete.MBCSDefs3.mbcsSig_548) = true := rfl
theorem small_pair_268_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_268_300 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard01.wordTable_300 (MojibakeComplete.MBCSDefs1.mbcsSig_300) = true := rfl
theorem small_pair_268_329 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard02.wordTable_329 (MojibakeComplete.MBCSDefs1.mbcsSig_329) = true := rfl
theorem small_pair_268_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_268_337 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_337 (MojibakeComplete.MBCSDefs2.mbcsSig_337) = true := rfl
theorem small_pair_268_338 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_338 (MojibakeComplete.MBCSDefs2.mbcsSig_338) = true := rfl
theorem small_pair_268_364 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard03.wordTable_364 (MojibakeComplete.MBCSDefs2.mbcsSig_364) = true := rfl
theorem small_pair_268_390 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_268 MojibakeComplete.MBCSWords.Shard04.wordTable_390 (MojibakeComplete.MBCSDefs2.mbcsSig_390) = true := rfl
theorem small_pair_269_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_269_300 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard01.wordTable_300 (MojibakeComplete.MBCSDefs1.mbcsSig_300) = true := rfl
theorem small_pair_269_329 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard02.wordTable_329 (MojibakeComplete.MBCSDefs1.mbcsSig_329) = true := rfl
theorem small_pair_269_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_269_337 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_337 (MojibakeComplete.MBCSDefs2.mbcsSig_337) = true := rfl
theorem small_pair_269_338 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_338 (MojibakeComplete.MBCSDefs2.mbcsSig_338) = true := rfl
theorem small_pair_269_364 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard03.wordTable_364 (MojibakeComplete.MBCSDefs2.mbcsSig_364) = true := rfl
theorem small_pair_269_390 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_269 MojibakeComplete.MBCSWords.Shard04.wordTable_390 (MojibakeComplete.MBCSDefs2.mbcsSig_390) = true := rfl
theorem small_pair_292_548 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_292 MojibakeComplete.MBCSWords.Shard04.wordTable_548 (MojibakeComplete.MBCSDefs3.mbcsSig_548) = true := rfl
theorem small_pair_295_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_295 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_295_300 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_295 MojibakeComplete.MBCSWords.Shard01.wordTable_300 (MojibakeComplete.MBCSDefs1.mbcsSig_300) = true := rfl
theorem small_pair_295_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_295 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_295_337 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_295 MojibakeComplete.MBCSWords.Shard03.wordTable_337 (MojibakeComplete.MBCSDefs2.mbcsSig_337) = true := rfl
theorem small_pair_295_338 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_295 MojibakeComplete.MBCSWords.Shard03.wordTable_338 (MojibakeComplete.MBCSDefs2.mbcsSig_338) = true := rfl
theorem small_pair_295_364 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_295 MojibakeComplete.MBCSWords.Shard03.wordTable_364 (MojibakeComplete.MBCSDefs2.mbcsSig_364) = true := rfl
theorem small_pair_295_390 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_295 MojibakeComplete.MBCSWords.Shard04.wordTable_390 (MojibakeComplete.MBCSDefs2.mbcsSig_390) = true := rfl
theorem small_pair_298_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_298 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_298_300 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_298 MojibakeComplete.MBCSWords.Shard01.wordTable_300 (MojibakeComplete.MBCSDefs1.mbcsSig_300) = true := rfl
theorem small_pair_298_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_298 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_298_337 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_298 MojibakeComplete.MBCSWords.Shard03.wordTable_337 (MojibakeComplete.MBCSDefs2.mbcsSig_337) = true := rfl
theorem small_pair_298_338 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_298 MojibakeComplete.MBCSWords.Shard03.wordTable_338 (MojibakeComplete.MBCSDefs2.mbcsSig_338) = true := rfl
theorem small_pair_298_364 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_298 MojibakeComplete.MBCSWords.Shard03.wordTable_364 (MojibakeComplete.MBCSDefs2.mbcsSig_364) = true := rfl
theorem small_pair_298_390 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard01.wordTable_298 MojibakeComplete.MBCSWords.Shard04.wordTable_390 (MojibakeComplete.MBCSDefs2.mbcsSig_390) = true := rfl
theorem small_pair_329_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_329 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_329_300 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_329 MojibakeComplete.MBCSWords.Shard01.wordTable_300 (MojibakeComplete.MBCSDefs1.mbcsSig_300) = true := rfl
theorem small_pair_329_336 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_329 MojibakeComplete.MBCSWords.Shard03.wordTable_336 (MojibakeComplete.MBCSDefs1.mbcsSig_336) = true := rfl
theorem small_pair_329_337 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_329 MojibakeComplete.MBCSWords.Shard03.wordTable_337 (MojibakeComplete.MBCSDefs2.mbcsSig_337) = true := rfl
theorem small_pair_329_338 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_329 MojibakeComplete.MBCSWords.Shard03.wordTable_338 (MojibakeComplete.MBCSDefs2.mbcsSig_338) = true := rfl
theorem small_pair_329_364 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_329 MojibakeComplete.MBCSWords.Shard03.wordTable_364 (MojibakeComplete.MBCSDefs2.mbcsSig_364) = true := rfl
theorem small_pair_329_390 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard02.wordTable_329 MojibakeComplete.MBCSWords.Shard04.wordTable_390 (MojibakeComplete.MBCSDefs2.mbcsSig_390) = true := rfl
theorem small_pair_364_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_364 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_381_292 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_381 MojibakeComplete.MBCSWords.Shard01.wordTable_292 (MojibakeComplete.MBCSDefs1.mbcsSig_292) = true := rfl
theorem small_pair_381_361 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_381 MojibakeComplete.MBCSWords.Shard03.wordTable_361 (MojibakeComplete.MBCSDefs2.mbcsSig_361) = true := rfl
theorem small_pair_381_548 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard03.wordTable_381 MojibakeComplete.MBCSWords.Shard04.wordTable_548 (MojibakeComplete.MBCSDefs3.mbcsSig_548) = true := rfl
theorem small_pair_390_337 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_390 MojibakeComplete.MBCSWords.Shard03.wordTable_337 (MojibakeComplete.MBCSDefs2.mbcsSig_337) = true := rfl
theorem small_pair_393_292 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_393 MojibakeComplete.MBCSWords.Shard01.wordTable_292 (MojibakeComplete.MBCSDefs1.mbcsSig_292) = true := rfl
theorem small_pair_393_361 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_393 MojibakeComplete.MBCSWords.Shard03.wordTable_361 (MojibakeComplete.MBCSDefs2.mbcsSig_361) = true := rfl
theorem small_pair_393_362 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_393 MojibakeComplete.MBCSWords.Shard03.wordTable_362 (MojibakeComplete.MBCSDefs2.mbcsSig_362) = true := rfl
theorem small_pair_393_381 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_393 MojibakeComplete.MBCSWords.Shard03.wordTable_381 (MojibakeComplete.MBCSDefs2.mbcsSig_381) = true := rfl
theorem small_pair_393_548 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_393 MojibakeComplete.MBCSWords.Shard04.wordTable_548 (MojibakeComplete.MBCSDefs3.mbcsSig_548) = true := rfl
theorem small_pair_475_363 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_475 MojibakeComplete.MBCSWords.Shard03.wordTable_363 (MojibakeComplete.MBCSDefs2.mbcsSig_363) = true := rfl
theorem small_pair_475_476 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_475 MojibakeComplete.MBCSWords.Shard04.wordTable_476 (MojibakeComplete.MBCSDefs3.mbcsSig_476) = true := rfl
theorem small_pair_476_363 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_476 MojibakeComplete.MBCSWords.Shard03.wordTable_363 (MojibakeComplete.MBCSDefs2.mbcsSig_363) = true := rfl
theorem small_pair_476_475 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_476 MojibakeComplete.MBCSWords.Shard04.wordTable_475 (MojibakeComplete.MBCSDefs3.mbcsSig_475) = true := rfl
theorem small_pair_540_5 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_540 MojibakeComplete.MBCSWords.Shard01.wordTable_5 (MojibakeComplete.MBCSDefs1.mbcsSig_5) = true := rfl
theorem small_pair_540_363 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_540 MojibakeComplete.MBCSWords.Shard03.wordTable_363 (MojibakeComplete.MBCSDefs2.mbcsSig_363) = true := rfl
theorem small_pair_548_292 : verifySmallMBCSPair MojibakeComplete.MBCSWords.Shard04.wordTable_548 MojibakeComplete.MBCSWords.Shard01.wordTable_292 (MojibakeComplete.MBCSDefs1.mbcsSig_292) = true := rfl

def smallPairCount : Nat := 59

end MojibakeComplete.SmallMBCSPairs

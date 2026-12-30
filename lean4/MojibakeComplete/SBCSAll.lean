/- Aggregate of all 853 lightweight SBCS signatures (separate from Mat256 data shards). -/
import MojibakeComplete.SBCS.SigShard01
import MojibakeComplete.SBCS.SigShard02
import MojibakeComplete.SBCS.SigShard03
import MojibakeComplete.SBCS.SigShard04
import MojibakeComplete.SBCS.SigShard05
import MojibakeComplete.SBCS.SigShard06
import MojibakeComplete.SBCS.SigShard07
import MojibakeComplete.SBCS.SigShard08
import MojibakeComplete.SBCS.SigShard09
import MojibakeComplete.SBCS.SigShard10
import MojibakeComplete.SBCS.SigShard11
import MojibakeComplete.SBCS.SigShard12
import MojibakeComplete.SBCS.SigShard13
import MojibakeComplete.SBCS.SigShard14
import MojibakeComplete.SBCS.SigShard15
import MojibakeComplete.SBCS.SigShard16
import MojibakeComplete.SBCS.SigShard17
import MojibakeComplete.SBCS.SigShard18
import MojibakeComplete.SBCS.SigShard19
import MojibakeComplete.SBCS.SigShard20
import MojibakeComplete.SBCS.SigShard21
import MojibakeComplete.SBCS.SigShard22
import MojibakeComplete.SBCS.SigShard23
import MojibakeComplete.SBCS.SigShard24

open Mojibake.FastSBCS

set_option maxRecDepth 8192

namespace MojibakeComplete.SBCSAll

def allSbcsSigs : List SBCSSig :=
  MojibakeComplete.SBCS.SigShard01.shardSigs ++
  MojibakeComplete.SBCS.SigShard02.shardSigs ++
  MojibakeComplete.SBCS.SigShard03.shardSigs ++
  MojibakeComplete.SBCS.SigShard04.shardSigs ++
  MojibakeComplete.SBCS.SigShard05.shardSigs ++
  MojibakeComplete.SBCS.SigShard06.shardSigs ++
  MojibakeComplete.SBCS.SigShard07.shardSigs ++
  MojibakeComplete.SBCS.SigShard08.shardSigs ++
  MojibakeComplete.SBCS.SigShard09.shardSigs ++
  MojibakeComplete.SBCS.SigShard10.shardSigs ++
  MojibakeComplete.SBCS.SigShard11.shardSigs ++
  MojibakeComplete.SBCS.SigShard12.shardSigs ++
  MojibakeComplete.SBCS.SigShard13.shardSigs ++
  MojibakeComplete.SBCS.SigShard14.shardSigs ++
  MojibakeComplete.SBCS.SigShard15.shardSigs ++
  MojibakeComplete.SBCS.SigShard16.shardSigs ++
  MojibakeComplete.SBCS.SigShard17.shardSigs ++
  MojibakeComplete.SBCS.SigShard18.shardSigs ++
  MojibakeComplete.SBCS.SigShard19.shardSigs ++
  MojibakeComplete.SBCS.SigShard20.shardSigs ++
  MojibakeComplete.SBCS.SigShard21.shardSigs ++
  MojibakeComplete.SBCS.SigShard22.shardSigs ++
  MojibakeComplete.SBCS.SigShard23.shardSigs ++
  MojibakeComplete.SBCS.SigShard24.shardSigs

theorem all_sbcs_count : allSbcsSigs.length = 853 := rfl

def countSelfLevels (sigs : List SBCSSig) : Nat × Nat :=
  sigs.foldl (fun (c0, c3) s => if sbcsToSbcsLevel s s == 3 then (c0, c3 + 1) else (c0 + 1, c3)) (0, 0)

theorem sbcs_self_counts : countSelfLevels allSbcsSigs = (62, 791) := rfl

end MojibakeComplete.SBCSAll

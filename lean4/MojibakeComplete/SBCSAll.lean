/- Aggregate of all 846 verified SBCS encodings. -/
import MojibakeComplete.SBCS.Shard01
import MojibakeComplete.SBCS.Shard02
import MojibakeComplete.SBCS.Shard03
import MojibakeComplete.SBCS.Shard04
import MojibakeComplete.SBCS.Shard05
import MojibakeComplete.SBCS.Shard06
import MojibakeComplete.SBCS.Shard07
import MojibakeComplete.SBCS.Shard08
import MojibakeComplete.SBCS.Shard09
import MojibakeComplete.SBCS.Shard10
import MojibakeComplete.SBCS.Shard11
import MojibakeComplete.SBCS.Shard12
import MojibakeComplete.SBCS.Shard13
import MojibakeComplete.SBCS.Shard14
import MojibakeComplete.SBCS.Shard15
import MojibakeComplete.SBCS.Shard16
import MojibakeComplete.SBCS.Shard17
import MojibakeComplete.SBCS.Shard18
import MojibakeComplete.SBCS.Shard19
import MojibakeComplete.SBCS.Shard20
import MojibakeComplete.SBCS.Shard21
import MojibakeComplete.SBCS.Shard22
import MojibakeComplete.SBCS.Shard23
import MojibakeComplete.SBCS.Shard24

open Mojibake.FastSBCS

set_option maxRecDepth 8192

namespace MojibakeComplete.SBCSAll

def allSbcsSigs : List SBCSSig :=
  MojibakeComplete.SBCS.Shard01.shardSigs ++
  MojibakeComplete.SBCS.Shard02.shardSigs ++
  MojibakeComplete.SBCS.Shard03.shardSigs ++
  MojibakeComplete.SBCS.Shard04.shardSigs ++
  MojibakeComplete.SBCS.Shard05.shardSigs ++
  MojibakeComplete.SBCS.Shard06.shardSigs ++
  MojibakeComplete.SBCS.Shard07.shardSigs ++
  MojibakeComplete.SBCS.Shard08.shardSigs ++
  MojibakeComplete.SBCS.Shard09.shardSigs ++
  MojibakeComplete.SBCS.Shard10.shardSigs ++
  MojibakeComplete.SBCS.Shard11.shardSigs ++
  MojibakeComplete.SBCS.Shard12.shardSigs ++
  MojibakeComplete.SBCS.Shard13.shardSigs ++
  MojibakeComplete.SBCS.Shard14.shardSigs ++
  MojibakeComplete.SBCS.Shard15.shardSigs ++
  MojibakeComplete.SBCS.Shard16.shardSigs ++
  MojibakeComplete.SBCS.Shard17.shardSigs ++
  MojibakeComplete.SBCS.Shard18.shardSigs ++
  MojibakeComplete.SBCS.Shard19.shardSigs ++
  MojibakeComplete.SBCS.Shard20.shardSigs ++
  MojibakeComplete.SBCS.Shard21.shardSigs ++
  MojibakeComplete.SBCS.Shard22.shardSigs ++
  MojibakeComplete.SBCS.Shard23.shardSigs ++
  MojibakeComplete.SBCS.Shard24.shardSigs

theorem all_sbcs_count : allSbcsSigs.length = 846 := rfl

def countSelfLevels (sigs : List SBCSSig) : Nat × Nat :=
  sigs.foldl (fun (c0, c3) s => if sbcsToSbcsLevel s s == 3 then (c0, c3 + 1) else (c0 + 1, c3)) (0, 0)

theorem sbcs_self_counts : countSelfLevels allSbcsSigs = (62, 784) := rfl

end MojibakeComplete.SBCSAll

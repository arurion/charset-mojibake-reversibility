/- Aggregate of all 337 Table-MBCS canonical profiles. -/
import MojibakeComplete.MBCSDefs1
import MojibakeComplete.MBCSDefs2
import MojibakeComplete.MBCSDefs3

open Mojibake.MBCSModel

set_option maxRecDepth 8192

namespace MojibakeComplete.MBCSAll

def allMbcsSigs : List MBCSSig :=
  MojibakeComplete.MBCSDefs1.partSigs ++ MojibakeComplete.MBCSDefs2.partSigs ++ MojibakeComplete.MBCSDefs3.partSigs

theorem all_mbcs_count : allMbcsSigs.length = 337 := rfl

end MojibakeComplete.MBCSAll

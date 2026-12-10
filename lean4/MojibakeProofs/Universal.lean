/-
  MojibakeProofs.Universal
  Exhaustive 256-byte universal losslessness proofs for bijective single-byte encodings.
  Once an encoding B satisfies `ByteRoundtripIn B b` for all 256 bytes, arbitrary byte sequences
  from any source encoding survive `B.resave` 100% losslessly.
-/
import MojibakeProofs.Model
import MojibakeProofs.Tables

namespace Mojibake.Universal

open Mojibake
open Mojibake.Tables

/-- Boolean checker for single-byte roundtrip in B unconditionally (all 256 bytes). -/
def checkTotalRT (B : SBCS) (b : UInt8) : Bool :=
  match B.decode b with
  | some u => B.encode u == some b
  | none => false

theorem universal_of_nibble (B : SBCS)
    (h : nibbleCheck (checkTotalRT B) = true) :
    ∀ (ValidA : List UInt8 → Prop), Cond1_Lossless ValidA B := by
  apply universal_cond1_lift B
  have hall := forall_uint8_bool (checkTotalRT B) h
  intro b
  have hb' := hall b
  simp only [checkTotalRT] at hb'
  cases hdec : B.decode b with
  | none => simp [hdec] at hb'
  | some u =>
    simp [hdec] at hb'
    exact ⟨u, hdec, hb'⟩

theorem iso8859_1_universal : ∀ V, Cond1_Lossless V iso8859_1 :=
  universal_of_nibble iso8859_1 (by decide)

theorem iso8859_2_universal : ∀ V, Cond1_Lossless V iso8859_2 :=
  universal_of_nibble iso8859_2 (by decide)

theorem iso8859_15_universal : ∀ V, Cond1_Lossless V iso8859_15 :=
  universal_of_nibble iso8859_15 (by decide)

theorem macRoman_universal : ∀ V, Cond1_Lossless V macRoman :=
  universal_of_nibble macRoman (by decide)

theorem koi8R_universal : ∀ V, Cond1_Lossless V koi8R :=
  universal_of_nibble koi8R (by decide)

theorem cp037_universal : ∀ V, Cond1_Lossless V cp037 :=
  universal_of_nibble cp037 (by decide)

theorem cp500_universal : ∀ V, Cond1_Lossless V cp500 :=
  universal_of_nibble cp500 (by decide)

theorem ibm1047_universal : ∀ V, Cond1_Lossless V ibm1047 :=
  universal_of_nibble ibm1047 (by decide)

theorem viscii_universal : ∀ V, Cond1_Lossless V viscii :=
  universal_of_nibble viscii (by decide)

end Mojibake.Universal

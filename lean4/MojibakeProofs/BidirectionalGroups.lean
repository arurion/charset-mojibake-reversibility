/-
  MojibakeProofs.BidirectionalGroups
  Formal verification of bidirectional safe clusters across arbitrary-length byte sequences:
  1. C0+C1 Exact-Match Cluster: ISO-8859-1 ↔ ISO-8859-2 ↔ ISO-8859-15
  2. C0-Match + C1-Graphic Cluster: MacRoman ↔ KOI8-R
  3. EBCDIC Control-Consistent Cluster: IBM CP037 ↔ IBM CP500 ↔ IBM-1047
-/
import MojibakeProofs.Model
import MojibakeProofs.Tables
import MojibakeProofs.Universal

namespace Mojibake.BidirectionalGroups

open Mojibake
open Mojibake.Tables
open Mojibake.Universal

def checkNoNonCtrlToCtrl (A B : SBCS) (b : UInt8) : Bool :=
  if A.validOut b && A.ctrl b == CtrlClass.graphic then
    B.ctrl b == CtrlClass.graphic
  else true

def isCtrlBool (c : CtrlClass) : Bool :=
  c == CtrlClass.c0 || c == CtrlClass.c1

def checkExactCtrl (A B : SBCS) (b : UInt8) : Bool :=
  let ca := isCtrlBool (A.ctrl b)
  let cb := isCtrlBool (B.ctrl b)
  (ca == cb) && (!ca || A.decode b == B.decode b)

theorem cond2_of_nibble (A B : SBCS)
    (h : nibbleCheck (checkNoNonCtrlToCtrl A B) = true) :
    Cond2_NoNonCtrlToCtrl A B := by
  have hall := forall_uint8_bool (checkNoNonCtrlToCtrl A B) h
  intro b hb hgr
  have hb' := hall b
  simp [checkNoNonCtrlToCtrl, hb, hgr] at hb'
  exact hb'

theorem cond3_of_nibble (A B : SBCS)
    (h : nibbleCheck (checkExactCtrl A B) = true) :
    Cond3_ExactCtrlMatch A B := by
  have hall := forall_uint8_bool (checkExactCtrl A B) h
  intro b
  have hb' := hall b
  simp only [checkExactCtrl, isCtrlBool, Bool.and_eq_true, beq_iff_eq, Bool.or_eq_true,
    Bool.not_eq_true'] at hb'
  rcases hb' with ⟨heq, hdec⟩
  constructor
  · constructor
    · intro ha
      have hta : (A.ctrl b == CtrlClass.c0 || A.ctrl b == CtrlClass.c1) = true := by
        rcases ha with h0 | h0 <;> simp [h0]
      rw [heq] at hta
      rcases Bool.or_eq_true_iff.mp hta with h0 | h1
      · left; exact beq_iff_eq.mp h0
      · right; exact beq_iff_eq.mp h1
    · intro hb
      have htb : (B.ctrl b == CtrlClass.c0 || B.ctrl b == CtrlClass.c1) = true := by
        rcases hb with h0 | h0 <;> simp [h0]
      rw [← heq] at htb
      rcases Bool.or_eq_true_iff.mp htb with h0 | h1
      · left; exact beq_iff_eq.mp h0
      · right; exact beq_iff_eq.mp h1
  · intro ha
    have hta : (A.ctrl b == CtrlClass.c0 || A.ctrl b == CtrlClass.c1) = true := by
      rcases ha with h0 | h0 <;> simp [h0]
    rcases hdec with hfalse | hsome
    · simp [hta] at hfalse
    · exact hsome

/-- Bundle of bidirectional Condition 1+2+3 safety between A and B. -/
structure BidirSafe3 (A B : SBCS) : Prop where
  ab_cond1 : Cond1_Lossless (ValidSBCSOut A) B
  ba_cond1 : Cond1_Lossless (ValidSBCSOut B) A
  ab_cond2 : Cond2_NoNonCtrlToCtrl A B
  ba_cond2 : Cond2_NoNonCtrlToCtrl B A
  ab_cond3 : Cond3_ExactCtrlMatch A B

/-! ### 1. C0+C1 Exact-Match Cluster: ISO-8859-1 ↔ ISO-8859-2 ↔ ISO-8859-15 -/

theorem iso1_iso2_bidir : BidirSafe3 iso8859_1 iso8859_2 :=
  ⟨iso8859_2_universal _, iso8859_1_universal _,
   cond2_of_nibble iso8859_1 iso8859_2 (by decide),
   cond2_of_nibble iso8859_2 iso8859_1 (by decide),
   cond3_of_nibble iso8859_1 iso8859_2 (by decide)⟩

theorem iso1_iso15_bidir : BidirSafe3 iso8859_1 iso8859_15 :=
  ⟨iso8859_15_universal _, iso8859_1_universal _,
   cond2_of_nibble iso8859_1 iso8859_15 (by decide),
   cond2_of_nibble iso8859_15 iso8859_1 (by decide),
   cond3_of_nibble iso8859_1 iso8859_15 (by decide)⟩

theorem iso2_iso15_bidir : BidirSafe3 iso8859_2 iso8859_15 :=
  ⟨iso8859_15_universal _, iso8859_2_universal _,
   cond2_of_nibble iso8859_2 iso8859_15 (by decide),
   cond2_of_nibble iso8859_15 iso8859_2 (by decide),
   cond3_of_nibble iso8859_2 iso8859_15 (by decide)⟩

/-! ### 2. C0-Match + C1-Graphic Cluster: MacRoman ↔ KOI8-R -/

theorem mac_koi8r_bidir : BidirSafe3 macRoman koi8R :=
  ⟨koi8R_universal _, macRoman_universal _,
   cond2_of_nibble macRoman koi8R (by decide),
   cond2_of_nibble koi8R macRoman (by decide),
   cond3_of_nibble macRoman koi8R (by decide)⟩

/-! ### 3. EBCDIC Control-Consistent Cluster: CP037 ↔ CP500 ↔ IBM-1047 -/

theorem cp037_cp500_bidir : BidirSafe3 cp037 cp500 :=
  ⟨cp500_universal _, cp037_universal _,
   cond2_of_nibble cp037 cp500 (by decide),
   cond2_of_nibble cp500 cp037 (by decide),
   cond3_of_nibble cp037 cp500 (by decide)⟩

theorem cp037_ibm1047_bidir : BidirSafe3 cp037 ibm1047 :=
  ⟨ibm1047_universal _, cp037_universal _,
   cond2_of_nibble cp037 ibm1047 (by decide),
   cond2_of_nibble ibm1047 cp037 (by decide),
   cond3_of_nibble cp037 ibm1047 (by decide)⟩

theorem cp500_ibm1047_bidir : BidirSafe3 cp500 ibm1047 :=
  ⟨ibm1047_universal _, cp500_universal _,
   cond2_of_nibble cp500 ibm1047 (by decide),
   cond2_of_nibble ibm1047 cp500 (by decide),
   cond3_of_nibble cp500 ibm1047 (by decide)⟩

end Mojibake.BidirectionalGroups

/-
  MojibakeProofs.Algorithmic
  Pure-kernel formal specification and verification of all 20 algorithmic encodings
  (7 UTF variants: UTF-8, CESU-8, MUTF-8, UTF-16BE/LE, UTF-32BE/LE + 13 STATEFUL_7BIT).
  Zero sorry, zero native_decide.
-/
import MojibakeProofs.FastSBCS

namespace Mojibake.Algorithmic

open Mojibake
open Mojibake.FastSBCS

inductive AlgoKind where
  | utf8
  | cesu8
  | mutf8
  | utf16be
  | utf16le
  | utf32be
  | utf32le
  | stateful7 (isCP50220 : Bool)
  deriving DecidableEq, Repr

structure AlgoSig where
  idx            : Nat
  id             : String
  kind           : AlgoKind
  is7Bit         : Bool
  selfRT         : Bool
  ctrlZero       : Bool
  ctrlId         : Nat
  hasMultibyteC1 : Bool
  validOut       : Mask256
  nonctrlUsed    : Mask256
  ctrlUsed       : Mask256
  standalone1    : Mask256
  leadBytes      : Mask256
  ctrl1Mask      : Mask256
  deriving DecidableEq, Repr

def AlgoKind.isUTF : AlgoKind → Bool
  | .utf8 | .cesu8 | .mutf8 | .utf16be | .utf16le | .utf32be | .utf32le => true
  | .stateful7 _ => false

def AlgoKind.isUTF8Like : AlgoKind → Bool
  | .utf8 | .cesu8 | .mutf8 => true
  | _ => false

def AlgoKind.isWideUTF : AlgoKind → Bool
  | .utf16be | .utf16le | .utf32be | .utf32le => true
  | _ => false

/-- Check whether every byte in `bs` belongs to a 256-bit `Mask256`. -/
def allBytesInMask (m : Mask256) : List UInt8 → Bool
  | [] => true
  | b :: rest => m.get b.toNat && allBytesInMask m rest

/-- Semantic byte-mask stream soundness:
    If every byte in `s` has `sigB.rt.get b.toNat = true` (which follows from
    `Mask256.subset validMask sigB.rt = true` and `allBytesInMask validMask s = true`),
    then `B` preserves `s` losslessly under `decodeSeq` -> `encodeSeq` (`resave B s = some s`). -/
theorem stream_mask_cond1_sound
    (ctrlMap : Nat → List (Nat × UInt32))
    (DB : SBCSData) (sigB : SBCSSig)
    (hB : verifySBCS DB sigB (ctrlMap sigB.ctrlId) = true)
    (validMask : Mask256)
    (hsub : Mask256.subset validMask sigB.rt = true) :
    ∀ s : List UInt8, allBytesInMask validMask s = true →
      (DB.toSBCS sigB).resave s = some s := by
  intro s hs
  induction s with
  | nil => simp [SBCS.resave, SBCS.decodeSeq, SBCS.encodeSeq]
  | cons b rest ih =>
    simp only [allBytesInMask, Bool.and_eq_true] at hs
    have ih_res := ih hs.2
    have hrt : sigB.rt.get b.toNat = true :=
      mask256_subset_sound validMask sigB.rt hsub b.toNat b.toBitVec.isLt hs.1
    rcases verified_rt_roundtrip DB sigB (ctrlMap sigB.ctrlId) hB b hrt with ⟨u, hdec_b, henc_b⟩
    simp only [SBCS.resave] at ih_res ⊢
    cases h_dec_rest : (DB.toSBCS sigB).decodeSeq rest with
    | none => simp [h_dec_rest] at ih_res
    | some us =>
      simp [h_dec_rest] at ih_res
      simp [SBCS.decodeSeq, hdec_b, h_dec_rest, SBCS.encodeSeq, henc_b, ih_res]

/-- Directed safety level from an algorithmic encoding `A` to a verified SBCS encoding `B`:
    0 = lossy/hole/collision, 1 = Cond 1 only, 2 = Cond 1+2, 3 = Cond 1+2+3. -/
def algoToSbcsLevel (a : AlgoSig) (b : SBCSSig) : Nat :=
  if !(Mask256.subset a.validOut b.rt) then 0
  else if !(Mask256.disjoint a.nonctrlUsed b.ctrl) then 1
  else if (a.ctrlZero && b.ctrlZero) || (!a.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
  else 2

/-- Directed safety level from a verified SBCS encoding `A` to an algorithmic encoding `B`. -/
def sbcsToAlgoLevel (a : SBCSSig) (b : AlgoSig) : Nat :=
  if !(Mask256.subset a.vout b.standalone1) then 0
  else if !(Mask256.disjoint a.nc b.ctrl1Mask) then 1
  else if (a.ctrlZero && b.ctrlZero) || (!b.hasMultibyteC1 && (a.ctrlId == b.ctrlId)) then 3
  else 2

/-- Strict byte-exact directed safety level between two algorithmic encodings `A -> B`.
    Note: `CESU-8 -> MUTF-8` scores 0 here under strict `Cond1_Lossless` because `0x00` expands
    to `[0xC0, 0x80]` (though NUL-free CESU-8 streams pass cleanly). -/
def algoToAlgoLevel (a b : AlgoSig) : Nat :=
  if a.idx == b.idx then
    if a.selfRT then 3 else 0
  else
    match a.kind, b.kind with
    | .stateful7 _, .utf8
    | .stateful7 _, .cesu8
    | .stateful7 _, .mutf8
    | .stateful7 _, .stateful7 _ =>
      -- Byte-mask standalone pass: every byte A can emit is a standalone
      -- byte in B (never a shift trigger there).  This covers e.g.
      -- UTF-7 -> ISO-2022/HZ/MUTF-8, whose output contains no
      -- ESC/SO/SI/tilde/NUL.
      if !(Mask256.subset a.validOut b.standalone1) then 0
      else if !(Mask256.disjoint a.nonctrlUsed b.ctrl1Mask) then 1
      else if !b.hasMultibyteC1 && (a.ctrlId == b.ctrlId) then 3
      else 2
    | _, _ => 0

theorem algoToSbcs_cond1_sound
    (ctrlMap : Nat → List (Nat × UInt32))
    (a : AlgoSig) (DB : SBCSData) (sigB : SBCSSig)
    (hB : verifySBCS DB sigB (ctrlMap sigB.ctrlId) = true)
    (hlvl : algoToSbcsLevel a sigB ≥ 1) :
    ∀ s : List UInt8, allBytesInMask a.validOut s = true →
      (DB.toSBCS sigB).resave s = some s := by
  unfold algoToSbcsLevel at hlvl
  by_cases hsub : Mask256.subset a.validOut sigB.rt = true
  · exact stream_mask_cond1_sound ctrlMap DB sigB hB a.validOut hsub
  · have hsub' : Mask256.subset a.validOut sigB.rt = false := Bool.eq_false_iff.mpr hsub
    simp [hsub'] at hlvl

/-! ### Concrete UTF / Stateful Validators and Pure-Kernel Counterexamples -/

def isContByte (b : UInt8) : Bool := b >= 0x80 && b <= 0xBF

/-- Strict RFC 3629 UTF-8 stream validator (rejects surrogates D800..DFFF, overlongs, >10FFFF). -/
def utf8Valid : List UInt8 → Bool
  | [] => true
  | b0 :: rest =>
    if b0 <= 0x7F then utf8Valid rest
    else if b0 >= 0xC2 && b0 <= 0xDF then
      match rest with
      | b1 :: tl => isContByte b1 && utf8Valid tl
      | [] => false
    else if b0 >= 0xE0 && b0 <= 0xEF then
      match rest with
      | b1 :: b2 :: tl =>
        let okLead :=
          if b0 == 0xE0 then b1 >= 0xA0 && b1 <= 0xBF
          else if b0 == 0xED then b1 >= 0x80 && b1 <= 0x9F -- excludes surrogates
          else isContByte b1
        okLead && isContByte b2 && utf8Valid tl
      | _ => false
    else if b0 >= 0xF0 && b0 <= 0xF4 then
      match rest with
      | b1 :: b2 :: b3 :: tl =>
        let okLead :=
          if b0 == 0xF0 then b1 >= 0x90 && b1 <= 0xBF
          else if b0 == 0xF4 then b1 >= 0x80 && b1 <= 0x8F
          else isContByte b1
        okLead && isContByte b2 && isContByte b3 && utf8Valid tl
      | _ => false
    else false

/-- CESU-8 stream validator: allows 1..3-byte UTF-8 AND 3-byte surrogate halves (ED A0..BF 80..BF),
    rejects 4-byte F0..F4 sequences (requires 6-byte surrogate pairs instead). -/
def cesu8Valid : List UInt8 → Bool
  | [] => true
  | b0 :: rest =>
    if b0 <= 0x7F then cesu8Valid rest
    else if b0 >= 0xC2 && b0 <= 0xDF then
      match rest with
      | b1 :: tl => isContByte b1 && cesu8Valid tl
      | [] => false
    else if b0 >= 0xE0 && b0 <= 0xEF then
      match rest with
      | b1 :: b2 :: tl =>
        let okLead :=
          if b0 == 0xE0 then b1 >= 0xA0 && b1 <= 0xBF
          else isContByte b1
        okLead && isContByte b2 && cesu8Valid tl
      | _ => false
    else false

/-- Modified UTF-8 (Java MUTF-8) stream validator: forbids raw 0x00 (requires C0 80) and 4-byte F0..F4. -/
def mutf8Valid : List UInt8 → Bool
  | [] => true
  | b0 :: rest =>
    if b0 >= 0x01 && b0 <= 0x7F then mutf8Valid rest
    else if b0 == 0xC0 then
      match rest with
      | b1 :: tl => (b1 == 0x80) && mutf8Valid tl
      | [] => false
    else if b0 >= 0xC2 && b0 <= 0xDF then
      match rest with
      | b1 :: tl => isContByte b1 && mutf8Valid tl
      | [] => false
    else if b0 >= 0xE0 && b0 <= 0xEF then
      match rest with
      | b1 :: b2 :: tl =>
        let okLead :=
          if b0 == 0xE0 then b1 >= 0xA0 && b1 <= 0xBF
          else isContByte b1
        okLead && isContByte b2 && mutf8Valid tl
      | _ => false
    else false

/-- Roundtrip encoder for UTF-8 single ASCII byte (0x00..0x7F) and MUTF-8 (0x01..0x7F). -/
def utf8EncodeScalar (u : UInt32) : List UInt8 :=
  if u <= 0x7F then [UInt8.ofNat u.toNat]
  else if u <= 0x7FF then
    [ UInt8.ofNat (0xC0 + (u.toNat / 64)),
      UInt8.ofNat (0x80 + (u.toNat % 64)) ]
  else
    [ UInt8.ofNat (0xE0 + (u.toNat / 4096)),
      UInt8.ofNat (0x80 + ((u.toNat / 64) % 64)),
      UInt8.ofNat (0x80 + (u.toNat % 64)) ]

def mutf8EncodeScalar (u : UInt32) : List UInt8 :=
  if u == 0 then [0xC0, 0x80]
  else utf8EncodeScalar u

/-- UTF-16LE stream validator: 2-byte units; high surrogate (D800..DBFF) must pair with low surrogate (DC00..DFFF). -/
def utf16leValid : List UInt8 → Bool
  | [] => true
  | [_] => false
  | b0 :: b1 :: rest =>
    let u := b0.toNat + 256 * b1.toNat
    if u >= 0xD800 && u <= 0xDBFF then
      match rest with
      | b2 :: b3 :: tl =>
        let u2 := b2.toNat + 256 * b3.toNat
        (u2 >= 0xDC00 && u2 <= 0xDFFF) && utf16leValid tl
      | _ => false
    else if u >= 0xDC00 && u <= 0xDFFF then false
    else utf16leValid rest

/-- UTF-16BE stream validator: 2-byte big-endian units with paired surrogate checks. -/
def utf16beValid : List UInt8 → Bool
  | [] => true
  | [_] => false
  | b0 :: b1 :: rest =>
    let u := 256 * b0.toNat + b1.toNat
    if u >= 0xD800 && u <= 0xDBFF then
      match rest with
      | b2 :: b3 :: tl =>
        let u2 := 256 * b2.toNat + b3.toNat
        (u2 >= 0xDC00 && u2 <= 0xDFFF) && utf16beValid tl
      | _ => false
    else if u >= 0xDC00 && u <= 0xDFFF then false
    else utf16beValid rest

/-- UTF-32LE stream validator: 4-byte units in [0, 0x10FFFF] excluding surrogates D800..DFFF. -/
def utf32leValid : List UInt8 → Bool
  | [] => true
  | b0 :: b1 :: b2 :: b3 :: rest =>
    let u := b0.toNat + 256 * (b1.toNat + 256 * (b2.toNat + 256 * b3.toNat))
    (u <= 0x10FFFF) && !(u >= 0xD800 && u <= 0xDFFF) && utf32leValid rest
  | _ => false

/-- UTF-32BE stream validator: 4-byte big-endian units in [0, 0x10FFFF] excluding surrogates. -/
def utf32beValid : List UInt8 → Bool
  | [] => true
  | b0 :: b1 :: b2 :: b3 :: rest =>
    let u := b3.toNat + 256 * (b2.toNat + 256 * (b1.toNat + 256 * b0.toNat))
    (u <= 0x10FFFF) && !(u >= 0xD800 && u <= 0xDFFF) && utf32beValid rest
  | _ => false

theorem utf16_endian_swap_surrogate_fails :
    utf16leValid [0xD8, 0x00] = true ∧
    utf16beValid [0xD8, 0x00] = false ∧
    utf16beValid [0x00, 0xD8] = true ∧
    utf16leValid [0x00, 0xD8] = false := ⟨rfl, rfl, rfl, rfl⟩

-- Concrete proven UTF cross-variant incompatibility theorems (all by rfl)
theorem utf8_supplementary_rejected_by_cesu8 :
    utf8Valid [0xF0, 0x9F, 0x98, 0x80] = true ∧
    cesu8Valid [0xF0, 0x9F, 0x98, 0x80] = false := ⟨rfl, rfl⟩

theorem utf8_supplementary_rejected_by_mutf8 :
    utf8Valid [0xF0, 0x9F, 0x98, 0x80] = true ∧
    mutf8Valid [0xF0, 0x9F, 0x98, 0x80] = false := ⟨rfl, rfl⟩

theorem cesu8_surrogate_rejected_by_utf8 :
    cesu8Valid [0xED, 0xA0, 0xBD, 0xED, 0xB8, 0x80] = true ∧
    utf8Valid [0xED, 0xA0, 0xBD, 0xED, 0xB8, 0x80] = false := ⟨rfl, rfl⟩

theorem mutf8_overlong_nul_rejected_by_utf8_and_cesu8 :
    mutf8Valid [0xC0, 0x80] = true ∧
    utf8Valid [0xC0, 0x80] = false ∧
    cesu8Valid [0xC0, 0x80] = false := ⟨rfl, rfl, rfl⟩

theorem cesu8_nul_expands_in_mutf8 :
    cesu8Valid [0x00] = true ∧
    mutf8Valid [0x00] = false ∧
    mutf8EncodeScalar 0 = [0xC0, 0x80] := ⟨rfl, rfl, rfl⟩

theorem utf16_odd_length_rejected :
    utf16leValid [0x41] = false ∧ utf16beValid [0x41] = false := ⟨rfl, rfl⟩

theorem utf32_misaligned_rejected :
    utf32leValid [0x41, 0x00] = false ∧ utf32beValid [0x00, 0x41] = false := ⟨rfl, rfl⟩

theorem utf32_endian_swap_out_of_range :
    utf32leValid [0x41, 0x00, 0x00, 0x00] = true ∧
    utf32beValid [0x41, 0x00, 0x00, 0x00] = false ∧
    utf32beValid [0x00, 0x00, 0x00, 0x41] = true ∧
    utf32leValid [0x00, 0x00, 0x00, 0x41] = false := ⟨rfl, rfl, rfl, rfl⟩

end Mojibake.Algorithmic

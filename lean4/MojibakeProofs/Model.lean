/-
  MojibakeProofs.Model
  Formal model of character encodings, mojibake re-encoding roundtrip,
  and the three safety conditions (Cond 1, Cond 2, Cond 3) over arbitrary byte lists.
-/

namespace Mojibake

/-- Control character classification of a byte under a single-byte encoding. -/
inductive CtrlClass where
  | c0      -- Unicode Cc in U+0000..U+001F or U+007F
  | c1      -- Unicode Cc in U+0080..U+009F
  | graphic -- Non-control character (Unicode category != Cc)
  | hole    -- Unmapped / decode error (U+FFFD / ⊥)
  deriving DecidableEq, Repr

/-- A single-byte character encoding (SBCS) modeled via 256-byte decode/encode tables. -/
structure SBCS where
  name   : String
  decode : UInt8 → Option UInt32
  encode : UInt32 → Option UInt8
  ctrl   : UInt8 → CtrlClass
  /-- Canonical valid output domain (bytes emitted by a conforming encoder of A). -/
  validOut : UInt8 → Bool

/-- Decode a byte sequence under an SBCS, returning `none` if any byte hits a hole. -/
def SBCS.decodeSeq (E : SBCS) : List UInt8 → Option (List UInt32)
  | [] => some []
  | b :: bs =>
    match E.decode b, E.decodeSeq bs with
    | some u, some us => some (u :: us)
    | _, _ => none

/-- Encode a Unicode scalar sequence under an SBCS. -/
def SBCS.encodeSeq (E : SBCS) : List UInt32 → Option (List UInt8)
  | [] => some []
  | u :: us =>
    match E.encode u, E.encodeSeq us with
    | some b, some bs => some (b :: bs)
    | _, _ => none

/-- Mojibake re-save: interpret `bs` as encoding `B`, then save back as `B`. -/
def SBCS.resave (B : SBCS) (bs : List UInt8) : Option (List UInt8) :=
  match B.decodeSeq bs with
  | some us => B.encodeSeq us
  | none => none

/-- Arbitrary byte sequence is valid output of SBCS `A`. -/
def ValidSBCSOut (A : SBCS) (bs : List UInt8) : Prop :=
  ∀ b ∈ bs, A.validOut b = true

/-- Condition 1: 100% lossless roundtrip under misinterpretation as B (`resave B bs = some bs`). -/
def Cond1_Lossless (ValidA : List UInt8 → Prop) (B : SBCS) : Prop :=
  ∀ bs, ValidA bs → B.resave bs = some bs

/-- Condition 2 (SBCS → SBCS): No non-control byte of A is interpreted as a control byte in B. -/
def Cond2_NoNonCtrlToCtrl (A B : SBCS) : Prop :=
  ∀ b, A.validOut b = true →
    A.ctrl b = CtrlClass.graphic →
    B.ctrl b = CtrlClass.graphic

/-- Condition 3 (SBCS → SBCS): Control-character byte positions and meanings match identically
    (or both have zero control characters). -/
def Cond3_ExactCtrlMatch (A B : SBCS) : Prop :=
  ∀ b, (((A.ctrl b = CtrlClass.c0 ∨ A.ctrl b = CtrlClass.c1) ↔
        (B.ctrl b = CtrlClass.c0 ∨ B.ctrl b = CtrlClass.c1)) ∧
       ((A.ctrl b = CtrlClass.c0 ∨ A.ctrl b = CtrlClass.c1) → A.decode b = B.decode b))

/-- Pointwise roundtrip property on a single byte in B. -/
def ByteRoundtripIn (B : SBCS) (b : UInt8) : Prop :=
  ∃ u, B.decode b = some u ∧ B.encode u = some b

/-- Key Lifting Theorem: If every byte allowed in A's output roundtrips in B,
    then ANY byte sequence `bs` of arbitrary length in `ValidSBCSOut A`
    survives `resave B bs = some bs` 100% losslessly. -/
theorem sbcs_cond1_lift (A B : SBCS)
    (h_byte : ∀ b, A.validOut b = true → ByteRoundtripIn B b) :
    Cond1_Lossless (ValidSBCSOut A) B := by
  intro bs h_valid
  induction bs with
  | nil =>
    simp [SBCS.resave, SBCS.decodeSeq, SBCS.encodeSeq]
  | cons b rest ih =>
    have hb : A.validOut b = true := h_valid b (by simp)
    have hrest : ValidSBCSOut A rest := fun x hx => h_valid x (by simp [hx])
    rcases h_byte b hb with ⟨u, hdec, henc⟩
    have ih_res := ih hrest
    simp only [SBCS.resave] at ih_res ⊢
    cases h_dec_rest : B.decodeSeq rest with
    | none =>
      simp [h_dec_rest] at ih_res
    | some us =>
      simp [h_dec_rest] at ih_res
      simp [SBCS.decodeSeq, hdec, h_dec_rest, SBCS.encodeSeq, henc, ih_res]

theorem universal_resave_eq (B : SBCS)
    (h_byte : ∀ b, ByteRoundtripIn B b) :
    ∀ bs : List UInt8, B.resave bs = some bs := by
  intro bs
  induction bs with
  | nil =>
    simp [SBCS.resave, SBCS.decodeSeq, SBCS.encodeSeq]
  | cons b rest ih =>
    rcases h_byte b with ⟨u, hdec, henc⟩
    simp only [SBCS.resave] at ih ⊢
    cases h_dec_rest : B.decodeSeq rest with
    | none =>
      simp [h_dec_rest] at ih
    | some us =>
      simp [h_dec_rest] at ih
      simp [SBCS.decodeSeq, hdec, h_dec_rest, SBCS.encodeSeq, henc, ih]

/-- Stronger Universal Lifting Theorem: If B is a total bijection (every byte 0x00..0xFF
    roundtrips in B), then ANY byte list `bs` (from ANY source encoding A) survives `B.resave`. -/
theorem universal_cond1_lift (B : SBCS)
    (h_byte : ∀ b, ByteRoundtripIn B b) :
    ∀ (ValidA : List UInt8 → Prop), Cond1_Lossless ValidA B := by
  intro ValidA bs _
  exact universal_resave_eq B h_byte bs

def nibbleLoopLo (f : UInt8 → Bool) (hi : Nat) : Nat → Bool
  | 0 => true
  | k + 1 => f (UInt8.ofNat (hi * 16 + k)) && nibbleLoopLo f hi k

theorem nibbleLoopLo_true (f : UInt8 → Bool) (hi : Nat) :
    ∀ k lo, nibbleLoopLo f hi k = true → lo < k → f (UInt8.ofNat (hi * 16 + lo)) = true := by
  intro k
  induction k with
  | zero => intro lo _ hlt; cases hlt
  | succ k ih =>
    intro lo h hlt
    simp only [nibbleLoopLo, Bool.and_eq_true] at h
    rcases Nat.lt_succ_iff_lt_or_eq.mp hlt with h_lt | rfl
    · exact ih lo h.2 h_lt
    · exact h.1

def nibbleLoopHi (f : UInt8 → Bool) : Nat → Bool
  | 0 => true
  | h + 1 => nibbleLoopLo f h 16 && nibbleLoopHi f h

theorem nibbleLoopHi_true (f : UInt8 → Bool) :
    ∀ k hi, nibbleLoopHi f k = true → hi < k → nibbleLoopLo f hi 16 = true := by
  intro k
  induction k with
  | zero => intro hi _ hlt; cases hlt
  | succ k ih =>
    intro hi h hlt
    simp only [nibbleLoopHi, Bool.and_eq_true] at h
    rcases Nat.lt_succ_iff_lt_or_eq.mp hlt with h_lt | rfl
    · exact ih hi h.2 h_lt
    · exact h.1

/-- 16x16 nibble check over all 256 bytes (recursion depth <= 16). -/
def nibbleCheck (f : UInt8 → Bool) : Bool :=
  nibbleLoopHi f 16

/-- Exhaustive universal quantifier over all 256 UInt8 values from `nibbleCheck`. -/
theorem forall_uint8_of_nibble (P : UInt8 → Prop) [DecidablePred P]
    (h : nibbleCheck (fun b => decide (P b)) = true) :
    ∀ b : UInt8, P b := by
  intro b
  have hlt : b.toNat < 256 := b.toBitVec.isLt
  have hhi : b.toNat / 16 < 16 := Nat.div_lt_of_lt_mul hlt
  have hlo : b.toNat % 16 < 16 := Nat.mod_lt _ (by decide)
  have h1 := nibbleLoopHi_true (fun x => decide (P x)) 16 (b.toNat / 16) h hhi
  have h2 := nibbleLoopLo_true (fun x => decide (P x)) (b.toNat / 16) 16 (b.toNat % 16) h1 hlo
  have hdiv : b.toNat / 16 * 16 + b.toNat % 16 = b.toNat := by
    have := Nat.div_add_mod b.toNat 16
    omega
  rw [hdiv] at h2
  have hp : P (UInt8.ofNat b.toNat) := of_decide_eq_true h2
  simpa [UInt8.ofNat_toNat] using hp

/-- Exhaustive universal quantifier over all 256 UInt8 values for a Bool predicate. -/
theorem forall_uint8_bool (f : UInt8 → Bool)
    (h : nibbleCheck f = true) :
    ∀ b : UInt8, f b = true := by
  intro b
  have hlt : b.toNat < 256 := b.toBitVec.isLt
  have hhi : b.toNat / 16 < 16 := Nat.div_lt_of_lt_mul hlt
  have hlo : b.toNat % 16 < 16 := Nat.mod_lt _ (by decide)
  have h1 := nibbleLoopHi_true f 16 (b.toNat / 16) h hhi
  have h2 := nibbleLoopLo_true f (b.toNat / 16) 16 (b.toNat % 16) h1 hlo
  have hdiv : b.toNat / 16 * 16 + b.toNat % 16 = b.toNat := by
    have := Nat.div_add_mod b.toNat 16
    omega
  rw [hdiv] at h2
  simpa [UInt8.ofNat_toNat] using h2

end Mojibake

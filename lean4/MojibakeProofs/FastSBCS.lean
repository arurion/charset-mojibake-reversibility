/-
  MojibakeProofs.FastSBCS
  Fast, pure-kernel (no sorry, no native_decide) SBCS representation and pairwise verifier
  for all 853 canonical single-byte encodings using 256-bit Mask256 bitvectors,
  sorted inverse tables (O(256) verification), and shared control-map equivalence.
-/
import MojibakeProofs.Model

namespace Mojibake.FastSBCS

/-- 16-element row indexed by 4-bit nibble. -/
structure Row16 (α : Type) where
  x0 : α
  x1 : α
  x2 : α
  x3 : α
  x4 : α
  x5 : α
  x6 : α
  x7 : α
  x8 : α
  x9 : α
  xA : α
  xB : α
  xC : α
  xD : α
  xE : α
  xF : α
  deriving DecidableEq, Repr

def Row16.get {α : Type} (r : Row16 α) (i : Nat) : α :=
  if i < 8 then
    if i < 4 then
      if i < 2 then (if i == 0 then r.x0 else r.x1)
      else (if i == 2 then r.x2 else r.x3)
    else
      if i < 6 then (if i == 4 then r.x4 else r.x5)
      else (if i == 6 then r.x6 else r.x7)
  else
    if i < 12 then
      if i < 10 then (if i == 8 then r.x8 else r.x9)
      else (if i == 10 then r.xA else r.xB)
    else
      if i < 14 then (if i == 12 then r.xC else r.xD)
      else (if i == 14 then r.xE else r.xF)

abbrev Mat256 (α : Type) := Row16 (Row16 α)

def get256 {α : Type} (m : Mat256 α) (b : Nat) : α :=
  (m.get (b >>> 4)).get (b &&& 15)

/-- 256-bit mask stored as four 64-bit words. -/
structure Mask256 where
  w0 : UInt64
  w1 : UInt64
  w2 : UInt64
  w3 : UInt64
  deriving DecidableEq, Repr

def Mask256.zero : Mask256 := ⟨0, 0, 0, 0⟩

def Mask256.get (m : Mask256) (b : Nat) : Bool :=
  let w := if b < 64 then m.w0 else if b < 128 then m.w1 else if b < 192 then m.w2 else m.w3
  w.toBitVec.getLsbD (b &&& 63)

def Mask256.subset (a b : Mask256) : Bool :=
  (a.w0 &&& (~~~b.w0) == 0) &&
  (a.w1 &&& (~~~b.w1) == 0) &&
  (a.w2 &&& (~~~b.w2) == 0) &&
  (a.w3 &&& (~~~b.w3) == 0)

def Mask256.disjoint (a b : Mask256) : Bool :=
  (a.w0 &&& b.w0 == 0) &&
  (a.w1 &&& b.w1 == 0) &&
  (a.w2 &&& b.w2 == 0) &&
  (a.w3 &&& b.w3 == 0)

def Mask256.union (a b : Mask256) : Mask256 :=
  ⟨a.w0 ||| b.w0, a.w1 ||| b.w1, a.w2 ||| b.w2, a.w3 ||| b.w3⟩

def Mask256.inter (a b : Mask256) : Mask256 :=
  ⟨a.w0 &&& b.w0, a.w1 &&& b.w1, a.w2 &&& b.w2, a.w3 &&& b.w3⟩

/-- Compact signature of a verified SBCS encoding. -/
structure SBCSSig where
  idx      : Nat
  id       : String
  selfRT   : Bool
  ctrlZero : Bool
  ctrlId   : Nat
  vout     : Mask256
  rt       : Mask256
  nc       : Mask256
  ctrl     : Mask256
  deriving DecidableEq, Repr

/-- Complete SBCS definition with strictly sorted roundtrip inverse table. -/
structure SBCSData where
  dec   : Mat256 UInt32   -- 0xFFFFFFFF = hole; else Unicode scalar (or multi-cp tag >= 0x200000)
  flags : Mat256 UInt8    -- 0 = |0 roundtrip, 1 = |1 fallback, 3 = |3 rev_fallback, 255 = hole
  inv   : List (UInt32 × UInt8) -- strictly sorted by UInt32 for O(256) verification

def isC0U32 (u : UInt32) : Bool := u <= 0x1F || u == 0x7F
def isC1U32 (u : UInt32) : Bool := u >= 0x80 && u <= 0x9F
def isCtrlU32 (u : UInt32) : Bool := isC0U32 u || isC1U32 u

def isSlotValid (u : UInt32) (f : UInt8) : Bool :=
  u != 0xFFFFFFFF && f != 1 && f != 255

def isSlotVout (u : UInt32) (f : UInt8) : Bool :=
  u != 0xFFFFFFFF && f == 0

def isSlotNonCtrl (u : UInt32) (f : UInt8) : Bool :=
  isSlotValid u f && !isCtrlU32 u

def isSlotCtrl (u : UInt32) (f : UInt8) : Bool :=
  isSlotValid u f && isCtrlU32 u

def lookupSorted : List (UInt32 × UInt8) → UInt32 → Option UInt8
  | [], _ => none
  | (u', b) :: rest, u =>
    if u == u' then some b
    else if u < u' then none
    else lookupSorted rest u

def isStrictlySorted : List (UInt32 × UInt8) → Bool
  | [] => true
  | [_] => true
  | (u1, _) :: (u2, b2) :: rest => u1 < u2 && isStrictlySorted ((u2, b2) :: rest)

def checkInvEntries (dec : Mat256 UInt32) (flags : Mat256 UInt8) : List (UInt32 × UInt8) → Bool
  | [] => true
  | (u, b) :: rest =>
    u != 0xFFFFFFFF &&
    get256 dec b.toNat == u &&
    get256 flags b.toNat == 0 &&
    checkInvEntries dec flags rest

def bit64 (k : Nat) : UInt64 := (1 : UInt64) <<< UInt64.ofNat k

def mkMaskFromInv : List (UInt32 × UInt8) → Mask256 → Mask256
  | [], m => m
  | (_, b) :: rest, m =>
    let k := b.toNat
    let m2 :=
      if k < 64 then { m with w0 := m.w0 ||| bit64 k }
      else if k < 128 then { m with w1 := m.w1 ||| bit64 (k - 64) }
      else if k < 192 then { m with w2 := m.w2 ||| bit64 (k - 128) }
      else { m with w3 := m.w3 ||| bit64 (k - 192) }
    mkMaskFromInv rest m2

def packBits : List Bool → Nat
  | [] => 0
  | b :: bs => (if b then 1 else 0) + 2 * packBits bs

def rowToBoolList (p : UInt32 → UInt8 → Bool) (d : Row16 UInt32) (f : Row16 UInt8) : List Bool :=
  [ p d.x0 f.x0, p d.x1 f.x1, p d.x2 f.x2, p d.x3 f.x3,
    p d.x4 f.x4, p d.x5 f.x5, p d.x6 f.x6, p d.x7 f.x7,
    p d.x8 f.x8, p d.x9 f.x9, p d.xA f.xA, p d.xB f.xB,
    p d.xC f.xC, p d.xD f.xD, p d.xE f.xE, p d.xF f.xF ]

def pack4Rows (p : UInt32 → UInt8 → Bool)
    (d0 d1 d2 d3 : Row16 UInt32) (f0 f1 f2 f3 : Row16 UInt8) : UInt64 :=
  let n0 := packBits (rowToBoolList p d0 f0)
  let n1 := packBits (rowToBoolList p d1 f1)
  let n2 := packBits (rowToBoolList p d2 f2)
  let n3 := packBits (rowToBoolList p d3 f3)
  UInt64.ofNat (((n3 * 65536 + n2) * 65536 + n1) * 65536 + n0)

def matToMask (p : UInt32 → UInt8 → Bool) (dm : Mat256 UInt32) (fm : Mat256 UInt8) : Mask256 :=
  ⟨ pack4Rows p dm.x0 dm.x1 dm.x2 dm.x3 fm.x0 fm.x1 fm.x2 fm.x3,
    pack4Rows p dm.x4 dm.x5 dm.x6 dm.x7 fm.x4 fm.x5 fm.x6 fm.x7,
    pack4Rows p dm.x8 dm.x9 dm.xA dm.xB fm.x8 fm.x9 fm.xA fm.xB,
    pack4Rows p dm.xC dm.xD dm.xE dm.xF fm.xC fm.xD fm.xE fm.xF ⟩

def extractCtrlPairs (base k : Nat) : List (UInt32 × UInt8) → List (Nat × UInt32)
  | [] => []
  | (u, fl) :: rest =>
    if isSlotCtrl u fl then (base + k, u) :: extractCtrlPairs base (k + 1) rest
    else extractCtrlPairs base (k + 1) rest

def rowToPairs (d : Row16 UInt32) (f : Row16 UInt8) : List (UInt32 × UInt8) :=
  [ (d.x0, f.x0), (d.x1, f.x1), (d.x2, f.x2), (d.x3, f.x3),
    (d.x4, f.x4), (d.x5, f.x5), (d.x6, f.x6), (d.x7, f.x7),
    (d.x8, f.x8), (d.x9, f.x9), (d.xA, f.xA), (d.xB, f.xB),
    (d.xC, f.xC), (d.xD, f.xD), (d.xE, f.xE), (d.xF, f.xF) ]

def extractCtrlRow (d : Row16 UInt32) (f : Row16 UInt8) (base : Nat) : List (Nat × UInt32) :=
  extractCtrlPairs base 0 (rowToPairs d f)

def matRows (dm : Mat256 UInt32) (fm : Mat256 UInt8) : List (Row16 UInt32 × Row16 UInt8) :=
  [ (dm.x0, fm.x0), (dm.x1, fm.x1), (dm.x2, fm.x2), (dm.x3, fm.x3),
    (dm.x4, fm.x4), (dm.x5, fm.x5), (dm.x6, fm.x6), (dm.x7, fm.x7),
    (dm.x8, fm.x8), (dm.x9, fm.x9), (dm.xA, fm.xA), (dm.xB, fm.xB),
    (dm.xC, fm.xC), (dm.xD, fm.xD), (dm.xE, fm.xE), (dm.xF, fm.xF) ]

def extractCtrlAux (base : Nat) : List (Row16 UInt32 × Row16 UInt8) → List (Nat × UInt32)
  | [] => []
  | (d, f) :: rest => extractCtrlRow d f base ++ extractCtrlAux (base + 16) rest

def extractCtrl (dm : Mat256 UInt32) (fm : Mat256 UInt8) : List (Nat × UInt32) :=
  extractCtrlAux 0 (matRows dm fm)

/-- Full O(256) verification predicate connecting an SBCSData table to its SBCSSig and canonical ctrlList. -/
def verifySBCS (D : SBCSData) (sig : SBCSSig) (ctrlList : List (Nat × UInt32)) : Bool :=
  isStrictlySorted D.inv &&
  checkInvEntries D.dec D.flags D.inv &&
  (mkMaskFromInv D.inv Mask256.zero == sig.rt) &&
  (matToMask isSlotVout D.dec D.flags == sig.vout) &&
  (matToMask isSlotNonCtrl D.dec D.flags == sig.nc) &&
  (matToMask isSlotCtrl D.dec D.flags == sig.ctrl) &&
  (extractCtrl D.dec D.flags == ctrlList) &&
  (sig.ctrlZero == ctrlList.isEmpty) &&
  (sig.selfRT == Mask256.subset (matToMask isSlotValid D.dec D.flags) sig.rt)

/-- Convert verified SBCSData + sig into a semantic Mojibake.SBCS model. -/
def SBCSData.toSBCS (D : SBCSData) (sig : SBCSSig) : Mojibake.SBCS where
  name := sig.id
  decode := fun b =>
    let u := get256 D.dec b.toNat
    let fl := get256 D.flags b.toNat
    if isSlotValid u fl then some u else none
  encode := fun u => lookupSorted D.inv u
  ctrl := fun b =>
    let u := get256 D.dec b.toNat
    let fl := get256 D.flags b.toNat
    if !isSlotValid u fl then CtrlClass.hole
    else if isC0U32 u then CtrlClass.c0
    else if isC1U32 u then CtrlClass.c1
    else CtrlClass.graphic
  validOut := fun b => sig.vout.get b.toNat

/-- Fast pairwise level computation using 256-bit Mask256 arithmetic:
    0 = BROKEN, 1 = COND1_ONLY, 2 = COND1_2, 3 = COND1_2_3. -/
def sbcsToSbcsLevel (a b : SBCSSig) : Nat :=
  if a.idx == b.idx then
    if a.selfRT then 3 else 0
  else if !(Mask256.subset a.vout b.rt) then 0
  else if !(Mask256.disjoint a.nc b.ctrl) then 1
  else if (a.ctrlZero && b.ctrlZero) || (a.ctrlId == b.ctrlId) then 3
  else 2

/-! ### Bit-level Soundness Lemmas (0 sorry, pure kernel) -/

theorem u64_subset (x y : UInt64) (h : (x &&& (~~~y) == 0) = true) (k : Nat) (hk : k < 64) :
    x.toBitVec.getLsbD k = true → y.toBitVec.getLsbD k = true := by
  have hx : x.toBitVec &&& ~~~y.toBitVec = 0#64 := eq_of_beq h |> congrArg UInt64.toBitVec
  have hbit := congrArg (fun bv => bv.getLsbD k) hx
  simp only [BitVec.getLsbD_and, BitVec.getLsbD_not, BitVec.getLsbD_zero, hk, decide_true, Bool.true_and] at hbit
  intro hx1
  rw [hx1, Bool.true_and, Bool.not_eq_false'] at hbit
  exact hbit

theorem u64_disjoint (x y : UInt64) (h : (x &&& y == 0) = true) (k : Nat) :
    x.toBitVec.getLsbD k = true → y.toBitVec.getLsbD k = false := by
  have hx : x.toBitVec &&& y.toBitVec = 0#64 := eq_of_beq h |> congrArg UInt64.toBitVec
  have hbit := congrArg (fun bv => bv.getLsbD k) hx
  simp only [BitVec.getLsbD_and, BitVec.getLsbD_zero] at hbit
  intro hx1
  rw [hx1, Bool.true_and] at hbit
  exact hbit

theorem nat_shr_4 (n : Nat) : n >>> 4 = n / 16 := Nat.shiftRight_eq_div_pow n 4

theorem nat_and_63 (n : Nat) (hn : n < 256) : n &&& 63 = n % 64 := by
  have h : ∀ x : Fin 256, x.val &&& 63 = x.val % 64 := by decide +kernel
  exact h ⟨n, hn⟩

theorem nat_and_15 (n : Nat) (hn : n < 256) : n &&& 15 = n % 16 := by
  have h : ∀ x : Fin 256, x.val &&& 15 = x.val % 16 := by decide +kernel
  exact h ⟨n, hn⟩

theorem mask256_subset_sound (a b : Mask256) (h : Mask256.subset a b = true)
    (i : Nat) (hi : i < 256) :
    a.get i = true → b.get i = true := by
  simp only [Mask256.subset, Bool.and_eq_true] at h
  rcases h with ⟨⟨⟨h0, h1⟩, h2⟩, h3⟩
  simp only [Mask256.get]
  have hmod : i &&& 63 < 64 := by rw [nat_and_63 i hi]; omega
  by_cases c1 : i < 64
  · simp only [c1, ite_true]
    exact u64_subset a.w0 b.w0 h0 (i &&& 63) hmod
  · by_cases c2 : i < 128
    · simp only [c1, c2, ite_false, ite_true]
      exact u64_subset a.w1 b.w1 h1 (i &&& 63) hmod
    · by_cases c3 : i < 192
      · simp only [c1, c2, c3, ite_false, ite_true]
        exact u64_subset a.w2 b.w2 h2 (i &&& 63) hmod
      · simp only [c1, c2, c3, ite_false]
        exact u64_subset a.w3 b.w3 h3 (i &&& 63) hmod

theorem mask256_disjoint_sound (a b : Mask256) (h : Mask256.disjoint a b = true)
    (i : Nat) :
    a.get i = true → b.get i = false := by
  simp only [Mask256.disjoint, Bool.and_eq_true] at h
  rcases h with ⟨⟨⟨h0, h1⟩, h2⟩, h3⟩
  simp only [Mask256.get]
  by_cases c1 : i < 64
  · simp only [c1, ite_true]; exact u64_disjoint a.w0 b.w0 h0 (i &&& 63)
  · by_cases c2 : i < 128
    · simp only [c1, c2, ite_false, ite_true]; exact u64_disjoint a.w1 b.w1 h1 (i &&& 63)
    · by_cases c3 : i < 192
      · simp only [c1, c2, c3, ite_false, ite_true]; exact u64_disjoint a.w2 b.w2 h2 (i &&& 63)
      · simp only [c1, c2, c3, ite_false]; exact u64_disjoint a.w3 b.w3 h3 (i &&& 63)

theorem bit64_getLsbD (k i : Nat) (hk : k < 64) (hi : i < 64) :
    ((bit64 k).toBitVec.getLsbD i) = decide (i = k) := by
  have hs : (bit64 k).toBitVec = (1#64) <<< ((BitVec.ofNat 64 k % 64#64).toNat) := rfl
  rw [hs, BitVec.getLsbD_shiftLeft]
  have hmod : (BitVec.ofNat 64 k % 64#64).toNat = k := by
    have hlt : k < 2^64 := by omega
    simp [BitVec.toNat_umod, BitVec.toNat_ofNat, Nat.mod_eq_of_lt hlt, Nat.mod_eq_of_lt hk]
  simp only [hmod, hi, decide_true, Bool.true_and]
  by_cases hik : k ≤ i
  · have hni : ¬ (i < k) := by omega
    simp only [hni, Bool.not_false, Bool.true_and, BitVec.getLsbD_ofNat]
    have htb : (1 : Nat).testBit (i - k) = decide (i - k = 0) := by
      cases h : i - k <;> simp [Nat.testBit_zero, Nat.testBit_succ]
    rw [htb]
    have hlt64 : i - k < 64 := by omega
    have hiff : i - k = 0 ↔ i = k := by omega
    simp [hlt64, hiff]
  · have hlt : i < k := by omega
    have hne : i ≠ k := by omega
    simp [hlt, hne]

theorem mkMaskFromInv_get :
    ∀ (inv : List (UInt32 × UInt8)) (acc : Mask256) (b : UInt8),
      (mkMaskFromInv inv acc).get b.toNat = true →
      acc.get b.toNat = true ∨ ∃ u, (u, b) ∈ inv := by
  intro inv
  induction inv with
  | nil =>
    intro acc b h
    exact Or.inl h
  | cons hd tl ih =>
    rcases hd with ⟨u0, b0⟩
    intro acc b h
    have htl := ih _ b h
    rcases htl with h_acc2 | ⟨u', hmem⟩
    · have hb_lt : b.toNat < 256 := b.toBitVec.isLt
      have hb0_lt : b0.toNat < 256 := b0.toBitVec.isLt
      have h63b : b.toNat &&& 63 = b.toNat % 64 := nat_and_63 b.toNat hb_lt
      have hmod_lt : b.toNat &&& 63 < 64 := by rw [h63b]; omega
      by_cases hsame : b0 = b
      · subst hsame; exact Or.inr ⟨u0, by simp⟩
      · have hne : b0.toNat ≠ b.toNat := fun heq => hsame (UInt8.eq_of_toBitVec_eq (BitVec.eq_of_toNat_eq heq))
        left
        by_cases c1 : b0.toNat < 64
        · simp only [c1, ite_true] at h_acc2
          simp only [Mask256.get] at h_acc2 ⊢
          by_cases b1 : b.toNat < 64
          · simp only [b1, ite_true] at h_acc2 ⊢
            rw [UInt64.toBitVec_or, BitVec.getLsbD_or] at h_acc2
            rw [bit64_getLsbD b0.toNat (b.toNat &&& 63) c1 hmod_lt] at h_acc2
            have hneq : (b.toNat &&& 63) ≠ b0.toNat := by rw [h63b]; omega
            simpa [hneq] using h_acc2
          · simpa [b1] using h_acc2
        · by_cases c2 : b0.toNat < 128
          · simp only [c1, c2, ite_false, ite_true] at h_acc2
            simp only [Mask256.get] at h_acc2 ⊢
            by_cases b1 : b.toNat < 64
            · simpa [b1] using h_acc2
            · by_cases b2 : b.toNat < 128
              · simp only [b1, b2, ite_false, ite_true] at h_acc2 ⊢
                rw [UInt64.toBitVec_or, BitVec.getLsbD_or] at h_acc2
                rw [bit64_getLsbD (b0.toNat - 64) (b.toNat &&& 63) (by omega) hmod_lt] at h_acc2
                have hneq : (b.toNat &&& 63) ≠ b0.toNat - 64 := by rw [h63b]; omega
                simpa [hneq] using h_acc2
              · simpa [b1, b2] using h_acc2
          · by_cases c3 : b0.toNat < 192
            · simp only [c1, c2, c3, ite_false, ite_true] at h_acc2
              simp only [Mask256.get] at h_acc2 ⊢
              by_cases b1 : b.toNat < 64
              · simpa [b1] using h_acc2
              · by_cases b2 : b.toNat < 128
                · simpa [b1, b2] using h_acc2
                · by_cases b3 : b.toNat < 192
                  · simp only [b1, b2, b3, ite_false, ite_true] at h_acc2 ⊢
                    rw [UInt64.toBitVec_or, BitVec.getLsbD_or] at h_acc2
                    rw [bit64_getLsbD (b0.toNat - 128) (b.toNat &&& 63) (by omega) hmod_lt] at h_acc2
                    have hneq : (b.toNat &&& 63) ≠ b0.toNat - 128 := by rw [h63b]; omega
                    simpa [hneq] using h_acc2
                  · simpa [b1, b2, b3] using h_acc2
            · simp only [c1, c2, c3, ite_false] at h_acc2
              simp only [Mask256.get] at h_acc2 ⊢
              by_cases b1 : b.toNat < 64
              · simpa [b1] using h_acc2
              · by_cases b2 : b.toNat < 128
                · simpa [b1, b2] using h_acc2
                · by_cases b3 : b.toNat < 192
                  · simpa [b1, b2, b3] using h_acc2
                  · simp only [b1, b2, b3, ite_false] at h_acc2 ⊢
                    rw [UInt64.toBitVec_or, BitVec.getLsbD_or] at h_acc2
                    rw [bit64_getLsbD (b0.toNat - 192) (b.toNat &&& 63) (by omega) hmod_lt] at h_acc2
                    have hneq : (b.toNat &&& 63) ≠ b0.toNat - 192 := by rw [h63b]; omega
                    simpa [hneq] using h_acc2
    · exact Or.inr ⟨u', List.mem_cons_of_mem _ hmem⟩

theorem mask_zero_get_false (k : Nat) : Mask256.zero.get k = false := by
  simp [Mask256.get, Mask256.zero]

theorem checkInvEntries_mem (dec : Mat256 UInt32) (flags : Mat256 UInt8) :
    ∀ (inv : List (UInt32 × UInt8)) (u : UInt32) (b : UInt8),
      checkInvEntries dec flags inv = true →
      (u, b) ∈ inv →
      u ≠ 0xFFFFFFFF ∧ get256 dec b.toNat = u ∧ get256 flags b.toNat = 0 := by
  intro inv u b hck hmem
  induction inv with
  | nil => cases hmem
  | cons hd tl ih =>
    rcases hd with ⟨u0, b0⟩
    simp only [checkInvEntries, Bool.and_eq_true] at hck
    rcases hck with ⟨⟨⟨hu0, hdec⟩, hfl⟩, htl⟩
    rcases List.mem_cons.mp hmem with heq | hmem_tl
    · cases heq
      exact ⟨by simpa using hu0, eq_of_beq hdec, eq_of_beq hfl⟩
    · exact ih htl hmem_tl

theorem strictlySorted_tail {x : UInt32 × UInt8} {xs : List (UInt32 × UInt8)}
    (h : isStrictlySorted (x :: xs) = true) : isStrictlySorted xs = true := by
  cases xs with
  | nil => rfl
  | cons y ys =>
    simp only [isStrictlySorted, Bool.and_eq_true] at h
    exact h.2

theorem strictlySorted_head_lt :
    ∀ (xs : List (UInt32 × UInt8)) (u0 : UInt32) (b0 : UInt8) (u : UInt32) (b : UInt8),
      isStrictlySorted ((u0, b0) :: xs) = true →
      (u, b) ∈ xs →
      u0 < u := by
  intro xs
  induction xs with
  | nil => intro _ _ _ _ _ hmem; cases hmem
  | cons hd tl ih =>
    rcases hd with ⟨u1, b1⟩
    intro u0 b0 u b hsort hmem
    simp only [isStrictlySorted, Bool.and_eq_true] at hsort
    have h01 : u0 < u1 := of_decide_eq_true hsort.1
    rcases List.mem_cons.mp hmem with heq | htl
    · cases heq; exact h01
    · have h1u : u1 < u := ih u1 b1 u b hsort.2 htl
      exact UInt32.lt_trans h01 h1u

theorem lookupSorted_of_mem :
    ∀ (xs : List (UInt32 × UInt8)) (u : UInt32) (b : UInt8),
      isStrictlySorted xs = true →
      (u, b) ∈ xs →
      lookupSorted xs u = some b := by
  intro xs u b hsort hmem
  induction xs with
  | nil => cases hmem
  | cons hd tl ih =>
    rcases hd with ⟨u0, b0⟩
    rcases List.mem_cons.mp hmem with heq | htl
    · cases heq
      simp [lookupSorted]
    · have hlt : u0 < u := strictlySorted_head_lt tl u0 b0 u b hsort htl
      have hne : (u == u0) = false := by
        apply beq_false_of_ne
        intro h; subst h; exact UInt32.lt_irrefl _ hlt
      have hnlt : ¬ (u < u0) := fun h => UInt32.lt_irrefl _ (UInt32.lt_trans h hlt)
      simp only [lookupSorted, hne, ite_false, hnlt]
      exact ih (strictlySorted_tail hsort) htl

theorem packBits_lt : ∀ (bs : List Bool), packBits bs < 2 ^ bs.length
  | [] => by simp [packBits]
  | b :: bs => by
    have ih := packBits_lt bs
    cases b <;> simp [packBits, Nat.pow_succ] <;> omega

theorem packBits_testBit : ∀ (bs : List Bool) (k : Nat),
    (packBits bs).testBit k = bs.getD k false
  | [], k => by simp [packBits]
  | b :: bs, 0 => by cases b <;> simp [packBits, Nat.testBit_zero]
  | b :: bs, k + 1 => by
    cases b
    · simp [packBits, Nat.testBit_succ, packBits_testBit bs k]
    · simp only [packBits, ite_true, Nat.testBit_succ, List.getD_cons_succ]
      have hdiv : (1 + 2 * packBits bs) / 2 = packBits bs := by omega
      rw [hdiv, packBits_testBit bs k]

theorem testBit_add_mul_pow2 (a b k B : Nat) (ha : a < 2 ^ B) :
    (a + b * 2 ^ B).testBit k = if k < B then a.testBit k else b.testBit (k - B) := by
  induction B generalizing a k with
  | zero =>
    have ha0 : a = 0 := by simp at ha; exact ha
    subst ha0; simp
  | succ B ih =>
    have hpow : 2 ^ (B + 1) = 2 * 2 ^ B := by rw [Nat.pow_succ, Nat.mul_comm]
    cases k with
    | zero =>
      simp only [Nat.zero_lt_succ, ite_true, Nat.testBit_zero]
      have hmul : a + b * 2 ^ (B + 1) = a + 2 * (b * 2 ^ B) := by
        rw [hpow, ← Nat.mul_assoc, Nat.mul_comm b 2, Nat.mul_assoc]
      rw [hmul, Nat.add_mul_mod_self_left]
    | succ k =>
      have hmul : a + b * 2 ^ (B + 1) = a + 2 * (b * 2 ^ B) := by
        rw [hpow, ← Nat.mul_assoc, Nat.mul_comm b 2, Nat.mul_assoc]
      have hdiv : (a + b * 2 ^ (B + 1)) / 2 = a / 2 + b * 2 ^ B := by
        rw [hmul, Nat.add_mul_div_left _ _ (by decide)]
      rw [Nat.testBit_succ, hdiv, Nat.testBit_succ]
      have ha2 : a / 2 < 2 ^ B := by rw [hpow] at ha; omega
      rw [ih (a / 2) k ha2]
      by_cases hk : k < B
      · have hks : k + 1 < B + 1 := by omega
        simp [hk, hks]
      · have hks : ¬ (k + 1 < B + 1) := by omega
        have hsub : k + 1 - (B + 1) = k - B := by omega
        simp [hk, hks, hsub]

theorem rowToBoolList_len (p : UInt32 → UInt8 → Bool) (d : Row16 UInt32) (f : Row16 UInt8) :
    (rowToBoolList p d f).length = 16 := rfl

theorem rowToBoolList_getD (p : UInt32 → UInt8 → Bool) (d : Row16 UInt32) (f : Row16 UInt8)
    (k : Nat) (hk : k < 16) :
    (rowToBoolList p d f).getD k false = p (d.get k) (f.get k) := by
  rcases k with _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | k
  all_goals first | rfl | omega

theorem pack4_arith (a b c d : Nat) :
    ((d * 65536 + c) * 65536 + b) * 65536 + a =
    a + (b + (c + d * 2 ^ 16) * 2 ^ 16) * 2 ^ 16 := by
  have h16 : (65536 : Nat) = 2 ^ 16 := rfl
  rw [h16]
  simp only [Nat.add_mul, Nat.mul_add, Nat.mul_assoc]
  ac_rfl

theorem u64_ofNat_getLsbD (x k : Nat) (hk : k < 64) :
    (UInt64.ofNat x).toBitVec.getLsbD k = x.testBit k := by
  have h : (UInt64.ofNat x).toBitVec = BitVec.ofNat 64 x := rfl
  rw [h, BitVec.getLsbD_ofNat]
  simp [hk]

theorem pack4Rows_getLsbD (p : UInt32 → UInt8 → Bool)
    (d0 d1 d2 d3 : Row16 UInt32) (f0 f1 f2 f3 : Row16 UInt8) (k : Nat) (hk : k < 64) :
    (pack4Rows p d0 d1 d2 d3 f0 f1 f2 f3).toBitVec.getLsbD k =
      if k < 16 then p (d0.get k) (f0.get k)
      else if k < 32 then p (d1.get (k - 16)) (f1.get (k - 16))
      else if k < 48 then p (d2.get (k - 32)) (f2.get (k - 32))
      else p (d3.get (k - 48)) (f3.get (k - 48)) := by
  unfold pack4Rows
  dsimp only
  rw [u64_ofNat_getLsbD _ k hk, pack4_arith]
  have hlt0 : packBits (rowToBoolList p d0 f0) < 2 ^ 16 := packBits_lt _
  have hlt1 : packBits (rowToBoolList p d1 f1) < 2 ^ 16 := packBits_lt _
  have hlt2 : packBits (rowToBoolList p d2 f2) < 2 ^ 16 := packBits_lt _
  rw [testBit_add_mul_pow2 _ _ k 16 hlt0]
  by_cases c0 : k < 16
  · simp only [c0, ite_true, packBits_testBit, rowToBoolList_getD _ _ _ k c0]
  · simp only [c0, ite_false]
    rw [testBit_add_mul_pow2 _ _ (k - 16) 16 hlt1]
    by_cases c1 : k < 32
    · have hk1 : k - 16 < 16 := by omega
      simp only [c1, hk1, ite_true, packBits_testBit, rowToBoolList_getD _ _ _ (k - 16) hk1]
    · have hk1 : ¬ (k - 16 < 16) := by omega
      have hsub32 : k - 16 - 16 = k - 32 := by omega
      simp only [c1, hk1, ite_false, hsub32]
      rw [testBit_add_mul_pow2 _ _ (k - 32) 16 hlt2]
      by_cases c2 : k < 48
      · have hk2 : k - 32 < 16 := by omega
        simp only [c2, hk2, ite_true, packBits_testBit, rowToBoolList_getD _ _ _ (k - 32) hk2]
      · have hk2 : ¬ (k - 32 < 16) := by omega
        have hk3 : k - 48 < 16 := by omega
        have hsub : k - 32 - 16 = k - 48 := by omega
        simp only [c2, hk2, ite_false, hsub, packBits_testBit, rowToBoolList_getD _ _ _ (k - 48) hk3]

theorem row16_get_idx {α : Type} (m : Row16 α) (hi : Nat) (hhi : hi < 16) :
    m.get hi =
      if hi == 0 then m.x0 else if hi == 1 then m.x1 else if hi == 2 then m.x2 else if hi == 3 then m.x3
      else if hi == 4 then m.x4 else if hi == 5 then m.x5 else if hi == 6 then m.x6 else if hi == 7 then m.x7
      else if hi == 8 then m.x8 else if hi == 9 then m.x9 else if hi == 10 then m.xA else if hi == 11 then m.xB
      else if hi == 12 then m.xC else if hi == 13 then m.xD else if hi == 14 then m.xE else m.xF := by
  rcases hi with _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | k
  all_goals first | rfl | omega

theorem matToMask_get (p : UInt32 → UInt8 → Bool) (dm : Mat256 UInt32) (fm : Mat256 UInt8)
    (b : UInt8) :
    (matToMask p dm fm).get b.toNat = p (get256 dm b.toNat) (get256 fm b.toNat) := by
  have hb : b.toNat < 256 := b.toBitVec.isLt
  have hdiv16 : b.toNat >>> 4 = b.toNat / 16 := nat_shr_4 b.toNat
  have hmod16 : b.toNat &&& 15 = b.toNat % 16 := nat_and_15 b.toNat hb
  have hdiv64 : b.toNat &&& 63 = b.toNat % 64 := nat_and_63 b.toNat hb
  have hmod : b.toNat &&& 63 < 64 := by rw [hdiv64]; omega
  rw [Mask256.get]; dsimp only [matToMask]
  simp only [get256, hdiv16, hmod16]
  by_cases c1 : b.toNat < 64
  · rw [if_pos c1, pack4Rows_getLsbD _ _ _ _ _ _ _ _ _ _ hmod, hdiv64]
    have hm : b.toNat % 64 = b.toNat := by omega
    rw [hm]
    by_cases q0 : b.toNat < 16
    · have h0 : b.toNat / 16 = 0 := by omega
      have h1 : b.toNat % 16 = b.toNat := by omega
      simp [q0, h0, h1, Row16.get]
    · by_cases q1 : b.toNat < 32
      · have h0 : b.toNat / 16 = 1 := by omega
        have h1 : b.toNat % 16 = b.toNat - 16 := by omega
        simp [q0, q1, h0, h1, Row16.get]
      · by_cases q2 : b.toNat < 48
        · have h0 : b.toNat / 16 = 2 := by omega
          have h1 : b.toNat % 16 = b.toNat - 32 := by omega
          simp [q0, q1, q2, h0, h1, Row16.get]
        · have h0 : b.toNat / 16 = 3 := by omega
          have h1 : b.toNat % 16 = b.toNat - 48 := by omega
          simp [q0, q1, q2, h0, h1, Row16.get]
  · rw [if_neg c1]
    by_cases c2 : b.toNat < 128
    · rw [if_pos c2, pack4Rows_getLsbD _ _ _ _ _ _ _ _ _ _ hmod, hdiv64]
      have hm : b.toNat % 64 = b.toNat - 64 := by omega
      rw [hm]
      by_cases q0 : b.toNat < 80
      · have h0 : b.toNat / 16 = 4 := by omega
        have h1 : b.toNat % 16 = b.toNat - 64 := by omega
        have hk : b.toNat - 64 < 16 := by omega
        simp [hk, h0, h1, Row16.get]
      · by_cases q1 : b.toNat < 96
        · have h0 : b.toNat / 16 = 5 := by omega
          have h1 : b.toNat % 16 = b.toNat - 80 := by omega
          have hk0 : ¬ (b.toNat - 64 < 16) := by omega
          have hk1 : b.toNat - 64 < 32 := by omega
          have hsub : b.toNat - 64 - 16 = b.toNat - 80 := by omega
          simp [hk0, hk1, h0, h1, hsub, Row16.get]
        · by_cases q2 : b.toNat < 112
          · have h0 : b.toNat / 16 = 6 := by omega
            have h1 : b.toNat % 16 = b.toNat - 96 := by omega
            have hk0 : ¬ (b.toNat - 64 < 16) := by omega
            have hk1 : ¬ (b.toNat - 64 < 32) := by omega
            have hk2 : b.toNat - 64 < 48 := by omega
            have hsub : b.toNat - 64 - 32 = b.toNat - 96 := by omega
            simp [hk0, hk1, hk2, h0, h1, hsub, Row16.get]
          · have h0 : b.toNat / 16 = 7 := by omega
            have h1 : b.toNat % 16 = b.toNat - 112 := by omega
            have hk0 : ¬ (b.toNat - 64 < 16) := by omega
            have hk1 : ¬ (b.toNat - 64 < 32) := by omega
            have hk2 : ¬ (b.toNat - 64 < 48) := by omega
            have hsub : b.toNat - 64 - 48 = b.toNat - 112 := by omega
            simp [hk0, hk1, hk2, h0, h1, hsub, Row16.get]
    · rw [if_neg c2]
      by_cases c3 : b.toNat < 192
      · rw [if_pos c3, pack4Rows_getLsbD _ _ _ _ _ _ _ _ _ _ hmod, hdiv64]
        have hm : b.toNat % 64 = b.toNat - 128 := by omega
        rw [hm]
        by_cases q0 : b.toNat < 144
        · have h0 : b.toNat / 16 = 8 := by omega
          have h1 : b.toNat % 16 = b.toNat - 128 := by omega
          have hk : b.toNat - 128 < 16 := by omega
          simp [hk, h0, h1, Row16.get]
        · by_cases q1 : b.toNat < 160
          · have h0 : b.toNat / 16 = 9 := by omega
            have h1 : b.toNat % 16 = b.toNat - 144 := by omega
            have hk0 : ¬ (b.toNat - 128 < 16) := by omega
            have hk1 : b.toNat - 128 < 32 := by omega
            have hsub : b.toNat - 128 - 16 = b.toNat - 144 := by omega
            simp [hk0, hk1, h0, h1, hsub, Row16.get]
          · by_cases q2 : b.toNat < 176
            · have h0 : b.toNat / 16 = 10 := by omega
              have h1 : b.toNat % 16 = b.toNat - 160 := by omega
              have hk0 : ¬ (b.toNat - 128 < 16) := by omega
              have hk1 : ¬ (b.toNat - 128 < 32) := by omega
              have hk2 : b.toNat - 128 < 48 := by omega
              have hsub : b.toNat - 128 - 32 = b.toNat - 160 := by omega
              simp [hk0, hk1, hk2, h0, h1, hsub, Row16.get]
            · have h0 : b.toNat / 16 = 11 := by omega
              have h1 : b.toNat % 16 = b.toNat - 176 := by omega
              have hk0 : ¬ (b.toNat - 128 < 16) := by omega
              have hk1 : ¬ (b.toNat - 128 < 32) := by omega
              have hk2 : ¬ (b.toNat - 128 < 48) := by omega
              have hsub : b.toNat - 128 - 48 = b.toNat - 176 := by omega
              simp [hk0, hk1, hk2, h0, h1, hsub, Row16.get]
      · rw [if_neg c3, pack4Rows_getLsbD _ _ _ _ _ _ _ _ _ _ hmod, hdiv64]
        have hm : b.toNat % 64 = b.toNat - 192 := by omega
        rw [hm]
        by_cases q0 : b.toNat < 208
        · have h0 : b.toNat / 16 = 12 := by omega
          have h1 : b.toNat % 16 = b.toNat - 192 := by omega
          have hk : b.toNat - 192 < 16 := by omega
          simp [hk, h0, h1, Row16.get]
        · by_cases q1 : b.toNat < 224
          · have h0 : b.toNat / 16 = 13 := by omega
            have h1 : b.toNat % 16 = b.toNat - 208 := by omega
            have hk0 : ¬ (b.toNat - 192 < 16) := by omega
            have hk1 : b.toNat - 192 < 32 := by omega
            have hsub : b.toNat - 192 - 16 = b.toNat - 208 := by omega
            simp [hk0, hk1, h0, h1, hsub, Row16.get]
          · by_cases q2 : b.toNat < 240
            · have h0 : b.toNat / 16 = 14 := by omega
              have h1 : b.toNat % 16 = b.toNat - 224 := by omega
              have hk0 : ¬ (b.toNat - 192 < 16) := by omega
              have hk1 : ¬ (b.toNat - 192 < 32) := by omega
              have hk2 : b.toNat - 192 < 48 := by omega
              have hsub : b.toNat - 192 - 32 = b.toNat - 224 := by omega
              simp [hk0, hk1, hk2, h0, h1, hsub, Row16.get]
            · have h0 : b.toNat / 16 = 15 := by omega
              have h1 : b.toNat % 16 = b.toNat - 240 := by omega
              have hk0 : ¬ (b.toNat - 192 < 16) := by omega
              have hk1 : ¬ (b.toNat - 192 < 32) := by omega
              have hk2 : ¬ (b.toNat - 192 < 48) := by omega
              have hsub : b.toNat - 192 - 48 = b.toNat - 240 := by omega
              simp [hk0, hk1, hk2, h0, h1, hsub, Row16.get]

theorem extractCtrlPairs_range (base k : Nat) (xs : List (UInt32 × UInt8)) (n : Nat) (u : UInt32)
    (h : (n, u) ∈ extractCtrlPairs base k xs) :
    base + k ≤ n ∧ n < base + k + xs.length := by
  induction xs generalizing k with
  | nil => simp [extractCtrlPairs] at h
  | cons hd tl ih =>
    rcases hd with ⟨u0, f0⟩
    simp only [extractCtrlPairs] at h
    split at h
    · rcases List.mem_cons.mp h with heq | htl
      · cases heq; simp [List.length_cons]
      · have ih' := ih (k + 1) htl; simp [List.length_cons]; omega
    · have ih' := ih (k + 1) h; simp [List.length_cons]; omega

theorem extractCtrlPairs_mem (base k i : Nat) (xs : List (UInt32 × UInt8)) (hi : i < xs.length) (u : UInt32) :
    (base + k + i, u) ∈ extractCtrlPairs base k xs ↔
      (isSlotCtrl (xs[i]).1 (xs[i]).2 = true ∧ (xs[i]).1 = u) := by
  induction xs generalizing k i with
  | nil => simp at hi
  | cons hd tl ih =>
    rcases hd with ⟨u0, f0⟩
    cases i with
    | zero =>
      simp only [extractCtrlPairs, Nat.add_zero, List.getElem_cons_zero]
      split
      · case isTrue ht =>
        constructor
        · intro hmem
          rcases List.mem_cons.mp hmem with heq | htl
          · cases heq; exact ⟨ht, rfl⟩
          · have hr := extractCtrlPairs_range base (k + 1) tl (base + k) u htl
            omega
        · intro ⟨_, hu⟩; subst hu; simp
      · case isFalse hf =>
        constructor
        · intro hmem
          have hr := extractCtrlPairs_range base (k + 1) tl (base + k) u hmem
          omega
        · intro ⟨ht, _⟩; exact absurd ht hf
    | succ i' =>
      have hi' : i' < tl.length := by simp only [List.length_cons] at hi; omega
      have hidx : base + k + (i' + 1) = base + (k + 1) + i' := by omega
      simp only [extractCtrlPairs, List.getElem_cons_succ, hidx]
      split
      · constructor
        · intro hmem
          rcases List.mem_cons.mp hmem with heq | htl
          · have hn : base + (k + 1) + i' = base + k := congrArg Prod.fst heq
            omega
          · exact (ih (k + 1) i' hi').mp htl
        · intro hres; exact List.mem_cons_of_mem _ ((ih (k + 1) i' hi').mpr hres)
      · exact ih (k + 1) i' hi'

theorem rowToPairs_getElem (d : Row16 UInt32) (f : Row16 UInt8) (k : Nat) (hk : k < 16) :
    (rowToPairs d f)[k]'(by simpa [rowToPairs] using hk) = (d.get k, f.get k) := by
  rcases k with _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | m
  all_goals first | rfl | omega

theorem extractCtrlRow_mem (d : Row16 UInt32) (f : Row16 UInt8) (base k : Nat) (hk : k < 16) (u : UInt32) :
    (base + k, u) ∈ extractCtrlRow d f base ↔
      (isSlotCtrl (d.get k) (f.get k) = true ∧ d.get k = u) := by
  unfold extractCtrlRow
  have hlen : (rowToPairs d f).length = 16 := rfl
  have h := extractCtrlPairs_mem base 0 k (rowToPairs d f) (by rw [hlen]; exact hk) u
  simp only [Nat.add_zero] at h
  rw [h, rowToPairs_getElem d f k hk]

theorem extractCtrlRow_range (d : Row16 UInt32) (f : Row16 UInt8) (base n : Nat) (u : UInt32)
    (h : (n, u) ∈ extractCtrlRow d f base) :
    base ≤ n ∧ n < base + 16 := by
  unfold extractCtrlRow at h
  have h1 := extractCtrlPairs_range base 0 (rowToPairs d f) n u h
  have hlen : (rowToPairs d f).length = 16 := rfl
  rw [hlen, Nat.add_zero] at h1
  exact h1

theorem extractCtrlAux_ge (base n : Nat) (u : UInt32) (xs : List (Row16 UInt32 × Row16 UInt8))
    (h : (n, u) ∈ extractCtrlAux base xs) : base ≤ n := by
  induction xs generalizing base with
  | nil => simp [extractCtrlAux] at h
  | cons hd tl ih =>
    simp only [extractCtrlAux, List.mem_append] at h
    rcases h with h1 | h2
    · exact (extractCtrlRow_range hd.1 hd.2 base n u h1).1
    · have := ih (base + 16) h2; omega

theorem extractCtrlAux_mem (rows : List (Row16 UInt32 × Row16 UInt8))
    (base hi lo : Nat) (hhi : hi < rows.length) (hlo : lo < 16) (u : UInt32) :
    (base + hi * 16 + lo, u) ∈ extractCtrlAux base rows ↔
      (isSlotCtrl (rows[hi].1.get lo) (rows[hi].2.get lo) = true ∧ rows[hi].1.get lo = u) := by
  induction rows generalizing base hi with
  | nil => simp at hhi
  | cons hd tl ih =>
    cases hi with
    | zero =>
      simp only [extractCtrlAux, List.mem_append, Nat.zero_mul, Nat.add_zero, List.getElem_cons_zero]
      constructor
      · intro h
        rcases h with h1 | h2
        · exact (extractCtrlRow_mem hd.1 hd.2 base lo hlo u).mp h1
        · have hge := extractCtrlAux_ge (base + 16) (base + lo) u tl h2
          omega
      · intro h
        left
        exact (extractCtrlRow_mem hd.1 hd.2 base lo hlo u).mpr h
    | succ hi' =>
      have hhi' : hi' < tl.length := by simp only [List.length_cons] at hhi; omega
      have hidx : base + (hi' + 1) * 16 + lo = (base + 16) + hi' * 16 + lo := by omega
      simp only [extractCtrlAux, List.mem_append, List.getElem_cons_succ, hidx]
      constructor
      · intro h
        rcases h with h1 | h2
        · have hr := extractCtrlRow_range hd.1 hd.2 base ((base + 16) + hi' * 16 + lo) u h1
          omega
        · exact (ih (base + 16) hi' hhi').mp h2
      · intro h
        right
        exact (ih (base + 16) hi' hhi').mpr h

theorem matRows_getElem (dm : Mat256 UInt32) (fm : Mat256 UInt8) (hi : Nat) (hhi : hi < 16) :
    (matRows dm fm)[hi]'(by simpa [matRows] using hhi) = (dm.get hi, fm.get hi) := by
  rcases hi with _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | _ | m
  all_goals first | rfl | omega

theorem extractCtrl_mem (dm : Mat256 UInt32) (fm : Mat256 UInt8) (b : UInt8) (u : UInt32) :
    (b.toNat, u) ∈ extractCtrl dm fm ↔
      (isSlotCtrl (get256 dm b.toNat) (get256 fm b.toNat) = true ∧ get256 dm b.toNat = u) := by
  have hb : b.toNat < 256 := b.toBitVec.isLt
  have hhi : b.toNat >>> 4 < 16 := by rw [nat_shr_4]; omega
  have hlo : b.toNat &&& 15 < 16 := by rw [nat_and_15 _ hb]; omega
  have heq : 0 + (b.toNat >>> 4) * 16 + (b.toNat &&& 15) = b.toNat := by
    rw [nat_shr_4, nat_and_15 _ hb]; omega
  unfold extractCtrl get256
  have hlen : (matRows dm fm).length = 16 := rfl
  have h := extractCtrlAux_mem (matRows dm fm) 0 (b.toNat >>> 4) (b.toNat &&& 15) (by rw [hlen]; exact hhi) hlo u
  rw [heq] at h
  rw [h, matRows_getElem dm fm (b.toNat >>> 4) hhi]

/-! ### Complete Pairwise Soundness Theorem (verifySBCS -> Cond 1, Cond 2, Cond 3) -/

theorem verified_rt_roundtrip (D : SBCSData) (sig : SBCSSig) (cL : List (Nat × UInt32))
    (hver : verifySBCS D sig cL = true) (b : UInt8) (hrt : sig.rt.get b.toNat = true) :
    ByteRoundtripIn (D.toSBCS sig) b := by
  simp only [verifySBCS, Bool.and_eq_true] at hver
  rcases hver with ⟨⟨⟨⟨⟨⟨⟨⟨hsort, hinv⟩, hmk⟩, _⟩, _⟩, _⟩, _⟩, _⟩, _⟩
  have hm : (mkMaskFromInv D.inv Mask256.zero).get b.toNat = true := by
    rw [eq_of_beq hmk]; exact hrt
  rcases mkMaskFromInv_get D.inv Mask256.zero b hm with hz | ⟨u, hmem⟩
  · simp [mask_zero_get_false] at hz
  · have hck := checkInvEntries_mem D.dec D.flags D.inv u b hinv hmem
    have hu : get256 D.dec b.toNat ≠ 0xFFFFFFFF := by rw [hck.2.1]; exact hck.1
    have hval : isSlotValid (get256 D.dec b.toNat) (get256 D.flags b.toNat) = true := by
      simp [isSlotValid, hu, hck.2.2]
    refine ⟨u, ?_, ?_⟩
    · rw [SBCSData.toSBCS]; dsimp only; rw [hval, hck.2.1]; simp
    · exact lookupSorted_of_mem D.inv u b hsort hmem

theorem verified_nc_iff (D : SBCSData) (sig : SBCSSig) (cL : List (Nat × UInt32))
    (hver : verifySBCS D sig cL = true) (b : UInt8) :
    sig.nc.get b.toNat = true ↔ (D.toSBCS sig).ctrl b = CtrlClass.graphic := by
  simp only [verifySBCS, Bool.and_eq_true] at hver
  rcases hver with ⟨⟨⟨⟨⟨⟨⟨⟨_, _⟩, _⟩, _⟩, hnc⟩, _⟩, _⟩, _⟩, _⟩
  rw [← eq_of_beq hnc, matToMask_get]
  simp [SBCSData.toSBCS, isSlotNonCtrl, isCtrlU32]
  cases hval : isSlotValid (get256 D.dec b.toNat) (get256 D.flags b.toNat) <;>
  cases hc0 : isC0U32 (get256 D.dec b.toNat) <;>
  cases hc1 : isC1U32 (get256 D.dec b.toNat) <;>
  simp

theorem verified_ctrl_iff (D : SBCSData) (sig : SBCSSig) (cL : List (Nat × UInt32))
    (hver : verifySBCS D sig cL = true) (b : UInt8) :
    sig.ctrl.get b.toNat = true ↔
      ((D.toSBCS sig).ctrl b = CtrlClass.c0 ∨ (D.toSBCS sig).ctrl b = CtrlClass.c1) := by
  simp only [verifySBCS, Bool.and_eq_true] at hver
  rcases hver with ⟨⟨⟨⟨⟨⟨⟨⟨_, _⟩, _⟩, _⟩, _⟩, hctrl⟩, _⟩, _⟩, _⟩
  rw [← eq_of_beq hctrl, matToMask_get]
  simp [SBCSData.toSBCS, isSlotCtrl, isCtrlU32]
  cases hval : isSlotValid (get256 D.dec b.toNat) (get256 D.flags b.toNat) <;>
  cases hc0 : isC0U32 (get256 D.dec b.toNat) <;>
  cases hc1 : isC1U32 (get256 D.dec b.toNat) <;>
  simp

theorem verified_is_ctrl_eq (D : SBCSData) (sig : SBCSSig) (cL : List (Nat × UInt32))
    (hver : verifySBCS D sig cL = true) (b : UInt8) (u : UInt32) :
    ((D.toSBCS sig).ctrl b = CtrlClass.c0 ∨ (D.toSBCS sig).ctrl b = CtrlClass.c1) ∧
      (D.toSBCS sig).decode b = some u ↔ (b.toNat, u) ∈ cL := by
  simp only [verifySBCS, Bool.and_eq_true] at hver
  rcases hver with ⟨⟨⟨⟨⟨⟨⟨⟨_, _⟩, _⟩, _⟩, _⟩, _⟩, hex⟩, _⟩, _⟩
  rw [← eq_of_beq hex, extractCtrl_mem]
  simp [SBCSData.toSBCS, isSlotCtrl, isCtrlU32]
  cases hval : isSlotValid (get256 D.dec b.toNat) (get256 D.flags b.toNat) <;>
  cases hc0 : isC0U32 (get256 D.dec b.toNat) <;>
  cases hc1 : isC1U32 (get256 D.dec b.toNat) <;>
  simp

theorem sbcs_self_sound
    (ctrlMap : Nat → List (Nat × UInt32))
    (D : SBCSData) (sig : SBCSSig)
    (hD : verifySBCS D sig (ctrlMap sig.ctrlId) = true) :
    (sbcsToSbcsLevel sig sig ≥ 1 →
      Cond1_Lossless (ValidSBCSOut (D.toSBCS sig)) (D.toSBCS sig)) ∧
    (sbcsToSbcsLevel sig sig ≥ 2 →
      Cond2_NoNonCtrlToCtrl (D.toSBCS sig) (D.toSBCS sig)) ∧
    (sbcsToSbcsLevel sig sig = 3 →
      Cond3_ExactCtrlMatch (D.toSBCS sig) (D.toSBCS sig)) := by
  have hselfLevel : sbcsToSbcsLevel sig sig = if sig.selfRT then 3 else 0 := by
    simp [sbcsToSbcsLevel]
  rw [hselfLevel]
  cases hsrt : sig.selfRT
  · simp only [Bool.false_eq_true, ite_false]
    refine ⟨by intro h; omega, by intro h; omega, by intro h; omega⟩
  · simp only [ite_true]
    have hvout : matToMask isSlotVout D.dec D.flags = sig.vout := by
      simp only [verifySBCS, Bool.and_eq_true] at hD
      exact eq_of_beq hD.1.1.1.1.1.2
    have hsub : Mask256.subset (matToMask isSlotValid D.dec D.flags) sig.rt = true := by
      simp only [verifySBCS, Bool.and_eq_true] at hD
      have := eq_of_beq hD.2
      rw [hsrt] at this
      exact this.symm
    refine ⟨?_, ?_, ?_⟩
    · intro _
      apply sbcs_cond1_lift
      intro b hvalid
      have hvout_m : (matToMask isSlotVout D.dec D.flags).get b.toNat = true := by
        rw [hvout]; exact hvalid
      rw [matToMask_get] at hvout_m
      have hval_slot : isSlotValid (get256 D.dec b.toNat) (get256 D.flags b.toNat) = true := by
        simp only [isSlotVout, Bool.and_eq_true, bne_iff_ne, ne_eq, beq_iff_eq] at hvout_m
        simp only [isSlotValid, Bool.and_eq_true, bne_iff_ne, ne_eq, hvout_m.1, hvout_m.2]
        decide
      have hval_m : (matToMask isSlotValid D.dec D.flags).get b.toNat = true := by
        rw [matToMask_get]; exact hval_slot
      have hrt : sig.rt.get b.toNat = true :=
        mask256_subset_sound _ sig.rt hsub b.toNat b.toBitVec.isLt hval_m
      exact verified_rt_roundtrip D sig (ctrlMap sig.ctrlId) hD b hrt
    · intro _ b _ hgraph; exact hgraph
    · intro _ b; exact ⟨Iff.rfl, fun _ => rfl⟩

/-- Master SBCS Soundness Theorem for distinct encodings (sigA.idx ≠ sigB.idx):
    Whenever `verifySBCS` holds for both A and B (against `ctrlMap`), the fast 256-bit
    level `sbcsToSbcsLevel sigA sigB` implies exact `Cond1_Lossless`, `Cond2_NoNonCtrlToCtrl`,
    and `Cond3_ExactCtrlMatch` over arbitrary byte sequences `List UInt8`. -/
theorem sbcs_pair_sound
    (ctrlMap : Nat → List (Nat × UInt32))
    (DA DB : SBCSData) (sigA sigB : SBCSSig)
    (hne : sigA.idx ≠ sigB.idx)
    (hA : verifySBCS DA sigA (ctrlMap sigA.ctrlId) = true)
    (hB : verifySBCS DB sigB (ctrlMap sigB.ctrlId) = true) :
    (sbcsToSbcsLevel sigA sigB ≥ 1 →
      Cond1_Lossless (ValidSBCSOut (DA.toSBCS sigA)) (DB.toSBCS sigB)) ∧
    (sbcsToSbcsLevel sigA sigB ≥ 2 →
      Cond2_NoNonCtrlToCtrl (DA.toSBCS sigA) (DB.toSBCS sigB)) ∧
    (sbcsToSbcsLevel sigA sigB = 3 →
      Cond3_ExactCtrlMatch (DA.toSBCS sigA) (DB.toSBCS sigB)) := by
  have h_sub_cond1 : Mask256.subset sigA.vout sigB.rt = true →
      Cond1_Lossless (ValidSBCSOut (DA.toSBCS sigA)) (DB.toSBCS sigB) := by
    intro hsub
    apply sbcs_cond1_lift
    intro b hvalid
    have hrt : sigB.rt.get b.toNat = true :=
      mask256_subset_sound sigA.vout sigB.rt hsub b.toNat b.toBitVec.isLt hvalid
    exact verified_rt_roundtrip DB sigB (ctrlMap sigB.ctrlId) hB b hrt
  have h_disj_cond2 : Mask256.subset sigA.vout sigB.rt = true →
      Mask256.disjoint sigA.nc sigB.ctrl = true →
      Cond2_NoNonCtrlToCtrl (DA.toSBCS sigA) (DB.toSBCS sigB) := by
    intro hsub hdisj b hvalid hgraph
    have hncA : sigA.nc.get b.toNat = true := (verified_nc_iff DA sigA _ hA b).mpr hgraph
    have hnctrlB : sigB.ctrl.get b.toNat = false := mask256_disjoint_sound sigA.nc sigB.ctrl hdisj b.toNat hncA
    have hrtB : sigB.rt.get b.toNat = true :=
      mask256_subset_sound sigA.vout sigB.rt hsub b.toNat b.toBitVec.isLt hvalid
    rcases verified_rt_roundtrip DB sigB _ hB b hrtB with ⟨u, hdec, _⟩
    have hnctrl_sem : ¬ ((DB.toSBCS sigB).ctrl b = CtrlClass.c0 ∨ (DB.toSBCS sigB).ctrl b = CtrlClass.c1) := by
      intro hc
      have := (verified_ctrl_iff DB sigB _ hB b).mpr hc
      rw [hnctrlB] at this; cases this
    have hvalB : isSlotValid (get256 DB.dec b.toNat) (get256 DB.flags b.toNat) = true := by
      simp only [SBCSData.toSBCS] at hdec
      cases hv : isSlotValid (get256 DB.dec b.toNat) (get256 DB.flags b.toNat)
      · simp [hv] at hdec
      · rfl
    simp only [SBCSData.toSBCS, hvalB, Bool.not_true] at hnctrl_sem ⊢
    cases hc0 : isC0U32 (get256 DB.dec b.toNat) <;>
    cases hc1 : isC1U32 (get256 DB.dec b.toNat) <;>
    simp_all
  have h_cond3_match : ((sigA.ctrlZero && sigB.ctrlZero) || (sigA.ctrlId == sigB.ctrlId)) = true →
      Cond3_ExactCtrlMatch (DA.toSBCS sigA) (DB.toSBCS sigB) := by
    intro hm b
    simp only [Bool.or_eq_true, Bool.and_eq_true] at hm
    rcases hm with ⟨hczA, hczB⟩ | hid
    · have haEmpty : ctrlMap sigA.ctrlId = [] := by
        simp only [verifySBCS, Bool.and_eq_true] at hA
        have hcz := eq_of_beq hA.1.2
        rw [hczA] at hcz
        exact List.isEmpty_iff.mp hcz.symm
      have hbEmpty : ctrlMap sigB.ctrlId = [] := by
        simp only [verifySBCS, Bool.and_eq_true] at hB
        have hcz := eq_of_beq hB.1.2
        rw [hczB] at hcz
        exact List.isEmpty_iff.mp hcz.symm
      have hnoA : ¬ ((DA.toSBCS sigA).ctrl b = CtrlClass.c0 ∨ (DA.toSBCS sigA).ctrl b = CtrlClass.c1) := by
        intro hc
        have hval : isSlotValid (get256 DA.dec b.toNat) (get256 DA.flags b.toNat) = true := by
          simp only [SBCSData.toSBCS] at hc
          cases hv : isSlotValid (get256 DA.dec b.toNat) (get256 DA.flags b.toNat) <;> simp_all
        have hdec : (DA.toSBCS sigA).decode b = some (get256 DA.dec b.toNat) := by
          simp [SBCSData.toSBCS, hval]
        have hmem := (verified_is_ctrl_eq DA sigA _ hA b _).mp ⟨hc, hdec⟩
        rw [haEmpty] at hmem; cases hmem
      have hnoB : ¬ ((DB.toSBCS sigB).ctrl b = CtrlClass.c0 ∨ (DB.toSBCS sigB).ctrl b = CtrlClass.c1) := by
        intro hc
        have hval : isSlotValid (get256 DB.dec b.toNat) (get256 DB.flags b.toNat) = true := by
          simp only [SBCSData.toSBCS] at hc
          cases hv : isSlotValid (get256 DB.dec b.toNat) (get256 DB.flags b.toNat) <;> simp_all
        have hdec : (DB.toSBCS sigB).decode b = some (get256 DB.dec b.toNat) := by
          simp [SBCSData.toSBCS, hval]
        have hmem := (verified_is_ctrl_eq DB sigB _ hB b _).mp ⟨hc, hdec⟩
        rw [hbEmpty] at hmem; cases hmem
      exact ⟨⟨fun h => absurd h hnoA, fun h => absurd h hnoB⟩, fun h => absurd h hnoA⟩
    · have heqid : sigA.ctrlId = sigB.ctrlId := eq_of_beq hid
      have hmem_eq : ∀ u, (b.toNat, u) ∈ ctrlMap sigA.ctrlId ↔ (b.toNat, u) ∈ ctrlMap sigB.ctrlId := by
        intro u; rw [heqid]
      have hctrl_iff : ((DA.toSBCS sigA).ctrl b = CtrlClass.c0 ∨ (DA.toSBCS sigA).ctrl b = CtrlClass.c1) ↔
                       ((DB.toSBCS sigB).ctrl b = CtrlClass.c0 ∨ (DB.toSBCS sigB).ctrl b = CtrlClass.c1) := by
        constructor
        · intro hcA
          have hval : isSlotValid (get256 DA.dec b.toNat) (get256 DA.flags b.toNat) = true := by
            simp only [SBCSData.toSBCS] at hcA
            cases hv : isSlotValid (get256 DA.dec b.toNat) (get256 DA.flags b.toNat) <;> simp_all
          have hdec : (DA.toSBCS sigA).decode b = some (get256 DA.dec b.toNat) := by
            simp [SBCSData.toSBCS, hval]
          have hmemA := (verified_is_ctrl_eq DA sigA _ hA b _).mp ⟨hcA, hdec⟩
          have hmemB := (hmem_eq _).mp hmemA
          exact ((verified_is_ctrl_eq DB sigB _ hB b _).mpr hmemB).1
        · intro hcB
          have hval : isSlotValid (get256 DB.dec b.toNat) (get256 DB.flags b.toNat) = true := by
            simp only [SBCSData.toSBCS] at hcB
            cases hv : isSlotValid (get256 DB.dec b.toNat) (get256 DB.flags b.toNat) <;> simp_all
          have hdec : (DB.toSBCS sigB).decode b = some (get256 DB.dec b.toNat) := by
            simp [SBCSData.toSBCS, hval]
          have hmemB := (verified_is_ctrl_eq DB sigB _ hB b _).mp ⟨hcB, hdec⟩
          have hmemA := (hmem_eq _).mpr hmemB
          exact ((verified_is_ctrl_eq DA sigA _ hA b _).mpr hmemA).1
      refine ⟨hctrl_iff, ?_⟩
      intro hcA
      have hval : isSlotValid (get256 DA.dec b.toNat) (get256 DA.flags b.toNat) = true := by
        simp only [SBCSData.toSBCS] at hcA
        cases hv : isSlotValid (get256 DA.dec b.toNat) (get256 DA.flags b.toNat) <;> simp_all
      have hdecA : (DA.toSBCS sigA).decode b = some (get256 DA.dec b.toNat) := by
        simp [SBCSData.toSBCS, hval]
      have hmemA := (verified_is_ctrl_eq DA sigA _ hA b _).mp ⟨hcA, hdecA⟩
      have hmemB := (hmem_eq _).mp hmemA
      have hdecB := ((verified_is_ctrl_eq DB sigB _ hB b _).mpr hmemB).2
      rw [hdecA, hdecB]
  have hne_beq : (sigA.idx == sigB.idx) = false := beq_false_of_ne hne
  unfold sbcsToSbcsLevel
  rw [hne_beq]
  simp only [Bool.false_eq_true, ite_false]
  by_cases hsub : Mask256.subset sigA.vout sigB.rt = true
  · simp only [hsub, Bool.not_true, Bool.false_eq_true, ite_false]
    by_cases hdisj : Mask256.disjoint sigA.nc sigB.ctrl = true
    · simp only [hdisj, Bool.not_true, Bool.false_eq_true, ite_false]
      by_cases hm : ((sigA.ctrlZero && sigB.ctrlZero) || (sigA.ctrlId == sigB.ctrlId)) = true
      · simp only [hm, ite_true]
        exact ⟨fun _ => h_sub_cond1 hsub, fun _ => h_disj_cond2 hsub hdisj, fun _ => h_cond3_match hm⟩
      · have hm' : ((sigA.ctrlZero && sigB.ctrlZero) || (sigA.ctrlId == sigB.ctrlId)) = false :=
          Bool.eq_false_iff.mpr hm
        simp only [hm', Bool.false_eq_true, ite_false]
        exact ⟨fun _ => h_sub_cond1 hsub, fun _ => h_disj_cond2 hsub hdisj, by intro h; omega⟩
    · have hdisj' : Mask256.disjoint sigA.nc sigB.ctrl = false := Bool.eq_false_iff.mpr hdisj
      simp only [hdisj', Bool.not_false, ite_true]
      exact ⟨fun _ => h_sub_cond1 hsub, by intro h; omega, by intro h; omega⟩
  · have hsub' : Mask256.subset sigA.vout sigB.rt = false := Bool.eq_false_iff.mpr hsub
    simp only [hsub', Bool.not_false, ite_true]
    exact ⟨by intro h; omega, by intro h; omega, by intro h; omega⟩

end Mojibake.FastSBCS

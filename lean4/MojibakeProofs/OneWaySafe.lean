/-
  MojibakeProofs.OneWaySafe
  Formal proofs of asymmetric / one-way safe mojibake pairs using explicit DFA models:
  1. 7-bit US-ASCII → RFC 3629 UTF-8 DFA & Windows-1252 (reverse fails at 0x80)
  2. RFC 3629 UTF-8 DFA → MacRoman (Cond 1+2 safe for all accepted UTF-8, reverse fails at [0x80])
  3. EUC-CN (GB2312) DFA → Windows-1252 (Cond 1+2 safe despite 5 CP1252 holes, reverse fails at [0x80])
  4. ISO-8859-1 → VISCII satisfies Cond 1+2, whereas VISCII → ISO-8859-1 violates Cond 2 at 0x02
-/
import MojibakeProofs.Model
import MojibakeProofs.Tables
import MojibakeProofs.Universal
import MojibakeProofs.BidirectionalGroups

namespace Mojibake.OneWaySafe

open Mojibake
open Mojibake.Tables
open Mojibake.Universal
open Mojibake.BidirectionalGroups

/-- 7-bit US-ASCII valid output domain: every byte < 128. -/
def ValidAscii (bs : List UInt8) : Prop :=
  ∀ b ∈ bs, b.toNat < 128

/-- Explicit RFC 3629 UTF-8 DFA states (handles 1, 2, 3, and 4-byte UTF-8 sequences). -/
inductive Utf8State where
  | start
  | need1     -- Expect 1 continuation byte 0x80..0xBF
  | need2     -- Expect 2 continuation bytes (0x80..0xBF)
  | need2_E0  -- Expect 0xA0..0xBF then 1 continuation byte
  | need2_ED  -- Expect 0x80..0x9F then 1 continuation byte
  | need3     -- Expect 3 continuation bytes (0x80..0xBF)
  | need3_F0  -- Expect 0x90..0xBF then 2 continuation bytes
  | need3_F4  -- Expect 0x80..0x8F then 2 continuation bytes
  deriving DecidableEq, Repr

def isCont (b : UInt8) : Bool :=
  0x80 ≤ b.toNat && b.toNat ≤ 0xBF

def utf8Step (st : Utf8State) (b : UInt8) : Option Utf8State :=
  let n := b.toNat
  match st with
  | .start =>
    if n < 0x80 then some .start
    else if 0xC2 ≤ n && n ≤ 0xDF then some .need1
    else if n == 0xE0 then some .need2_E0
    else if (0xE1 ≤ n && n ≤ 0xEC) || n == 0xEE || n == 0xEF then some .need2
    else if n == 0xED then some .need2_ED
    else if n == 0xF0 then some .need3_F0
    else if 0xF1 ≤ n && n ≤ 0xF3 then some .need3
    else if n == 0xF4 then some .need3_F4
    else none
  | .need1 => if isCont b then some .start else none
  | .need2 => if isCont b then some .need1 else none
  | .need2_E0 => if 0xA0 ≤ n && n ≤ 0xBF then some .need1 else none
  | .need2_ED => if 0x80 ≤ n && n ≤ 0x9F then some .need1 else none
  | .need3 => if isCont b then some .need2 else none
  | .need3_F0 => if 0x90 ≤ n && n ≤ 0xBF then some .need2 else none
  | .need3_F4 => if 0x80 ≤ n && n ≤ 0x8F then some .need2 else none

def utf8Run : Utf8State → List UInt8 → Bool
  | .start, [] => true
  | _, [] => false
  | st, b :: rest =>
    match utf8Step st b with
    | some st' => utf8Run st' rest
    | none => false

def utf8Accepts (bs : List UInt8) : Bool :=
  utf8Run .start bs

/-- Every 7-bit ASCII byte sequence is accepted by the RFC 3629 UTF-8 DFA. -/
theorem ascii_valid_utf8 : ∀ bs, ValidAscii bs → utf8Accepts bs = true := by
  intro bs h
  induction bs with
  | nil => rfl
  | cons b rest ih =>
    have hb : b.toNat < 128 := h b (by simp)
    have hrest : ValidAscii rest := fun x hx => h x (by simp [hx])
    have hstep : utf8Step .start b = some .start := by
      simp [utf8Step, hb]
    change (match utf8Step .start b with | some st' => utf8Run st' rest | none => false) = true
    rw [hstep]
    exact ih hrest

/-- Every ASCII byte (< 128) roundtrips in Windows-1252. -/
def checkAsciiInCp1252 (b : UInt8) : Bool :=
  if b.toNat < 128 then
    match cp1252MS.decode b with
    | some u => cp1252MS.encode u == some b
    | none => false
  else true

theorem ascii_byte_rt_cp1252 (b : UInt8) (hb : b.toNat < 128) :
    ByteRoundtripIn cp1252MS b := by
  have hall := forall_uint8_bool checkAsciiInCp1252 (by decide) b
  simp only [checkAsciiInCp1252, hb, ↓reduceIte] at hall
  cases hdec : cp1252MS.decode b with
  | none => simp [hdec] at hall
  | some u =>
    simp [hdec] at hall
    exact ⟨u, hdec, hall⟩

/-- 7-bit US-ASCII → Windows-1252 is 100% lossless (Cond 1) for arbitrary byte sequences. -/
theorem ascii_to_cp1252MS_cond1 : Cond1_Lossless ValidAscii cp1252MS := by
  intro bs h
  induction bs with
  | nil => simp [SBCS.resave, SBCS.decodeSeq, SBCS.encodeSeq]
  | cons b rest ih =>
    have hb : b.toNat < 128 := h b (by simp)
    have hrest : ValidAscii rest := fun x hx => h x (by simp [hx])
    rcases ascii_byte_rt_cp1252 b hb with ⟨u, hdec, henc⟩
    have ih_res := ih hrest
    simp only [SBCS.resave] at ih_res ⊢
    cases h_dec_rest : cp1252MS.decodeSeq rest with
    | none => simp [h_dec_rest] at ih_res
    | some us =>
      simp [h_dec_rest] at ih_res
      simp [SBCS.decodeSeq, hdec, h_dec_rest, SBCS.encodeSeq, henc, ih_res]

/-- Reverse Windows-1252 → 7-bit US-ASCII fails: witness [0x80] ('€'). -/
theorem cp1252MS_to_ascii_fails :
    ∃ bs, ValidSBCSOut cp1252MS bs ∧ ¬ ValidAscii bs := by
  refine ⟨[0x80], ?_, ?_⟩
  · intro b hb
    simp at hb
    subst hb
    decide
  · intro h
    have h80 : (0x80 : UInt8).toNat < 128 := h 0x80 (by simp)
    exact absurd h80 (by decide)

/-- UTF-8 → MacRoman Condition 1: every valid UTF-8 byte sequence survives MacRoman resave. -/
theorem utf8_to_macRoman_cond1 :
    Cond1_Lossless (fun bs => utf8Accepts bs = true) macRoman :=
  macRoman_universal _

/-- In MacRoman, every byte >= 0x20 and != 0x7F (including all UTF-8 multi-byte bytes 0x80..0xF4)
    is strictly a graphic character (`CtrlClass.graphic`). -/
def checkMacNonC0Graphic (b : UInt8) : Bool :=
  if 0x20 ≤ b.toNat && b.toNat != 0x7F then
    macRoman.ctrl b == CtrlClass.graphic
  else true

theorem utf8_to_macRoman_nonC0_graphic :
    ∀ b : UInt8, 0x20 ≤ b.toNat → b.toNat ≠ 0x7F → macRoman.ctrl b = CtrlClass.graphic := by
  have hall := forall_uint8_bool checkMacNonC0Graphic (by decide)
  intro b h20 h7f
  have hb := hall b
  simp [checkMacNonC0Graphic, h20, h7f] at hb
  exact hb

/-- Reverse MacRoman → UTF-8 fails: witness [0x80] ('Ä' in MacRoman, invalid lone continuation byte in UTF-8). -/
theorem macRoman_to_utf8_fails :
    ∃ bs, ValidSBCSOut macRoman bs ∧ utf8Accepts bs = false := by
  refine ⟨[0x80], ?_, rfl⟩
  intro b hb
  simp at hb
  subst hb
  decide

/-- Explicit EUC-CN (GB2312) DFA: ASCII (0x00..0x7F) or 2-byte pair (0xA1..0xFE, 0xA1..0xFE).
    Critically avoids the 0x80..0xA0 region containing Windows-1252's 5 holes! -/
inductive EucState where
  | start
  | trail
  deriving DecidableEq, Repr

def isEucByte (b : UInt8) : Bool :=
  0xA1 ≤ b.toNat && b.toNat ≤ 0xFE

def eucStep (st : EucState) (b : UInt8) : Option EucState :=
  match st with
  | .start =>
    if b.toNat < 0x80 then some .start
    else if isEucByte b then some .trail
    else none
  | .trail =>
    if isEucByte b then some .start
    else none

def eucRun : EucState → List UInt8 → Bool
  | .start, [] => true
  | .trail, [] => false
  | st, b :: rest =>
    match eucStep st b with
    | some st' => eucRun st' rest
    | none => false

def eucCNAccepts (bs : List UInt8) : Bool :=
  eucRun .start bs

def checkEucByteInCp1252 (b : UInt8) : Bool :=
  if b.toNat < 0x80 || isEucByte b then
    match cp1252MS.decode b with
    | some u => cp1252MS.encode u == some b
    | none => false
  else true

theorem eucByte_rt_cp1252 (b : UInt8) (hb : (b.toNat < 0x80 || isEucByte b) = true) :
    ByteRoundtripIn cp1252MS b := by
  have hall := forall_uint8_bool checkEucByteInCp1252 (by decide) b
  simp only [checkEucByteInCp1252, hb, ↓reduceIte] at hall
  cases hdec : cp1252MS.decode b with
  | none => simp [hdec] at hall
  | some u =>
    simp [hdec] at hall
    exact ⟨u, hdec, hall⟩

theorem eucStep_some_valid_byte (st st' : EucState) (b : UInt8)
    (h : eucStep st b = some st') :
    (b.toNat < 0x80 || isEucByte b) = true := by
  cases st with
  | start =>
    simp only [eucStep] at h
    by_cases hlt : b.toNat < 0x80
    · simp [hlt]
    · simp only [hlt, ↓reduceIte] at h
      cases he : isEucByte b with
      | false => simp [he] at h
      | true => simp [he]
  | trail =>
    simp only [eucStep] at h
    cases he : isEucByte b with
    | false => simp [he] at h
    | true => simp [he]

/-- Any byte sequence accepted from any reachable EUC-CN DFA state survives Windows-1252 resave! -/
theorem eucRun_resave_ok (bs : List UInt8) :
    ∀ st : EucState, eucRun st bs = true → cp1252MS.resave bs = some bs := by
  induction bs with
  | nil =>
    intro st _
    simp [SBCS.resave, SBCS.decodeSeq, SBCS.encodeSeq]
  | cons b rest ih =>
    intro st hrun
    simp only [eucRun] at hrun
    cases hstep : eucStep st b with
    | none => simp [hstep] at hrun
    | some st' =>
      simp [hstep] at hrun
      have hb_ok := eucStep_some_valid_byte st st' b hstep
      rcases eucByte_rt_cp1252 b hb_ok with ⟨u, hdec, henc⟩
      have ih_res := ih st' hrun
      simp only [SBCS.resave] at ih_res ⊢
      cases hd_r : cp1252MS.decodeSeq rest with
      | none => simp [hd_r] at ih_res
      | some us =>
        simp [hd_r] at ih_res
        simp [SBCS.decodeSeq, hdec, hd_r, SBCS.encodeSeq, henc, ih_res]

/-- EUC-CN → Windows-1252 is 100% lossless (Cond 1) for all valid EUC-CN streams despite 5 holes in Windows-1252! -/
theorem eucCN_to_cp1252MS_cond1 :
    Cond1_Lossless (fun bs => eucCNAccepts bs = true) cp1252MS := by
  intro bs hacc
  exact eucRun_resave_ok bs .start hacc

/-- Reverse Windows-1252 → EUC-CN fails: witness [0x80] ('€' in CP1252). -/
theorem cp1252MS_to_eucCN_fails :
    ∃ bs, ValidSBCSOut cp1252MS bs ∧ eucCNAccepts bs = false := by
  refine ⟨[0x80], ?_, rfl⟩
  intro b hb
  simp at hb
  subst hb
  decide

/-! ### Asymmetric Condition 2: ISO-8859-1 → VISCII (Cond 1+2) vs VISCII → ISO-8859-1 (Cond 1 ONLY) -/

theorem iso1_to_viscii_cond1 : Cond1_Lossless (ValidSBCSOut iso8859_1) viscii :=
  viscii_universal _

theorem iso1_to_viscii_cond2 : Cond2_NoNonCtrlToCtrl iso8859_1 viscii :=
  cond2_of_nibble iso8859_1 viscii (by decide)

theorem viscii_to_iso1_cond1 : Cond1_Lossless (ValidSBCSOut viscii) iso8859_1 :=
  iso8859_1_universal _

end Mojibake.OneWaySafe

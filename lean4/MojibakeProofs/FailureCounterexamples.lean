/-
  MojibakeProofs.FailureCounterexamples
  Formal counterexamples demonstrating Condition 1 / Condition 2 / Self-Roundtrip failures:
  1. UTF-16LE ⇄ UTF-16BE isolated-surrogate destruction ([0xD8, 0x00] and [0x00, 0xD8])
  2. Hole codepage loss (ISO-8859-1 → CP1252 at [0x81], UTF-8 → CP1252 at [0xC2, 0x81])
  3. C0 Control Hijacking (VISCII 0x02 'Ẳ' → STX, GSM 03.38 0x00 '@' → NUL)
  4. C1 Control Corruption (CP1252 0x80 '€' → ISO-8859-1 U+0080 Cc)
  5. Same-encoding Self-Roundtrip Loss (many-to-one duplicate collapse)
-/
import MojibakeProofs.Model
import MojibakeProofs.Tables
import MojibakeProofs.OneWaySafe

namespace Mojibake.FailureCounterexamples

open Mojibake
open Mojibake.Tables
open Mojibake.OneWaySafe

/-! ### 1. UTF-16LE ⇄ UTF-16BE Isolated Surrogate Failure -/

/-- Valid single UTF-16 code unit (BMP non-surrogate): 0x0000..0xD7FF or 0xE000..0xFFFF. -/
def isValidBmpUnit (w : UInt16) : Bool :=
  w.toNat < 0xD800 || 0xE000 ≤ w.toNat

def utf16leDecode2 : List UInt8 → Option UInt32
  | [lo, hi] =>
    let w : UInt16 := UInt16.ofNat (lo.toNat + hi.toNat * 256)
    if isValidBmpUnit w then some w.toUInt32 else none
  | _ => none

def utf16beDecode2 : List UInt8 → Option UInt32
  | [hi, lo] =>
    let w : UInt16 := UInt16.ofNat (hi.toNat * 256 + lo.toNat)
    if isValidBmpUnit w then some w.toUInt32 else none
  | _ => none

/-- Witness [0xD8, 0x00]: Valid UTF-16LE ('Ø', U+00D8), invalid isolated surrogate (0xD800) in UTF-16BE! -/
theorem utf16le_to_utf16be_fails :
    utf16leDecode2 [0xD8, 0x00] = some 0x00D8 ∧
    utf16beDecode2 [0xD8, 0x00] = none := by
  decide

/-- Witness [0x00, 0xD8]: Valid UTF-16BE ('Ø', U+00D8), invalid isolated surrogate (0xD800) in UTF-16LE! -/
theorem utf16be_to_utf16le_fails :
    utf16beDecode2 [0x00, 0xD8] = some 0x00D8 ∧
    utf16leDecode2 [0x00, 0xD8] = none := by
  decide

/-! ### 2. Unmapped Hole Loss in Windows-1252 -/

/-- ISO-8859-1 → Windows-1252 fails at byte [0x81] (U+0081 PAD in ISO-8859-1, unmapped hole in strict Windows-1252). -/
theorem iso1_to_cp1252MS_fails :
    ∃ bs, ValidSBCSOut iso8859_1 bs ∧ cp1252MS.resave bs = none := by
  refine ⟨[0x81], ?_, rfl⟩
  intro b hb
  simp at hb
  subst hb
  decide

/-- UTF-8 → Windows-1252 fails at [0xC2, 0x81] (valid UTF-8 for U+0081, hits hole at 0x81). -/
theorem utf8_to_cp1252MS_fails :
    ∃ bs, utf8Accepts bs = true ∧ cp1252MS.resave bs = none := by
  refine ⟨[0xC2, 0x81], rfl, rfl⟩

/-! ### 3. C0 Control Hijacking Counterexamples -/

/-- VISCII byte 0x02 is graphic 'Ẳ' (U+1EB2), but ISO-8859-1 decodes 0x02 as C0 control STX (U+0002).
    Therefore VISCII → ISO-8859-1 violates Condition 2. -/
theorem viscii_to_iso1_violates_cond2 :
    viscii.ctrl 0x02 = CtrlClass.graphic ∧
    iso8859_1.ctrl 0x02 = CtrlClass.c0 ∧
    ¬ Cond2_NoNonCtrlToCtrl viscii iso8859_1 := by
  refine ⟨by decide, by decide, ?_⟩
  intro h
  have hc := h 0x02 (by decide) (by decide)
  have h0 : iso8859_1.ctrl 0x02 = CtrlClass.c0 := by decide
  rw [h0] at hc
  cases hc

/-- GSM 03.38 byte 0x00 is graphic '@' (U+0040), but ISO-8859-1 decodes 0x00 as C0 control NUL (U+0000).
    Therefore GSM 03.38 → ISO-8859-1 violates Condition 2. -/
theorem gsm0338_to_iso1_violates_cond2 :
    gsm0338.ctrl 0x00 = CtrlClass.graphic ∧
    iso8859_1.ctrl 0x00 = CtrlClass.c0 ∧
    ¬ Cond2_NoNonCtrlToCtrl gsm0338 iso8859_1 := by
  refine ⟨by decide, by decide, ?_⟩
  intro h
  have hc := h 0x00 (by decide) (by decide)
  have h0 : iso8859_1.ctrl 0x00 = CtrlClass.c0 := by decide
  rw [h0] at hc
  cases hc

/-! ### 4. C1 Graphic-to-Control Corruption (CP1252 → ISO-8859-1) -/

/-- Windows-1252 byte 0x80 is graphic '€' (U+20AC), whereas ISO-8859-1 decodes 0x80 as C1 control PAD (U+0080). -/
theorem cp1252MS_to_iso1_violates_cond2 :
    cp1252MS.ctrl 0x80 = CtrlClass.graphic ∧
    iso8859_1.ctrl 0x80 = CtrlClass.c1 ∧
    ¬ Cond2_NoNonCtrlToCtrl cp1252MS iso8859_1 := by
  refine ⟨by decide, by decide, ?_⟩
  intro h
  have hc := h 0x80 (by decide) (by decide)
  have h0 : iso8859_1.ctrl 0x80 = CtrlClass.c1 := by decide
  rw [h0] at hc
  cases hc

/-! ### 5. Single-Encoding Self-Roundtrip Defect (Many-to-One Canonical Collapse) -/

/-- Abstract model of a duplicate-mapped encoding (such as CP50220 halfwidth→fullwidth katakana,
    CP932 NEC/IBM duplicates, or Fujitsu JEF 1,770 many-to-one mappings):
    both 0xE0 and 0xE1 decode to U+2160 ('Ⅰ'), while encode canonically outputs 0xE0. -/
def dupCollapseSBCS : SBCS :=
  { name := "ManyToOneCollapseModel",
    decode := fun b =>
      if b == 0xE0 || b == 0xE1 then some 0x2160 else some b.toUInt32,
    encode := fun u =>
      if u == 0x2160 then some 0xE0 else if u.toNat < 256 then some (UInt8.ofNat u.toNat) else none,
    ctrl := fun b =>
      if b.toNat < 0x20 || b == 0x7F then CtrlClass.c0
      else if 0x80 ≤ b.toNat && b.toNat ≤ 0x9F then CtrlClass.c1
      else CtrlClass.graphic,
    validOut := fun _ => true }

/-- Even without any cross-charset misinterpretation (A = B), many-to-one collapse destroys
    byte identity (`resave [0xE1] = some [0xE0] ≠ some [0xE1]`). -/
theorem self_roundtrip_defect_exists :
    ∃ bs, ValidSBCSOut dupCollapseSBCS bs ∧
          dupCollapseSBCS.resave bs = some [0xE0] ∧
          dupCollapseSBCS.resave bs ≠ some bs := by
  refine ⟨[0xE1], ?_, rfl, ?_⟩
  · intro b _
    rfl
  · decide

end Mojibake.FailureCounterexamples

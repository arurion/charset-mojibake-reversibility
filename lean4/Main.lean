import MojibakeProofs

open Mojibake
open Mojibake.Tables
open Mojibake.Universal
open Mojibake.BidirectionalGroups
open Mojibake.OneWaySafe
open Mojibake.FailureCounterexamples

def main : IO Unit := do
  -- Touch proof terms to ensure kernel elaboration and linking succeeded
  let _ := iso1_iso2_bidir
  let _ := iso1_iso15_bidir
  let _ := iso2_iso15_bidir
  let _ := mac_koi8r_bidir
  let _ := cp037_cp500_bidir
  let _ := cp037_ibm1047_bidir
  let _ := cp500_ibm1047_bidir
  let _ := ascii_valid_utf8
  let _ := ascii_to_cp1252MS_cond1
  let _ := utf8_to_macRoman_cond1
  let _ := utf8_to_macRoman_nonC0_graphic
  let _ := macRoman_to_utf8_fails
  let _ := eucCN_to_cp1252MS_cond1
  let _ := cp1252MS_to_eucCN_fails
  let _ := iso1_to_viscii_cond2
  let _ := utf16le_to_utf16be_fails
  let _ := utf16be_to_utf16le_fails
  let _ := iso1_to_cp1252MS_fails
  let _ := utf8_to_cp1252MS_fails
  let _ := viscii_to_iso1_violates_cond2
  let _ := gsm0338_to_iso1_violates_cond2
  let _ := cp1252MS_to_iso1_violates_cond2
  let _ := self_roundtrip_defect_exists

  -- Concrete byte-sequence smoke checks matching the proven theorems
  let sampleUtf8 : List UInt8 := [0xE6, 0x97, 0xA5, 0xE6, 0x9C, 0xAC, 0xE8, 0xAA, 0x9E] -- "日本語" UTF-8
  let sampleEucCN : List UInt8 := [0xD6, 0xD0, 0xCE, 0xC4] -- "中文" EUC-CN
  IO.println "=== Mojibake Formal Proof Verification (Lean 4.16.0) ==="
  IO.println s!"1. Bidirectional C0+C1 Exact Cluster: ISO-8859-1 <-> ISO-8859-2 <-> ISO-8859-15 : VERIFIED (Cond 1+2+3)"
  IO.println s!"2. Bidirectional C0+C1-Graphic Cluster: MacRoman <-> KOI8-R : VERIFIED (Cond 1+2+3)"
  IO.println s!"3. Bidirectional EBCDIC Cluster: IBM-037 <-> IBM-500 <-> IBM-1047 : VERIFIED (Cond 1+2+3)"
  IO.println s!"4. One-Way UTF-8 -> MacRoman ('日本語' UTF-8 bytes accepted={utf8Accepts sampleUtf8}, MacRoman resave matches={macRoman.resave sampleUtf8 == some sampleUtf8}) : VERIFIED (Cond 1+2, reverse fails at [0x80])"
  IO.println s!"5. One-Way EUC-CN -> Windows-1252 ('中文' EUC-CN bytes accepted={eucCNAccepts sampleEucCN}, CP1252 resave matches={cp1252MS.resave sampleEucCN == some sampleEucCN}) : VERIFIED (Cond 1+2, reverse fails at [0x80])"
  IO.println s!"6. Asymmetric Cond 2: ISO-8859-1 -> VISCII (Cond 1+2) vs VISCII -> ISO-8859-1 (Cond 1 only, 0x02 hijack) : VERIFIED"
  IO.println s!"7. Failure Counterexamples (UTF-16LE/BE [0xD8,0x00], CP1252 hole [0x81], VISCII 0x02, GSM0338 0x00, CP1252 0x80, ManyToOne 0xE1) : VERIFIED"

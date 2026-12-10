#!/usr/bin/env python3
"""
Generate exact real-world 256-byte SBCS definitions in Lean 4 using
two-level 16-way dispatch (<= 16 branches per match) for instant elaboration.
"""
import json
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
cs = {c["id"]: c for c in json.load(open(ROOT / "data/charsets_canonical.json"))}

targets = [
    ("iso8859_1", "ISO-8859-1", "std:iso-8859-1"),
    ("iso8859_2", "ISO-8859-2", "whatwg:iso-8859-2"),
    ("iso8859_15", "ISO-8859-15", "whatwg:iso-8859-15"),
    ("macRoman", "MacRoman", "whatwg:macintosh"),
    ("koi8R", "KOI8-R", "whatwg:koi8-r"),
    ("cp1252MS", "Windows-1252 (Microsoft strict)", "unicode:VENDORS/MICSFT/WINDOWS/CP1252"),
    ("viscii", "VISCII 1.1-1", "ucm:glibc-VISCII-2.3.3"),
    ("cp037", "IBM CP037 (EBCDIC)", "unicode:VENDORS/MICSFT/EBCDIC/CP037"),
    ("cp500", "IBM CP500 (EBCDIC)", "unicode:VENDORS/MICSFT/EBCDIC/CP500"),
    ("ibm1047", "IBM-1047 (EBCDIC)", "ucm:ibm-1047_P100-1995"),
]

lines = [
    "/-",
    "  MojibakeProofs.Tables",
    "  Exact real-world 256-byte SBCS tables extracted from Unicode/ICU/WHATWG/glibc.",
    "  Uses two-level 16-way dispatch for fast kernel verification.",
    "-/",
    "import MojibakeProofs.Model",
    "",
    "namespace Mojibake.Tables",
    "",
    "def ctrlOfCp (u : UInt32) : CtrlClass :=",
    "  if u.toNat ≤ 0x1F || u.toNat == 0x7F then CtrlClass.c0",
    "  else if 0x80 ≤ u.toNat && u.toNat ≤ 0x9F then CtrlClass.c1",
    "  else CtrlClass.graphic",
    "",
]

def emit_decode(lean_name: str, slots: list):
    # Check if ISO-8859-1 identity
    if all(slots[b] == b for b in range(256)):
        lines.append(f"def {lean_name}_decode (b : UInt8) : Option UInt32 := some b.toUInt32")
        lines.append("")
        return
    # Check if ASCII identity on 0x00..0x7F
    ascii_prefix = all(slots[b] == b for b in range(128))
    start_hi = 8 if ascii_prefix else 0
    lines.append(f"def {lean_name}_decode (b : UInt8) : Option UInt32 :=")
    if ascii_prefix:
        lines.append("  if b.toNat < 128 then some b.toUInt32 else")
    lines.append("  match b.toNat / 16 with")
    for hi in range(start_hi, 16):
        lines.append(f"  | {hi} =>")
        lines.append("    match b.toNat % 16 with")
        for lo in range(16):
            cp = slots[hi * 16 + lo]
            if cp is not None:
                lines.append(f"    | {lo} => some {cp}")
        lines.append("    | _ => none")
    lines.append("  | _ => none")
    lines.append("")


def emit_encode(lean_name: str, slots: list):
    if all(slots[b] == b for b in range(256)):
        lines.append(f"def {lean_name}_encode (u : UInt32) : Option UInt8 :=")
        lines.append("  if u.toNat < 256 then some (UInt8.ofNat u.toNat) else none")
        lines.append("")
        return
    ascii_prefix = all(slots[b] == b for b in range(128))
    buckets = defaultdict(list)
    for b, cp in enumerate(slots):
        if cp is None:
            continue
        if ascii_prefix and b < 128:
            continue
        buckets[cp % 16].append((cp, b))

    lines.append(f"def {lean_name}_encode (u : UInt32) : Option UInt8 :=")
    if ascii_prefix:
        lines.append("  if u.toNat < 128 then some (UInt8.ofNat u.toNat) else")
    lines.append("  match u.toNat % 16 with")
    for rem in sorted(buckets.keys()):
        items = buckets[rem]
        expr = "none"
        for cp, b in reversed(items):
            expr = f"if u.toNat == {cp} then some {b} else {expr}"
        lines.append(f"  | {rem} => {expr}")
    lines.append("  | _ => none")
    lines.append("")


for lean_name, label, cid in targets:
    c = cs[cid]
    slots = c["slots"]
    emit_decode(lean_name, slots)
    emit_encode(lean_name, slots)
    lines.append(f"def {lean_name}_ctrl (b : UInt8) : CtrlClass :=")
    lines.append(f"  match {lean_name}_decode b with")
    lines.append("  | some u => ctrlOfCp u")
    lines.append("  | none => CtrlClass.hole")
    lines.append("")
    lines.append(f"def {lean_name}_valid (b : UInt8) : Bool :=")
    lines.append(f"  ({lean_name}_decode b).isSome")
    lines.append("")
    lines.append(f"def {lean_name} : SBCS :=")
    lines.append(f'  {{ name := "{label}", decode := {lean_name}_decode, encode := {lean_name}_encode, ctrl := {lean_name}_ctrl, validOut := {lean_name}_valid }}')
    lines.append("")

# Also add GSM 03.38 (ETSI C0-hijacking encoding: 0x00 -> '@', 0x09 -> 'ç', 0x0A -> LF, 0x0D -> CR)
lines.extend([
    "def gsm0338_decode (b : UInt8) : Option UInt32 :=",
    "  if b.toNat == 0x00 then some 0x0040 -- '@' at byte 0x00!",
    "  else if b.toNat == 0x09 then some 0x00E7 -- 'ç' at byte 0x09!",
    "  else if b.toNat == 0x0A then some 0x000A",
    "  else if b.toNat == 0x0D then some 0x000D",
    "  else if 0x20 ≤ b.toNat && b.toNat ≤ 0x7E then some b.toUInt32",
    "  else none",
    "",
    "def gsm0338_encode (u : UInt32) : Option UInt8 :=",
    "  if u.toNat == 0x0040 then some 0x00",
    "  else if u.toNat == 0x00E7 then some 0x09",
    "  else if u.toNat == 0x000A then some 0x0A",
    "  else if u.toNat == 0x000D then some 0x0D",
    "  else if 0x20 ≤ u.toNat && u.toNat ≤ 0x7E then some (UInt8.ofNat u.toNat)",
    "  else none",
    "",
    "def gsm0338 : SBCS :=",
    '  { name := "GSM 03.38",',
    "    decode := gsm0338_decode,",
    "    encode := gsm0338_encode,",
    "    ctrl := fun b => match gsm0338_decode b with | some u => ctrlOfCp u | none => CtrlClass.hole,",
    "    validOut := fun b => (gsm0338_decode b).isSome }",
    "",
    "end Mojibake.Tables",
])

out_path = ROOT / "lean4/MojibakeProofs/Tables.lean"
out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"Wrote {out_path} ({len(lines)} lines)")

#!/usr/bin/env python3
"""Brute-force correspondence check with real codecs.

For every canonical encoding that maps confidently to a Python codec,
encode a corpus covering the whole BMP (per character, so encoder state
resets are exercised, plus concatenated chunks) with A, then decode with
B and re-encode with B.  The published matrix must agree:

- matrix level >= 1  =>  every A output must survive B byte-for-byte.
  A single counterexample here is a hard failure.
- matrix level == 0  =>  we report whether the corpus actually contains
  a witness; absence is not a proof (the witness may need characters or
  state sequences outside the corpus), so it is only listed.

Usage: python3 scripts/bruteforce_check.py [--limit-pairs N]
Exit code 1 iff a level>=1 pair is refuted by a real codec.
"""

import codecs
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# canonical id -> Python codec name (only confident correspondences).
# WHATWG encodings are deliberately absent: Python codecs (cp932, euc_kr,
# big5hkscs, gbk...) have different encoder domains than the WHATWG
# encoder (e.g. HKSCS/JIS X 0212 encode in Python but are decode-only in
# WHATWG), so corpus generation from them would test the wrong A.
CODEC_MAP = {
    "std:utf-8": "utf-8",
    "std:utf-16le": "utf-16-le",
    "std:utf-16be": "utf-16-be",
    "std:utf-32le": "utf-32-le",
    "std:utf-32be": "utf-32-be",
    "std:iso-2022-jp": "iso2022_jp",
    "std:iso-2022-jp-1": "iso2022_jp_1",
    "std:iso-2022-jp-2": "iso2022_jp_2",
    "std:iso-2022-jp-3": "iso2022_jp_3",
    "std:iso-2022-jp-2004": "iso2022_jp_2004",
    "std:iso-2022-kr": "iso2022_kr",
    "std:hz-gb-2312": "hz",
    "std:utf-7": "utf-7",
}


def python_codec_ids():
    """python-encodings canonical ids map to their module codec."""
    out = {}
    canon = json.loads((ROOT / "data/charsets_canonical.json").read_text())
    for c in canon:
        for alias in c.get("aliases", []):
            if alias["source"] == "python-encodings":
                name = alias["name"].removeprefix("python-")
                try:
                    codecs.lookup(name)
                except LookupError:
                    continue
                out.setdefault(c["id"], name)
    return out


def corpus_bytes(codec_name):
    """All byte strings A emits for single BMP chars + joined chunks."""
    singles = []
    chars = []
    for cp in range(0x10000):
        if 0xD800 <= cp <= 0xDFFF:
            continue
        ch = chr(cp)
        try:
            b = ch.encode(codec_name)
        except (UnicodeEncodeError, LookupError):
            continue
        singles.append(b)
        chars.append(ch)
    chunks = []
    for i in range(0, len(chars), 512):
        try:
            chunks.append("".join(chars[i:i + 512]).encode(codec_name))
        except UnicodeEncodeError:
            pass
    # supplementary planes for UTF family
    for cp in range(0x10000, 0x110000, 997):
        try:
            singles.append(chr(cp).encode(codec_name))
        except UnicodeEncodeError:
            pass
    return singles + chunks


def survives(data: bytes, codec_b: str) -> bool:
    try:
        text = data.decode(codec_b)
    except (UnicodeDecodeError, LookupError):
        return False
    try:
        return text.encode(codec_b) == data
    except UnicodeEncodeError:
        return False


def main():
    limit = None
    if "--limit-pairs" in sys.argv:
        limit = int(sys.argv[sys.argv.index("--limit-pairs") + 1])
    canon = json.loads((ROOT / "data/charsets_canonical.json").read_text())
    bundle = json.loads((ROOT / "public/data/explorer_bundle.json").read_text())
    matrix = bundle["matrix_rows"]
    index = {c["id"]: i for i, c in enumerate(canon)}

    mapping = dict(python_codec_ids())
    mapping.update({k: v for k, v in CODEC_MAP.items() if k in index})
    ids = sorted(mapping)
    print(f"real-codec encodings: {len(ids)}")

    corpora = {i: corpus_bytes(mapping[i]) for i in ids}
    refuted = []
    unwitnessed = []
    checked = 0
    for a in ids:
        for b in ids:
            if a == b:
                continue
            if limit and checked >= limit:
                break
            checked += 1
            level = int(matrix[index[a]][index[b]])
            witness = None
            for data in corpora[a]:
                if not survives(data, mapping[b]):
                    witness = data
                    break
            if level >= 1 and witness is not None:
                refuted.append((a, b, level, witness.hex()))
            elif level == 0 and witness is None:
                unwitnessed.append((a, b))
    print(f"pairs checked: {checked}")
    print(f"level>=1 refuted by real codec: {len(refuted)}")
    for a, b, level, w in refuted[:50]:
        print(f"  REFUTED {a} -> {b} level={level} witness={w}")
    print(f"level==0 without corpus witness: {len(unwitnessed)}")
    for a, b in unwitnessed[:50]:
        print(f"  NO-WITNESS {a} -> {b}")
    return 1 if refuted else 0


if __name__ == "__main__":
    sys.exit(main())

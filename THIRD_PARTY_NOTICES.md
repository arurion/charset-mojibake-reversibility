# Third-Party Notices

This project analyzes character-encoding tables published by third parties.
The tables themselves are **not** vendored in this repository: running
`python3 scripts/fetch_sources.py` downloads them into `.sources/`
(git-ignored) at the exact versions pinned in `sources.lock.json`.
Derived data committed here (canonical tables, matrices, proofs) is
computed from those inputs; the notices below identify each input's
origin and license so the derivation can be audited and reproduced.

| Source | Pinned version | Input used | License |
|---|---|---|---|
| ICU data (`unicode-org/icu-data`) | commit `6eac2f4d349d9f4a0825103bb41845d8e5ab7add` | `charset/data/ucm/*.ucm` (1,050 files) | Unicode License v3 (`Unicode-3.0`), per the repository `LICENSE` |
| Unicode MAPPINGS | `unicode.org/Public/MAPPINGS` (unversioned; content hash-pinned in `sources.lock.json`) | 150 files listed in `scripts/fetch_sources.py` (ISO8859, ETSI/GSM0338, OBSOLETE, VENDORS incl. WindowsBestFit) | Unicode License v3 (`Unicode-3.0`) |
| Unicode EmojiSources | `unicode.org/Public/UNIDATA/EmojiSources.txt` (unversioned; hash-pinned) | carrier Shift_JIS emoji mappings | Unicode License v3 (`Unicode-3.0`) |
| WHATWG Encoding Standard (`whatwg/encoding`) | commit `12e5ae955f719d0cbb597547af9e1c68b28db923` | `index-*.txt`, `encodings.json` | CC-BY-4.0; portions incorporated into source code are BSD-3-Clause, per the repository `LICENSE` |
| GNU libiconv | 1.17 tarball (SHA-256 pinned) | `lib/*.h`, `lib/*.def` | LGPL-2.1-or-later for the library; some files GPL-3.0-or-later |
| GNU glibc | 2.39 tarball (SHA-256 pinned) | `localedata/charmaps/*` | LGPL-2.1-or-later / GPL-2.0-or-later |
| SheetJS js-codepage | commit `d5f23335d5335ee7d241b6c9e7f2ea124a07f616` | `bits/*.js` (145 files) | Apache-2.0 |
| jef4j (`hidekatsu-izuno/jef4j`) | commit `eee7afad4b7fd37aaa9bf9eab11549d680e0c59d` | `src/test/resources/*_mapping.json` | Apache-2.0 |
| ariblib (`youzaka/ariblib`) | commit `537f87ed37ae9b46055f2b69196a04c425aa7c75` | `ariblib/aribgaiji.py` | MIT |
| x0213.org | `codetable/sjis-0213-2004-std.txt`, `codetable/euc-jis-2004-std.txt` (hash-pinned) | JIS X 0213:2004 mapping tables | **No license is stated on x0213.org.** The tables are fetched for local analysis only and are not redistributed here; treat reuse conditions as unconfirmed. |

Notes:

- Copyright notices of the Unicode data files: Copyright © 2016-2024
  Unicode, Inc. (ICU data) and the Unicode Consortium for MAPPINGS /
  EmojiSources. WHATWG material: Copyright © WHATWG (Apple, Google,
  Mozilla, Microsoft).
- Python's built-in `encodings` tables are a further input; they come
  from the Python installation used for generation (PSF License) and are
  not fetched by `fetch_sources.py`.
- If you redistribute derived tables, check each source's license above;
  in particular the x0213.org tables have no stated license.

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
| GNU libiconv | 1.17 tarball (SHA-256 pinned; kept at 1.17 rather than latest 1.19.1 so all libiconv tables come from one release) | `lib/*.h`, `lib/*.def`, plus tables probed by building the cached tarball (`scripts/probe_libiconv.py`) | LGPL-2.1-or-later for the library; some files GPL-3.0-or-later |
| GNU glibc | 2.39 tarball (SHA-256 pinned) | `localedata/charmaps/*` | LGPL-2.1-or-later / GPL-2.0-or-later |
| SheetJS js-codepage | commit `d5f23335d5335ee7d241b6c9e7f2ea124a07f616` | `bits/*.js` (145 files) | Apache-2.0 |
| jef4j (`hidekatsu-izuno/jef4j`) | commit `eee7afad4b7fd37aaa9bf9eab11549d680e0c59d` | `src/test/resources/*_mapping.json` | Apache-2.0 |
| ariblib (`youzaka/ariblib`) | commit `537f87ed37ae9b46055f2b69196a04c425aa7c75` | `ariblib/aribgaiji.py` | MIT |
| .NET runtime (`dotnet/runtime`) | commit `ae010938842a91ed4496ccbf6a690a93393a8034` | `System.Text.Encoding.CodePages`: `Data/codepages.nlp`, name CSVs, encoding `.cs` sources (9 files) | MIT |
| x0213.org | `codetable/sjis-0213-2004-std.txt`, `codetable/euc-jis-2004-std.txt` (hash-pinned) | JIS X 0213:2004 mapping tables | **No license is stated on x0213.org.** The tables are fetched for local analysis only and are not redistributed here; treat reuse conditions as unconfirmed. |
| GNU recode (`rrthomas/recode`) | commit `5a5177f5400e4d5e6012cafc5dc06380e91edbc7` (3.7.17) | `keld/*.def` (RFC 1345 strip tables), `src/{varia,african,vn,atarist}.c` | GPL-3.0-or-later for the program, LGPL-3.0-or-later for the library/tables (`COPYING`/`COPYING-LIB`); `keld/*.def` carry no license header and derive from Keld Simonsen's RFC 1345 tables (RFC 1345 itself states unlimited distribution), so treat the strip tables as LGPL-3.0-or-later derivatives with attribution. Surfaces/escape schemes are not used. |
| C-Kermit | 9.0.302 tarball `cku302.tar.gz` (SHA-256 pinned; `ckcuni.c` 9.0.115) | `ckcuni.c` `x_to_unicode` tables | Revised BSD-3-Clause, per `COPYING.TXT` in the tarball (Columbia University) |
| Perl Encode (CPAN) | Encode 3.26 tarball (SHA-256 pinned) | `ucm/*.ucm` (103 files), `lib/Encode/GSM0338.pm` | Artistic License / GPL, same terms as Perl itself (`perl_5`); many `.ucm` files derive from Unicode, Inc. mapping tables and carry that notice in-file |
| Perl Encode::JIS2K (CPAN) | Encode-JIS2K 0.05 tarball (SHA-256 pinned) | `ucm/*.ucm` (4 files) | Same terms as Perl itself, per README/`JIS2K.pm` (META.json license field says `unknown`) |
| Perl Encode::HanExtra (CPAN) | Encode-HanExtra 0.23 tarball (SHA-256 pinned) | `ucm/*.ucm` (16 files, incl. CCCII) | MIT, per META.yml/README; CCCII table courtesy of the Koha Taiwan project, BIG5PLUS courtesy of CMEX, some data from GNU libiconv test files (per upstream acknowledgements) |
| Adobe Glyph List (`adobe-type-tools/agl-aglfn`) | commit `4036a9ca80a62f64f9de4f7321a9a045ad0ecfd6` | `glyphlist.txt`, `zapfdingbats.txt` | BSD-3-Clause |
| pdfminer.six (`pdfminer/pdfminer.six`) | commit `0bd92531dde2a51931503ddfacf26d8c529c0b63` | `pdfminer/latin_enc.py` (PDF D.1 Latin encoding vectors) | MIT |
| pdf-reader (`yob/pdf-reader`) | commit `0b384198238531101ca8d0f7f9babb85e4178248` | `lib/pdf/reader/encodings/symbol.txt`, `zapf_dingbats.txt` | MIT (per gemspec) |
| libcaption (`soconnor-xumo/libcaption`) | commit `60bcd2f9d0876a728d8cffd00206e26b6cc033ad` | CEA-608 `eia608_charmap.h/.c`, `eia608.c` | MIT |
| zvbi (`zapping-vbi/zvbi`) | commit `41f4f79ca524a77e8b93033313e8be50c80500ed` | `src/lang.c`, `src/lang.h` (ETS 300 706 teletext tables) | LGPL-2.0-or-later per `src/lang.c` header (project `COPYING.md` states GPL-2+ generally) |
| GhostPDL (`ArtifexSoftware/ghostpdl`) | commit `08c174469786167ef285beaf72906a4a3b38abf8` | `pcl/pl/plsymbol.c` (built-in PCL symbol sets) | AGPL-3.0-or-later; only byte↔Unicode mapping facts are extracted, with attribution. Table files are not redistributed here. |
| IANA Amiga-1251 registration | ietf-charsets archive `msg01440` (2003-11-07, hash-pinned) | Amiga-1251 equivalency table in the registration mail | No license stated; mapping facts only, fetched into `.sources/`, not redistributed here |
| RFC 1456 (VIQR) | RFC 1456, 1993-05 (hash-pinned) | VIQR diacritic rules | RFC distribution terms |
| KreativeKorp charsets (`kreativekorp/charsets`, by Rebecca Bettencourt) | commit `0d9db295446e886f2f2f57cc1155cdca9330bca8` | `tables/*.txt` (849 files: 632 mapping tables + 217 aliases) | **No license is stated upstream** (no LICENSE/COPYING file, no license notice in the tables). The table files are not redistributed here; they are fetched into `.sources/` at the pinned commit, and only the byte↔Unicode mapping facts are extracted, with attribution to KreativeKorp / Rebecca Bettencourt (https://github.com/kreativekorp/charsets). Treat reuse conditions as unconfirmed. |
| Ruby | 4.1.0 release tarball (SHA-256 pinned) | `enc/trans/*` table sources + `enc/*.c` (181 files), plus tables probed by building the cached tarball (`scripts/probe_ruby.py`) | Ruby License (`COPYING`; alternative BSD-2-Clause in `BSDL`); some `enc/trans` tables are under Unicode terms per `LEGAL` |
| PHP | 8.6.1 release tarball (SHA-256 pinned) | `ext/mbstring/libmbfl/{filters,mbfl}/*` (72 files), plus tables probed by building the cached tarball (`scripts/probe_php.py`) | PHP License (`LICENSE`); libmbfl filter tables partly LGPL-2.0 (HappySize "streamable kanji code filter and converter" headers) |

| pret Pokémon decompilations (`pret/pokered`, `pret/pokecrystal`, `pret/pokefirered`, `pret/pokeemerald`) | commits `fb444ff0` / `cd787f94` / `ce6406d8` / `d2e25d26` | `constants/charmap.asm` (Gen I/II English), `charmap.txt` (Gen III Latin + Japanese kana modes) | **No license stated upstream.** Game font tables: per-title font tile order, no standard exists and all-titles coverage is unbounded, so only curated famous titles are registered (`kind: game-font-table`). Only byte↔character mapping facts are extracted, with attribution to the pret decompilation projects; no ROM or font data is redistributed. |
| Bulbapedia (Pokémon Gen I/II Japanese character maps) | revision ids 4564128 (Gen I) / 4564127 (Gen II), via MediaWiki API | Japanese 16×16 character map tables in `Character encoding (Generation I/II)` wikitext | CC BY-NC-SA (Bulbapedia); mapping facts only, with attribution. Game font tables, curated as above. |
| CoilSnake (`pk-hack/CoilSnake`) | commit `0f9668ca3dd87154e6bc63cc16b2f3b576a40554` | `coilsnake/util/eb/text.py` (EarthBound USA standard text = ASCII + 0x30) | GPL-3.0-or-later; mapping facts only. Game font table, curated as above. |
| ebsrc (`Herringway/ebsrc`) | commit `c51104fc80641c14a26983a6b0d5a45210c9481d` | `charsets.yaml` (EarthBound USA + MOTHER2 JP font tables; punctuation order differs from CoilSnake name text) | **No license stated upstream** (disassembly); mapping facts only, with attribution. Game font tables, curated as above. |
| Final Fantasy VI disassembly (`everything8215/ff6`) | commit `53d1bbba382a83a399ccedca6bbc1479eb32af67` | `tools/char_table/{dialog_en,dte,kana,kanji}.json` (EN dialog + DTE pairs, JP kana + 2-byte kanji) | GPL-3.0-or-later; mapping facts only. Game font tables, curated as above. |
| liblouis (`liblouis/liblouis`) | commit `f1aacd88bcf434e3b218d7dcc955f843c652ad6d` | `tables/en-us-brf.dis` (Braille ASCII), `de-eurobrl6.dis`, `de-eurobrl6u.dis` (Eurobraille), `text_nabcc.dis` (NABCC 8-dot) | LGPL-2.1-or-later (per table file headers) |
| Encode-JP-Mobile (`miyagawa/Encode-JP-Mobile`) | commit `6c014c5171a941da8a51c691b75b486c16c10833` | `ucm/x-sjis-airh-raw.ucm` (WILLCOM/AirEDGE pictograms, Shift_JIS ↔ PUA) | Same terms as Perl itself (GPL/Artistic dual). e-mobile/e-access, Disney Mobile, Astel dot-i and Openwave/WAP pictograms: no machine-readable code table was found (official carrier PDFs are pictogram-image correspondence tables without code values), so they are not registered. ITA2/Baudot variants and Wingdings/Webdings are already registered via KreativeKorp above. |
| STUDIO KAMADA charcode table (stdkmd.net/charcode) | unversioned page, hash-pinned in `sources.lock.json` | X68000 ANK (halfwidth) + kanji table HTML (XEiJ CGROM generation table; blank codes supplemented with Shift_JIS-2004, not a pure hardware ROM table) | **No license stated on the page.** Mapping facts only, with attribution to STUDIO KAMADA (https://www.stdkmd.net/charcode/); the page is fetched into `.sources/` and not redistributed here. |
| OpenJDK (Eclipse Temurin) | Temurin 25.0.5.1+2 JDK tarball, Linux x64 (SHA-256 pinned) | `release` + `legal/java.base/{LICENSE,ADDITIONAL_LICENSE_INFO,ASSEMBLY_EXCEPTION}` (4 files), plus charset tables probed from the cached tarball (`scripts/probe_openjdk.py`; 152 of 173 charsets) | GPL-2.0-only with Classpath Exception, per `legal/java.base/LICENSE` in the tarball |
| Microsoft code page data files | `Windows Supported Code Page Data Files.zip` (Microsoft Download Center id=10921, 2009; content hash-pinned in `sources.lock.json`) | `CodpageFiles/*.txt` (111 tables: MBTABLE/DBCSTABLE/WCTABLE) | **No license is stated for the zip** (no license document in the archive or on the download page). The zip is fetched into `.sources/` and not redistributed here; only the byte↔Unicode mapping facts are extracted, with attribution to Microsoft. Treat reuse conditions as unconfirmed. |

| GNU Emacs | 30.2 release tarball (SHA-256 pinned) | `etc/charsets/*.map` (131 generated charset tables, incl. MULE-internal tibetan/ipa/sisheng/ethiopic/is13194; `GB180304.map` fetched but not parsed, see `scripts/parse_all.py`) + `lisp/international/mule-conf.el` | GPL-3.0-or-later |
| MariaDB Server (`MariaDB/server`) | `mariadb-11.4.9` commit `aa6a2e6bf05d43c3bb44db50566937a5f97a6580` | `strings/ctype-{big5,cp932,euc_kr,eucjpms,extra,gb2312,gbk,latin1,sjis,tis620,ujis}.c`, `sql/share/charsets/Index.xml` | GPL-2.0-only, per `COPYING` |
| MySQL Server (`mysql/mysql-server`) | `mysql-8.4.9` commit `f9c88132a87a7d9e740e50bce2621999695bd3fe` | `strings/ctype-{big5,cp932,euc_kr,eucjpms,extra,gb18030,gb2312,gbk,latin1,sjis,tis620,ujis}.cc`, `share/charsets/Index.xml` | GPL-2.0-only, per `LICENSE` (Oracle; FOSS exception applies to some linking, table extraction here is under GPL-2.0) |
| PostgreSQL (`postgres/postgres`) | `REL_17_6` commit `7885b94dd81b98bbab9ed878680d156df7bf857f` | `src/backend/utils/mb/Unicode/*.map` (76 radix-tree maps, both directions), `conversion_procs/utf8_and_gb18030/utf8_and_gb18030.c`, `src/include/mb/pg_wchar.h` | PostgreSQL License (BSD-like), per `COPYRIGHT` |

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

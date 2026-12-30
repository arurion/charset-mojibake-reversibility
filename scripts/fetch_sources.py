#!/usr/bin/env python3
"""
Fetch every external charset table this project parses into .sources/,
pinned to an exact version, and verify it against sources.lock.json.

Pinned inputs (see sources.lock.json / THIRD_PARTY_NOTICES.md):
  icu-data        unicode-org/icu-data @ commit (charset/data/ucm/*.ucm)
  unicode-mappings unicode.org/Public/MAPPINGS (explicit file list below)
  whatwg          whatwg/encoding @ commit (index-*.txt + encodings.json)
  emoji-sources   unicode.org/Public/UNIDATA/EmojiSources.txt (hash-pinned)
  x0213           x0213.org codetables (2 files used, hash-pinned)
  ariblib         youzaka/ariblib @ commit (ariblib/aribgaiji.py)
  libiconv        GNU libiconv 1.17 tarball (SHA-256 pinned, lib/*.h|*.def)
  js-codepage     SheetJS/js-codepage @ commit (bits/*.js)
  jef4j           hidekatsu-izuno/jef4j @ commit (src/test/resources/*_mapping.json)
  glibc           GNU glibc 2.39 tarball (SHA-256 pinned,
                  localedata/charmaps/* -> .sources/glibc-charmaps/*.gz)

Behaviour:
  * Any download / extraction / hash failure aborts with a non-zero exit.
  * Cached archives and extracted trees are hash-checked against
    sources.lock.json; a mismatch triggers a refetch, and if the refetched
    content still differs from the lock the run fails (upstream changed).
  * If sources.lock.json is absent it is generated. Use --write-lock to
    deliberately regenerate it after bumping a pinned version below.
  * --check verifies the existing .sources/ against the lock, no network.
Python's own encodings tables are handled separately (not fetched here).
"""

import argparse
import gzip
import hashlib
import io
import json
import shutil
import sys
import tarfile
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / ".sources"
CACHE = SOURCES / ".cache"
LOCK_PATH = ROOT / "sources.lock.json"
HEADERS = {"User-Agent": "charset-mojibake-reversibility fetch_sources"}

# --------------------------------------------------------------------------
# Pinned source definitions
# --------------------------------------------------------------------------

def gh_archive(repo: str, sha: str) -> str:
    return f"https://codeload.github.com/{repo}/tar.gz/{sha}"


# kind "github": download codeload tarball at commit, extract `include`
#   (list of (archive-relative glob, destination dir under .sources/)).
# kind "tarball": download tarball, verify sha256, extract `include`;
#   an include entry may set "gzip": True to store members gzip-compressed
#   with a .gz suffix (glibc charmaps, matching /usr/share/i18n layout).
# kind "files": download each (url, dest-under-.sources) file individually;
#   content is pinned by the aggregate hash recorded in the lock.

UNICODE_MAPPINGS_FILES = ['ETSI/GSM0338.TXT',
    'ISO8859/8859-1.TXT',
    'ISO8859/8859-10.TXT',
    'ISO8859/8859-11.TXT',
    'ISO8859/8859-13.TXT',
    'ISO8859/8859-14.TXT',
    'ISO8859/8859-15.TXT',
    'ISO8859/8859-16.TXT',
    'ISO8859/8859-2.TXT',
    'ISO8859/8859-3.TXT',
    'ISO8859/8859-4.TXT',
    'ISO8859/8859-5.TXT',
    'ISO8859/8859-6.TXT',
    'ISO8859/8859-7.TXT',
    'ISO8859/8859-8.TXT',
    'ISO8859/8859-9.TXT',
    'ISO8859/DatedVersions/8859-1-1998.TXT',
    'ISO8859/DatedVersions/8859-1-1998v2.TXT',
    'ISO8859/DatedVersions/8859-10-1998.TXT',
    'ISO8859/DatedVersions/8859-10-1998v2.TXT',
    'ISO8859/DatedVersions/8859-11-2001.TXT',
    'ISO8859/DatedVersions/8859-11-2001v2.TXT',
    'ISO8859/DatedVersions/8859-13-1998.TXT',
    'ISO8859/DatedVersions/8859-13-1998v2.TXT',
    'ISO8859/DatedVersions/8859-14-1998.TXT',
    'ISO8859/DatedVersions/8859-14-1998v2.TXT',
    'ISO8859/DatedVersions/8859-15-1999.TXT',
    'ISO8859/DatedVersions/8859-15-1999v2.TXT',
    'ISO8859/DatedVersions/8859-16-2001.TXT',
    'ISO8859/DatedVersions/8859-16-2001v2.TXT',
    'ISO8859/DatedVersions/8859-2-1999.TXT',
    'ISO8859/DatedVersions/8859-2-1999v2.TXT',
    'ISO8859/DatedVersions/8859-3-1999.TXT',
    'ISO8859/DatedVersions/8859-3-1999v2.TXT',
    'ISO8859/DatedVersions/8859-4-1998.TXT',
    'ISO8859/DatedVersions/8859-4-1998v2.TXT',
    'ISO8859/DatedVersions/8859-5-1999.TXT',
    'ISO8859/DatedVersions/8859-5-1999v2.TXT',
    'ISO8859/DatedVersions/8859-6-1999.TXT',
    'ISO8859/DatedVersions/8859-6-1999v2.TXT',
    'ISO8859/DatedVersions/8859-7-1987a.TXT',
    'ISO8859/DatedVersions/8859-7-1987b.TXT',
    'ISO8859/DatedVersions/8859-7-2003.TXT',
    'ISO8859/DatedVersions/8859-7-2003v3.TXT',
    'ISO8859/DatedVersions/8859-8-1999.TXT',
    'ISO8859/DatedVersions/8859-8-1999v2.TXT',
    'ISO8859/DatedVersions/8859-9-1999.TXT',
    'ISO8859/DatedVersions/8859-9-1999v2.TXT',
    'OBSOLETE/EASTASIA/JIS/JIS0201.TXT',
    'OBSOLETE/EASTASIA/JIS/JIS0208.TXT',
    'OBSOLETE/EASTASIA/JIS/JIS0212.TXT',
    'OBSOLETE/EASTASIA/JIS/SHIFTJIS.TXT',
    'OBSOLETE/EASTASIA/KSC/JOHAB.TXT',
    'OBSOLETE/EASTASIA/KSC/KSC5601.TXT',
    'OBSOLETE/EASTASIA/KSC/KSX1001.TXT',
    'OBSOLETE/EASTASIA/KSC/OLD5601.TXT',
    'OBSOLETE/EASTASIA/OTHER/BIG5.TXT',
    'OBSOLETE/EASTASIA/OTHER/CNS11643.TXT',
    'VENDORS/APPLE/ARABIC.TXT',
    'VENDORS/APPLE/CELTIC.TXT',
    'VENDORS/APPLE/CENTEURO.TXT',
    'VENDORS/APPLE/CHINSIMP.TXT',
    'VENDORS/APPLE/CHINTRAD.TXT',
    'VENDORS/APPLE/CROATIAN.TXT',
    'VENDORS/APPLE/CYRILLIC.TXT',
    'VENDORS/APPLE/DEVANAGA.TXT',
    'VENDORS/APPLE/DINGBATS.TXT',
    'VENDORS/APPLE/FARSI.TXT',
    'VENDORS/APPLE/GAELIC.TXT',
    'VENDORS/APPLE/GREEK.TXT',
    'VENDORS/APPLE/GUJARATI.TXT',
    'VENDORS/APPLE/GURMUKHI.TXT',
    'VENDORS/APPLE/HEBREW.TXT',
    'VENDORS/APPLE/ICELAND.TXT',
    'VENDORS/APPLE/INUIT.TXT',
    'VENDORS/APPLE/JAPANESE.TXT',
    'VENDORS/APPLE/KEYBOARD.TXT',
    'VENDORS/APPLE/KOREAN.TXT',
    'VENDORS/APPLE/ROMAN.TXT',
    'VENDORS/APPLE/ROMANIAN.TXT',
    'VENDORS/APPLE/SYMBOL.TXT',
    'VENDORS/APPLE/THAI.TXT',
    'VENDORS/APPLE/TURKISH.TXT',
    'VENDORS/MICSFT/EBCDIC/CP037.TXT',
    'VENDORS/MICSFT/EBCDIC/CP1026.TXT',
    'VENDORS/MICSFT/EBCDIC/CP500.TXT',
    'VENDORS/MICSFT/EBCDIC/CP875.TXT',
    'VENDORS/MICSFT/MAC/CYRILLIC.TXT',
    'VENDORS/MICSFT/MAC/GREEK.TXT',
    'VENDORS/MICSFT/MAC/ICELAND.TXT',
    'VENDORS/MICSFT/MAC/LATIN2.TXT',
    'VENDORS/MICSFT/MAC/ROMAN.TXT',
    'VENDORS/MICSFT/MAC/TURKISH.TXT',
    'VENDORS/MICSFT/PC/CP437.TXT',
    'VENDORS/MICSFT/PC/CP737.TXT',
    'VENDORS/MICSFT/PC/CP775.TXT',
    'VENDORS/MICSFT/PC/CP850.TXT',
    'VENDORS/MICSFT/PC/CP852.TXT',
    'VENDORS/MICSFT/PC/CP855.TXT',
    'VENDORS/MICSFT/PC/CP857.TXT',
    'VENDORS/MICSFT/PC/CP860.TXT',
    'VENDORS/MICSFT/PC/CP861.TXT',
    'VENDORS/MICSFT/PC/CP862.TXT',
    'VENDORS/MICSFT/PC/CP863.TXT',
    'VENDORS/MICSFT/PC/CP864.TXT',
    'VENDORS/MICSFT/PC/CP865.TXT',
    'VENDORS/MICSFT/PC/CP866.TXT',
    'VENDORS/MICSFT/PC/CP869.TXT',
    'VENDORS/MICSFT/PC/CP874.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1250.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1251.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1252.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1253.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1254.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1255.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1256.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1257.TXT',
    'VENDORS/MICSFT/WINDOWS/CP1258.TXT',
    'VENDORS/MICSFT/WINDOWS/CP874.TXT',
    'VENDORS/MICSFT/WINDOWS/CP932.TXT',
    'VENDORS/MICSFT/WINDOWS/CP936.TXT',
    'VENDORS/MICSFT/WINDOWS/CP949.TXT',
    'VENDORS/MICSFT/WINDOWS/CP950.TXT',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1250.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1251.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1252.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1253.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1254.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1255.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1256.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1257.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1258.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit1361.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit874.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit932.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit936.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit949.txt',
    'VENDORS/MICSFT/WindowsBestFit/bestfit950.txt',
    'VENDORS/MISC/APL-ISO-IR-68.TXT',
    'VENDORS/MISC/ATARIST.TXT',
    'VENDORS/MISC/CP1006.TXT',
    'VENDORS/MISC/CP424.TXT',
    'VENDORS/MISC/CP856.TXT',
    'VENDORS/MISC/DatedVersions/APL-ISO-IR-68-2004.TXT',
    'VENDORS/MISC/KOI8-R.TXT',
    'VENDORS/MISC/KOI8-U.TXT',
    'VENDORS/MISC/KPS9566.TXT',
    'VENDORS/MISC/KZ1048.TXT',
    'VENDORS/MISC/US-ASCII-QUOTES.TXT',
    'VENDORS/NEXT/NEXTSTEP.TXT']

SOURCE_DEFS = [
    {
        "name": "icu-data",
        "kind": "github",
        "repo": "unicode-org/icu-data",
        "version": "6eac2f4d349d9f4a0825103bb41845d8e5ab7add",
        "license": "Unicode-3.0 (ICU License; see THIRD_PARTY_NOTICES.md)",
        "include": [("charset/data/ucm/*.ucm", "icu-data/charset/data/ucm")],
    },
    {
        "name": "unicode-mappings",
        "kind": "files",
        "version": "unicode.org/Public/MAPPINGS (unversioned; hash-pinned in lock)",
        "license": "Unicode-3.0 (Unicode License v3)",
        "url": "https://www.unicode.org/Public/MAPPINGS/ (150 files; list in fetch_sources.py)",
        "files": [
            (f"https://www.unicode.org/Public/MAPPINGS/{rel}",
             f"unicode-mappings/{rel}")
            for rel in UNICODE_MAPPINGS_FILES
        ],
    },
    {
        "name": "whatwg-encoding",
        "kind": "github",
        "repo": "whatwg/encoding",
        "version": "12e5ae955f719d0cbb597547af9e1c68b28db923",
        "license": "CC-BY-4.0 (WHATWG IPR Policy; see THIRD_PARTY_NOTICES.md)",
        "include": [("index-*.txt", "whatwg"), ("encodings.json", "whatwg")],
    },
    {
        "name": "unicode-emoji-sources",
        "kind": "files",
        "version": "unicode.org/Public/UNIDATA/EmojiSources.txt (unversioned; hash-pinned in lock)",
        "license": "Unicode-3.0 (Unicode License v3)",
        "files": [
            ("https://www.unicode.org/Public/UNIDATA/EmojiSources.txt",
             "japanese/EmojiSources.txt"),
        ],
    },
    {
        "name": "x0213",
        "kind": "files",
        "version": "x0213.org codetable jisx0213-2004-std (hash-pinned in lock)",
        "license": "unknown (no license stated on x0213.org; see THIRD_PARTY_NOTICES.md)",
        "files": [
            ("https://x0213.org/codetable/sjis-0213-2004-std.txt",
             "japanese/sjis-0213-2004-std.txt"),
            ("https://x0213.org/codetable/euc-jis-2004-std.txt",
             "japanese/euc-jis-2004-std.txt"),
        ],
    },
    {
        "name": "ariblib",
        "kind": "github",
        "repo": "youzaka/ariblib",
        "version": "537f87ed37ae9b46055f2b69196a04c425aa7c75",
        "license": "MIT",
        "include": [("ariblib/aribgaiji.py", "japanese")],
    },
    {
        "name": "libiconv",
        "kind": "tarball",
        "version": "1.17",
        "url": "https://ftp.gnu.org/gnu/libiconv/libiconv-1.17.tar.gz",
        "sha256": "8f74213b56238c85a50a5329f77e06198771e70dd9a739779f4c02f65d971313",
        "license": "LGPL-2.1-or-later (library; some files GPL-3.0-or-later)",
        "archive_root": "libiconv-1.17",
        "include": [("lib/*.h", "libiconv/lib"), ("lib/*.def", "libiconv/lib")],
    },
    {
        "name": "js-codepage",
        "kind": "github",
        "repo": "SheetJS/js-codepage",
        "version": "d5f23335d5335ee7d241b6c9e7f2ea124a07f616",
        "license": "Apache-2.0",
        "include": [("bits/*.js", "js-codepage/bits")],
    },
    {
        "name": "jef4j",
        "kind": "github",
        "repo": "hidekatsu-izuno/jef4j",
        "version": "eee7afad4b7fd37aaa9bf9eab11549d680e0c59d",
        "license": "Apache-2.0",
        "include": [("src/test/resources/*_mapping.json",
                     "jef4j/src/test/resources")],
    },
    {
        "name": "glibc",
        "kind": "tarball",
        "version": "2.39",
        "url": "https://ftp.gnu.org/gnu/glibc/glibc-2.39.tar.xz",
        "sha256": "f77bd47cf8170c57365ae7bf86696c118adb3b120d3259c64c502d3dc1e2d926",
        "license": "LGPL-2.1-or-later / GPL-2.0-or-later (see THIRD_PARTY_NOTICES.md)",
        "archive_root": "glibc-2.39",
        "include": [("localedata/charmaps/*", "glibc-charmaps", {"gzip": True})],
    },
]


class FetchError(RuntimeError):
    pass


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def aggregate_hash(files: dict[str, bytes]) -> str:
    """Order-independent hash over {relative path: content}."""
    h = hashlib.sha256()
    for rel in sorted(files):
        h.update(rel.encode())
        h.update(b"\0")
        h.update(hashlib.sha256(files[rel]).digest())
    return h.hexdigest()


def download(url: str, timeout: int = 120) -> bytes:
    req = urllib.request.Request(url, headers=HEADERS)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.read()
    except Exception as e:
        raise FetchError(f"download failed: {url}: {e}") from e


# --------------------------------------------------------------------------
# Extraction helpers
# --------------------------------------------------------------------------

def _match(pattern: str, rel: str) -> bool:
    # Patterns are either an exact path or dir/*.ext style (single *).
    if "*" not in pattern:
        return pattern == rel
    pre, _, post = pattern.partition("*")
    return rel.startswith(pre) and rel.endswith(post) and "/" not in rel[len(pre):-len(post) or None]


def extract_archive(data: bytes, archive_root: str, include: list) -> dict[str, bytes]:
    """Return {dest-relative-to-.sources path: content} for included members."""
    out: dict[str, bytes] = {}
    try:
        tf = tarfile.open(fileobj=io.BytesIO(data), mode="r:*")
    except tarfile.TarError as e:
        raise FetchError(f"cannot open archive: {e}") from e
    with tf:
        for member in tf.getmembers():
            if not member.isfile():
                continue
            name = member.name
            prefix = archive_root + "/"
            if not name.startswith(prefix):
                continue
            rel = name[len(prefix):]
            for entry in include:
                pattern, dest_dir = entry[0], entry[1]
                opts = entry[2] if len(entry) > 2 else {}
                if _match(pattern, rel):
                    f = tf.extractfile(member)
                    if f is None:
                        raise FetchError(f"cannot extract {name}")
                    content = f.read()
                    base = Path(rel).name
                    if opts.get("gzip"):
                        content = gzip.compress(content, mtime=0)
                        base += ".gz"
                    out[f"{dest_dir}/{base}"] = content
                    break
    if not out:
        raise FetchError(f"archive {archive_root} contained no included files")
    return out


def write_files(files: dict[str, bytes]) -> None:
    for rel, content in files.items():
        dest = SOURCES / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(content)


def read_existing(rels: list[str]) -> dict[str, bytes] | None:
    out = {}
    for rel in rels:
        p = SOURCES / rel
        if not p.is_file():
            return None
        out[rel] = p.read_bytes()
    return out


# --------------------------------------------------------------------------
# Per-source fetching
# --------------------------------------------------------------------------

def fetch_source(spec: dict, lock_entry: dict | None) -> tuple[dict[str, bytes], dict]:
    """Fetch one source; return ({dest: content}, lock entry)."""
    kind = spec["kind"]
    archive_sha = None
    url = None

    if kind == "files":
        urls = [u for u, _ in spec["files"]]
        url = spec.get("url") or (urls[0] if len(urls) == 1 else
              f"{len(urls)} files under " + urls[0].rsplit("/", 1)[0] +
              "/ (see fetch_sources.py)")
        # Reuse cache only if it already matches the lock.
        if lock_entry is not None:
            existing = read_existing([d for _, d in spec["files"]])
            if existing is not None and \
                    aggregate_hash(existing) == lock_entry["aggregate_sha256"]:
                return existing, lock_entry
        with ThreadPoolExecutor(max_workers=8) as ex:
            contents = list(ex.map(download, urls))
        files = {dest: data for (_, dest), data in zip(spec["files"], contents)}
    elif kind in ("github", "tarball"):
        if kind == "github":
            url = gh_archive(spec["repo"], spec["version"])
            archive_root = f"{spec['repo'].split('/')[1]}-{spec['version']}"
            cache_name = f"{spec['name']}-{spec['version']}.tar.gz"
            pinned_sha = None
        else:
            url = spec["url"]
            archive_root = spec["archive_root"]
            cache_name = Path(url).name
            pinned_sha = spec["sha256"]
        CACHE.mkdir(parents=True, exist_ok=True)
        cache_path = CACHE / cache_name
        data = None
        if cache_path.is_file():
            cached = cache_path.read_bytes()
            digest = sha256_bytes(cached)
            expected = pinned_sha or (lock_entry or {}).get("archive_sha256")
            if expected is None or digest == expected:
                data = cached
            else:
                print(f"  cache hash mismatch for {spec['name']}, refetching")
        if data is None:
            data = download(url)
            cache_path.write_bytes(data)
        archive_sha = sha256_bytes(data)
        if pinned_sha is not None and archive_sha != pinned_sha:
            raise FetchError(
                f"{spec['name']}: tarball SHA-256 mismatch\n"
                f"  expected {pinned_sha}\n  got      {archive_sha}\n  url {url}")
        files = extract_archive(data, archive_root, spec["include"])
    else:
        raise FetchError(f"unknown source kind {kind!r}")

    entry = {
        "name": spec["name"],
        "version": spec["version"],
        "url": url,
        "license": spec["license"],
        "file_count": len(files),
        "aggregate_sha256": aggregate_hash(files),
    }
    if archive_sha is not None:
        entry["archive_sha256"] = archive_sha
    return files, entry


def dest_dirs(spec: dict) -> list[str]:
    if spec["kind"] == "files":
        return sorted({str(Path(d).parent) for _, d in spec["files"]})
    return sorted({entry[1] for entry in spec["include"]})


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--write-lock", action="store_true",
                    help="regenerate sources.lock.json from fetched content")
    ap.add_argument("--check", action="store_true",
                    help="verify existing .sources/ against the lock (no network)")
    args = ap.parse_args()

    lock = None
    if LOCK_PATH.is_file():
        lock = json.loads(LOCK_PATH.read_text(encoding="utf-8"))
    lock_by_name = {e["name"]: e for e in (lock or {}).get("sources", [])}

    if args.check:
        if lock is None:
            print("ERROR: sources.lock.json not found", file=sys.stderr)
            return 1
        ok = True
        for spec in SOURCE_DEFS:
            entry = lock_by_name.get(spec["name"])
            if entry is None:
                print(f"ERROR: {spec['name']} missing from lock", file=sys.stderr)
                ok = False
                continue
            found = {}
            for d in dest_dirs(spec):
                base = SOURCES / d
                if base.is_dir():
                    for p in sorted(base.rglob("*")):
                        if p.is_file():
                            found[str(p.relative_to(SOURCES))] = p.read_bytes()
            # japanese/ is shared by three sources; restrict to lock count
            # by checking only files this source is known to own.
            if spec["kind"] == "files":
                found = {d: found[d] for _, d in spec["files"] if d in found}
            elif spec["name"] == "ariblib":
                found = {k: v for k, v in found.items()
                         if k == "japanese/aribgaiji.py"}
            digest = aggregate_hash(found) if found else None
            status = "OK " if digest == entry["aggregate_sha256"] else "NG "
            if digest != entry["aggregate_sha256"]:
                ok = False
            print(f"{status}{spec['name']}: {len(found)} files "
                  f"(lock: {entry['file_count']})")
        return 0 if ok else 1

    SOURCES.mkdir(parents=True, exist_ok=True)
    new_entries = []
    for spec in SOURCE_DEFS:
        print(f"=== {spec['name']} ({spec['version']}) ===")
        lock_entry = None if args.write_lock else lock_by_name.get(spec["name"])
        files, entry = fetch_source(spec, lock_entry)
        if lock_entry is not None and \
                entry["aggregate_sha256"] != lock_entry["aggregate_sha256"]:
            raise FetchError(
                f"{spec['name']}: content differs from sources.lock.json\n"
                f"  lock {lock_entry['aggregate_sha256']}\n"
                f"  got  {entry['aggregate_sha256']}\n"
                "Upstream changed or the pin was bumped; rerun with "
                "--write-lock only if that is intended.")
        # Clear managed dirs that belong solely to this source, then write.
        # (japanese/ is shared, so files there are overwritten in place.)
        for d in dest_dirs(spec):
            if d != "japanese":
                shutil.rmtree(SOURCES / d, ignore_errors=True)
        write_files(files)
        print(f"  {entry['file_count']} files -> .sources/")
        new_entries.append(entry)

    if lock is None or args.write_lock:
        LOCK_PATH.write_text(json.dumps(
            {"generated_by": "scripts/fetch_sources.py",
             "sources": new_entries},
            ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"Wrote {LOCK_PATH.name}")
    print("Done.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except FetchError as e:
        print(f"ERROR: {e}", file=sys.stderr)
        sys.exit(1)

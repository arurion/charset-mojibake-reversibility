#!/usr/bin/env python3
"""
Fetch external charset specification tables into .sources/
Sources:
1. Unicode Consortium MAPPINGS (ISO8859, EASTASIA, ETSI, VENDORS, OBSOLETE)
2. Unicode EmojiSources.txt (DoCoMo / KDDI / SoftBank carrier Shift_JIS & Unicode)
3. WHATWG Encoding Standard (encodings.json + index-*.txt)
4. JIS X 0213 (x0213.org official codetables)
5. GNU libiconv tarball (1.17)
6. ARIB STD-B24 & JEF/KEIS open tables (if reachable)
"""

import html.parser
import json
import os
import re
import tarfile
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / ".sources"
SOURCES.mkdir(parents=True, exist_ok=True)

HEADERS = {"User-Agent": "Mozilla/5.0 (charset-mojibake-reversibility research)"}


def fetch_bytes(url: str, timeout: int = 20) -> bytes:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read()


def download_file(url: str, dest: Path) -> bool:
    if dest.exists() and dest.stat().st_size > 0:
        return True
    dest.parent.mkdir(parents=True, exist_ok=True)
    try:
        data = fetch_bytes(url)
        dest.write_bytes(data)
        return True
    except Exception as e:
        print(f"  [WARN] Failed {url}: {e}")
        return False


class LinkParser(html.parser.HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            for k, v in attrs:
                if k == "href" and v:
                    self.links.append(v)


def crawl_unicode_mappings():
    base = "https://www.unicode.org/Public/MAPPINGS/"
    out_dir = SOURCES / "unicode-mappings"
    out_dir.mkdir(parents=True, exist_ok=True)
    roots = ["ISO8859/", "EASTASIA/", "ETSI/", "VENDORS/", "OBSOLETE/"]
    queue = [urllib.parse.urljoin(base, r) for r in roots]
    visited = set()
    files = []

    while queue:
        url = queue.pop(0)
        if url in visited:
            continue
        visited.add(url)
        try:
            html_text = fetch_bytes(url).decode("utf-8", errors="replace")
        except Exception as e:
            print(f"  [WARN] Failed listing {url}: {e}")
            continue
        parser = LinkParser()
        parser.feed(html_text)
        for href in parser.links:
            if href.startswith("?") or href.startswith("/") or href.startswith("#") or href == "../":
                continue
            if "://" in href:
                continue
            full = urllib.parse.urljoin(url, href)
            if not full.startswith(base):
                continue
            if href.endswith("/"):
                if full not in visited:
                    queue.append(full)
            elif href.upper().endswith(".TXT"):
                rel = full[len(base):]
                files.append((full, out_dir / rel))

    print(f"Found {len(files)} Unicode MAPPINGS .TXT files. Downloading...")
    ok = 0
    with ThreadPoolExecutor(max_workers=8) as ex:
        futs = [ex.submit(download_file, u, p) for u, p in files]
        for f in as_completed(futs):
            if f.result():
                ok += 1
    print(f"Downloaded {ok}/{len(files)} Unicode MAPPINGS files.")


def fetch_whatwg():
    out_dir = SOURCES / "whatwg"
    out_dir.mkdir(parents=True, exist_ok=True)
    enc_json = out_dir / "encodings.json"
    download_file("https://encoding.spec.whatwg.org/encodings.json", enc_json)
    # Scrape index-*.txt links from indexes.html or standard index names
    try:
        idx_html = fetch_bytes("https://encoding.spec.whatwg.org/").decode("utf-8", errors="replace")
        idx_names = sorted(set(re.findall(r"index-[a-zA-Z0-9_-]+\.txt", idx_html)))
    except Exception:
        idx_names = []
    # Also ensure known WHATWG index files
    known = [
        "index-big5.txt", "index-euc-kr.txt", "index-gb18030.txt",
        "index-gb18030-ranges.txt", "index-ibm866.txt", "index-iso-2022-jp-katakana.txt",
        "index-iso-8859-2.txt", "index-iso-8859-3.txt", "index-iso-8859-4.txt",
        "index-iso-8859-5.txt", "index-iso-8859-6.txt", "index-iso-8859-7.txt",
        "index-iso-8859-8.txt", "index-iso-8859-10.txt", "index-iso-8859-13.txt",
        "index-iso-8859-14.txt", "index-iso-8859-15.txt", "index-iso-8859-16.txt",
        "index-jis0208.txt", "index-jis0212.txt", "index-koi8-r.txt",
        "index-koi8-u.txt", "index-macintosh.txt", "index-windows-874.txt",
        "index-windows-1250.txt", "index-windows-1251.txt", "index-windows-1252.txt",
        "index-windows-1253.txt", "index-windows-1254.txt", "index-windows-1255.txt",
        "index-windows-1256.txt", "index-windows-1257.txt", "index-windows-1258.txt",
        "index-x-mac-cyrillic.txt",
    ]
    all_idx = sorted(set(idx_names + known))
    ok = 0
    with ThreadPoolExecutor(max_workers=6) as ex:
        futs = [ex.submit(download_file, f"https://encoding.spec.whatwg.org/{name}", out_dir / name) for name in all_idx]
        for f in as_completed(futs):
            if f.result():
                ok += 1
    print(f"Downloaded {ok}/{len(all_idx)} WHATWG index files.")


def fetch_jis_and_japanese():
    out_dir = SOURCES / "japanese"
    out_dir.mkdir(parents=True, exist_ok=True)
    # Official Unicode EmojiSources.txt (DoCoMo / KDDI / SoftBank)
    download_file("https://www.unicode.org/Public/UNIDATA/EmojiSources.txt", out_dir / "EmojiSources.txt")
    # JIS X 0213 official tables from x0213.org
    x0213_urls = [
        ("http://x0213.org/codetable/jisx0213-2004-std.txt", "jisx0213-2004-std.txt"),
        ("http://x0213.org/codetable/jisx0213-2004-8bit-std.txt", "jisx0213-2004-8bit-std.txt"),
        ("http://x0213.org/codetable/sjis-0213-2004-std.txt", "sjis-0213-2004-std.txt"),
        ("http://x0213.org/codetable/euc-jis-2004-std.txt", "euc-jis-2004-std.txt"),
        ("http://x0213.org/codetable/iso-2022-jp-2004-std.txt", "iso-2022-jp-2004-std.txt"),
    ]
    for url, fname in x0213_urls:
        download_file(url, out_dir / fname)

    # ARIB STD-B24 mapping (arib-std-b24-code-table from public GitHub / ariblib)
    arib_urls = [
        ("https://raw.githubusercontent.com/youz/ariblib/master/ariblib/aribstr.py", "ariblib_aribstr.py"),
        ("https://raw.githubusercontent.com/monazilla/arib25/master/src/arib_std_b25.c", "arib_std_b25.c"),
        ("https://raw.githubusercontent.com/murakamiy/arib-b24/master/arib_b24.py", "arib_b24.py"),
    ]
    for url, fname in arib_urls:
        download_file(url, out_dir / fname)


def fetch_libiconv():
    out_dir = SOURCES / "libiconv"
    if (out_dir / "lib").exists():
        print("libiconv already extracted.")
        return
    out_dir.mkdir(parents=True, exist_ok=True)
    tgz = out_dir / "libiconv-1.17.tar.gz"
    if download_file("https://ftp.gnu.org/pub/gnu/libiconv/libiconv-1.17.tar.gz", tgz):
        with tarfile.open(tgz, "r:gz") as tf:
            members = [m for m in tf.getmembers() if "/lib/" in m.name and (m.name.endswith(".h") or m.name.endswith(".def"))]
            for m in members:
                rel = m.name.split("libiconv-1.17/", 1)[-1]
                target = out_dir / rel
                target.parent.mkdir(parents=True, exist_ok=True)
                if m.isfile():
                    with tf.extractfile(m) as src, open(target, "wb") as dst:
                        dst.write(src.read())
        print("Extracted libiconv lib/ headers and .def files.")


if __name__ == "__main__":
    print("=== 1. Fetching Unicode MAPPINGS ===")
    crawl_unicode_mappings()
    print("=== 2. Fetching WHATWG Encoding Standard ===")
    fetch_whatwg()
    print("=== 3. Fetching Japanese Specs (JIS X 0213, EmojiSources, ARIB) ===")
    fetch_jis_and_japanese()
    print("=== 4. Fetching GNU libiconv ===")
    fetch_libiconv()
    print("Done.")

#!/usr/bin/env python3
"""
Generate mapping tables for PHP mbstring's encoding repertoire by
probing a locally built PHP in both directions (scripts/php_probe.php).

Why probing: mbstring's tables live in libmbfl C filters
(ext/mbstring/libmbfl/filters/mbfilter_cjk.c and friends) where each
variant encoding (eucJP-win, SJIS-win, SJIS-mac, SJIS-Mobile#*,
UTF-8-Mobile#*, CP51932, ArmSCII-8, GB18030-2022, ...) is a
composition of shared unicode_table_*.h arrays plus filter logic.
Instead of reimplementing that composition, we build the pinned
PHP 8.6.1 release tarball (the same archive fetch_sources.py pins by
SHA-256, kept in .sources/.cache/) with only mbstring enabled and
exhaustively probe each encoding: encode every Unicode scalar value,
decode all 1/2-byte words plus pattern-enumerated longer words.

Output: .sources/php-probed/<stem>.json per encoding, consumed by
parse_all.parse_php_probed().  The build tree lives in
.sources/php-build/ (git-ignored, like all of .sources/).

Coverage: mb_list_encodings() in PHP 8.6.1 has 79 encodings.  48 are
probed; 31 are excluded in php_probe.php with reasons (transfer
encodings, algorithmic / stateful duplicates of the std:* models;
ISO-2022-JP-MS and ISO-2022-JP-MOBILE#KDDI have no std model yet).
Building PHP takes several minutes and a C compiler.

Usage:
  python3 scripts/fetch_sources.py   # pins + caches the tarball
  python3 scripts/probe_php.py       # build + probe all targets
  python3 scripts/probe_php.py --only SJIS-mac,ArmSCII-8
  python3 scripts/probe_php.py --skip-build
"""

import argparse
import hashlib
import os
import subprocess
import sys
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / ".sources"
CACHE_TARBALL = SOURCES / ".cache" / "php-8.6.1.tar.gz"
# Must match the pin in fetch_sources.py / sources.lock.json.
TARBALL_SHA256 = "32684d9c10e9a412d7eec42697010f08eeef7fa225f28fef20fda95740c24018"
BUILD_DIR = SOURCES / "php-build"
SRC_DIR = BUILD_DIR / "php-8.6.1"
OUT_DIR = SOURCES / "php-probed"
PROBER_PHP = ROOT / "scripts" / "php_probe.php"


def build() -> Path:
    """Build pinned PHP (mbstring only); return the php binary path."""
    if not CACHE_TARBALL.is_file():
        raise SystemExit(
            f"{CACHE_TARBALL} not found; run scripts/fetch_sources.py first")
    digest = hashlib.sha256(CACHE_TARBALL.read_bytes()).hexdigest()
    if digest != TARBALL_SHA256:
        raise SystemExit(
            f"php tarball SHA-256 mismatch: {digest} != {TARBALL_SHA256}")
    BUILD_DIR.mkdir(parents=True, exist_ok=True)
    tmp = BUILD_DIR / "tmp"
    tmp.mkdir(exist_ok=True)
    env = {**os.environ, "TMPDIR": str(tmp)}
    if not SRC_DIR.is_dir():
        with tarfile.open(CACHE_TARBALL) as tf:
            tf.extractall(BUILD_DIR, filter="data")
    php = SRC_DIR / "sapi" / "cli" / "php"
    if not php.is_file():
        if not (SRC_DIR / "Makefile").is_file():
            subprocess.run(
                ["./configure", f"--prefix={BUILD_DIR / 'install'}",
                 "--disable-all", "--enable-mbstring",
                 "--disable-mbregex", "--without-pear",
                 "--disable-cgi", "--disable-phpdbg"],
                cwd=SRC_DIR, env=env, check=True,
                stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
        subprocess.run(["make", "-j4"], cwd=SRC_DIR, env=env, check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
    return php


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--only",
                    help="comma-separated mbstring encoding names to probe")
    ap.add_argument("--skip-build", action="store_true",
                    help="reuse existing build tree")
    args = ap.parse_args()

    php = SRC_DIR / "sapi" / "cli" / "php" if args.skip_build else build()
    if not php.is_file():
        raise SystemExit(f"{php} not found; run without --skip-build")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    cmd = [str(php), str(PROBER_PHP), str(OUT_DIR)]
    if args.only:
        cmd += [s.strip() for s in args.only.split(",") if s.strip()]
    subprocess.run(cmd, check=True)
    print(f"Wrote tables to {OUT_DIR.relative_to(ROOT)}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())

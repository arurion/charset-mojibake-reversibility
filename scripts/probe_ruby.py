#!/usr/bin/env python3
"""
Generate mapping tables for Ruby's Encoding repertoire by probing a
locally built Ruby in both directions (scripts/ruby_probe.rb).

Why probing: Ruby's transcoder tables are generated at build time
from enc/trans/*.trans ERB templates composing .src/.ucm/*-tbl.rb
fragments, and several variant encodings (Big5-UAO, CP951, CP51932,
eucJP-ms, SJIS-DoCoMo/KDDI/SoftBank, UTF8-MAC, stateless-ISO-2022-JP,
...) exist only as that composition.  Instead of reimplementing the
composition, we build the pinned Ruby 4.1.0 release tarball (the same
archive fetch_sources.py pins by SHA-256, kept in .sources/.cache/)
and exhaustively probe each encoding: encode every Unicode scalar
value, decode by breadth-first extension of incomplete prefixes
(pattern enumeration for GB18030 / UTF-8-structured encodings).

Output: .sources/ruby-probed/<stem>.json per encoding, consumed by
parse_all.parse_ruby_probed().  The build tree lives in
.sources/ruby-build/ (git-ignored, like all of .sources/).

Coverage: Encoding.list in Ruby 4.1.0 has 103 encodings.  81 are
probed; 22 are excluded in ruby_probe.rb with reasons (algorithmic /
stateful duplicates of the std:* models, dummy encodings, and
Emacs-Mule / EUC-TW / MacJapanese / Windows-1258 / GB1988 /
macCentEuro / macThai, which have no Unicode transcoder in Ruby).  Building Ruby takes several minutes and a C compiler.

Usage:
  python3 scripts/fetch_sources.py   # pins + caches the tarball
  python3 scripts/probe_ruby.py      # build + probe all targets
  python3 scripts/probe_ruby.py --only Big5-UAO,CP951
  python3 scripts/probe_ruby.py --skip-build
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
CACHE_TARBALL = SOURCES / ".cache" / "ruby-4.1.0.tar.gz"
# Must match the pin in fetch_sources.py / sources.lock.json.
TARBALL_SHA256 = "26d71377347b7d8c608b562684ebdcd052737586da1b0891c4766ec65a6be2d3"
BUILD_DIR = SOURCES / "ruby-build"
SRC_DIR = BUILD_DIR / "ruby-4.1.0"
INSTALL_DIR = BUILD_DIR / "install"
OUT_DIR = SOURCES / "ruby-probed"
PROBER_RB = ROOT / "scripts" / "ruby_probe.rb"


def build() -> Path:
    """Build pinned Ruby; return the ruby binary path."""
    if not CACHE_TARBALL.is_file():
        raise SystemExit(
            f"{CACHE_TARBALL} not found; run scripts/fetch_sources.py first")
    digest = hashlib.sha256(CACHE_TARBALL.read_bytes()).hexdigest()
    if digest != TARBALL_SHA256:
        raise SystemExit(
            f"ruby tarball SHA-256 mismatch: {digest} != {TARBALL_SHA256}")
    BUILD_DIR.mkdir(parents=True, exist_ok=True)
    # Compiler temporaries can exceed a small /tmp; keep them in-tree.
    tmp = BUILD_DIR / "tmp"
    tmp.mkdir(exist_ok=True)
    env = {**os.environ, "TMPDIR": str(tmp)}
    if not SRC_DIR.is_dir():
        with tarfile.open(CACHE_TARBALL) as tf:
            tf.extractall(BUILD_DIR, filter="data")
    ruby = INSTALL_DIR / "bin" / "ruby"
    if not ruby.is_file():
        if not (SRC_DIR / "Makefile").is_file():
            subprocess.run(
                ["./configure", f"--prefix={INSTALL_DIR}",
                 "--disable-install-doc", "--disable-yjit",
                 "--disable-zjit", "--without-gmp",
                 "--with-out-ext=openssl,readline,dbm,gdbm,tk"],
                cwd=SRC_DIR, env=env, check=True,
                stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
        subprocess.run(["make", "-j4"], cwd=SRC_DIR, env=env, check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
        subprocess.run(["make", "install"], cwd=SRC_DIR, env=env,
                       check=True, stdout=subprocess.DEVNULL,
                       stderr=subprocess.STDOUT)
    return ruby


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--only",
                    help="comma-separated Ruby encoding names to probe")
    ap.add_argument("--skip-build", action="store_true",
                    help="reuse existing build tree")
    args = ap.parse_args()

    ruby = INSTALL_DIR / "bin" / "ruby" if args.skip_build else build()
    if not ruby.is_file():
        raise SystemExit(f"{ruby} not found; run without --skip-build")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    cmd = [str(ruby), str(PROBER_RB), str(OUT_DIR)]
    if args.only:
        cmd += [s.strip() for s in args.only.split(",") if s.strip()]
    subprocess.run(cmd, check=True)
    print(f"Wrote tables to {OUT_DIR.relative_to(ROOT)}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())

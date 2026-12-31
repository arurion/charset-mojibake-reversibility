#!/usr/bin/env python3
"""
Generate mapping tables for OpenJDK's charset repertoire by probing
the pinned Temurin JDK in both directions (scripts/openjdk_probe.java).

Why probing: OpenJDK charset tables are generated Java sources
(sun.nio.cs / sun.nio.cs.ext) composed with algorithmic converters
(EBCDIC mixed SBCS/DBCS SO/SI state, ISCII91 script switching,
Big5-HKSCS supplementary planes, GB18030 ranges, ...).  Instead of
reimplementing that composition, we extract the pinned Temurin
25.0.5.1+2 JDK tarball (the same archive fetch_sources.py pins by
SHA-256, kept in .sources/.cache/) and exhaustively probe each
charset: encode every Unicode scalar value, decode by breadth-first
extension of incomplete prefixes (pattern enumeration for GB18030).

Output: .sources/openjdk-probed/<stem>.json per charset, consumed by
parse_all.parse_openjdk_probed().  The extracted JDK lives in
.sources/openjdk-build/ (git-ignored, like all of .sources/).

Coverage: Charset.availableCharsets() in Temurin 25.0.5.1+2 has 173
charsets.  152 are probed; 21 are excluded in openjdk_probe.java with
reasons (algorithmic UTF/CESU-8, stateful ISO-2022, detector).

The pinned tarball is the Linux x64 build; on other platforms pass
--java with a java binary of the same OpenJDK version (charset
tables do not depend on the platform build).

Usage:
  python3 scripts/fetch_sources.py   # pins + caches the tarball
  python3 scripts/probe_openjdk.py   # extract + probe all targets
  python3 scripts/probe_openjdk.py --only x-IBM1364,x-ISCII91
  python3 scripts/probe_openjdk.py --skip-extract
  python3 scripts/probe_openjdk.py --java /path/to/java
"""

import argparse
import hashlib
import subprocess
import sys
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / ".sources"
CACHE_TARBALL = (SOURCES / ".cache"
                 / "OpenJDK25U-jdk_x64_linux_hotspot_25.0.5.1_2.tar.gz")
# Must match the pin in fetch_sources.py / sources.lock.json.
TARBALL_SHA256 = ("760f91b22c3efc9bd1b64ff950598231be82928cc807e30691a0"
                  "e7a2995a62c0")
BUILD_DIR = SOURCES / "openjdk-build"
JDK_DIR = BUILD_DIR / "jdk-25.0.5.1+2"
OUT_DIR = SOURCES / "openjdk-probed"
PROBER_JAVA = ROOT / "scripts" / "openjdk_probe.java"


def extract() -> Path:
    """Extract pinned JDK tarball; return the java binary path."""
    if not CACHE_TARBALL.is_file():
        raise SystemExit(
            f"{CACHE_TARBALL} not found; run scripts/fetch_sources.py first")
    digest = hashlib.sha256(CACHE_TARBALL.read_bytes()).hexdigest()
    if digest != TARBALL_SHA256:
        raise SystemExit(
            f"JDK tarball SHA-256 mismatch: {digest} != {TARBALL_SHA256}")
    java = JDK_DIR / "bin" / "java"
    if not java.is_file():
        BUILD_DIR.mkdir(parents=True, exist_ok=True)
        with tarfile.open(CACHE_TARBALL) as tf:
            tf.extractall(BUILD_DIR, filter="data")
    return java


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--only",
                    help="comma-separated charset names to probe")
    ap.add_argument("--skip-extract", action="store_true",
                    help="reuse existing extracted JDK")
    ap.add_argument("--java",
                    help="java binary of the same OpenJDK version "
                         "(default: extract the pinned Linux x64 JDK)")
    args = ap.parse_args()

    if args.java:
        java = Path(args.java)
    elif args.skip_extract:
        java = JDK_DIR / "bin" / "java"
    else:
        java = extract()
    if not java.is_file():
        raise SystemExit(f"{java} not found; run without --skip-extract")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    cmd = [str(java), str(PROBER_JAVA), str(OUT_DIR)]
    if args.only:
        cmd += [s.strip() for s in args.only.split(",") if s.strip()]
    subprocess.run(cmd, check=True)
    print(f"Wrote tables to {OUT_DIR.relative_to(ROOT)}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Tests for Emacs / MariaDB / MySQL / PostgreSQL charset parsers.

Run: python3 scripts/test_emacs_db.py  (needs .sources/ fetched)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import parse_all as P

# Skip cleanly when pinned sources have not been fetched (.sources/ absent).
_REQUIRED_SOURCES = ['emacs', 'mariadb', 'mysql', 'postgresql']
_missing = [d for d in _REQUIRED_SOURCES if not (P.SOURCES / d).exists()]
if _missing:
    print(f"SKIP: test_emacs_db.py: .sources/ missing {_missing} (run scripts/fetch_sources.py)")
    sys.exit(0)


def by_id(specs):
    return {s["id"]: {m[0]: (m[1], m[2]) for m in s["mappings"]}
            for s in specs}


def main():
    emacs = P.parse_emacs_charsets()
    maria = P.parse_mariadb_charsets()
    mysql = P.parse_mysql_charsets()
    pg = P.parse_postgresql_encodings()
    assert len(emacs) == 140, len(emacs)   # 130 .map + 10 mule-conf extras
    assert len(maria) == 33, len(maria)    # 25 SBCS + 8 MBCS
    assert len(mysql) == 34, len(mysql)    # MariaDB set + gb18030
    assert len(pg) == 39, len(pg)          # 38 pg_enc - SQL_ASCII/UTF8/
    #                                        MULE_INTERNAL + LATIN1
    e, ma, my, g = by_id(emacs), by_id(maria), by_id(mysql), by_id(pg)

    # Emacs MULE-internal charsets
    assert e["emacs:MULE-tibetan"][(0x21, 0x30)] == ((0x0F00,), 0)
    assert e["emacs:MULE-sisheng"][(0x21,)] == ((0x0101,), 0)
    assert e["emacs:MULE-ethiopic"][(0x21, 0x21)] == ((0x1200,), 0)
    assert "emacs:GB180304" not in e  # excluded 4-byte range part
    assert e["emacs:katakana-jisx0201"][(0x21,)] == ((0xFF61,), 0)
    assert e["emacs:mule-unicode-2500-33ff"][(0x20, 0x20)] == ((0x2500,), 0)

    # MariaDB/MySQL semantics: latin1 is CP1252-like, dec8 has holes,
    # swe7 replaces ASCII punctuation, ascii is 7-bit only.
    for d in (ma, my):
        prefix = "mariadb" if d is ma else "mysql"
        assert d[f"{prefix}:latin1"][(0x80,)] == ((0x20AC,), 0)
        assert (0xA4,) not in d[f"{prefix}:dec8"]
        assert d[f"{prefix}:swe7"][(0x5B,)] == ((0x00C4,), 0)
        assert len(d[f"{prefix}:ascii"]) == 128
        assert d[f"{prefix}:sjis"][(0x82, 0xA0)] == ((0x3042,), 0)
        assert d[f"{prefix}:ujis"][(0x8E, 0xB6)] == ((0xFF76,), 0)
    # MySQL gb18030: no single-byte 0x80, 4-byte range starts U+0080,
    # gap ranges (replacement '?') are omitted.
    assert (0x80,) not in my["mysql:gb18030"]
    assert my["mysql:gb18030"][(0x81, 0x30, 0x81, 0x30)] == ((0x0080,), 0)
    assert len(my["mysql:gb18030"]) == 1112064

    # PostgreSQL: ASCII pass-through, WIN1258, combined characters,
    # algorithmic GB18030 4-byte ranges.
    assert g["postgresql:LATIN2"][(0x41,)] == ((0x41,), 0)
    assert g["postgresql:WIN1258"][(0x80,)] == ((0x20AC,), 0)
    assert g["postgresql:EUC_JIS_2004"][(0xA4, 0xF7)] == \
        ((0x304B, 0x309A), 0)
    assert g["postgresql:GB18030"][(0x81, 0x30, 0x81, 0x30)] == \
        ((0x0080,), 0)
    assert len(g["postgresql:GB18030"]) == 1112064
    assert "postgresql:MULE_INTERNAL" not in g
    assert "postgresql:SQL_ASCII" not in g

    ids = [s["id"] for s in emacs + maria + mysql + pg]
    assert len(ids) == len(set(ids)) == 246
    print("test_emacs_db: all assertions passed "
          f"(emacs={len(emacs)} mariadb={len(maria)} "
          f"mysql={len(mysql)} postgresql={len(pg)})")


if __name__ == "__main__":
    main()

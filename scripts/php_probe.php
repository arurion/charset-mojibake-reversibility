<?php
// Probe every table-like PHP mbstring encoding in both directions and
// write .sources/php-probed/<stem>.json (consumed by
// parse_all.parse_php_probed).  Run via scripts/probe_php.py, which
// builds the pinned PHP release first.
//
// Method (mirrors scripts/probe_libiconv.py):
//   encode: every Unicode scalar value via mb_convert_encoding with
//           mb_substitute_character("none"), so unmappable code
//           points yield the empty string.
//   decode: all 1/2-byte sequences that are a single valid character
//           in the encoding, plus pattern-enumerated longer words
//           (EUC SS3, EUC-TW SS2 planes, GB18030 four-byte ranges,
//           UTF-8-Mobile UTF-8 sequences).  Encoder-emitted words
//           are also decoded as a whole.
// Flags follow the UCM convention used across this project:
//   |0 word decodes to the code points and re-encodes to the same word
//   |3 word decodes but re-encodes differently (decode-only)
//   |1 encoder emits the word for a code point it does not decode to
//
// Excluded encodings are listed in $EXCLUDE with reasons: transfer
// encodings (BASE64 etc.) are not character tables, algorithmic and
// stateful encodings duplicate the std:* models (ISO-2022-JP-MS /
// JIS-ms and ISO-2022-JP-MOBILE#KDDI have no std model yet and are
// left out rather than approximated).

$out = $argv[1] ?? null;
if ($out === null) { fwrite(STDERR, "usage: php_probe.php OUTDIR [encoding...]\n"); exit(1); }
@mkdir($out, 0777, true);
$only = array_slice($argv, 2);

$EXCLUDE = [
    "BASE64" => "transfer encoding, not a character table",
    "UUENCODE" => "transfer encoding, not a character table",
    "HTML-ENTITIES" => "escape syntax, not a character table",
    "Quoted-Printable" => "transfer encoding, not a character table",
    "7bit" => "transfer encoding, not a character table",
    "8bit" => "pass-through, not a character table",
    "UCS-4" => "algorithmic, std model",
    "UCS-4BE" => "algorithmic, std model",
    "UCS-4LE" => "algorithmic, std model",
    "UCS-2" => "algorithmic, std model",
    "UCS-2BE" => "algorithmic, std model",
    "UCS-2LE" => "algorithmic, std model",
    "UTF-32" => "algorithmic, std model",
    "UTF-32BE" => "algorithmic, std model",
    "UTF-32LE" => "algorithmic, std model",
    "UTF-16" => "algorithmic, std model",
    "UTF-16BE" => "algorithmic, std model",
    "UTF-16LE" => "algorithmic, std model",
    "UTF-8" => "algorithmic, std:utf-8 model",
    "UTF-7" => "stateful, std:utf-7 model",
    "UTF7-IMAP" => "stateful, std:utf-7-imap model",
    "JIS" => "stateful, std:iso-2022-jp model",
    "ISO-2022-JP" => "stateful, std:iso-2022-jp model",
    "ISO-2022-JP-MS" => "stateful, no std model yet",
    "ISO-2022-JP-2004" => "stateful, std:iso-2022-jp-2004 model",
    "ISO-2022-JP-MOBILE#KDDI" => "stateful, no std model yet",
    "ISO-2022-KR" => "stateful, std:iso-2022-kr model",
    "HZ" => "stateful, std:hz-gb-2312 model",
    "CP50220" => "stateful, std:cp50220 model",
    "CP50221" => "stateful, std:cp50221 model",
    "CP50222" => "stateful, std:cp50222 model",
];

mb_substitute_character("none");
ini_set("memory_limit", "-1");

function encode_map(string $enc): array {
    $map = [];
    for ($cp = 0; $cp <= 0x10FFFF; $cp++) {
        if ($cp >= 0xD800 && $cp <= 0xDFFF) continue;
        $b = mb_convert_encoding(mb_chr($cp, "UTF-8"), $enc, "UTF-8");
        if ($b !== "" && $b !== false) $map[$cp] = $b;
    }
    return $map;
}

function try_decode(string $enc, string $word): ?array {
    if (!mb_check_encoding($word, $enc)) return null;
    $u = mb_convert_encoding($word, "UTF-8", $enc);
    if ($u === "" || $u === false) return null;
    $cps = [];
    foreach (mb_str_split($u, 1, "UTF-8") as $ch) $cps[] = mb_ord($ch, "UTF-8");
    return $cps;
}

function decode_map(string $enc, array $enc_map): array {
    // Candidate words: all 1/2-byte sequences, plus pattern-enumerated
    // longer words for the encodings that have them.  (Breadth-first
    // extension does not work in PHP: mb_strlen counts an invalid
    // sequence as one character, so invalid prefixes never prune.)
    $map = [];
    $probe = function (string $w) use ($enc, &$map) {
        if (mb_strlen($w, $enc) !== 1) return;
        $r = try_decode($enc, $w);
        if ($r !== null) $map["\x00" . $w] = $r;
    };
    for ($i = 0; $i < 65536; $i++) $probe(chr($i >> 8) . chr($i & 0xFF));
    for ($b = 0; $b < 256; $b++) $probe(chr($b));
    if (in_array($enc, ["EUC-JP", "eucJP-win", "EUC-JP-2004", "CP51932"], true)) {
        // SS3 + JIS X 0212 / 0213 plane 2
        for ($b2 = 0xA1; $b2 <= 0xFE; $b2++)
        for ($b3 = 0xA1; $b3 <= 0xFE; $b3++)
            $probe("\x8F" . chr($b2) . chr($b3));
    } elseif ($enc === "EUC-TW") {
        // SS2 + CNS 11643 plane byte + two trail bytes
        for ($plane = 0xA1; $plane <= 0xBF; $plane++)
        for ($b3 = 0xA1; $b3 <= 0xFE; $b3++)
        for ($b4 = 0xA1; $b4 <= 0xFE; $b4++)
            $probe("\x8E" . chr($plane) . chr($b3) . chr($b4));
    } elseif ($enc === "GB18030" || $enc === "GB18030-2022") {
        for ($b1 = 0x81; $b1 <= 0xFE; $b1++)
        for ($b2 = 0x30; $b2 <= 0x39; $b2++)
        for ($b3 = 0x81; $b3 <= 0xFE; $b3++)
        for ($b4 = 0x30; $b4 <= 0x39; $b4++)
            $probe(chr($b1) . chr($b2) . chr($b3) . chr($b4));
    } elseif (str_starts_with($enc, "UTF-8-Mobile")) {
        // Words are UTF-8 byte sequences; enumerate utf8(cp) for all cp.
        for ($cp = 0x80; $cp <= 0x10FFFF; $cp++) {
            if ($cp >= 0xD800 && $cp <= 0xDFFF) continue;
            $probe(mb_chr($cp, "UTF-8"));
        }
    }
    foreach ($enc_map as $word) {
        if (strlen($word) > 2 && !isset($map["\x00" . $word])
            && !in_array($enc, ["EUC-JP", "eucJP-win", "EUC-JP-2004",
                "CP51932", "EUC-TW", "GB18030", "GB18030-2022"], true)
            && !str_starts_with($enc, "UTF-8-Mobile")) {
            fwrite(STDERR, "WARNING $enc: encode word " . bin2hex($word)
                . " longer than 2 bytes but no decode pattern\n");
        }
        if (!isset($map["\x00" . $word])) {
            $r = try_decode($enc, $word);
            if ($r !== null) $map["\x00" . $word] = $r;
        }
    }
    return $map;
}

$targets = array_values(array_diff(mb_list_encodings(), array_keys($EXCLUDE)));
if ($only) $targets = array_values(array_intersect($targets, $only));
foreach ($targets as $name) {
    $t0 = microtime(true);
    $em = encode_map($name);
    $dm = decode_map($name, $em);
    $mappings = [];
    foreach ($dm as $key => $cps) {
        $word = substr($key, 1);  // strip key prefix (see decode_map)
        $flag = (count($cps) === 1 && ($em[$cps[0]] ?? null) === $word) ? 0 : 3;
        $mappings[] = [bin2hex($word), $cps, $flag];
    }
    foreach ($em as $cp => $word) {
        if (($dm["\x00" . $word] ?? null) === [$cp]) continue;
        $mappings[] = [bin2hex($word), [$cp], 1];
    }
    usort($mappings, fn($a, $b) => [$a[0], $a[1], $a[2]] <=> [$b[0], $b[1], $b[2]]);
    $stem = preg_replace("/[^a-z0-9]+/", "_", strtolower($name));
    $lens = array_map(fn($m) => strlen($m[0]) / 2, $mappings);
    $data = [
        "stem" => $stem, "name" => $name,
        "php_version" => PHP_VERSION,
        "mb_cur_min" => min($lens), "mb_cur_max" => max($lens),
        "mappings" => $mappings,
    ];
    file_put_contents("$out/$stem.json", json_encode($data));
    fwrite(STDERR, sprintf("%s: encode=%d decode=%d mappings=%d (%.1fs)\n",
        $name, count($em), count($dm), count($mappings), microtime(true) - $t0));
}
fwrite(STDERR, "excluded: " . implode("; ",
    array_map(fn($k, $v) => "$k ($v)", array_keys($EXCLUDE), $EXCLUDE)) . "\n");

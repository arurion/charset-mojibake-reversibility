// Converter engine tests.  Run with: node --import tsx scripts/test_converter.mjs
// Uses synthetic tables plus, when present, a small exported sample in
// /tmp/conv-test (export_converter_data.py --limit 5 --out /tmp/conv-test).
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
import {
  buildConverterQuery,
  compileAux,
  compileTable,
  cpsToText,
  decodeCharset,
  decodeWithDriver,
  decodeWithTable,
  encodeCharset,
  encodeWithDriver,
  encodeWithTable,
  parseConverterQuery,
  runConversion,
  textToCps,
} from '../src/lib/converterEngine.ts';

const entry = (id, driver) => ({
  idx: 0, id, name: id, source: 'test', model_type: 'MBCS', kind: 'encoding',
  mb_cur_min: 1, mb_cur_max: 2, defined_count: 0, aliases: [id], driver,
});

// --- SBCS table: primary / decode-only / encode-only / multi-cp slot.
const sbcs = compileTable({
  v: 1, format: 'sbcs',
  slots: Array.from({ length: 256 }, (_, b) =>
    b === 0x41 ? 0x41 : b === 0x42 ? 0x41 : b === 0x43 ? [0x3042, 0x3044] : null),
  flags: Array.from({ length: 256 }, (_, b) =>
    b === 0x41 || b === 0x43 ? 0 : b === 0x42 ? 3 : null),
  e: [[0x44, 0x20ac]],
});
assert.deepEqual(encodeWithTable(textToCps('A€'), sbcs).bytes, [0x41, 0x44]);
assert.deepEqual(encodeWithTable([0x3042, 0x3044], sbcs).bytes, [0x43]);
assert.deepEqual(decodeWithTable([0x42, 0x43, 0xff], sbcs), {
  cps: [0x41, 0x3042, 0x3044, 0xfffd], errors: 1,
});
const unmapped = encodeWithTable(textToCps('A漢'), sbcs);
assert.deepEqual(unmapped.bytes, [0x41, 0x3f]);
assert.deepEqual(unmapped.unmapped, [0x6f22]);

// --- Words table: longest match, duplicate/decode-only not encoded.
const words = compileTable({
  v: 1, format: 'words', maxLen: 2,
  d: [
    [0x41, 1, 0x41, 0],
    [0x82a0, 2, 0x3042, 0],
    [0x82a1, 2, 0x3042, 4],
    [0x82a2, 2, 0x3044, 3],
  ],
  e: [[0x3046, 0x82a3, 2]],
});
assert.deepEqual(encodeWithTable(textToCps('Aあう'), words).bytes,
  [0x41, 0x82, 0xa0, 0x82, 0xa3]);
assert.deepEqual(decodeWithTable([0x82, 0xa1, 0x82, 0xa2, 0x82], words), {
  cps: [0x3042, 0x3044, 0xfffd], errors: 1,
});

// --- UTF drivers.
assert.deepEqual(encodeWithDriver('UTF-8', textToCps('あ😀'), null).bytes,
  [0xe3, 0x81, 0x82, 0xf0, 0x9f, 0x98, 0x80]);
assert.deepEqual(decodeWithDriver('UTF-8', [0xed, 0xa0, 0xbd], null).errors, 3);
assert.deepEqual(encodeWithDriver('CESU-8', [0x00, 0x1f600], null).bytes,
  [0x00, 0xed, 0xa0, 0xbd, 0xed, 0xb8, 0x80]);
assert.deepEqual(encodeWithDriver('MUTF-8', [0x00], null).bytes, [0xc0, 0x80]);
assert.deepEqual(decodeWithDriver('MUTF-8', [0x00], null), { cps: [0xfffd], errors: 1 });
assert.deepEqual(decodeWithDriver('CESU-8', [0xed, 0xa0, 0xbd, 0xed, 0xb8, 0x80], null).cps,
  [0x1f600]);
assert.deepEqual(encodeWithDriver('UTF-16LE', textToCps('A😀'), null).bytes,
  [0x41, 0x00, 0x3d, 0xd8, 0x00, 0xde]);
assert.deepEqual(decodeWithDriver('UTF-16BE', [0xd8, 0x00, 0x41], null),
  { cps: [0xd800, 0xfffd], errors: 1 });
assert.deepEqual(encodeWithDriver('UTF-32BE', [0x3042], null).bytes,
  [0x00, 0x00, 0x30, 0x42]);

// --- UTF-7 / UTF-7-IMAP roundtrip.
for (const driver of ['UTF-7', 'UTF-7-IMAP']) {
  const text = driver === 'UTF-7' ? 'Hello + 世界 ~' : 'Hello & 世界';
  const enc = encodeWithDriver(driver, textToCps(text), null);
  assert.equal(enc.unmapped.length, 0, driver);
  assert.equal(cpsToText(decodeWithDriver(driver, enc.bytes, null).cps), text, driver);
}

// --- Aux-dependent drivers, when the sample export exists.
const auxPath = '/tmp/conv-test/aux.json.gz';
if (existsSync(auxPath)) {
  const aux = compileAux(JSON.parse(gunzipSync(readFileSync(auxPath)).toString()));
  const roundtrip = (driver, text) => {
    const enc = encodeWithDriver(driver, textToCps(text), aux);
    assert.equal(enc.unmapped.length, 0, `${driver} unmapped: ${text}`);
    const dec = decodeWithDriver(driver, enc.bytes, aux);
    assert.equal(dec.errors, 0, `${driver} decode errors: ${text}`);
    return { enc, text: cpsToText(dec.cps) };
  };
  assert.equal(roundtrip('ISO-2022-JP', 'こんにちは世界 ¥‾').text, 'こんにちは世界 ¥‾');
  assert.deepEqual(
    encodeWithDriver('ISO-2022-JP', textToCps('あ'), aux).bytes,
    [0x1b, 0x24, 0x42, 0x24, 0x22, 0x1b, 0x28, 0x42],
  );
  assert.equal(roundtrip('ISO-2022-JP-1', 'あ¡').text, 'あ¡'); // JIS X 0212
  assert.equal(roundtrip('ISO-2022-JP-2', 'あ한中').text, 'あ한中');
  assert.equal(roundtrip('ISO-2022-JP-3', 'あ').text, 'あ');
  assert.equal(roundtrip('ISO-2022-JP-2004', 'あ').text, 'あ');
  assert.equal(roundtrip('ISO-2022-KR', '한글 ABC').text, '한글 ABC');
  assert.equal(roundtrip('ISO-2022-CN', '中文 ABC').text, '中文 ABC');
  assert.equal(roundtrip('HZ', '中文 ~ ABC').text, '中文 ~ ABC');
  assert.equal(roundtrip('CP50221', 'ｱｲｳ').text, 'ｱｲｳ');
  assert.equal(roundtrip('CP50222', 'ｱｲｳ').text, 'ｱｲｳ');
  // CP50220 halfwidth -> fullwidth is lossy by design.
  const cp50220 = roundtrip('CP50220', 'ｱ');
  assert.equal(cp50220.text, 'ア');
  // SS2 ISO-8859-1 in JP-2 decode: ESC . A ESC N !
  assert.deepEqual(
    decodeWithDriver('ISO-2022-JP-2', [0x1b, 0x2e, 0x41, 0x1b, 0x4e, 0x21], aux).cps,
    [0x00a1],
  );

  // --- Full 4-stage conversion: UTF-8 -> windows-1252-like SBCS (bijective).
  const latin1 = compileTable({
    v: 1, format: 'sbcs',
    slots: Array.from({ length: 256 }, (_, b) => b),
    flags: Array.from({ length: 256 }, () => 0),
    e: [],
  });
  const res = runConversion(
    '日本語テスト',
    { entry: entry('std:utf-8', 'UTF-8'), table: null },
    { entry: entry('test:latin1'), table: latin1 },
    aux,
  );
  assert.equal(res.bytesEqual, true);
  assert.equal(res.recoveredEqual, true);
  assert.ok(res.mojibakeCps.length > 0);
  const broken = runConversion(
    'café',
    { entry: entry('test:latin1'), table: latin1 },
    { entry: entry('std:utf-8', 'UTF-8'), table: null },
    aux,
  );
  assert.equal(broken.bytesEqual, false);
  assert.equal(broken.decodeErrors, 1);
  assert.equal(broken.recoveredEqual, false);
} else {
  console.log('skip aux driver tests: /tmp/conv-test/aux.json.gz not found');
}

// --- URL state roundtrip.
const q = buildConverterQuery({ text: 'あ い', aId: 'std:utf-8', bId: 'whatwg:big5' });
assert.deepEqual(parseConverterQuery(q), {
  text: 'あ い', aId: 'std:utf-8', bId: 'whatwg:big5',
});

console.log('test_converter: all assertions passed');

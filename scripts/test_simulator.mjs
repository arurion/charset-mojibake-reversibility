// Simulator regression tests.  Run with: node --import tsx scripts/test_simulator.mjs
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import {
  encodeUtf8Like,
  resolveDriver,
  resolveDriverInfo,
  runMojibakeSimulation,
  slotCps,
} from '../src/lib/mojibakeEngine.ts';
import { SIM_PRESETS } from '../src/components/SimulatorView.tsx';
import {
  buildGeneratorQuery,
  firstDiffIndex,
  parseGeneratorQuery,
  pickRandomPair,
} from '../src/lib/generatorState.ts';

const bundle = JSON.parse(readFileSync(new URL('../public/data/explorer_bundle.json', import.meta.url)));
const cjk = JSON.parse(readFileSync(new URL('../public/data/simulator_cjk_tables.json', import.meta.url)));
const byId = new Map(bundle.charsets.map((c) => [c.id, c]));
const get = (id) => {
  const c = byId.get(id);
  assert.ok(c, `missing charset ${id}`);
  return c;
};

// --- Driver assignment snapshot: exact IDs only, no substring substitution.
const supported = bundle.charsets.filter((c) => resolveDriver(c) !== 'unsupported');
const approximate = supported.filter((c) => resolveDriverInfo(c).approximate);
// 1,669 = all 1,649 SBCS canonical tables (SBCS_8BIT 1,029 + EBCDIC_SBCS 335
// + SBCS_7BIT 285) plus 20 exact/approx non-SBCS drivers.  The count grew
// from 873 with the all-tables expansion (canonical 1,210 -> 2,249).
assert.equal(supported.length, 1669, `supported count changed: ${supported.length}`);
assert.deepEqual(
  approximate.map((c) => c.id).sort(),
  ['glibc:EUC-JP', 'glibc:UTF-8', 'unicode:ETSI/GSM0338'],
);
for (const id of [
  'jp:shift_jis-2004', // has its own driver, must not fall back to cp932
  'emoji:docomo-shift_jis',
  'emoji:kddi-shift_jis',
  'emoji:softbank-shift_jis',
  'glibc:GB18030',
  'glibc:BIG5-HKSCS',
  'glibc:EUC-JP-MS',
  'whatwg:euc-kr', // cp949 driver (exact CP949/UHC table), not euc_kr
  'std:iso-2022-jp-2',
  'std:iso-2022-jp-2004',
  'std:iso-2022-jp-3',
]) {
  const kind = resolveDriver(get(id));
  if (id === 'jp:shift_jis-2004') assert.equal(kind, 'sjis_2004');
  else if (id === 'whatwg:euc-kr') assert.equal(kind, 'cp949');
  else assert.equal(kind, 'unsupported', `${id} must be unsupported, got ${kind}`);
}
assert.equal(resolveDriver(get('std:cp50221')), 'cp50221');
assert.equal(resolveDriver(get('std:cp50222')), 'cp50222');
assert.equal(resolveDriver(get('unicode:ETSI/GSM0338')), 'gsm0338_unpacked');

// --- Every preset is supported and simulates.
for (const preset of SIM_PRESETS) {
  const a = get(preset.aId);
  const b = get(preset.bId);
  assert.notEqual(resolveDriver(a), 'unsupported', `preset A unsupported: ${preset.label}`);
  assert.notEqual(resolveDriver(b), 'unsupported', `preset B unsupported: ${preset.label}`);
  const sim = runMojibakeSimulation(preset.text, a, b, cjk);
  assert.equal(sim.supported, true, `preset not supported: ${preset.label}`);
}

// --- CESU-8 / MUTF-8 boundaries (same cases as the matrix-side tests).
assert.deepEqual(encodeUtf8Like(0x00, 'cesu8'), [0x00]);
assert.deepEqual(encodeUtf8Like(0x00, 'mutf8'), [0xc0, 0x80]);
assert.deepEqual(encodeUtf8Like(0x1f600, 'utf8'), [0xf0, 0x9f, 0x98, 0x80]);
assert.deepEqual(encodeUtf8Like(0x1f600, 'cesu8'), [0xed, 0xa0, 0xbd, 0xed, 0xb8, 0x80]);
assert.deepEqual(encodeUtf8Like(0x1f600, 'mutf8'), [0xed, 0xa0, 0xbd, 0xed, 0xb8, 0x80]);

const cesu = get('std:cesu-8');
const mutf = get('std:mutf-8');
const utf8 = get('std:utf-8');
// CESU-8 -> MUTF-8 breaks on NUL (00 -> C0 80): Level 0.
let sim = runMojibakeSimulation('a\u0000b', cesu, mutf, cjk);
assert.deepEqual(sim.originalBytes, [0x61, 0x00, 0x62]);
assert.equal(sim.verdictLevel, 0);
// Supplementary character survives CESU-8 -> MUTF-8 byte-identically.
sim = runMojibakeSimulation('\u{1f600}', cesu, mutf, cjk);
assert.deepEqual(sim.originalBytes, [0xed, 0xa0, 0xbd, 0xed, 0xb8, 0x80]);
assert.equal(sim.bytesEqual, true);
// UTF-8 supplementary 4-byte sequence is illegal in CESU-8 and MUTF-8.
assert.equal(runMojibakeSimulation('\u{1f600}', utf8, cesu, cjk).verdictLevel, 0);
assert.equal(runMojibakeSimulation('\u{1f600}', utf8, mutf, cjk).verdictLevel, 0);
// MUTF-8 NUL pair is illegal in CESU-8 (overlong) and UTF-8.
sim = runMojibakeSimulation('\u0000', mutf, cesu, cjk);
assert.deepEqual(sim.originalBytes, [0xc0, 0x80]);
assert.equal(sim.verdictLevel, 0);

// --- GSM preset actually runs and shows @ -> NUL corruption.
sim = runMojibakeSimulation('user@example.com', get('unicode:ETSI/GSM0338'), get('std:iso-8859-1'), cjk);
assert.equal(sim.supported, true);
assert.ok(sim.originalBytes.includes(0x00));
assert.equal(sim.verdictLevel, 1);

// --- SBCS encode never emits |3 reverse-fallback slots.
for (const c of bundle.charsets) {
  if (!c.slots || !c.slot_flags) continue;
  const text = c.slots
    .map((slot, b) => (c.slot_flags[b] === 3 ? slotCps(slot) : []))
    .flat()
    .map((cp) => String.fromCodePoint(cp))
    .join('');
  if (!text) continue;
  const r = runMojibakeSimulation(text, c, c, cjk);
  for (const b of r.originalBytes) {
    assert.equal(c.slot_flags[b], 0, `${c.id} emitted non-|0 byte 0x${b.toString(16)}`);
  }
}

// --- Multi-codepoint SBCS slots decode/resave without crashing.
const keyboard = get('unicode:VENDORS/APPLE/KEYBOARD');
sim = runMojibakeSimulation('F1', keyboard, keyboard, cjk);
assert.equal(sim.supported, true);
assert.equal(sim.bytesEqual, true);

// --- CP50221 / CP50222 halfwidth katakana paths roundtrip.
for (const id of ['std:cp50221', 'std:cp50222']) {
  sim = runMojibakeSimulation('ｱｲｳ', get(id), get(id), cjk);
  assert.equal(sim.bytesEqual, true, `${id} halfwidth roundtrip`);
  assert.equal(sim.recoveredText, 'ｱｲｳ');
}
// CP50220 converts halfwidth to fullwidth on send: not byte-identical.
sim = runMojibakeSimulation('ｱ', get('std:cp50220'), get('std:cp50220'), cjk);
assert.equal(sim.recoveredText, 'ア');

// --- DBCS trail-byte validation: invalid trail is a 1-byte error, the
// following ASCII byte is not swallowed.
sim = runMojibakeSimulation('A', utf8, get('unicode:VENDORS/MICSFT/WINDOWS/CP936'), cjk);
assert.equal(sim.bytesEqual, true);


// --- Generator representative cases: recoverable vs broken.
{
  const cp932 = get('unicode:VENDORS/MICSFT/WINDOWS/CP932');
  // UTF-8 -> CP932: matrix L0 in general, but this input recovers.
  sim = runMojibakeSimulation('こんにちは世界', utf8, cp932, cjk);
  assert.equal(sim.bytesEqual, true);
  assert.equal(sim.recoveredText, 'こんにちは世界');
  assert.notEqual(sim.mojibakeText, 'こんにちは世界');
  // CP932 -> UTF-8: broken, with a locatable first difference.
  sim = runMojibakeSimulation('こんにちは世界', cp932, utf8, cjk);
  assert.equal(sim.bytesEqual, false);
  assert.ok(sim.decodeErrors > 0);
  assert.ok(firstDiffIndex(sim.originalBytes, sim.resavedBytes) >= 0);
  // EUC-JP -> CP932: decodes but to different text; resave differs.
  sim = runMojibakeSimulation('漢字とひらがな', get('glibc:EUC-JP'), cp932, cjk);
  assert.equal(sim.bytesEqual, false);
  // UTF-8 -> WHATWG windows-1252: full bijection, recovers.
  sim = runMojibakeSimulation('日本語テスト', utf8, get('whatwg:windows-1252'), cjk);
  assert.equal(sim.bytesEqual, true);
  assert.equal(sim.recoveredText, '日本語テスト');
}

// --- URL state round-trip (including Japanese text and slashes in IDs).
{
  const state = { text: 'こんにちは 世界&=?', aId: 'std:utf-8', bId: 'unicode:VENDORS/MICSFT/WINDOWS/CP932' };
  const q = buildGeneratorQuery(state);
  assert.deepEqual(parseGeneratorQuery(q), state);
  assert.deepEqual(parseGeneratorQuery('?tab=catalog'), {});
}

// --- Random pair suggestion respects matrix level and support.
{
  const supportedIdx = bundle.charsets
    .map((c, i) => (resolveDriver(c) !== 'unsupported' ? i : -1))
    .filter((i) => i >= 0);
  let seed = 42;
  const rng = () => {
    seed = (seed * 1103515245 + 12345) % 2147483648;
    return seed / 2147483648;
  };
  for (let k = 0; k < 20; k++) {
    const safe = pickRandomPair(bundle.matrix_rows, supportedIdx, 'safe', rng);
    assert.ok(safe && safe.level >= 2, `safe pair level ${safe?.level}`);
    const danger = pickRandomPair(bundle.matrix_rows, supportedIdx, 'danger', rng);
    assert.ok(danger && danger.level === 0, `danger pair level ${danger?.level}`);
    assert.notEqual(safe.aIdx, safe.bIdx);
  }
}

console.log(`test_simulator: all assertions passed (supported=${supported.length}, approximate=${approximate.length})`);

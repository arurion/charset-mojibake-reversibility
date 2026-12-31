import assert from 'node:assert';
import fs from 'node:fs';
import {
  MAJOR_CODES, GENERATOR_DEFAULT, GENERATOR_PRESETS, familyOf, entryMatches, pickCategorizedPair,
  scoreRestoration, parseGeneratorPageQuery, buildGeneratorPageQuery,
} from '../src/lib/generatorCategories.ts';
import { resolveGeneratorLang } from '../src/lib/generatorState.ts';

const index = JSON.parse(fs.readFileSync(new URL('../docs/converter/index.json', import.meta.url), 'utf8'));
const entries = index.entries;
const byId = new Map(entries.map((e) => [e.id, e]));

// major codes + presets exist as canonical ids
for (const m of MAJOR_CODES) assert.ok(byId.has(m.id), `major missing: ${m.id}`);
for (const p of GENERATOR_PRESETS) {
  assert.ok(byId.has(p.aId), `preset A missing: ${p.aId}`);
  assert.ok(byId.has(p.bId), `preset B missing: ${p.bId}`);
}
assert.ok(MAJOR_CODES.length >= 25);

// initial state: UTF-8 misread as CP932 (Shift_JIS family), both major codes
assert.equal(GENERATOR_DEFAULT.aId, 'std:utf-8');
assert.equal(GENERATOR_DEFAULT.bId, 'unicode:VENDORS/MICSFT/WINDOWS/CP932');
assert.ok(byId.has(GENERATOR_DEFAULT.aId) && byId.has(GENERATOR_DEFAULT.bId));
assert.ok(MAJOR_CODES.some((m) => m.id === GENERATOR_DEFAULT.aId));
assert.ok(MAJOR_CODES.some((m) => m.id === GENERATOR_DEFAULT.bId));
assert.ok(GENERATOR_DEFAULT.text.length > 0);

// family classification spot checks
assert.equal(familyOf(byId.get('unicode:VENDORS/MICSFT/WINDOWS/CP932')), 'japanese');
assert.equal(familyOf(byId.get('whatwg:gbk')), 'cjk');
assert.equal(familyOf(byId.get('whatwg:koi8-r')), 'cyrillic');
assert.equal(familyOf(byId.get('std:utf-8')), 'unicode');
assert.equal(familyOf(byId.get('openjdk:ibm037')), 'mainframe');
const game = entries.find((e) => e.kind === 'game-font-table');
assert.equal(familyOf(game), 'game');

// category filters
const jp = entries.filter((e) => entryMatches(e, { level: null, kind: 'all', model: 'all', family: 'japanese' }));
assert.ok(jp.length > 20 && jp.every((e) => familyOf(e) === 'japanese'));
const sbcs = entries.filter((e) => entryMatches(e, { level: null, kind: 'all', model: 'SBCS', family: 'all' }));
assert.ok(sbcs.every((e) => e.model_type.startsWith('SBCS')));
const games = entries.filter((e) => entryMatches(e, { level: null, kind: 'game-font-table', model: 'all', family: 'all' }));
assert.equal(games.length, 11);

// categorized random pair respects level + filter (synthetic matrix)
const rows = entries.map((a) => entries.map((b) => String((a.idx + b.idx) % 4)).join(''));
let seed = 42; const rng = () => { seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648; };
for (const level of [0, 1, 2, 3, 4]) {
  const picked = pickCategorizedPair(entries, rows, { level, kind: 'all', model: 'all', family: 'japanese' }, rng);
  assert.ok(picked, `level ${level} pair`);
  assert.equal(familyOf(picked.a), 'japanese');
  assert.equal(familyOf(picked.b), 'japanese');
  if (level === 4) assert.ok(picked.level >= 2); else assert.equal(picked.level, level);
}
assert.equal(pickCategorizedPair(entries, rows, { level: null, kind: 'game-font-table', model: 'UTF', family: 'all' }, rng), null);

// restoration scoring: clean > errors > replacement
const clean = scoreRestoration({ unmappedB: 0, decodeErrorsA: 0, recoveredCps: [0x3053, 0x3093], inputLen: 2 });
const err = scoreRestoration({ unmappedB: 1, decodeErrorsA: 1, recoveredCps: [0x3053, 0xfffd], inputLen: 2 });
assert.ok(clean > err);
assert.ok(scoreRestoration({ unmappedB: 0, decodeErrorsA: 0, recoveredCps: [], inputLen: 0 }) < clean);

// URL round-trip
const state = { text: 'こんにちは & 世界', aId: 'std:utf-8', bId: 'whatwg:gbk', mode: 'restore', lang: 'en' };
const q = buildGeneratorPageQuery(state);
assert.ok(q.startsWith('?tab=generator'));
assert.deepEqual(parseGeneratorPageQuery(q), state);
assert.deepEqual(parseGeneratorPageQuery('?tab=generator&mode=bogus&lang=xx'), {});

// language resolution: URL wins, then browser preference (ja-JP / JA count as ja)
assert.equal(resolveGeneratorLang('en', ['ja-JP']), 'en');
assert.equal(resolveGeneratorLang('ja', ['en-US']), 'ja');
assert.equal(resolveGeneratorLang(undefined, ['ja-JP', 'en']), 'ja');
assert.equal(resolveGeneratorLang(undefined, ['JA']), 'ja');
assert.equal(resolveGeneratorLang(undefined, ['en-US', 'ja']), 'en');
assert.equal(resolveGeneratorLang(undefined, ['fr-FR', 'ja']), 'ja');
assert.equal(resolveGeneratorLang(undefined, ['fr-FR']), 'en');
assert.equal(resolveGeneratorLang(undefined, []), 'ja');

console.log('test_generator: all assertions passed');

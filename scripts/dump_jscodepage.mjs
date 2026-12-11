import fs from 'fs';
import path from 'path';
import vm from 'vm';

const bitsDir = path.resolve('.sources/js-codepage/bits');
const files = fs.readdirSync(bitsDir).filter(f => f.endsWith('.js')).sort();

const result = {};
for (const file of files) {
  const code = fs.readFileSync(path.join(bitsDir, file), 'utf8');
  const sandbox = { cptable: {} };
  try {
    vm.runInNewContext(code, sandbox);
    for (const [cpId, table] of Object.entries(sandbox.cptable)) {
      if (!table || !table.dec) continue;
      // table.dec can be array of 256 strings (SBCS) or object/array of arrays (DBCS)
      const dec = table.dec;
      if (Array.isArray(dec) && dec.length === 256 && typeof dec[0] === 'string') {
        const slots = dec.map(ch => (ch && ch.charCodeAt(0) !== 0xFFFD ? ch.codePointAt(0) : null));
        // Also check enc for roundtrip vs |3 reverse fallback
        const enc = table.enc || {};
        const rt = slots.map((cp, b) => (cp !== null && enc[String.fromCodePoint(cp)] === b));
        result[cpId] = { type: 'SBCS', slots, roundtrip: rt, file };
      } else {
        // DBCS / sparse array: dec[codeVal] is a 1-char string (or surrogate pair length 2)
        const mappings = [];
        const enc = table.enc || {};
        for (const key of Object.keys(dec)) {
          const codeVal = Number(key);
          if (!Number.isInteger(codeVal) || codeVal < 0) continue;
          const ch = dec[key];
          if (typeof ch === 'string' && ch.length > 0 && ch.length <= 2) {
            const cp = ch.codePointAt(0);
            if (cp === 0xFFFD) continue;
            const isRt = enc[ch] === codeVal;
            mappings.push([codeVal, cp, isRt]);
          } else if (Array.isArray(ch)) {
            for (let i = 0; i < ch.length; i++) {
              const s = ch[i];
              if (!s || typeof s !== 'string') continue;
              const cp = s.codePointAt(0);
              if (cp === 0xFFFD) continue;
              const fullVal = codeVal === 0 ? i : (codeVal << 8) | i;
              const isRt = enc[s] === fullVal;
              mappings.push([fullVal, cp, isRt]);
            }
          }
        }
        result[cpId] = { type: 'DBCS', count: mappings.length, mappings, file };
      }
    }
  } catch (err) {
    console.error(`Failed ${file}:`, err.message);
  }
}

fs.writeFileSync('.sources/js-codepage-dump.json', JSON.stringify(result));
console.log(`Dumped ${Object.keys(result).length} js-codepage tables.`);

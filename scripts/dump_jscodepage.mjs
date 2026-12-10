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
        // DBCS: dec is sparse array/object keyed by lead byte (0 or high byte) -> string of 256 chars
        const mappings = [];
        const enc = table.enc || {};
        for (const leadKey of Object.keys(dec)) {
          const lead = Number(leadKey);
          const row = dec[leadKey];
          if (typeof row === 'string') {
            for (let i = 0; i < row.length; i++) {
              const ch = row[i];
              if (!ch) continue;
              const cp = ch.codePointAt(0);
              if (cp === 0xFFFD) continue;
              const codeVal = lead === 0 ? i : (lead << 8) | i;
              const isRt = enc[ch] === codeVal;
              mappings.push([codeVal, cp, isRt]);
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

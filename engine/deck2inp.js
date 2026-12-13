// deck2inp.js APP_SRC DECKS_DIR OUT_DIR - write each EXTRAN III deck as a SWMM 5 model with the
// workbench's own writer (app/src/deck2inp.js), for a reference run in EPA SWMM 5.2.4.
const fs = require('fs'), path = require('path');
const [src, dir, out] = process.argv.slice(2);
const m = require(path.resolve(src, 'deck2inp.js'));
const f = m.extranToSwmm || globalThis.extranToSwmm;
fs.mkdirSync(out, { recursive: true });
let n = 0, bad = 0;
for (const file of fs.readdirSync(dir).sort()) {
  if (!/\.dat$/i.test(file)) continue;
  let r; try { r = f(fs.readFileSync(path.join(dir, file), 'latin1')); } catch (e) { bad++; console.log('fail', file, String(e).slice(0, 80)); continue; }
  if (!r || !r.ok) { bad++; console.log('not ok', file); continue; }
  fs.writeFileSync(path.join(out, file.replace(/\.dat$/i, '.inp')), r.inp); n++;
}
console.log('written', n, 'failed', bad);

// translate4.js APP_SRC SAMPLES4_DIR OUT_DIR - write each SWMM 4 EXTRAN deck of the workbench's
// sample set as EXTRAN III cards, using the workbench's own translator (app/src/swmm4.js).
const fs = require('fs'), path = require('path');
const [src, dir, out] = process.argv.slice(2);
const { swmm4ToExtran } = require(path.resolve(src, 'swmm4.js'));
fs.mkdirSync(out, { recursive: true });
let n = 0, bad = 0;
for (const f of fs.readdirSync(dir).sort()) {
  if (!/\.DAT$/i.test(f)) continue;
  const r = swmm4ToExtran(fs.readFileSync(path.join(dir, f), 'latin1'));
  if (!r.ok || !r.deck) { bad++; continue; }
  fs.writeFileSync(path.join(out, f.replace(/\.DAT$/i, '.dat')), r.deck); n++;
}
console.log('translated', n, 'failed', bad);

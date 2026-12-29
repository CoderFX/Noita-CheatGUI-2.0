// Unpacks Noita's data/data.wak into a folder, so the other tools can read
// the game's own files (data/entities/..., data/ui_gfx/...).
//
//   node tools/unpack_wak.js "<Noita>/data/data.wak" <out folder>
//
// WAK layout: a 16-byte header (four int32; the 2nd is the file count),
// then per file: int32 offset, int32 size, int32 path length, path bytes.
const fs = require('fs'), path = require('path');
const [wak, out] = process.argv.slice(2);
if (!wak || !out) { console.error('usage: node unpack_wak.js <data.wak> <out folder>'); process.exit(1); }
const b = fs.readFileSync(wak);
const count = b.readInt32LE(4);
let at = 16, n = 0;
for (let i = 0; i < count; i++) {
  const off = b.readInt32LE(at), size = b.readInt32LE(at + 4), len = b.readInt32LE(at + 8);
  const name = b.toString('utf8', at + 12, at + 12 + len);
  at += 12 + len;
  const dest = path.join(out, ...name.split('/'));
  fs.mkdirSync(path.dirname(dest), {recursive: true});
  fs.writeFileSync(dest, b.subarray(off, off + size));
  n++;
}
console.log('unpacked', n, 'of', count, 'files into', out);

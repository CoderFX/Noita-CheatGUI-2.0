// Writes data/hax/creatures.lua (the summon creatures page): every creature
// in the game's Progress list, one file each. A creature counts when its
// file's base name has an icon in data/ui_gfx/animal_icons and its root
// <Entity> has an "$animal_..." name. The top-level file wins over one in a
// folder, and both over the copies in illusions/, easter/ and
// ending_placeholder/; files with illusion_disappear (they vanish when hit)
// are never used. boss = the root entity is tagged "boss".
//
//   node tools/gen_creatures.js <unpacked data.wak> <Noita folder> data/hax/creatures.lua
const fs = require('fs'), path = require('path');
const [WAK, NOITA, OUT] = process.argv.slice(2);
if (!WAK || !NOITA || !OUT) { console.error('usage: node gen_creatures.js <unpacked data.wak> <Noita folder> <out file>'); process.exit(1); }
const tr = {};
for (const l of fs.readFileSync(path.join(NOITA, 'data/translations/common.csv'), 'utf8').split(/\r?\n/)) {
  const i = l.indexOf(','); tr[l.slice(0, i)] = l.slice(i + 1).split(',')[0];
}
function walk(d, o = []) {
  for (const e of fs.readdirSync(d, {withFileTypes: true})) {
    const p = d + '/' + e.name;
    if (e.isDirectory()) walk(p, o); else if (p.endsWith('.xml')) o.push(p);
  }
  return o;
}
const icons = new Set(fs.readdirSync(path.join(WAK, 'data/ui_gfx/animal_icons')).filter(f => f.endsWith('.png')).map(f => f.slice(0, -4)));
const SKIP = /^(illusions|easter|ending_placeholder)\//;
const best = {};
for (const full of walk(path.join(WAK, 'data/entities/animals').replace(/\\/g, '/'))) {
  const rel = full.slice(full.indexOf('data/entities/animals/') + 'data/entities/animals/'.length);
  const base = path.basename(rel, '.xml');
  if (!icons.has(base)) continue;
  const x = fs.readFileSync(full, 'utf8').replace(/\s+/g, ' ');
  if (x.includes('illusion_disappear')) continue;
  const root = /<Entity\b[^>]*>/.exec(x);
  if (!root) continue;
  const name = /\bname="\$(animal_[a-z0-9_]+)"/.exec(root[0]);
  if (!name || !tr[name[1]]) continue;
  const tags = (/\btags="([^"]*)"/.exec(root[0]) || [, ''])[1].split(',');
  const e = {path: 'data/entities/animals/' + rel, name: '$' + name[1], id: base, boss: tags.includes('boss')};
  e.rank = SKIP.test(rel) ? 2 : rel.includes('/') ? 1 : 0;
  const old = best[base];
  if (!old || e.rank < old.rank) best[base] = e;
}
const list = Object.values(best).sort((a, b) => a.id < b.id ? -1 : 1);
const today = new Date().toISOString().slice(0, 10);
let s = '-- Generated on ' + today + ' from the game\'s own files: every creature in\n' +
  '-- the game\'s Progress list (it has an icon in data/ui_gfx/animal_icons),\n' +
  '-- one file each, for cheatgui\'s "summon creatures" menu. boss = the\n' +
  '-- game tags it a boss. name is the game\'s text key for its name.\n' +
  'CREATURES = {\n';
for (const e of list) s += `  {path = "${e.path}", name = "${e.name}", id = "${e.id}"${e.boss ? ', boss = true' : ''}},\n`;
s += '}\n';
if (/[^\x00-\x7f]/.test(s)) throw new Error('not ascii');
fs.writeFileSync(OUT, s.replace(/\n/g, '\r\n'));
console.log('creatures', list.length, 'bosses', list.filter(e => e.boss).map(e => e.id + '=' + tr[e.name.slice(1)]).join(', '));
console.log('icons without a creature file:', [...icons].filter(i => !best[i]).join(', '));

// Writes data/hax/spawnables.lua (the items page) from the game's own files:
// every xml under data/entities/items, with its name: the wand's own name
// (AbilityComponent ui_name), else the item's (ItemComponent item_name),
// following <Base> files; an empty or internal one (default_gun) falls back
// to the next, and with none at all the readable file name is used
// ("wand_valtikka.xml" -> "Wand valtikka").
//
//   node tools/gen_items.js <unpacked data.wak> <Noita folder> data/hax/spawnables.lua
//   node tools/gen_items.js <unpacked data.wak> <Noita folder> print
//
// "print" lists every item and the name the menu will show, without
// writing anything.
const fs = require('fs'), path = require('path');
const [WAK_DIR, NOITA, OUT] = process.argv.slice(2);
if (!WAK_DIR || !NOITA || !OUT) { console.error('usage: node gen_items.js <unpacked data.wak> <Noita folder> <out file | print>'); process.exit(1); }
const WAK = WAK_DIR.replace(/\\/g, '/').replace(/\/?$/, '/');
const csvText = fs.readFileSync(path.join(NOITA, 'data/translations/common.csv'), 'utf8');
function parse(t){const rows=[];let r=[],f='',q=false;for(let i=0;i<t.length;i++){const c=t[i];if(q){if(c=='"'){if(t[i+1]=='"'){f+='"';i++}else q=false}else f+=c}else if(c=='"')q=true;else if(c==','){r.push(f);f=''}else if(c=='\n'){r.push(f.replace(/\r$/,''));rows.push(r);r=[];f=''}else f+=c}return rows}
const en = {}; for (const r of parse(csvText)) en[r[0]] = r[1];
function walk(d, out) { for (const n of fs.readdirSync(WAK + d).sort()) { const p = d + '/' + n; if (fs.statSync(WAK + p).isDirectory()) walk(p, out); else if (n.toLowerCase().endsWith('.xml')) out.push(p); } return out; }
// a name that is no use in a list: empty, an internal id (default_gun) or
// a text with a $0 for the material (potions say "$0 potion")
const useless = s => !s || (!s.startsWith('$') && /^[a-z0-9_]+$/.test(s)) || (s.startsWith('$') && (!(s.slice(1) in en) || /\$\d/.test(en[s.slice(1)])));
// the first good value of comp's attr in the file, else in its <Base> files
function attrOf(p, comp, attr, depth = 0) {
  if (depth > 4 || !fs.existsSync(WAK + p)) return '';
  const x = fs.readFileSync(WAK + p, 'utf8').replace(/<!--[\s\S]*?-->/g, '');
  const tag = (x.match(new RegExp('<' + comp + '[^>]*>')) || [''])[0];
  const v = (tag.match(new RegExp('\\s' + attr + '="([^"]*)"')) || [])[1] || '';
  // "Rapid bolt wand" is only the wand template's name (the game names
  // those wands when it makes them)
  if (!useless(v) && v !== 'Rapid bolt wand') return v;
  for (const m of x.matchAll(/<Base\s+file="([^"]+)"/g)) { const n = attrOf(m[1], comp, attr, depth + 1); if (n) return n; }
  return '';
}
// "wand_level_01_better.xml" -> "Wand level 01 better"
const readable = f => { const t = f.replace(/\.xml$/i, "").replace(/_/g, " "); return t[0].toUpperCase() + t.slice(1); };
const files = walk('data/entities/items', []);
const list = files.map(p => {
  const name = attrOf(p, 'AbilityComponent', 'ui_name') || attrOf(p, 'ItemComponent', 'item_name') || readable(path.basename(p));
  return {path: p, name, xml: path.basename(p)};
});
const shown = i => i.name.startsWith('$') ? (en[i.name.slice(1)] || '') : i.name;
if (OUT === 'print') { for (const i of list) console.log(i.path.replace('data/entities/items/', '').padEnd(48), '|', i.name.padEnd(34), '|', shown(i) || '(file name)'); }
else {
  const today = new Date().toISOString().slice(0, 10);
  const lines = ['-- Made on ' + today + ' from the game\'s own files (gen_items.js, the way', '-- gen_spawnlist.py did it, which this replaces): every item file in', '-- data/entities/items. name is the name the game shows for it in your', '-- hand, else its item name, from its <Base> files too (a text key like', '-- "$item_heart", or the name itself); cheatgui shows the file name when', '-- there is none. Regenerate it after a game update. MANUALLY ADD special', '-- items to \'special_spawnables.lua\'!', 'spawn_list = {'];
  for (const i of list) { if (/['\\]/.test(i.name + i.path)) throw new Error('quote in ' + i.path); lines.push(`  {path='${i.path}', name='${i.name}', xml='${i.xml}'},`); }
  lines.push('}');
  fs.writeFileSync(OUT, lines.join('\n') + '\n');
  console.log(list.length, 'items written; no name:', list.filter(i => !i.name).map(i => i.xml).join(', '));
}

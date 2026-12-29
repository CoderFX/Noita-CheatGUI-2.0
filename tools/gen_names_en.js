// Writes data/hax/names_en.lua: the English name for every creature name in
// creatures.lua, and for the items the game leaves in Finnish. The game's
// English text keeps these Finnish, so the English names come from the
// Noita wiki: its Enemies table (name = the Finnish name, alias = the
// English one), matched on the game's own Finnish text in common.csv and
// title-cased; the items are listed below, as the wiki's item pages name
// them. Run gen_creatures.js first.
//
//   node tools/gen_names_en.js <Noita folder> data/hax/creatures.lua data/hax/names_en.lua [enemies.json]
//
// Without enemies.json it is fetched (Node 18 or newer) from
// https://noita.wiki.gg/api.php?action=cargoquery&tables=Enemies&fields=_pageName,name,alias&limit=500&format=json
// If the wiki refuses scripts, open that link in a browser, save the page
// as enemies.json and pass it.
const fs = require('fs'), path = require('path');
const [NOITA, CREATURES, OUT, JSON_FILE] = process.argv.slice(2);
if (!NOITA || !CREATURES || !OUT) { console.error('usage: node gen_names_en.js <Noita folder> <creatures.lua> <out file> [enemies.json]'); process.exit(1); }
const URL = 'https://noita.wiki.gg/api.php?action=cargoquery&tables=Enemies&fields=_pageName,name,alias&limit=500&format=json';
function parse(t){const rows=[];let r=[],f='',q=false;for(let i=0;i<t.length;i++){const c=t[i];if(q){if(c=='"'){if(t[i+1]=='"'){f+='"';i++}else q=false}else f+=c}else if(c=='"')q=true;else if(c==','){r.push(f);f=''}else if(c=='\n'){r.push(f.replace(/\r$/,''));rows.push(r);r=[];f=''}else f+=c}return rows}
// items with Finnish names, as the wiki's item pages name them in English
// (Kammi, Sadekivi, Saha, Kaljapullo and the kanteles have none there):
// text key, English name, the Finnish name the game must have for it
const ITEMS=[['item_brimstone','Brimstone','Kiuaskivi'],['item_evil_eye','Evil Eye','Paha Silm\u00e4'],['item_moon','Moon','Kuu'],
 ['item_musicstone','Music Stone','Kuulokivi'],['item_kakka','Poop Stone','Kakkakikkare'],['item_stonestone','Earth Stone','Tannerkivi'],
 ['item_sunseed','Sunseed','Auringonsiemen'],['item_seed_c','Sun Stone','Aurinkokivi'],['item_thunderstone','Thunderstone','Ukkoskivi'],
 ['item_wandstone','Wand Core','Sauvan Ydin'],['item_waterstone','Water Stone','Vuoksikivi'],['item_ocarina','Ocarina','Huilu']];
async function main() {
  const cre = fs.readFileSync(CREATURES, 'utf8');
  const fi = {}; for (const r of parse(fs.readFileSync(path.join(NOITA, 'data/translations/common.csv'), 'utf8'))) fi[r[0]] = r[1];
  const text = JSON_FILE ? fs.readFileSync(JSON_FILE, 'utf8') : await (await fetch(URL)).text();
  const wiki = JSON.parse(text).cargoquery.map(x => x.title);
  const byName = {}; for (const w of wiki) byName[w.name.trim().toLowerCase()] = w.alias.trim();
  const small = new Set(['of', 'the', 'a', 'an']);
  const title = s => s.split(' ').map((w, i) => (i > 0 && small.has(w.toLowerCase())) ? w.toLowerCase() : w.split('-').map(p => p && p[0].toUpperCase() + p.slice(1)).join('-')).join(' ');
  const keys = []; const seen = new Set();
  for (const m of cre.matchAll(/name = "\$([^"]+)"/g)) { if (!seen.has(m[1])) { seen.add(m[1]); keys.push(m[1]); } }
  const today = new Date().toISOString().slice(0, 10);
  const lines = ['-- Made on ' + today + ' from the Noita wiki (noita.wiki.gg): English names', '-- for the names the game leaves in Finnish, in English too, by the game\'s', '-- text key for the name. cheatgui shows them with Names: English, on the', '-- summon creatures and items pages. One not here keeps its Finnish name.', 'NAMES_EN = {', '  -- every creature in creatures.lua (the wiki\'s Enemies table)'];
  const changed = [];
  for (const k of keys) {
    const a = byName[(fi[k] || '').trim().toLowerCase()];
    if (!a) throw new Error('the wiki has no English name for ' + k + ' (' + fi[k] + ')');
    const t = title(a);
    if (t !== a) changed.push(a + ' -> ' + t);
    if (/[^\x20-\x7e]|"|\\/.test(t)) throw new Error('bad name ' + t);
    lines.push(`  ${k} = "${t}",`);
  }
  lines.push('  -- items (the wiki\'s item pages)');
  for (const [k, e, f] of ITEMS) { if (fi[k] !== f) throw new Error(k + ' is ' + fi[k] + ' in the game, not ' + f); lines.push(`  ${k} = "${e}",`); }
  lines.push('}');
  fs.writeFileSync(OUT, lines.join('\r\n') + '\r\n');
  console.log(keys.length, 'creature names and', ITEMS.length, 'items written; title-cased:');
  console.log(changed.join('\n'));
}
main().catch(e => { console.error(e.message); process.exit(1); });

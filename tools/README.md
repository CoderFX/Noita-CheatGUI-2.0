# Tools: rebuilding the lists after a game update

Three of cheatgui's lists are made from the game's own files instead of
being typed in by hand. When a Noita update adds or removes items or
creatures, run these scripts to rebuild them. You need
[Node.js](https://nodejs.org/) 18 or newer. Nothing else has to be
installed.

| List | File | Script |
|---|---|---|
| Items page | `data/hax/spawnables.lua` | `gen_items.js` |
| Summon creatures page | `data/hax/creatures.lua` | `gen_creatures.js` |
| English names (Names: English) | `data/hax/names_en.lua` | `gen_names_en.js` |

Run them from the mod folder (`Noita/mods/cheatgui`). In the examples,
`NOITA` is your Noita folder, for example
`C:/Program Files (x86)/Steam/steamapps/common/Noita`.

```sh
# 1. Unpack the game's data.wak once per game update (about 15,000 files)
node tools/unpack_wak.js "$NOITA/data/data.wak" ../noita_data

# 2. The items page
node tools/gen_items.js ../noita_data "$NOITA" data/hax/spawnables.lua

# 3. The summon creatures page, then the English names that go with it
node tools/gen_creatures.js ../noita_data "$NOITA" data/hax/creatures.lua
node tools/gen_names_en.js "$NOITA" data/hax/creatures.lua data/hax/names_en.lua
```

- `gen_items.js ... print` lists every item and the name the menu will
  show, without writing anything.
- `gen_names_en.js` downloads the Noita wiki's list of enemies. If the
  wiki refuses the script, open the link at the top of `gen_names_en.js`
  in your browser and save the page as `enemies.json`. Then pass the file
  as the last argument.
- If the wiki has no English name for a creature, `gen_names_en.js` stops
  and names it. The same happens if an item's Finnish name in the game no
  longer matches the list in the script. Fix the wiki or the script, then
  run it again.

Items the game has as special cases (the ones in
`data/hax/special_spawnables.lua`) are kept by hand and are not touched.

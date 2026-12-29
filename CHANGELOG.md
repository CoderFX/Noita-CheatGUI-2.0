# Changelog

## 2.1.0 (2026-12-29)

### Wand recipes

- Saved wands have a `[rename]` button, next to `[delete]`. Click it,
  type the new name, then press Enter or click `[save]`. Letters need
  no Shift; hold Shift for a capital. `[cancel]`, or leaving the page,
  keeps the old name.
- A name can be up to 32 characters. `;` and `,` become spaces and a
  `#` at the start is left out, so the line in
  `wand_recipes_saved.txt` still reads as a wand.
- While you type a name, your controls are blocked, even with "Menu
  blocks your controls" off, so the letters do not move you.
- Renaming needs keyboard access, as typing a filter does. Without it,
  you can still rename a wand in the file by hand.
- Saving, renaming or deleting a wand now writes every other line of
  `wand_recipes_saved.txt` back as it was read. Before, each line was
  written again from what the page understood of it, so fields added by
  hand were lost and numbers such as `2.50` became `2.5`.
- `[delete]` sits a little further left when `[rename]` is there, so
  `[Really delete?]` grows to the right and never covers `[rename]`.
- If the file cannot be written, cheatgui now says so. Before, a write
  that failed after the file was opened still counted as saved.

### Typing

- The number pad Enter key works like Enter, also in the number fields.
- Backspace takes off a whole letter, also a letter of several bytes
  (such as one you put in a name by hand).

### For modders

- `hack_type(current_str, no_shift, caps)` in `superhackykb.lua` has a
  third argument. With `caps` and `no_shift`, a letter typed while
  Shift is held is a capital. cheatgui passes the `caps` field of its
  typing target, which only the rename box sets.

## 2.0.0 (2026-12-29)

The first release of CheatGUI 2.0. It continues probable-basilisk's
cheatgui from its last version, 1.5.0 (commit `225c0c7`, 2021-09-04),
and was made with the Steam version of Noita of December 2026. Everything
below is new or changed since 1.5.0.

### Main menu

- The main menu has three columns: menus on the left, one-click buttons
  in the middle and toggles on the right. Hover a button to see what it
  does.
- Clearer menu names: "flasks & pouches", "fungal shifts", "info bar"
  (was "widgets") and "gui grid (for modders)", which is now last.
- While the menu is open, keys and mouse no longer control your
  character. Typing a filter no longer walks, opens the inventory, kicks
  or fires. The "Menu blocks your controls" toggle (on by default) turns
  this off. If you save and quit with the menu open, your controls come
  back on the next load.
- "Alphabetize" and "Show localized names" start on Yes.
- `[spell refresh]` is now called `[refill spell uses]`.
- `[spawn 13 orbs]` (was `[spawn orbs]`) needs a second click within 3
  seconds, because picked-up orbs count in your Progress. It no longer
  tries an orb 12, which the game does not have.

### Toggles

Each one stays on after save and continue.

- **Invincible.** It also keeps polymorph away: you have the game's own
  polymorph immunity for as long as it is on. Every frame it also takes
  off any polymorph on you, drunk or landed: Polymorphine, Chaotic and
  Unstable Polymorphine, and Cessation. Immunity you got from the game
  (Stinky meat) stays when you turn the toggle off.
- **Infinite levitation**, **Infinite wand mana** and **No recharge or
  cast delay**.
- **Enemies ignore you** (tourist mode). It shows what the game really
  has set, so it is right after loading a save (the old button could be
  wrong).
- **Travel speed** (the row under the toggles): click 1 to 10. You walk,
  levitate and jump sideways that many times as fast, and 1 is the game's
  own speed. Falling stays as it is, so the world can load in time. Perks
  that make you faster still count on top. The speed stays after save and
  continue, never adds up on itself, and a new run starts at 1.

### Teleport

- **Orbs**: the 11 Orbs of True Knowledge of the main world. `[x]` in
  front means you have that orb in this run.
- **Bosses**: 13 bosses, with notes such as what makes a boss appear.
  Names show in Finnish and English, and four buttons sort the list A-Z
  or Z-A by either name.
- **Fungal shift spots**: caves where the trippy fungus grows.
- Every teleport is a **safe teleport** except
  `[Teleport exact, no wall check]`. It waits until the world there has
  loaded, then checks that you are not inside rock, sand or liquid and not
  above liquid. If the spot is not safe, it moves you to the nearest safe
  spot within 240 pixels and says so. If there is none, you go back to
  where you were.
- The positions are for a normal run, not New Game+.

### Progress marks

- Orbs, bosses, spells and perks end in (+) or (-), taken from your
  Progress: (+) means you found that orb, spell or perk, or killed that
  boss, in some run. The marks update about once a second.
- The spells and perks pages have "Show: All / Not found (-) / Found (+)"
  at the top right. Alphabetize sorts by the name, not by the mark.

### Fungal shifts (redone)

- A table of all 20 fungal shifts of this run, worked out with the game's
  own shift script, so it matches this world's seed. It has a column for
  holding nothing and a column for holding a flask or pouch, such as
  "X -> Lava" or "Water +2 -> X". Hold a flask and the column shows the
  exact result for it.
- The table marks done shifts (+) and the ones still to come (-), and the
  next shift is the yellow row. "+2" means two more materials change too;
  hover the cell to see them all.
- `[Do shift #N now]` makes the next shift happen at once. It runs the
  game's own shift, so the result is the yellow row. It skips the 5-minute
  wait but not the limit of 20 shifts.
- **Shift as if holding:** pick a flask or pouch from your inventory, or
  Nothing, and the shift uses it without you taking it in your hand.
- The page also shows the shift count, when the next shift can happen,
  `[Reset shift timer]` and a link to the fungal spots.
- The convert-by-hand cheat (FROM, TO, `[Convert now]`) has its own page:
  `[Convert any material ->]`.

### Perks

- **next perks** (new, under "perks") shows the perks of the next 7 Holy
  Mountains, worked out with the game's own perk list for this seed. Perks
  already made and lying near you are listed separately.
  `[Show what rerolls give]` lists the next 5 rerolls and what each costs.
  Hover a perk to see what it does and how it stacks.
- You can plan the perks you mean to take (one per mountain), and the
  mountains after it are worked out from that plan. Gamble shows the 2
  perks it gives. Extra Perk makes later mountains one perk bigger. A
  stackable perk taken as often as it allows, or one ruled out (such as
  Explosion Immunity after Exploding Corpses), does not come again.
  Planning changes nothing in the game.
- The perks page has Progress marks, the Show filter and stars. A click
  says "Gave you the perk Fire Immunity."

### Wand recipes (new, under "wand builder")

- One click makes a whole wand: its stats, its look and every spell in its
  own slot, with full mana and all spell uses. Hover a wand to see its
  stats and all its spells.
- The page has 4 example wands and "Fun ones", such as the game's own
  Experimental Wand ("It's a wand, ok?"). That wand is made from the
  game's own file, and its always cast fires machine gun bullets every
  frame.
- `[Save the wand in your hand]` adds the wand you hold to "Saved in the
  game". Saved wands go into `mods/cheatgui/wand_recipes_saved.txt` and
  are there in every run. `[delete]` takes one out (click it twice).
- The built-in recipes are in `data/hax/wand_recipes.lua`.

### Summon creatures (new, under "items")

- Every creature in the game's Progress list, 182 of them, with the
  bosses marked (boss). Click one to make it in open space beside you.
- How many: 1, 3, 5 or 10 a click. **As friends** gives them the game's
  charm, for good, so they fight for you. `[Remove summoned]` takes away
  the ones you made that are near you, without loot.
- Bosses may act oddly away from their own arena.

### Stars

- Every list page has stars: summon creatures, spells, items, perks,
  always cast, and flasks & pouches. Click the star in front of a name to
  star it or take the star away, and click the name to make the thing, as
  before.
- **Starred only: Yes / No** lists only the starred ones. On the spells
  and perks pages it works together with Show, so you can list, say, the
  starred spells you have not found yet.
- Stars are kept in `mods/cheatgui/<page>_starred.txt` (one per line), so
  they stay for every run. A file is read again each time its page opens,
  so you can edit it by hand. The always cast page shares
  `spells_starred.txt` with the spells page.

### Names

- **Names: Finnish / English** on the summon creatures and items pages.
  It is one switch, so change it on either page and both follow. The game
  shows its creatures' Finnish names in English too. English shows what
  the Noita wiki calls them, such as Master of Wounding for
  Haavoittajamestari and Hound for Hurtta. It also covers the items the
  game leaves in Finnish: Brimstone for Kiuaskivi, Thunderstone for
  Ukkoskivi, Wand Core for Sauvan Ydin, and so on. The names are in
  `data/hax/names_en.lua`.
- Things that share a name show their id after it, such as
  "Hurtta (zombie)", "Potion (potion_beer)" and "Water (water_static)".
- The flasks & pouches page shows the game's own name for every material
  (85 used to show as `[id]`). With Alphabetize on, the "-- Liquids --"
  headings are left out. The Container switch moved to the right, under
  Quantity mult.
- The bosses page uses the same English names as the summon page
  (Three-Eye, Dragon, Forgotten, Goalkeepers and Sieve).
- Clicks say what was made, by the name the list shows: "Spawned
  Brimstone.", "Spawned a pouch of Water.", "Summoned Master of Wounding."

### Items

- The items list was remade from the current game's files. It has 236
  items, with the 11 it lacked (the Golden statue, the Utility box,
  potion_beer, potion_milk...) and without the 17 the game no longer has.
  Every item has a name: the one the game shows, else its file name.
- An item the game no longer has is reported instead of failing quietly.

### For modders

- `tools/` has scripts that rebuild the items, creatures and English
  names lists from the game's own files after a game update (see
  `tools/README.md`). `tools/gen_items.js` replaces `gen_spawnlist.py`.
- `wand_recipes_saved.txt`, `*_starred.txt` and `token.json` are your own
  data and are in `.gitignore`.
- `gun_builder.lua` now returns the wand it made.
- `utils.lua` has `localize_material`, which gives the name the game
  shows for a material.

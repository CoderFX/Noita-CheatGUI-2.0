![Screenshot of the original cheat menu in Noita](/screenshot.jpg?raw=true)

*The original cheatgui's menu. In 2.0 the main menu has three columns.*

# Noita CheatGUI 2.0

An in-game cheat and dev menu for [Noita](https://noitagame.com/). It
lets you spawn spells, perks, wands, flasks, items and creatures, set
health and gold, teleport, build wands, and see and run fungal shifts.

CheatGUI 2.0 continues
[probable-basilisk's cheatgui](https://github.com/probable-basilisk/cheatgui),
which has not been updated since 2021. It adds new pages, makes the old
ones easier to use and brings the lists up to date with the current game.
It was made with the Steam version of Noita of December 2026.

The [wiki](https://github.com/CoderFX/Noita-CheatGUI-2.0/wiki) has a
guide to every page of the menu.

If you only want to see the alchemy recipes, there is
[a separate mod for that](https://github.com/probable-basilisk/alchemyrecipes).

## What's new in 2.0

- **Summon creatures**: all 182 creatures of the Progress list, bosses
  too, one or more a click, as enemies or as friends.
- **Wand recipes**: make a whole wand (stats, look and spells) in one
  click, and save the wand in your hand for later runs. Saved wands can
  be renamed.
- **Next perks**: the perks of the next 7 Holy Mountains and of your next
  rerolls for this seed, with a planner for the perks you mean to take.
- **Fungal shifts**: all 20 shifts of this run in a table, and a button
  that does the next one now.
- **Teleport**: orbs, bosses and fungal shift spots, with a safe teleport
  that never puts you in rock or liquid.
- **Toggles**: Invincible (also stops polymorph), infinite levitation,
  infinite wand mana, no recharge or cast delay, enemies ignore you, and
  travel speed 1 to 10. They stay on after save and continue.
- **Stars** on every list, with "Starred only", kept between runs.
- **Progress marks** (+) and (-) on orbs, bosses, spells and perks, with
  a "Not found" filter.
- **English names** for the creatures and items the game leaves in
  Finnish.
- **Up-to-date lists**: 236 items from the current game, every material
  with its real name, and scripts in [`tools/`](tools/README.md) to
  rebuild the lists after a game update.
- The menu no longer moves your character while you type in it.

See [CHANGELOG.md](CHANGELOG.md) for every change.

## Installation

The mod folder **must be named `cheatgui`**: this README should end up as
`Noita/mods/cheatgui/README.md`.

### Download (easiest)

1. Download `cheatgui_2.1.0.zip` from the
   [latest release](https://github.com/CoderFX/Noita-CheatGUI-2.0/releases/latest).
2. Extract it into your `Noita/mods/` folder. You get
   `Noita/mods/cheatgui/`.

The release zip already has `bin/pollnet.dll`, which the web console
needs.

### (or) Clone with Git

```sh
cd "{your Noita folder}/mods"
git clone https://github.com/CoderFX/Noita-CheatGUI-2.0.git cheatgui
```

Then get `pollnet.dll`, which is not in the repository. Take
`bin/pollnet.dll` from the release zip (or from the original cheatgui's
[1.3.0 release zip](https://github.com/probable-basilisk/cheatgui/releases/download/v1.3.0/cheatgui_v1_3_0_beta.zip))
and copy it to `Noita/mods/cheatgui/bin/pollnet.dll`.

### Turn it on in Noita

1. In Noita's main menu, open **Mods**.
2. Set **Unsafe mods** to allowed (at the top of the Mods menu) and
   confirm the warning.
3. Enable **CheatGUI 2.0** and click **Restart with enabled mods
   active**.

Noita then says the mod "has requested extra privileges". That is
expected: cheatgui needs unsafe access to read the keyboard (so you can
hold Shift and type to filter lists) and to run the web console.

## Using it

- In a run, a small `[+]` button shows on the screen. Click it to open
  the menu and `[-]` to hide it again.
- Click a section, then hold Shift and type to filter long lists.
- Hover a button to see what it does.
- `[open console]` starts a Lua console in your web browser. It only
  accepts connections from your own PC, protected by a token.
- Close the menu before you turn the mod off. If you save and quit with
  the menu open, cheatgui gives your controls back on the next load, but
  it cannot do that while it is turned off.

### Your own files

cheatgui keeps these in `Noita/mods/cheatgui`. They are not part of the
download, so updating the mod leaves them alone. Back them up with the
mod if you want to keep them.

| File | What is in it |
|---|---|
| `wand_recipes_saved.txt` | Wands saved with `[Save the wand in your hand]` |
| `*_starred.txt` | Your stars, one file per page |
| `token.json` | The web console's login token, made when you first open the console |

The stars files can be edited by hand. Each one is read again when its
page opens.

## For modders

- The mod puts its files in the global `data/hax/` path rather than the
  mod's own path, so that other mods can load them too.
- Built-in wand recipes are in `data/hax/wand_recipes.lua`, and English
  names in `data/hax/names_en.lua`.
- After a game update, rebuild the items, creatures and names lists with
  the scripts in [`tools/`](tools/README.md).

## Credits

- The original cheatgui and pollnet are by
  [probable-basilisk](https://github.com/probable-basilisk).
- The English creature and item names come from the
  [Noita wiki](https://noita.wiki.gg/).

MIT License, see [LICENSE](LICENSE).

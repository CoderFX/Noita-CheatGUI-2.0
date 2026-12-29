-- Wand recipes for cheatgui's "wand recipes" page (added 2026-12-23).
-- Example wands: 4 wands from a real run (2026-12-21), with their exact
-- stats, look and spells, each spell in its own slot (slot 1 first, "" = empty).
-- Times are in frames (60 a second). Wands saved in the game with the
-- page's button go to mods/cheatgui/wand_recipes_saved.txt instead. A
-- recipe without a sprite gets the look the game gives such a wand.
WAND_RECIPES = {
  title = "Example wands:",
  {
    name = "Wand 1",
    mana = 2500, recharge = 2500, slots = 30, cast = 1,
    reload = 15, delay = 14, shuffle = false, spread = 0, speed = 1,
    sprite = {file = "data/items_gfx/wands/wand_0832.png", x = 1, y = 5, tip_x = 20, tip_y = 0},
    always = {},
    spells = {
      "MANA_REDUCE", "MANA_REDUCE", "MANA_REDUCE", "MANA_REDUCE",
      "RECHARGE", "RECHARGE", "LIGHT_SHOT", "BURST_4",
      "HOMING_ROTATE", "HEAVY_SHOT", "ACCELERATING_SHOT", "ACCELERATING_SHOT",
      "DAMAGE", "DAMAGE", "CURSE_WITHER_PROJECTILE", "CURSE",
      "RUBBER_BALL", "RUBBER_BALL", "RUBBER_BALL", "CHAINSAW",
    },
  },
  {
    name = "Wand 2",
    mana = 2500, recharge = 2500, slots = 30, cast = 1,
    reload = 15, delay = 14, shuffle = false, spread = 0, speed = 1,
    sprite = {file = "data/items_gfx/wands/wand_0832.png", x = 1, y = 5, tip_x = 20, tip_y = 0},
    always = {},
    spells = {
      "", "MANA_REDUCE", "MANA_REDUCE", "CHAINSAW",
      "BURST_2", "LONG_DISTANCE_CAST", "NOLLA", "TELEPORT_PROJECTILE_SHORT",
    },
  },
  {
    name = "Wand 3",
    mana = 2500, recharge = 2500, slots = 30, cast = 1,
    reload = 15, delay = 14, shuffle = false, spread = 0, speed = 1,
    sprite = {file = "data/items_gfx/wands/wand_0832.png", x = 1, y = 5, tip_x = 20, tip_y = 0},
    always = {},
    spells = {
      "MANA_REDUCE", "MANA_REDUCE", "RECHARGE", "RECHARGE",
      "LIGHT_SHOT", "BURST_2", "LIGHT_BULLET_TRIGGER", "CHAINSAW",
    },
  },
  {
    name = "Wand 4",
    mana = 2500, recharge = 2500, slots = 30, cast = 1,
    reload = 15, delay = 14, shuffle = false, spread = 0, speed = 1,
    sprite = {file = "data/items_gfx/wands/wand_0832.png", x = 1, y = 5, tip_x = 20, tip_y = 0},
    always = {},
    spells = {
      "LARPA_CHAOS_2", "LINE_ARC", "BURST_2", "DELAYED_SPELL",
      "DAMAGE", "EXPLODING_DEER", "SWAPPER_PROJECTILE", "POWERDIGGER",
      "DIVIDE_2", "DIVIDE_10", "DIVIDE_4", "DIVIDE_3",
      "PHASING_ARC", "", "BURST_4", "GAMMA",
      "CHAINSAW", "BLACK_HOLE", "", "",
      "", "", "", "",
      "", "", "", "",
      "", "MATERIAL_CEMENT",
    },
  },
}

-- Fun ones: wands from the game itself. A recipe with "entity" is made
-- from that game file (its own look, name and script); its other fields
-- are what the game gives it, shown in the tooltip, and its spells (if
-- any) are put into it after.
FUN_WAND_RECIPES = {
  title = "Fun ones:",
  {
    name = "Experimental Wand",
    entity = "data/entities/items/wands/experimental/experimental_wand_3.xml",
    line = "the game's own: machine gun bullets every frame, its own look",
    note = "The game's own Experimental Wand (\"It's a wand, ok?\"), made from its file: its own look, 2 slots, cast delay and recharge 3 frames, mana charge 500, spread 10 degrees, projectiles twice as fast. Its always cast, shown as ??? (FUNKY_SPELL), fires machine gun bullets and takes 3 frames off the cast delay, so it fires every frame. The game picks its mana, 1200 to 1500.",
    mana = 1500, recharge = 500, slots = 2, cast = 1,
    reload = 3, delay = 3, shuffle = false, spread = 10, speed = 2,
    always = {"FUNKY_SPELL"},
    spells = {},
  },
}

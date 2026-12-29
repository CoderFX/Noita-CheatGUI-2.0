dofile_once("data/scripts/lib/coroutines.lua")
dofile_once("data/scripts/lib/utilities.lua")
dofile_once("data/scripts/perks/perk.lua")
dofile_once("data/scripts/gun/gun_actions.lua")
dofile_once("data/hax/materials.lua")
dofile_once("data/hax/alchemy.lua")
dofile_once("data/hax/spawnables.lua")
dofile_once("data/hax/special_spawnables.lua")
dofile_once("data/hax/fungal.lua")
dofile_once("data/hax/gun_builder.lua")
dofile_once("data/hax/superhackykb.lua")
dofile_once("data/hax/utils.lua")

local CHEATGUI_VERSION = "2.1.0"
local CHEATGUI_TITLE = "cheatgui " .. CHEATGUI_VERSION
local console_connected = false

if _keyboard_present then
  -- have FFI
  dofile_once("data/hax/console.lua")
else
  CHEATGUI_TITLE = CHEATGUI_TITLE .. "S" 
end

local created_gui = false

local _next_available_id = 100
local function reset_id()
  _next_available_id = 100
end
local function next_id(n)
  n = n or 1
  local ret = _next_available_id
  _next_available_id = _next_available_id + n
  return ret
end

local _type_target = nil
local _shift_target = nil

local function handle_typing()
  local type_target = _type_target
  local req_shift = false
  if type_target == nil then 
    type_target = _shift_target
    req_shift = true
  end
  if not type_target then return end
  local prev_val = type_target.value
  local hit_enter = false
  type_target.value, hit_enter = hack_type(prev_val, not req_shift, type_target.caps)
  if (prev_val ~= type_target.value) and (type_target.on_change) then
    type_target:on_change()
  end
  if hit_enter and (type_target.on_hit_enter) then
    type_target:on_hit_enter()
  end
end

local function set_type_target(target)
  if not _keyboard_present then return end
  if _type_target and _type_target.on_lose_focus then
    _type_target:on_lose_focus()
  end
  _type_target = target
  if _type_target and _type_target.on_gain_focus then
    _type_target:on_gain_focus()
  end
end

local function set_type_default(target)
  _shift_target = target
end

if not _cheat_gui then
  print("Creating cheat GUI")
  _cheat_gui = GuiCreate()
  _gui_frame_function = nil
  created_gui = true
else
  print("Reloading onto existing GUI")
end

local gui = _cheat_gui

local closed_panel, perk_panel, cards_panel, menu_panel, flasks_panel
local wands_panel, builder_panel, always_cast_panel, teleport_panel, info_panel
local health_panel, money_panel, spawn_panel, console_panel

local function Panel(options)
  if not options.name then
    options.name = options[1]
  end
  if not options.func then
    options.func = options[2]
  end
  return options
end

local panel_stack = {}
local _active_panel = nil

local function _change_active_panel(panel)
  if panel == _active_panel then return end
  set_type_default(nil)
  set_type_target(nil)
  _gui_frame_function = panel.func
end

local function prev_panel()
  if #panel_stack < 2 then
    _change_active_panel(closed_panel)
    panel_stack = {}
  else
    -- pop off last panel
    panel_stack[#panel_stack] = nil
    _change_active_panel(panel_stack[#panel_stack])
  end
end

local function jump_back_panel(idx)
  if #panel_stack <= idx then return end
  for i = idx+1, #panel_stack do
    panel_stack[i] = nil
  end
  _change_active_panel(panel_stack[#panel_stack])
end

local function enter_panel(panel)
  panel_stack[#panel_stack+1] = panel
  _change_active_panel(panel)
end

local function hide_gui()
  _change_active_panel(closed_panel)
end

local function goto_subpanel(panel)
  panel_stack = {}
  enter_panel(menu_panel)
  enter_panel(panel)
end

local function show_gui()
  if #panel_stack == 0 then
    enter_panel(menu_panel)
  else
    _change_active_panel(panel_stack[#panel_stack])
  end
end

local function breadcrumbs(x, y)
  GuiLayoutBeginHorizontal(gui, x, y)
  if GuiButton( gui, 0, 0, "[-]", next_id()) then
    hide_gui()
  end
  for idx, panel in ipairs(panel_stack) do
    if GuiButton( gui, 0, 0, panel.name .. ">", next_id()) then
      jump_back_panel(idx)
    end
  end
  GuiLayoutEnd(gui)
  GuiLayoutBeginHorizontal( gui, x, y+3)
  if #panel_stack > 1 and GuiButton( gui, 0, 0, "< back", next_id()) then
    prev_panel()
  end
  GuiLayoutEnd( gui )
end

local _info_widgets = {}
local _sorted_info_widgets = {}
local _all_info_widgets = {}

local function _update_info_widgets()
  _sorted_info_widgets = {}
  for wname, widget in pairs(_info_widgets) do
    table.insert(_sorted_info_widgets, {wname, widget})
  end
  table.sort(_sorted_info_widgets, function(a, b)
    return a[1] < b[1]
  end)
end

local function add_info_widget(wname, w)
  _info_widgets[wname] = w
  _update_info_widgets()
end

local function remove_info_widget(wname)
  _info_widgets[wname] = nil
  _update_info_widgets()
end

local function register_widget(wname, w)
  table.insert(_all_info_widgets, {wname, w})
end

closed_panel = Panel{"[+]", function()
  GuiLayoutBeginHorizontal( gui, 1, 0 )
  if GuiButton( gui, 0, 0, "[+]", next_id() ) then
    show_gui()
  end
  GuiLayoutEnd( gui )
  local col_pos = 5
  for idx, winfo in ipairs(_sorted_info_widgets) do
    local wname, widget = unpack(winfo)
    GuiLayoutBeginHorizontal(gui, col_pos, 0)
    local text = widget:text()
    if idx > 1 then text = "| " .. text end
    if GuiButton( gui, 0, 0, text, next_id() ) then
      widget:on_click()
    end
    GuiLayoutEnd( gui )
    col_pos = col_pos + (widget.width or 10)
  end
end}

local function wrap_spawn(path)
  return function() spawn_item(path) end
end

local function maybe_call(s_or_f, opt)
  if type(s_or_f) == 'function' then 
    return s_or_f(opt)
  else
    return s_or_f
  end
end

local function get_option_text(opt)
  return maybe_call(opt.text or opt[1], opt)
end

local function grid_layout(options, col_width, callback)
  local num_options = #options
  local col_size = 28
  local ncols = math.ceil(num_options / col_size)
  local xoffset = col_width or 25
  -- 2026-12-22: was 5. Starting at 1 (like the other lists) leaves the 4th
  -- column 24% of the screen, room for long spell names plus the (+)/(-) mark.
  local xpos = 1
  local opt_pos = 1
  for col = 1, ncols do
    if not options[opt_pos] then break end
    GuiLayoutBeginVertical( gui, xpos, 11 )
    for row = 1, col_size do
      if not options[opt_pos] then break end
      local opt = options[opt_pos]
      local text = get_option_text(opt)
      -- star (added 2026-12-28): an option with a star function gets a row
      -- of its own, the star's image button and then the name, the way the
      -- game's own mod settings menu puts an image button beside a text
      if opt.star then GuiLayoutBeginHorizontal(gui, 0, 0, false, 2, 0) opt.star(opt) end
      if GuiButton( gui, 0, 0, text, next_id() ) then
        (callback or opt.f or opt[2])(opt)
      end
      if opt.star then GuiLayoutEnd(gui) end
      opt_pos = opt_pos + 1
    end
    GuiLayoutEnd( gui)
    xpos = xpos + xoffset
  end
end

local function grid_panel(title, options, col_width, callback)
  breadcrumbs(1, 0)
  grid_layout(options, col_width, callback)
end

local function filter_options(options, str)
  local ret = {}
  for _, opt in ipairs(options) do
    local text = maybe_call(opt.text, opt):lower()
    if text:find(str) then
      table.insert(ret, opt)
    end
  end
  return ret
end

local function create_radio(title, options, default, x_spacing)
  if not default then default = options[1][2] end
  local selected = default --1
  -- for i, v in ipairs(options) do
  --   if v[2] == default then selected = i end
  -- end
  local wrapper = {
    index = selected, 
    value = options[selected][2],
    reset = function(_self)
      _self.index = default
      _self.value = options[default][2]
    end
  }
  return function(xpos, ypos)
    GuiLayoutBeginHorizontal(gui, xpos, ypos)
    GuiText(gui, 0, 0, title)
    GuiLayoutEnd(gui)
    GuiLayoutBeginHorizontal(gui, xpos+(x_spacing or 12), ypos)
    for idx, option in ipairs(options) do
      local text = option[1]
      if idx == wrapper.index then text = "[" .. text .. "]" end
      if GuiButton( gui, 0, 0, text, next_id() ) then
        wrapper.index = idx
        wrapper.value = option[2]
      end
    end
    GuiLayoutEnd(gui)
  end, wrapper
end

local function alphabetize(options, do_it)
  if not do_it then return options end
  local keys = {}
  for _, opt in ipairs(options) do
    -- sort_text (added 2026-12-22): sort by the name without the (+)/(-) mark
    -- heading (2026-12-23): "-- Liquids --" and such only make sense in
    -- the list's own order, so a sorted list leaves them out
    if not opt.heading then
      local key = opt.sort_text and maybe_call(opt.sort_text, opt) or get_option_text(opt)
      keys[#keys + 1] = {key:lower(), opt}
    end
  end
  table.sort(keys, function(a, b) return a[1] < b[1] end)
  local sorted = {}
  for idx, v in ipairs(keys) do
    sorted[idx] = v[2]
  end
  return sorted
end

local alphabetize_widget, alphabetize_val = create_radio("Alphabetize:", {
  {"Yes", true}, {"No", false}
}, 1, 16)

local function breakup_pages(options, page_size)
  local pages = {}
  local npages = math.ceil(#options / page_size)
  local opt_pos = 1
  for page = 1, npages do
    if not options[opt_pos] then break end
    pages[page] = {}
    for idx = 1, page_size do
      if not options[opt_pos] then break end
      table.insert(pages[page], options[opt_pos])
      opt_pos = opt_pos + 1
    end
  end
  return pages
end

local function wrap_paginate(title, options, page_size, callback)
  page_size = page_size or 28*4
  local cur_page = 1
  local pages = breakup_pages(options, page_size)

  local prev_alphabetize = false
  local filtered_set = options
  local filter_thing = {
    value = "", on_change = function(_self)
      filtered_set = alphabetize(
        filter_options(options, _self.value), 
        alphabetize_val.value
      )
    end
  }
  return function(force_refilter)
    if force_refilter or (prev_alphabetize ~= alphabetize_val.value) then
      force_refilter = true
      pages = breakup_pages(
        alphabetize(options, alphabetize_val.value), page_size
      )
    end
    prev_alphabetize = alphabetize_val.value
    -- 2026-12-28: a list can get shorter (summon creatures, Show: Starred);
    -- then the page it was on may be gone
    if cur_page > math.max(#pages, 1) then cur_page = math.max(#pages, 1) end
    set_type_default(filter_thing)
    local filter_str = filter_thing.value
    local filter_text = "[shift+type to filter]"
    if filter_str and (filter_str ~= "") then
      filter_text = filter_str
    end

    if _keyboard_present then
      GuiLayoutBeginVertical( gui, 61, 0)
      GuiText(gui, 0, 0, "Filter:")
      GuiLayoutEnd( gui )
      GuiLayoutBeginVertical( gui, 61 + 11, 0 )
      if GuiButton( gui, 0, 0, filter_text, next_id() ) then
        filter_thing.value = ""
      end
      GuiLayoutEnd( gui)
    end
    alphabetize_widget(31, 0)

    if (not filter_str) or (filter_str == "") then
      grid_panel(title, pages[cur_page] or {}, nil, callback)
      if cur_page > 1 then
        GuiLayoutBeginHorizontal(gui, 46, 96)
        if GuiButton( gui, 0, 0, "<-", next_id() ) then
          cur_page = cur_page - 1
        end
        GuiLayoutEnd(gui)
      end
      if #pages > 1 then
        GuiLayoutBeginHorizontal(gui, 48, 96)
        GuiText( gui, 0, 0, ("%d/%d"):format(cur_page, #pages))
        GuiLayoutEnd(gui)
      end
      if cur_page < #pages then
        GuiLayoutBeginHorizontal(gui, 51, 96)
        if GuiButton( gui, 0, 0, "->", next_id() ) then
          cur_page = cur_page + 1
        end
        GuiLayoutEnd(gui)
      end
    else
      if force_refilter then
        filtered_set = alphabetize(
          filter_options(options, filter_str), 
          alphabetize_val.value
        )
      end
      grid_panel(title, filtered_set, nil, callback)
    end
  end
end

local num_types = {
  float = {function(x) return x end, "%0.2f", 1.0},
  int = {function(x) return round(x) end, "%d", 1.0},
  frame = {function(x) return round(x) end, "%0.2f", 1.0/60.0},
  mills = {function(x) return round(x) end, "%0.2f", 1.0/1000.0},
  hearts = {function(x) return x end, "%d", 25.0}
}

local function create_numerical(title, increments, default, kind)
  local validate, fstr, multiplier = unpack(num_types[kind or "float"])

  local text_wrapper = {
    value = "",
    on_change = function(_self)
      -- eh?
    end,
    on_gain_focus = function(_self)
      _self.has_focus = true
      _self.value = _self.numeric:display_val()
    end,
    set_value = function(_self)
      local temp = tonumber(_self.value)
      if temp then
        _self.numeric.value = validate(temp / multiplier)
      end
    end,
    on_lose_focus = function(_self)
      _self.has_focus = false
      _self:set_value()
    end,
    on_hit_enter = function(_self)
      _self:set_value()
      set_type_target(nil)
    end,
    display_val = function(_self)
      if not _self.has_focus then return nil end
      return _self.value .. "_"
    end
  }

  local wrapper = {
    text = text_wrapper,
    value = default or 0.0,
    display_val = function(_self)
      return fstr:format(_self.value * multiplier)
    end,
    temp_val = "",
    reset = function(_self)
      _self.value = default
    end
  }

  text_wrapper.numeric = wrapper

  return function(xpos, ypos)
    GuiLayoutBeginHorizontal(gui, xpos, ypos)
      GuiText(gui, 0, 0, title)
    GuiLayoutEnd(gui)
    GuiLayoutBeginHorizontal(gui, xpos + 12, ypos)
      for idx = #increments, 1, -1 do
        local s = "[" .. string.rep("-", idx) .. "]"
        if GuiButton( gui, 0, 0, s, next_id() ) then
          wrapper.value = wrapper.value - increments[idx]
        end
      end
      if GuiButton(gui, 0, 0, "" .. (text_wrapper:display_val() or wrapper:display_val()), next_id() ) then
        if text_wrapper.has_focus then
          set_type_target(nil)
        else
          set_type_target(text_wrapper)
        end
      end
      for idx = 1, #increments do
        local s = "[" .. string.rep("+", idx) .. "]"
        if GuiButton( gui, 0, 0, s, next_id() ) then
          wrapper.value = wrapper.value + increments[idx]
        end
      end
    GuiLayoutEnd(gui)
  end, wrapper
end

local localization_widget, localization_val = create_radio("Show localized names:", {
  {"Yes", true}, {"No", false}
}, 1, 16)

local shuffle_widget, shuffle_val = create_radio("Shuffle", {
  {"Yes", true}, {"No", false}
}, 2)

local mana_widget, mana_val = create_numerical("Mana", {50, 500}, 300, 'int')
local mana_rec_widget, mana_rec_val = create_numerical("Mana Recharge", {10, 100}, 100, 'int')
local slots_widget, slots_val = create_numerical("Slots", {1, 5}, 5, 'int')
local multi_widget, multi_val = create_numerical("Multicast", {1}, 1, 'int')
local reload_widget, reload_val = create_numerical("Reload", {1, 10}, 30, 'frame')
local delay_widget, delay_val = create_numerical("Delay", {1, 10}, 30, 'frame')
local spread_widget, spread_val = create_numerical("Spread", {0.1, 1}, 0.0, 'float')
local speed_widget, speed_val = create_numerical("Speed", {0.01, 0.1}, 1.0, 'float')

--local always_cast_choice = nil
local MAX_ALWAYS_CASTS=10 -- eh
local always_cast_index = 1
local always_casts = {}
local function compact_always_casts()
  local new_always_casts = {}
  for idx = 1, MAX_ALWAYS_CASTS do
    if always_casts[idx] then
      table.insert(new_always_casts, always_casts[idx])
    end
  end
  always_casts = new_always_casts
end

local builder_widgets = {
  {shuffle_widget, shuffle_val},
  {mana_widget, mana_val},
  {mana_rec_widget, mana_rec_val},
  {slots_widget, slots_val},
  {multi_widget, multi_val},
  {reload_widget, reload_val},
  {delay_widget, delay_val},
  {spread_widget, spread_val},
  {speed_widget, speed_val}
}

builder_panel = Panel{"wand builder", function()
  breadcrumbs(1, 0)

  for idx, widget in ipairs(builder_widgets) do
    widget[1](1, 8 + idx*4)
  end

  GuiLayoutBeginVertical(gui, 1, 48)
  for idx = 1, MAX_ALWAYS_CASTS do
    local label = "Always cast"
    if idx > 1 then label = label .. " (" .. idx .. ")" end
    if GuiButton( gui, 0, 0, label .. ": " .. (always_casts[idx] or "None"), next_id() ) then
      always_cast_index = idx
      enter_panel(always_cast_panel)
    end
    if not always_casts[idx] then break end
  end
  if GuiButton( gui, 0, 0, "[Reset all]", next_id() ) then
    for _, widget in ipairs(builder_widgets) do
      widget[2]:reset()
    end
    always_casts = {}
    always_cast_index=1
  end
  if GuiButton( gui, 0, 4, "[Spawn]", next_id() ) then
    local x, y = get_player_pos()
    local gun = {
      deck_capacity = slots_val.value,
      actions_per_round = multi_val.value,
      reload_time = reload_val.value,
      shuffle_deck_when_empty = (shuffle_val.value and 1) or 0,
      fire_rate_wait = delay_val.value,
      spread_degrees = spread_val.value,
      speed_multiplier = speed_val.value,
      mana_max = mana_val.value,
      mana_charge_speed = mana_rec_val.value,
      always_casts = always_casts --always_cast_choice
    }
    build_gun(x, y, gun)
  end
  GuiLayoutEnd(gui)
end}

local xpos_widget, xpos_val = create_numerical("X", {100, 1000, 10000}, 0, 'int')
local ypos_widget, ypos_val = create_numerical("Y", {100, 1000, 10000}, 0, 'int')

local SPECIAL_LOCATIONS = {
  ["$biome_lava"] = {x=2300}
}

-- Added 2026-12-21: the 11 Orbs of True Knowledge of the main world
-- (where the game spawns each orb, from the game files).
local ORB_LOCATIONS = {
  {0, "Floating island", 780, -1085},
  {1, "Pyramid top", 9983, -1210},
  {2, "Frozen vault", -9985, 2896},
  {3, "Under the lava lake", 3473, 1891},
  {4, "Sandcave", 9983, 2896},
  {5, "Magical temple", -4353, 3920},
  {6, "Lukki lair", -3841, 10064},
  {7, "East of the lava lake", 4351, 848},
  {8, "The Work (Hell)", -257, 16208},
  {9, "Snowy chasm", -8961, 14672},
  {10, "Wizards' den", 10495, 16208},
}

local quick_teleports = nil
local function find_quick_teleports()
  if quick_teleports then return quick_teleports end
  quick_teleports = {}
  local temp_mountains = {}
  local prev_biome = "?"
  for y = 0, 15000, 500 do
    local cur_biome = BiomeMapGetName(0, y)
    if cur_biome == "$biome_holymountain" then
      temp_mountains[prev_biome] = y
    else
      prev_biome = cur_biome
    end
  end
  local function refine_position(y0)
    for y = y0, y0+500, 10 do
      local cur_biome = BiomeMapGetName(0, y)
      if cur_biome ~= "$biome_holymountain" then
        return y-10, cur_biome
      end
    end
  end
  local mountains = {}
  for biome, y in pairs(temp_mountains) do
    local teleport_y, next_biome = refine_position(y)
    teleport_y = teleport_y-200
    local teleport_x = -200
    if SPECIAL_LOCATIONS[next_biome] then
      teleport_x = SPECIAL_LOCATIONS[next_biome].x or teleport_x
      teleport_y = SPECIAL_LOCATIONS[next_biome].y or teleport_y
    end
    local label = ("%s (%d, %d)"):format(GameTextGet(next_biome), teleport_x, teleport_y)
    table.insert(quick_teleports, {label, teleport_x, teleport_y})
  end
  table.sort(quick_teleports, function(a, b) return a[3] < b[3] end)
  return quick_teleports
end

-- Added 2026-12-22: bosses of the main world. x, y is a free spot with floor
-- next to where the game spawns each boss, worked out from the game's own
-- pixel scene files. Syvaolento is left out: it lives about 10000 px down in
-- the lake water. safe_teleport() checks every spot again when you arrive.
-- Added 2026-12-22: Progress marks, (+) done / (-) not yet. The game keeps a
-- persistent flag for each boss killed and each spell found in any run; its
-- Progress menu shows the same. Each flag is looked up at most once a second.
local _progress_cache, _progress_cache_frame = {}, -1000
local function has_progress_flag(flag)
  local frame = GameGetFrameNum()
  if frame - _progress_cache_frame >= 60 or frame < _progress_cache_frame then
    _progress_cache, _progress_cache_frame = {}, frame
  end
  local v = _progress_cache[flag]
  if v == nil then
    v = HasFlagPersistent(flag) and true or false
    _progress_cache[flag] = v
  end
  return v
end
local function progress_mark(done) return done and " (+)" or " (-)" end

-- Each entry: Finnish name (as the game shows it), English name, note, x, y,
-- and the persistent flag the game sets when that boss dies.
-- 2026-12-29: the English names are the Noita wiki's, the same as on the
-- summon creatures page with Names: English (Three-Eye, not Three-Eyes).
local AE = "\195\164" -- a with umlaut, UTF-8 (keeps this file ASCII)
local BOSS_LOCATIONS = {
  {"Kolmisilm" .. AE, "Three-Eye", "final boss, The Laboratory", 3480, 13108, "boss_centipede"},
  {"Suomuhauki", "Dragon", "dragon cave, east end of the Underground Jungle", 2336, 7388, "miniboss_dragon"},
  {"Kolmisilm" .. AE .. "n koipi", "Three-Eye's Legs", "inside the Pyramid", 9894, -737, "miniboss_limbs"},
  {"Sauvojen tuntija", "Connoisseur of Wands", "pit east of the lava lake, rises when you go in", 4032, 760, "miniboss_pit"},
  {"Kolmisilm" .. AE .. "n syd" .. AE .. "n", "Three-Eye's Heart", "hidden meat room", 6800, 8569, "miniboss_meat"},
  {"Kolmisilm" .. AE .. "n silm" .. AE, "Three-Eye's Eye", "core of the Power plant", 14028, 11197, "miniboss_robot"},
  {"Ylialkemisti", "High Alchemist", "secret lab west of the Mines", -4880, 896, "miniboss_alchemist"},
  {"Mestarien mestari", "Master of Masters", "secret lab, far east and deep", 12528, 15232, "miniboss_wizard"},
  {"Unohdettu", "Forgotten", "secret lab, far west and deep; appears when you get close", -11536, 13184, "miniboss_ghost"},
  {"Tapion vasalli", "Tapio's Vassal", "Lake island; only appears after 30 helpless kills", -13735, 177, "miniboss_islandspirit"},
  {"Veska, Molari, Mokke, Seula", "Goalkeepers and Sieve", "throw 3 eggs into the gate; (+) needs all 4 in one run", 2768, 11569, "miniboss_gate_monsters"},
  {"Kivi", "Stone", "temple high in the sky", 7271, -4515, "miniboss_sky"},
  {"Limatoukka", "Slime Maggot", "bottom of the Meat realm; spawns from the rock below", 14941, 16290, "miniboss_maggot"},
}

-- Sort buttons of the Bosses list: column 1 = Finnish name, 2 = English.
-- The list keeps the order above until one is clicked.
local BOSS_SORTS = {
  {"[Finnish A->Z]", 1, false}, {"[Finnish Z->A]", 1, true},
  {"[English A->Z]", 2, false}, {"[English Z->A]", 2, true},
}
local boss_sort_active = nil
local function sort_bosses(col, descending)
  table.sort(BOSS_LOCATIONS, function(a, b)
    local ka, kb = a[col]:lower(), b[col]:lower()
    if descending then return ka > kb end
    return ka < kb
  end)
end

-- Added 2026-12-22: places to trigger a fungal shift. Their ground is fungal
-- soil, which grows trippy fungus. These caves are different in every seed,
-- so the points are cave centres and safe_teleport() finds the free spot.
local FUNGAL_LOCATIONS = {
  {"Fungal Caverns, west (left of the Coal Pits)", -3328, 1792},
  {"Fungal Caverns, middle", -2816, 1792},
  {"Fungal Caverns, east", -2304, 1792},
  {"Fungal Caverns, lower west", -2816, 2304},
  {"Fungal Caverns, lower east", -2304, 2304},
  {"Small fungal cave in the Underground Jungle", -256, 7424},
  {"Small fungal cave east of The Vault", 2304, 8960},
  {"Overgrown cavern, top (under the desert)", 14592, 1280},
  {"Overgrown cavern, west", 12544, 2816},
  {"Overgrown cavern, middle", 14080, 3328},
  {"Overgrown cavern, east", 15104, 2816},
  {"Overgrown cavern, bottom", 13056, 4352},
  {"Overgrown cavern, deep branch", 12544, 12544},
}

-- Added 2026-12-22: safe teleport. Puts the player at (x, y) and holds them
-- there until the world around has loaded. Then it checks that the body is
-- not inside rock, powder or liquid and that liquid is not the first thing
-- under the feet. If the spot is bad it searches outwards, up to 240 px, for
-- the nearest good one and prefers one with floor. If it finds none, the
-- player goes back to where they started.
local SAFE_TP = nil
local SAFE_TP_LOAD_FRAMES = 600   -- give up waiting for the world after 10 s
local SAFE_TP_SETTLE_FRAMES = 10  -- frames to wait after the area has loaded
local SAFE_TP_MAX_RADIUS = 240
local SAFE_TP_STEP = 6
local SAFE_TP_RINGS_PER_FRAME = 2
local SAFE_TP_FLOOR_REACH = 48    -- floor this close under the feet counts as standing

local function _hold_player(player, x, y)
  EntitySetTransform(player, x, y)
  local cdc = EntityGetFirstComponent(player, "CharacterDataComponent")
  if cdc then ComponentSetValue2(cdc, "mVelocity", 0, 0) end
end

local function _area_loaded(x, y, half)
  return DoesWorldExistAt(math.floor(x - half), math.floor(y - half),
    math.ceil(x + half), math.ceil(y + half))
end

-- The player's body is about 6 x 16 px around (x, y), feet at y+2. This
-- checks a slightly larger box, x-4..x+4 and y-14..y+3, with a grid of rays.
local function _box_free(x, y)
  for dx = -4, 4, 2 do
    if RaytraceSurfacesAndLiquiform(x + dx, y - 14, x + dx, y + 3) then return false end
  end
  for dy = -14, 2, 4 do
    if RaytraceSurfacesAndLiquiform(x - 4, y + dy, x + 4, y + dy) then return false end
  end
  return true
end

-- What is under the feet, looking 300 px down: "floor" (something to stand
-- on within SAFE_TP_FLOOR_REACH, no liquid on it), "drop" (a longer fall
-- onto something solid), "liquid" (liquid comes first) or "open" (nothing).
local function _below(x, y)
  local lhit, _, ly = RaytraceSurfacesAndLiquiform(x, y + 4, x, y + 300)
  if not lhit then return "open" end
  local shit, _, sy = RaytraceSurfaces(x, y + 4, x, y + 300)
  if not shit or sy > ly + 1 then return "liquid" end
  if sy - y <= SAFE_TP_FLOOR_REACH then return "floor" end
  return "drop"
end

-- 2 = free with floor, 1 = free above a safe drop, nil = not usable.
-- "open" (nothing in the 300 px below) is only accepted for the target
-- itself, so the search never lifts you to a spot it cannot see under.
local function _spot_quality(x, y, is_target)
  if not _area_loaded(x, y - 6, 24) then return nil end
  if not _box_free(x, y) then return nil end
  local b = _below(x, y)
  if b == "floor" then return 2 end
  if b == "drop" or (b == "open" and is_target) then return 1 end
  return nil
end

local function _safe_tp_finish(player, x, y)
  local s = SAFE_TP
  SAFE_TP = nil
  _hold_player(player, x, y)
  if x == s.x and y == s.y then
    GamePrint(("Teleported to %s (%d, %d)"):format(s.label, x, y))
  else
    GamePrint(("%s: (%d, %d) was not safe, moved you to the nearest safe spot (%d, %d)"):format(
      s.label, s.x, s.y, x, y))
  end
end

local function _safe_tp_cancel(player, why)
  local s = SAFE_TP
  SAFE_TP = nil
  _hold_player(player, s.ox, s.oy)
  GamePrint(("%s (%d, %d): %s, teleport cancelled"):format(s.label, s.x, s.y, why))
end

local function safe_teleport(x, y, label)
  local player = get_player()
  if not player then return end
  local ox, oy = EntityGetTransform(player)
  if SAFE_TP then ox, oy = SAFE_TP.ox, SAFE_TP.oy end -- keep the real starting point
  SAFE_TP = {x = math.floor(x), y = math.floor(y), ox = ox, oy = oy,
    label = label or "Teleport", t = 0, loaded = 0, r = nil, fallback = nil}
  GamePrint(("Teleporting to %s (%d, %d)..."):format(SAFE_TP.label, SAFE_TP.x, SAFE_TP.y))
  _hold_player(player, SAFE_TP.x, SAFE_TP.y)
end

-- Runs every frame (from _cheat_gui_main) while a safe teleport is under way.
local function update_safe_teleport()
  local s = SAFE_TP
  if not s then return end
  local player = get_player()
  if not player then SAFE_TP = nil return end
  s.t = s.t + 1
  _hold_player(player, s.x, s.y)
  if s.r == nil then
    -- wait for the world around the target to stream in
    if _area_loaded(s.x, s.y, 64) then
      s.loaded = s.loaded + 1
    elseif s.t > SAFE_TP_LOAD_FRAMES then
      return _safe_tp_cancel(player, "the area did not load")
    end
    if s.loaded < SAFE_TP_SETTLE_FRAMES then return end
    local q = _spot_quality(s.x, s.y, true)
    if q == 2 then return _safe_tp_finish(player, s.x, s.y) end
    if q == 1 then s.fallback = {s.x, s.y, 0} end
    s.r = SAFE_TP_STEP
    return
  end
  for _ = 1, SAFE_TP_RINGS_PER_FRAME do
    -- once a free spot in the air is known, look for floor only a little further
    if s.r > SAFE_TP_MAX_RADIUS or (s.fallback and s.r > s.fallback[3] + SAFE_TP_FLOOR_REACH) then
      if s.fallback then return _safe_tp_finish(player, s.fallback[1], s.fallback[2]) end
      return _safe_tp_cancel(player, ("no free spot within %d px"):format(SAFE_TP_MAX_RADIUS))
    end
    local n = math.max(8, math.floor(2 * math.pi * s.r / SAFE_TP_STEP))
    for i = 0, n - 1 do
      local a = 2 * math.pi * i / n
      local px = math.floor(s.x + math.cos(a) * s.r + 0.5)
      local py = math.floor(s.y + math.sin(a) * s.r + 0.5)
      local q = _spot_quality(px, py)
      if q == 2 then return _safe_tp_finish(player, px, py) end
      if q == 1 and not s.fallback then s.fallback = {px, py, s.r} end
    end
    s.r = s.r + SAFE_TP_STEP
  end
end

local orbs_tp_panel = Panel{"orbs", function()
  breadcrumbs(1, 0)
  GuiLayoutBeginVertical(gui, 1, 11)
  GuiText(gui, 0, 0, "Orbs of True Knowledge. [x] = you have it this run;")
  GuiText(gui, 0, 0, "(+) = found in any run, (-) = never found (from your Progress)")
  for i, orb in ipairs(ORB_LOCATIONS) do
    local id, name, x, y = unpack(orb)
    local have = GameGetOrbCollectedThisRun(id)
    local label = ("%s Orb %d: %s (%d, %d)%s"):format(have and "[x]" or "[  ]", id, name, x, y,
      progress_mark(GameGetOrbCollectedAllTime(id)))
    if GuiButton(gui, 0, 0, label, next_id() ) then
      safe_teleport(x, y, ("orb %d"):format(id))
    end
  end
  GuiLayoutEnd(gui)
end}

local bosses_tp_panel = Panel{"bosses", function()
  breadcrumbs(1, 0)
  GuiLayoutBeginHorizontal(gui, 1, 11)
  GuiText(gui, 0, 0, "Sort: ")
  for i, s in ipairs(BOSS_SORTS) do
    local label, col, descending = unpack(s)
    if boss_sort_active == i then label = label .. "*" end
    if GuiButton(gui, 0, 0, label .. " ", next_id() ) then
      sort_bosses(col, descending)
      boss_sort_active = i
    end
  end
  GuiLayoutEnd(gui)
  GuiLayoutBeginVertical(gui, 1, 15)
  GuiText(gui, 0, 0, "Bosses, Finnish / English. You land next to where each one spawns.")
  GuiText(gui, 0, 0, "(+) = killed in any run, (-) = not yet (from your Progress)")
  for i, boss in ipairs(BOSS_LOCATIONS) do
    local fi, en, note, x, y, flag = unpack(boss)
    local label = ("%s / %s - %s (%d, %d)%s"):format(fi, en, note, x, y,
      progress_mark(has_progress_flag(flag)))
    if GuiButton(gui, 0, 0, label, next_id() ) then
      safe_teleport(x, y, fi .. " / " .. en)
    end
  end
  GuiLayoutEnd(gui)
end}

local fungal_tp_panel = Panel{"fungal spots", function()
  breadcrumbs(1, 0)
  GuiLayoutBeginVertical(gui, 1, 11)
  GuiText(gui, 0, 0, "Eat the fungus growing on the ground here (or drink Fungus Blood).")
  GuiText(gui, 0, 0, "A shift happens when the Tripping effect reaches its third stage.")
  GuiText(gui, 0, 0, "The game allows one shift per 5 minutes and 20 in all.")
  GuiText(gui, 0, 0, "No need to trip: [Do shift #N now] on the fungal page does the same shift.")
  GuiText(gui, 0, 0, " ") -- just a spacer
  for i, spot in ipairs(FUNGAL_LOCATIONS) do
    local name, x, y = unpack(spot)
    if GuiButton(gui, 0, 0, ("%s (%d, %d)"):format(name, x, y), next_id() ) then
      safe_teleport(x, y, name)
    end
  end
  GuiLayoutEnd(gui)
end}

teleport_panel = Panel{"teleport", function()
  xpos_widget(1, 12)
  ypos_widget(1, 16)

  breadcrumbs(1, 0)

  GuiLayoutBeginVertical(gui, 1, 20)
  if GuiButton( gui, 0, 0, "[Get current position]", next_id() ) then
    local x, y = get_player_pos()
    xpos_val.value, ypos_val.value = math.floor(x), math.floor(y)
  end
  if GuiButton( gui, 0, 0, "[Zero position]", next_id() ) then
    xpos_val.value, ypos_val.value = 0, 0
  end
  if GuiButton( gui, 0, 0, "[Teleport]", next_id() ) then
    safe_teleport(xpos_val.value, ypos_val.value, "Teleport")
  end
  if GuiButton( gui, 0, 0, "[Teleport exact, no wall check]", next_id() ) then
    SAFE_TP = nil
    GamePrint(("Attempting to teleport to (%d, %d)"):format(xpos_val.value, ypos_val.value))
    teleport(xpos_val.value, ypos_val.value)
  end
  GuiText(gui, 0, 0, " ") -- just a spacer
  GuiText(gui, 0, 0, "----Categories----")
  if GuiButton(gui, 0, 0, "[Orbs ->]", next_id() ) then
    enter_panel(orbs_tp_panel)
  end
  if GuiButton(gui, 0, 0, "[Bosses ->]", next_id() ) then
    enter_panel(bosses_tp_panel)
  end
  if GuiButton(gui, 0, 0, "[Fungal shift spots ->]", next_id() ) then
    enter_panel(fungal_tp_panel)
  end
  GuiText(gui, 0, 0, " ") -- just a spacer
  GuiText(gui, 0, 0, "----Quick Teleports----")
  for i, location in ipairs(find_quick_teleports()) do
    local label, x, y = unpack(location)
    if GuiButton(gui, 0, 0, label, next_id() ) then
      safe_teleport(x, y, label)
    end
  end
  GuiLayoutEnd(gui)
end}

local cur_hp_widget, cur_hp_val = create_numerical("HP", {1, 4}, 4, 'hearts')
local max_hp_widget, max_hp_val = create_numerical("Max HP", {1, 4}, 4, 'hearts')

health_panel = Panel{"health", function()
  cur_hp_widget(1, 12)
  max_hp_widget(1, 16)

  breadcrumbs(1, 0)

  GuiLayoutBeginVertical(gui, 1, 20)
  if GuiButton( gui, 0, 0, "[Get current health]", next_id() ) then
    cur_hp_val.value, max_hp_val.value = get_health()
  end
  if GuiButton( gui, 0, 0, "[Apply health changes]", next_id() ) then
    set_health(cur_hp_val.value, max_hp_val.value)
  end
  GuiText(gui, 0, 0, " ") -- just a spacer
  GuiText(gui, 0, 0, "----Quick health----")
  if GuiButton( gui, 0, 0, "[Add +25 max HP]", next_id() ) then
    cur_hp_val.value, max_hp_val.value = get_health()
    cur_hp_val.value, max_hp_val.value = cur_hp_val.value+1, max_hp_val.value+1
    set_health(cur_hp_val.value, max_hp_val.value)
  end
  if GuiButton( gui, 0, 0, "[Add +100 max HP]", next_id() ) then
    cur_hp_val.value, max_hp_val.value = get_health()
    cur_hp_val.value, max_hp_val.value = cur_hp_val.value+4, max_hp_val.value+4
    set_health(cur_hp_val.value, max_hp_val.value)
  end
  GuiLayoutEnd(gui)
end}

local money_widget, money_val = create_numerical("Gold", {10, 100, 1000}, 0, 'int')

money_panel = Panel{"gold", function()
  money_widget(1, 12)
  breadcrumbs(1, 0)

  GuiLayoutBeginVertical(gui, 1, 20)
  if GuiButton( gui, 0, 0, "[Get current gold]", next_id() ) then
    money_val.value = get_money()
  end
  if GuiButton( gui, 0, 0, "[Set current gold]", next_id() ) then
    set_money(money_val.value)
  end
  GuiText(gui, 0, 0, " ") -- just a spacer
  GuiText(gui, 0, 0, "----Quick cash----")
  if GuiButton( gui, 0, 0, "[+100 Gold]", next_id() ) then
    money_val.value = get_money()+100
    set_money(money_val.value)
  end
  if GuiButton( gui, 0, 0, "[+500 Gold]", next_id() ) then
    money_val.value = get_money()+500
    set_money(money_val.value)
  end
  if GuiButton( gui, 0, 0, "[+2000 Gold]", next_id() ) then
    money_val.value = get_money()+2000
    set_money(money_val.value)
  end
  GuiLayoutEnd(gui)
end}

-- build these button lists once so we aren't rebuilding them every frame
local function localized_name(thing)
  if localization_val.value then return thing.ui_name else return thing.id end
end

local function spawn_spell_button(card)
  local x, y = get_player_pos()
  CreateItemActionEntity( card.id, x, y )
  -- 2026-12-29: by the name the list shows, as summon creatures says it
  GamePrint("Spawned " .. localized_name(card) .. ".")
end

local function set_always_cast(card)
  always_casts[always_cast_index] = (card and card.id) or nil
  compact_always_casts()
  prev_panel()
end

local spell_options = {}
local always_cast_options = {
  {
    text = "None", 
    f = function()
      set_always_cast(nil)
    end
  }
}

-- Added 2026-12-22: spell names end in (+) when the spell is in your Progress
-- (found in any run; the game's flag is "action_" .. spell id) and (-) when
-- not. Alphabetize sorts by the name alone (sort_text), not by the mark.
-- Changed 2026-12-23: perks too (flag "PERK_PICKED_" .. perk id); each
-- option keeps its flag in .flag
local function progress_name(thing)
  return localized_name(thing) .. progress_mark(has_progress_flag(thing.flag))
end

for idx, card in ipairs(actions) do
  local ui_name = resolve_localized_name(card.name)
  local id = card.id:lower()
  if (not ui_name) or (ui_name == "") then ui_name = id end
  spell_options[idx] = {
    text = progress_name, sort_text = localized_name,
    id = id, ui_name = ui_name, flag = "action_" .. id,
    f = spawn_spell_button
  }
  always_cast_options[idx+1] = {
    text = progress_name, sort_text = localized_name,
    id = id, ui_name = ui_name, flag = "action_" .. id,
    f = set_always_cast
  }
end

local function spawn_perk_button(perk)
  spawn_perk(perk.id, get_player())
  GamePrint("Gave you the perk " .. localized_name(perk) .. ".")
end

local perk_options = {}
for idx, perk in ipairs(perk_list) do
  perk_options[idx] = {
    text = progress_name, sort_text = localized_name,
    id = perk.id,
    flag = get_perk_picked_flag_name and get_perk_picked_flag_name(perk.id) or ("PERK_PICKED_" .. perk.id),
    ui_name = resolve_localized_name(perk.ui_name, perk.id),
    f = spawn_perk_button
  }
end

local quantity_widget, quantity_val = create_numerical("Quantity mult:", {100, 1000}, 1000, 'mills')
local container_widget, container_val = create_radio("Container:", {
  {"Potion", "potion"}, {"Pouch", "pouch"}
}, 1)

local function spawn_potion_button(potion)
  spawn_potion(potion.id, quantity_val.value, container_val.value)
  GamePrint("Spawned a " .. (container_val.value == "pouch" and "pouch" or "potion") .. " of " .. localized_name(potion) .. ".")
end

local potion_options = {}
for idx, matinfo in ipairs(materials_list) do
  local material, translated_material = unpack(matinfo)
  if material:sub(1,1) ~= "-" then
    potion_options[idx] = {
      text = localized_name, 
      ui_name = translated_material, id = material,
      f = spawn_potion_button
    }
  else
    potion_options[idx] = {text = material, heading = true, f = function() end}
  end
end

local wand_options = {}
for i = 1, 5 do
  wand_options[i] = {
    "Wand Level " .. i, 
    wrap_spawn("data/entities/items/wand_level_0" .. i .. ".xml")
  }
end
table.insert(wand_options, {"Haxx", wrap_spawn("data/hax/wand_hax.xml")})

local function open_console()
  local auth_token = listen_console_connections()
  console_connected = true
  os.execute("start http://localhost:8777/index.html?token=" .. (auth_token or "none"))
end

local seedval = "?"
SetRandomSeed(0, 0)
seedval = tostring(Random() * 2^31)

local LC, AP, LC_prob, AP_prob = get_alchemy()

local function format_combo(combo, prob, localize)
  local ret = {}
  for idx, mat in ipairs(combo) do
    ret[idx] = (localize and localize_material(mat)) or mat
  end
  return table.concat(ret, ", ") .. " (" .. prob .. "%)"
end

local alchemy_combos = {
  AP = {
    [false]=format_combo(AP, AP_prob, false),
    [true]=format_combo(AP, AP_prob, true)
  },
  LC = {
    [false]=format_combo(LC, LC_prob, false),
    [true]=format_combo(LC, LC_prob, true)
  }
}

local extra_buttons = {}
-- tip (added 2026-12-23): optional text shown when the mouse is over it
function register_cheat_button(title, f, tip)
  table.insert(extra_buttons, {title, f, tip})
end

local function draw_extra_buttons()
  for _, button in ipairs(extra_buttons) do
    local title, f = button[1], button[2]
    if type(title) == 'function' then title = title() end
    if f then
      if GuiButton( gui, 0, 0, title, next_id() ) then
        f()
      end
    else
      GuiText( gui, 0, 0, title)
    end
    if button[3] then GuiTooltip(gui, button[3], "") end
  end
end

-- Added 2026-12-23: toggles, the third column of the main menu. A toggle
-- that is on stays on through save and continue (a world global,
-- "cheatgui_toggle_" .. key), and its .frame runs every frame while it is on
-- (TOGGLE.update). Tourist mode has .get/.set instead: the game keeps it
-- in the player's save (the herd), so the button shows what is really set.
local TOGGLE = {state = {}}
TOGGLE.list = {
  {key = "god", label = "Invincible",
    tip = "You take no damage, and nothing can polymorph you: no sheep, no\nrandom creature, no Cessation. (It keeps on the short protection\nyou get when a run starts.)",
    frame = function(player)
      local dm = EntityGetFirstComponent(player, "DamageModelComponent")
      if dm then ComponentSetValue2(dm, "invincibility_frames", 10) end
      TOGGLE.no_polymorph(player)
    end,
    off = function(player) TOGGLE.no_polymorph(player, true) end},
  {key = "fly", label = "Infinite levitation",
    tip = "The levitation bar never runs out.",
    frame = function(player)
      local cd = EntityGetFirstComponent(player, "CharacterDataComponent")
      if cd then
        local max = tonumber(ComponentGetValue2(cd, "fly_time_max")) or 3
        ComponentSetValue2(cd, "mFlyingTimeLeft", max)
      end
    end},
  {key = "mana", label = "Infinite wand mana",
    tip = "The wands in your inventory stay full of mana.",
    frame = function(player)
      for _, ability in ipairs(TOGGLE.wands(player)) do
        ComponentSetValue2(ability, "mana", ComponentGetValue2(ability, "mana_max"))
      end
    end},
  {key = "reload", label = "No recharge or cast delay",
    tip = "Wands fire again at once: no recharge time, no cast delay.",
    frame = function(player)
      local now = GameGetFrameNum()
      for _, ability in ipairs(TOGGLE.wands(player)) do
        ComponentSetValue2(ability, "mReloadFramesLeft", 0)
        ComponentSetValue2(ability, "mReloadNextFrameUsable", now)
        ComponentSetValue2(ability, "mNextFrameUsable", now)
      end
    end},
  {key = "tourist", label = "Enemies ignore you (tourist mode)",
    tip = "Creatures take you for one of their own and leave you alone.",
    get = function()
      local player = get_player()
      local genome = player and EntityGetFirstComponent(player, "GenomeDataComponent")
      return genome ~= nil and HerdIdToString(ComponentGetValue2(genome, "herd_id")) == "healer"
    end,
    set = function(on) if get_player() then set_tourist_mode(on) end end},
  {key = "block", label = "Menu blocks your controls", default = true,
    tip = "While this menu is open, keys and mouse do not move you, fire or open the inventory."},
}
for _, t in ipairs(TOGGLE.list) do
  local v = GlobalsGetValue("cheatgui_toggle_" .. t.key, "")
  if v == "" then TOGGLE.state[t.key] = t.default or false else TOGGLE.state[t.key] = (v == "1") end
end

-- Added 2026-12-23: travel speed, the row under the toggles: 1 is the
-- game's own speed, up to 10 times it. It multiplies the player's speed
-- limits (CharacterPlatformingComponent): walking and running, levitating
-- sideways and up, jumping sideways. Falling stays as it is, so the world
-- can load in time. The speed it has put on is kept on the player itself
-- (a VariableStorageComponent "cheatgui_speed"): save and continue never
-- multiplies twice, a new run's player starts at the game's speed, and
-- the game's own changes (perks that make you faster) are kept, as it
-- divides its old speed out before it puts the new one on.
TOGGLE.SPEED_FIELDS = {"run_velocity", "velocity_min_x", "velocity_max_x", "jump_velocity_x",
  "fly_velocity_x", "fly_speed_max_up", "velocity_min_y"}
TOGGLE.speed = math.floor(tonumber(GlobalsGetValue("cheatgui_speed", "1")) or 1)
if TOGGLE.speed < 1 or TOGGLE.speed > 10 then TOGGLE.speed = 1 end

function TOGGLE.set_speed(k)
  TOGGLE.speed, TOGGLE.speed_failed = k, nil
  GlobalsSetValue("cheatgui_speed", tostring(k))
  GamePrint("Travel speed: x" .. k)
end

-- the player's "cheatgui_speed" store, or nil
function TOGGLE.speed_store(player)
  for _, c in ipairs(EntityGetComponent(player, "VariableStorageComponent") or {}) do
    if ComponentGetValue2(c, "name") == "cheatgui_speed" then return c end
  end
end

-- every frame (TOGGLE.update): puts TOGGLE.speed on the player, if the
-- player has another one
function TOGGLE.speed_update(player)
  local cp = EntityGetFirstComponent(player, "CharacterPlatformingComponent")
  if not cp then return end
  local store = TOGGLE.speed_store(player)
  local now = store and ComponentGetValue2(store, "value_float") or 1
  if not (now >= 1) then now = 1 end
  local want = TOGGLE.speed
  if now == want then return end
  for _, f in ipairs(TOGGLE.SPEED_FIELDS) do
    local v = ComponentGetValue2(cp, f)
    if type(v) ~= "number" then error("the game gave no " .. f) end
    ComponentSetValue2(cp, f, v / now * want)
  end
  if not store then store = EntityAddComponent2(player, "VariableStorageComponent", {name = "cheatgui_speed"}) end
  ComponentSetValue2(store, "value_float", want)
end

-- Added 2026-12-24: Invincible keeps polymorph away. It gives you the
-- game's own polymorph immunity (PROTECTION_POLYMORPH, in a child entity
-- named "cheatgui_no_polymorph") for as long as Invincible is on. The
-- wiki says that immunity is not perfect, so every frame it also takes
-- off any polymorph that builds up on you (wet or drunk) or lands on you
-- (a projectile's effect). With off set (Invincible is off) it only takes
-- its immunity away again; the game's own (from meat) is left alone.
TOGGLE.POLYMORPHS = {POLYMORPH = true, POLYMORPH_RANDOM = true, POLYMORPH_UNSTABLE = true, POLYMORPH_CESSATION = true}
function TOGGLE.no_polymorph(player, off)
  local shield = nil
  for _, c in ipairs(EntityGetAllChildren(player) or {}) do
    if EntityGetName(c) == "cheatgui_no_polymorph" then
      if off or shield then EntityKill(c) else shield = c end
    elseif not off then
      for _, g in ipairs(EntityGetComponent(c, "GameEffectComponent") or {}) do
        if TOGGLE.POLYMORPHS[ComponentGetValue2(g, "effect")] then EntityKill(c) break end
      end
    end
  end
  if off then return end
  for id in pairs(TOGGLE.POLYMORPHS) do
    EntityRemoveStainStatusEffect(player, id)
    EntityRemoveIngestionStatusEffect(player, id)
  end
  if not shield then
    local comp, e = GetGameEffectLoadTo(player, "PROTECTION_POLYMORPH", true)
    if not comp or not e then error("the game gave no polymorph immunity") end
    ComponentSetValue2(comp, "frames", -1)
    EntitySetName(e, "cheatgui_no_polymorph")
  end
end

-- the AbilityComponents of the wands in the player's quick inventory
function TOGGLE.wands(player)
  local list = {}
  for _, child in ipairs(EntityGetAllChildren(player) or {}) do
    if EntityGetName(child) == "inventory_quick" then
      for _, item in ipairs(EntityGetAllChildren(child) or {}) do
        local ability = EntityHasTag(item, "wand")
          and EntityGetFirstComponentIncludingDisabled(item, "AbilityComponent")
        if ability then list[#list + 1] = ability end
      end
    end
  end
  return list
end

function TOGGLE.on(t)
  if t.get then
    local ok, on = pcall(t.get)
    return ok and on == true
  end
  return TOGGLE.state[t.key] == true
end

function TOGGLE.set(t, on)
  if t.set then t.set(on) end
  if not t.get then
    TOGGLE.state[t.key] = on
    GlobalsSetValue("cheatgui_toggle_" .. t.key, on and "1" or "0")
  end
  GamePrint(t.label .. ": " .. (on and "on" or "off"))
end

-- every frame (from _cheat_gui_main); a toggle that fails is switched off
function TOGGLE.update()
  local player = get_player()
  if not player then return end -- polymorphed: nothing to do
  for _, t in ipairs(TOGGLE.list) do
    if t.frame and TOGGLE.state[t.key] then
      local ok, err = pcall(t.frame, player)
      if not ok then
        TOGGLE.state[t.key] = false
        GlobalsSetValue("cheatgui_toggle_" .. t.key, "0")
        print("cheatgui: " .. t.label .. " switched off: " .. tostring(err))
        GamePrint("cheatgui: " .. t.label .. " switched off: " .. tostring(err))
      end
    elseif t.off and not TOGGLE.state[t.key] then
      -- off: takes away what it gave (also after polymorph or a load)
      local ok, err = pcall(t.off, player)
      if not ok and not t.off_failed then
        t.off_failed = true
        print("cheatgui: " .. t.label .. " could not clean up: " .. tostring(err))
      end
    end
  end
  -- travel speed: if it fails, it stops trying until a speed is clicked
  if not TOGGLE.speed_failed then
    local ok, err = pcall(TOGGLE.speed_update, player)
    if not ok then
      TOGGLE.speed_failed = true
      print("cheatgui: travel speed stopped: " .. tostring(err))
      GamePrint("cheatgui: travel speed stopped: " .. tostring(err))
    end
  end
end

function TOGGLE.draw()
  GuiText(gui, 0, 0, "----Toggles----")
  for _, t in ipairs(TOGGLE.list) do
    local on = TOGGLE.on(t)
    if GuiButton(gui, 0, 0, (on and "[x] " or "[ ] ") .. t.label, next_id()) then
      TOGGLE.set(t, not on)
    end
    GuiTooltip(gui, t.label, t.tip)
  end
  GuiLayoutBeginHorizontal(gui, 0, 0)
  GuiText(gui, 0, 0, "Travel speed:")
  for k = 1, 10 do
    if GuiButton(gui, 0, 0, k == TOGGLE.speed and ("[" .. k .. "]") or tostring(k), next_id()) then
      TOGGLE.set_speed(k)
    end
    GuiTooltip(gui, "Travel speed x" .. k, k == 1 and "The game's own speed."
      or ("You walk, levitate and jump sideways " .. k .. " times as fast. Falling stays as it is."))
  end
  GuiLayoutEnd(gui)
end

local function wrap_localized(f)
  local prev_localization = false
  return function()
    localization_widget(31, 3)
    local localization_changed = (prev_localization ~= localization_val.value)
    prev_localization = localization_val.value
    f(localization_changed)
  end
end

-- Added 2026-12-28: stars, on the summon creatures, spells and items pages;
-- 2026-12-29: on the perks, always cast and flasks & pouches pages too.
-- Each name has a star before it, empty, or full when it is starred; a
-- click on the star stars it or takes the star away, and "Starred only:
-- Yes" lists only the starred ones. Each page keeps its stars in its own
-- file in mods/cheatgui, one per line, so they stay for every run.
local STARS = {IMAGE = {[true] = "data/hax/star_full.png", [false] = "data/hax/star_empty.png"},
  HINT = "Nothing starred yet. Starred only: No, then click the star before a name."}
STARS.images = ModDoesFileExist(STARS.IMAGE[true]) and ModDoesFileExist(STARS.IMAGE[false])

-- a page's stars: {file = ..., header = {lines for the top of the file},
-- key = function(opt) (what is written for the option: letters, digits
-- and _ . / - only)}
function STARS.new(s)
  s.widget, s.only = create_radio("Starred only:", {{"Yes", true}, {"No", false}}, 2, 16)
  return setmetatable(s, {__index = STARS})
end

-- the starred keys, from the file (none if there is no file yet)
function STARS.load(s)
  s.on, s.dirty = {}, true
  local f = io and io.open and io.open(s.file, "r")
  if not f then return end
  local text = f:read("*a") or ""
  f:close()
  for line in (text .. "\n"):gmatch("([^\n]*)\n") do
    local key = (line:gsub("\r$", "")):match("^%s*([%w_%./%-]+)%s*$")
    if key then s.on[key] = true end
  end
end

-- the file again: the header, then every starred key (ones not on the page
-- too, so a star made in another version stays)
function STARS.save(s)
  if not (io and io.open) then return false, "cheatgui may not write files here" end
  local f, why = io.open(s.file, "w")
  if not f then return false, tostring(why) end
  local keys = {}
  for key in pairs(s.on) do keys[#keys + 1] = key end
  table.sort(keys)
  local out = {}
  for _, h in ipairs(s.header) do out[#out + 1] = h end
  for _, key in ipairs(keys) do out[#out + 1] = key end
  f:write(table.concat(out, "\n") .. "\n")
  f:close()
  return true
end

function STARS.set(s, opt, on)
  s.on[s.key(opt)] = on or nil
  s.dirty = true
  local ok, why = s:save()
  -- a star that could not be saved stays until the game is closed: the
  -- file is not read again over it
  s.unsaved = not ok
  if not ok then
    GamePrint("cheatgui: could not keep your stars in " .. s.file .. ": " .. tostring(why) .. ". They stay until you close the game.")
  end
end

-- the star before a name (grid_layout calls it in the name's row)
function STARS.button(s, opt)
  local on = s.on[s.key(opt)] == true
  local clicked
  if STARS.images then
    clicked = GuiImageButton(gui, next_id(), 0, 0, "", STARS.IMAGE[on])
  else
    clicked = GuiButton(gui, 0, 0, on and "(*)" or "( )", next_id())
  end
  GuiTooltip(gui, on and "Starred" or "Star it", on and "A click takes the star away."
    or "Starred only: Yes lists the starred ones, in every run.")
  if clicked then s:set(opt, not on) end
end

-- each frame the page is drawn. The file is read again when the page has
-- just been opened (not after a star could not be saved: then this
-- session's stars stay). True when the page's list must be made again:
-- Starred only was switched, or a star changed while it is on.
function STARS.changed(s)
  local now = GameGetFrameNum()
  if not s.on or (now > (s.seen or -10) + 1 and not s.unsaved) then s:load() end
  s.seen = now
  local c = s.only.value ~= s.was_only or (s.only.value and s.dirty)
  s.dirty, s.was_only = false, s.only.value
  return c
end

-- an option with no key (always cast's None) has no star, so Starred only
-- leaves it out
function STARS.passes(s, opt)
  local key = s.key(opt)
  return not s.only.value or (key ~= nil and s.on[key] == true)
end

-- a page like wrap_localized(wrap_paginate(title, options)), with stars;
-- extra() draws more on it. The list is filled again in place, so the page
-- and the typed filter stay. before(), if given, is drawn before the list;
-- it returns true when the names changed, so the list is sorted again.
-- A heading ("-- Liquids --") is listed only above one listed under it.
function STARS.page(s, title, options, extra, before)
  local shown = {}
  local list = wrap_paginate(title, shown)
  for _, opt in ipairs(options) do
    if not opt.heading and s.key(opt) ~= nil then opt.star = function(o) s:button(o) end end
  end
  return wrap_localized(function(changed)
    if before and before() then changed = true end
    if s:changed() then
      for i = #shown, 1, -1 do shown[i] = nil end
      local heading
      for _, opt in ipairs(options) do
        if opt.heading then heading = opt
        elseif s:passes(opt) then
          if heading then shown[#shown + 1], heading = heading, nil end
          shown[#shown + 1] = opt
        end
      end
      changed = true
    end
    list(changed)
    if #shown == 0 and s.only.value then
      GuiLayoutBeginVertical(gui, 1, 11)
      GuiText(gui, 0, 0, STARS.HINT)
      GuiLayoutEnd(gui)
    end
    s.widget(31, 6)
    if extra then extra() end
  end)
end

local gui_grid_ref_panel = Panel{"gui grid ref.", label = "gui grid (for modders)", function()
  breadcrumbs(1, 0)
  for row = 0, 100, 10 do
    for col = 0, 100, 10 do
      GuiLayoutBeginHorizontal(gui, col, row)
      GuiText(gui, 0, 0, ("(%d,%d)"):format(col, row))
      GuiLayoutEnd(gui)
    end
  end
end}

-- Added 2026-12-29: names, the same way on every page. The game's own
-- English text leaves some names in Finnish: every creature, and some
-- items (Kiuaskivi, Ukkoskivi...). data/hax/names_en.lua has their English
-- names (from the Noita wiki), by the game's text key. One "Names:
-- Finnish [English]" switch, on the summon creatures and items pages,
-- picks which is shown on both. Two on a page with the same name each
-- get their id after it: Hound (zombie), Potion (potion_beer).
local NAMES = {}
NAMES.widget, NAMES.english = create_radio("Names:", {{"Finnish", false}, {"English", true}}, 2, 8)
do
  local ok, err = pcall(dofile_once, "data/hax/names_en.lua")
  if not ok or type(NAMES_EN) ~= "table" then
    NAMES.err = "cheatgui: could not read data/hax/names_en.lua: "
      .. tostring(ok and "no NAMES_EN in it" or err) .. ". Names: English shows the Finnish names."
  end
end

-- a page's options: each has ui_name (the game's name), id and key (the
-- game's text key for the name, "$animal_zombie"). This gives each its
-- English name (en) and marks the twins.
function NAMES.prepare(options)
  local EN, seen = type(NAMES_EN) == "table" and NAMES_EN or {}, {}
  for _, opt in ipairs(options) do
    local en = type(opt.key) == "string" and EN[(opt.key:gsub("^%$", ""))]
    opt.en = type(en) == "string" and en ~= "" and en or opt.ui_name
    seen["fi:" .. opt.ui_name] = (seen["fi:" .. opt.ui_name] or 0) + 1
    seen["en:" .. opt.en] = (seen["en:" .. opt.en] or 0) + 1
  end
  for _, opt in ipairs(options) do
    opt.twin, opt.en_twin = seen["fi:" .. opt.ui_name] > 1, seen["en:" .. opt.en] > 1
  end
  return options
end

-- the name shown: the id with Show localized names: No, else the Finnish
-- or English one as Names: says, with the id after a twin's
function NAMES.name(opt)
  if not localization_val.value then return opt.id end
  local en = NAMES.english.value
  local s = en and opt.en or opt.ui_name
  if (en and opt.en_twin) or (not en and opt.twin) then s = s .. " (" .. opt.id .. ")" end
  return s
end

-- a page's Names switch, drawn before its list (STARS.page's before): true
-- when it was switched since this page last drew it (here or on the other
-- page), so the list is sorted again
function NAMES.switch()
  local was
  return function()
    NAMES.widget(31, 9)
    if NAMES.err and not NAMES.said then NAMES.said = true GamePrint(NAMES.err) end
    local c = NAMES.english.value ~= was
    was = NAMES.english.value
    return c
  end
end

local function spawn_item_button(item)
  -- 2026-12-29: an item the game no longer has is said, not made
  if not ModDoesFileExist(item.path) then GamePrint("cheatgui: the game has no " .. item.path) return end
  spawn_item(item.path)
  GamePrint("Spawned " .. NAMES.name(item) .. ".")
end

-- merge special spawns into the base spawnlist
for _, v in ipairs(special_spawnables) do
  table.insert(spawn_list, v)
end

-- generate spawn item options
local spawn_options = {}
-- 2026-12-29: each item's name is looked up once, here (the game's text
-- for "$item_heart"), so A-Z and the typed filter go by the names you see;
-- one with no name shows its file name. Its id is its file name.
for idx, item in ipairs(spawn_list) do
  local id = (item.xml or item.path:match("([^/]+)$") or "item"):gsub("%.xml$", "")
  local name = resolve_localized_name(item.name or "", ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then name = (id:gsub("_", " "):gsub("^%l", string.upper)) end
  spawn_options[idx] = {
    text = NAMES.name, key = item.name,
    path = item.path, id = id, ui_name = name,
    f = spawn_item_button
  }
end
NAMES.prepare(spawn_options)

-- Added 2026-12-23: the spell and perk lists can show only what is not in
-- your Progress yet (-), or only what is (+)
local progress_widget, progress_val = create_radio("Show:", {
  {"All", "all"}, {"Not found (-)", "missing"}, {"Found (+)", "found"}
}, 1, 6)

-- a page like wrap_localized(wrap_paginate(...)) of the options that pass
-- "Show:". The list is made again when the choice changes and when the page
-- is opened, so something found meanwhile moves over.
-- 2026-12-28: stars (STARS.new{...}) for the spells
local function progress_list(title, options, stars)
  local page, mode, last_frame = nil, nil, -10
  if stars then for _, opt in ipairs(options) do opt.star = function(o) stars:button(o) end end end
  return function()
    progress_widget(61, 3)
    if stars then stars.widget(31, 6) end
    local frame = GameGetFrameNum()
    local starred = stars and stars:changed()
    if starred or progress_val.value ~= mode or (mode ~= "all" and frame - last_frame > 1) then
      mode = progress_val.value
      local only = stars and stars.only.value
      local list = options
      if mode ~= "all" or only then
        list = {}
        for _, opt in ipairs(options) do
          if (mode == "all" or has_progress_flag(opt.flag) == (mode == "found")) and (not only or stars:passes(opt)) then
            list[#list + 1] = opt
          end
        end
      end
      if #list == 0 then
        local text = (mode == "found") and "None found yet." or "Nothing left: you have found them all."
        if only then
          text = (mode == "all" or next(stars.on) == nil) and STARS.HINT
            or (mode == "found") and "None of the starred ones is found yet."
            or "Nothing left: you have found all the starred ones."
        end
        page = function()
          breadcrumbs(1, 0)
          GuiLayoutBeginVertical(gui, 1, 11)
          GuiText(gui, 0, 0, text)
          GuiLayoutEnd(gui)
        end
      else
        page = wrap_localized(wrap_paginate(title, list))
      end
    end
    last_frame = frame
    page()
  end
end

-- 2026-12-29: the spells and always cast pages share their stars (one
-- file, read again when either page is opened)
STARS.SPELLS = {
  "# cheatgui: the spells starred on the spells and always cast pages,",
  "# one spell id per line, in lower case (light_bullet is Spark bolt).",
}
always_cast_panel = Panel{"always cast", STARS.new{file = "mods/cheatgui/spells_starred.txt",
  key = function(opt) return opt.id end, header = STARS.SPELLS}:page("Select a spell: ", always_cast_options)}
cards_panel = Panel{"spells", progress_list("Select a spell to spawn:", spell_options,
  STARS.new{file = "mods/cheatgui/spells_starred.txt", key = function(opt) return opt.id end, header = STARS.SPELLS})}
perk_panel = Panel{"perks", progress_list("Select a perk to spawn:", perk_options,
  STARS.new{file = "mods/cheatgui/perks_starred.txt", key = function(opt) return opt.id end, header = {
    "# cheatgui: the perks starred on the perks page,",
    "# one perk id per line, as the game spells it (PROTECTION_FIRE).",
  }})}
-- 2026-12-29: stars; Container: moved to the right (Starred only is at 31,6)
flasks_panel = Panel{"flasks", label = "flasks & pouches", STARS.new{file = "mods/cheatgui/flasks_starred.txt",
  key = function(opt) return opt.id end, header = {
    "# cheatgui: the flasks starred on the flasks & pouches page,",
    "# one material id per line (water, blood, acid...).",
  }}:page("Select a flask to spawn:", potion_options, function()
    quantity_widget(61, 3)
    container_widget(61, 6)
  end)}
-- 2026-12-29: with the Names switch (NAMES)
spawn_panel = Panel{"items", STARS.new{file = "mods/cheatgui/items_starred.txt", key = function(opt) return opt.path end, header = {
    "# cheatgui: the items starred on the items page,",
    "# one item file per line (data/entities/...xml).",
  }}:page("Select an item to spawn:", spawn_options, nil, NAMES.switch())}

-- Added 2026-12-28: summon creatures. The list is data/hax/creatures.lua:
-- every creature in the game's Progress list, made from the game's own
-- files. A click puts the creature (1, 3, 5 or 10 of it) in open space
-- beside you: right, left, further out, a bit up; at your feet only if
-- there is no room. With "As friends" each one gets the game's own charm
-- for good, so it fights on your side. Every one it makes is tagged
-- "cheatgui_summoned", for [Remove summoned].
local SUMMON = {count = 1, friends = false, options = {},
  SPOTS = {{40, 0}, {-40, 0}, {60, 0}, {-60, 0}, {80, 0}, {-80, 0}, {40, -24}, {-40, -24}, {0, -30}}}
-- 2026-12-28: Names: Finnish [English]; since 2026-12-29 the one switch
-- (NAMES) that the items page has too
-- 2026-12-28: its stars (STARS) are kept in mods/cheatgui/summon_starred.txt
SUMMON.stars = STARS.new{file = "mods/cheatgui/summon_starred.txt", key = function(opt) return opt.id end, header = {
  "# cheatgui: the creatures starred on the summon creatures page,",
  "# one creature id per line (its file name in data/entities/animals).",
}}
do
  local ok, err = pcall(dofile_once, "data/hax/creatures.lua")
  if not ok or type(CREATURES) ~= "table" then
    SUMMON.err = "cheatgui: could not read data/hax/creatures.lua: " .. tostring(ok and "no CREATURES in it" or err)
  end
  for i, c in ipairs(type(CREATURES) == "table" and CREATURES or {}) do
    SUMMON.options[i] = {
      text = function(opt) return NAMES.name(opt) .. (opt.boss and " (boss)" or "") end,
      sort_text = NAMES.name,
      ui_name = resolve_localized_name(c.name, c.id), key = c.name,
      id = c.id, path = c.path, boss = c.boss,
      f = function(opt) SUMMON.make(opt) end,
    }
  end
  -- English names, and the id after a name two creatures share (zombie and
  -- zombie_weak are both Hurtta; in English Veska, Molari and Mokke are all
  -- Goalkeeper)
  NAMES.prepare(SUMMON.options)
end

-- the open spots beside (x, y), in SPOTS order: room for a body, and no
-- wall between you and it
function SUMMON.spots(x, y)
  local free = {}
  for _, d in ipairs(SUMMON.SPOTS) do
    local sx, sy = x + d[1], y + d[2]
    if _box_free(sx, sy) and not RaytraceSurfaces(x, y - 6, sx, sy - 6) then free[#free + 1] = {sx, sy} end
  end
  return free
end

function SUMMON.make(opt)
  local player = get_player()
  if not player then GamePrint("cheatgui: no player to summon for.") return end
  if not ModDoesFileExist(opt.path) then GamePrint("cheatgui: the game has no " .. opt.path) return end
  local x, y = EntityGetTransform(player)
  local spots = SUMMON.spots(x, y)
  local made = 0
  for i = 1, SUMMON.count do
    local spot = spots[(i - 1) % math.max(#spots, 1) + 1] or {x, y}
    local e = EntityLoad(opt.path, spot[1], spot[2])
    if e and e ~= 0 then
      made = made + 1
      EntityAddTag(e, "cheatgui_summoned")
      if SUMMON.friends then
        local charm = GetGameEffectLoadTo(e, "CHARM", true)
        if charm then ComponentSetValue2(charm, "frames", -1) end
      end
    end
  end
  local name = NAMES.name(opt)
  if made == 0 then GamePrint("cheatgui: the game made no " .. name .. ".") return end
  local msg = "Summoned " .. (made > 1 and (made .. " x ") or "") .. name .. (SUMMON.friends and ", as friends" or "")
  if #spots == 0 then msg = msg .. ", at your feet: there is no open space beside you" end
  msg = msg .. "."
  if opt.boss then msg = msg .. " Bosses may act oddly away from their own place." end
  GamePrint(msg)
end

-- [Remove summoned]: every one near enough to be loaded
function SUMMON.remove()
  local l = EntityGetWithTag("cheatgui_summoned") or {}
  for _, e in ipairs(l) do EntityKill(e) end
  GamePrint(#l == 0 and "None of the creatures you summoned is near you."
    or ("Removed " .. #l .. (#l == 1 and " creature" or " creatures") .. " you summoned."))
end

-- how many, as friends, remove: right of the page, above the list
function SUMMON.controls()
  GuiLayoutBeginHorizontal(gui, 61, 3)
  GuiText(gui, 0, 0, "How many:")
  for _, n in ipairs{1, 3, 5, 10} do
    if GuiButton(gui, 0, 0, n == SUMMON.count and ("[" .. n .. "]") or tostring(n), next_id()) then SUMMON.count = n end
    GuiTooltip(gui, "Summon " .. n, "A click makes " .. n .. " of the creature.")
  end
  GuiLayoutEnd(gui)
  GuiLayoutBeginHorizontal(gui, 61, 6)
  if GuiButton(gui, 0, 0, (SUMMON.friends and "[x]" or "[ ]") .. " As friends", next_id()) then
    SUMMON.friends = not SUMMON.friends
  end
  GuiTooltip(gui, "As friends", "Each one gets the game's charm, for good: it fights for you.")
  GuiLayoutEnd(gui)
  GuiLayoutBeginHorizontal(gui, 61, 9)
  if GuiButton(gui, 0, 0, ("[Remove summoned (%d)]"):format(#(EntityGetWithTag("cheatgui_summoned") or {})), next_id()) then
    SUMMON.remove()
  end
  GuiTooltip(gui, "Remove", "Takes away every creature you summoned near you (no loot).")
  GuiLayoutEnd(gui)
end

SUMMON.page = SUMMON.stars:page("Click a creature to summon it:", SUMMON.options, SUMMON.controls, NAMES.switch())
SUMMON.panel = Panel{"creatures", label = "summon creatures", function()
  if SUMMON.err then
    breadcrumbs(1, 0)
    GuiLayoutBeginVertical(gui, 1, 11)
    GuiText(gui, 0, 0, SUMMON.err)
    GuiLayoutEnd(gui)
    return
  end
  SUMMON.page()
end}

wands_panel = Panel{"wands", function()
  grid_panel("Select a wand to spawn:", wand_options)
end}

info_panel = Panel{"info bar", function()
  breadcrumbs(1, 0)
  GuiLayoutBeginVertical(gui, 1, 11)
  for idx, winfo in ipairs(_all_info_widgets) do
    local wname, w = unpack(winfo)
    local enabled = _info_widgets[wname] ~= nil
    local text = w:text()
    if enabled then
      if GuiButton(gui, 0, 0, "[*] " .. text, next_id() ) then
        remove_info_widget(wname)
      end
    else
      if GuiButton(gui, 0, 0, "[ ] " .. text, next_id() ) then
        GamePrint("Adding " .. wname .. " to info bar (minimize cheatgui to see)")
        add_info_widget(wname, w)
      end
    end
  end
  GuiLayoutEnd(gui)
end}

local fungal_conv = {from="blood", to="blood"}
local fungal_index

local function choose_fungal_material(mat)
  if not mat.id then return end -- a "-- Liquids --" style heading
  fungal_conv[fungal_index] = mat.id
  prev_panel()
end

local fungal_material_panel = Panel{"material",
  wrap_localized(wrap_paginate("Select a material: ", potion_options, nil, choose_fungal_material))}

-- Changed 2026-12-22 and 2026-12-23: the fungal panel. Left: shift count,
-- timer, [Do shift #N now], links, and which flask the last column and that
-- button go by. Right: all 20 shifts of this run, worked out with the game's
-- own fungal_shift script (data/hax/fungal.lua). Names follow "Show
-- localized names": Yes = the names the game shows, No = the internal ids.
local FUNGAL = {
  max_shifts = 20,
  cooldown = 60*60*5, -- the game waits 5 minutes (in frames) between shifts
  -- stands in for "a flask of X" while you hold nothing: it is in neither of
  -- the game's lists, so it shows which side a held flask would take
  stand_in = "magic_liquid_hp_regeneration",
  row_h = 10, gap = 8,
  left_name_w = 110, -- material names on the left are cut to this width
  names = {}, -- name cache
  tables = {}, -- worked-out tables, one per flask and name mode
  -- what the last column and [Do shift] go by: "hand" (whatever is in your
  -- hand, as the game does), "none", or the entity id of a flask or pouch
  use = "hand",
  HEAD = {0.6, 0.85, 1.0}, DONE = {0.55, 0.55, 0.55}, NEXT = {1.0, 0.85, 0.35},
  hints = {
    "(+) = already happened this run, yellow = the next one.",
    "X = what is in your flask or pouch. Pick one on the left to see it.",
    "Hover a cell to see every material it changes.",
  },
}

-- the name of a material id, as "Show localized names" says
function FUNGAL.name(id)
  local key = (localization_val.value and "n:" or "s:") .. id
  if FUNGAL.names[key] then return FUNGAL.names[key] end
  local name = id
  if localization_val.value then
    local t = CellFactory_GetType(id)
    local ui = (t and t >= 0) and CellFactory_GetUIName(t) or ""
    local text = (ui ~= "") and GameTextGetTranslatedOrNot(ui) or ""
    -- the game's names are partly lower case ("toxic sludge")
    if text ~= "" then name = text:gsub("^%l", string.upper) end
  end
  FUNGAL.names[key] = name
  return name
end

-- "Water +2" for the table and "Water, Brine, Chilly water" for the tooltip:
-- the shift's own name first, each name once. Also returns the two parts of
-- the short text, "Water" and " +2".
function FUNGAL.from_text(froms, label)
  local names, seen = {}, {}
  for _, m in ipairs({label, unpack(froms)}) do
    local n = FUNGAL.name(m)
    if not seen[n] then seen[n] = true; names[#names + 1] = n end
  end
  local more = (#names > 1) and (" +" .. (#names - 1)) or ""
  return names[1] .. more, table.concat(names, ", "), names[1], more
end

-- a table cell "first +N -> to"; FUNGAL.fit cuts "first", never the result
function FUNGAL.cell(first, more, to)
  return {text = first .. more .. " -> " .. to, first = first, more = more, to = to}
end

function FUNGAL.sig(froms, to)
  if not froms then return "none" end
  return table.concat(froms, ",") .. ">" .. to
end

-- text cut to at most w pixels, ending in ".." when cut
function FUNGAL.clip(text, w)
  if (GuiGetTextDimensions(gui, text)) <= w then return text end
  local s = text
  while #s > 1 and (GuiGetTextDimensions(gui, s .. "..")) > w do s = s:sub(1, -2) end
  return (s:gsub("%s+$", "")) .. ".."
end

-- shares room pixels between two texts a and b pixels wide: one under half
-- of it stays whole and the other gets the rest
function FUNGAL.share(a, b, room)
  if a + b <= room then return a, b end
  local half = math.floor(room / 2)
  if a <= half then return a, room - a end
  if b <= half then return room - b, b end
  return half, room - half
end

-- a cell's text at most w pixels wide. "first +N -> to" keeps " +N -> " and
-- cuts the longer of the two names ("Chaotic poly.. -> Water")
function FUNGAL.fit_cell(cell, w)
  if (GuiGetTextDimensions(gui, cell.text)) <= w then return cell.text end
  if cell.to then
    local room = w - (GuiGetTextDimensions(gui, cell.more .. " -> "))
    if room >= 30 then
      local wf, wt = FUNGAL.share((GuiGetTextDimensions(gui, cell.first)),
        (GuiGetTextDimensions(gui, cell.to)), room)
      return FUNGAL.clip(cell.first, wf) .. cell.more .. " -> " .. FUNGAL.clip(cell.to, wt)
    end
  end
  return FUNGAL.clip(cell.text, w)
end

-- works out the 20 rows of the table; held is the material id in your hand,
-- 0 for none
function FUNGAL.build(held)
  local stand_in = held
  if held == 0 then stand_in = CellFactory_GetType(FUNGAL.stand_in) end
  local stand_in_id = (stand_in and stand_in > 0) and CellFactory_GetName(stand_in) or nil
  local t = {rows = {}}
  if held ~= 0 then
    local held_name = FUNGAL.name(CellFactory_GetName(held))
    t.held_head = "Holding " .. held_name
    t.held_tip = "holding " .. held_name
  else
    t.held_head = "Holding a flask/pouch of X"
    t.held_tip = "holding a flask or pouch"
  end
  for i = 1, FUNGAL.max_shifts do
    local row = {num = "#" .. i}
    local froms, to, label = fungal_predict_shift(i - 1, 0)
    if froms then
      local _, long, first, more = FUNGAL.from_text(froms, label)
      row.plain = FUNGAL.cell(first, more, FUNGAL.name(to))
      row.plain_tip = long .. " -> " .. FUNGAL.name(to)
    else
      row.plain, row.plain_tip = {text = "nothing"}, "Nothing would change."
    end
    local hfroms, hto, hlabel = nil, nil, nil
    if stand_in_id then hfroms, hto, hlabel = fungal_predict_shift(i - 1, stand_in) end
    if not hfroms then
      row.held, row.held_tip, row.held_dim = {text = "nothing"}, "Nothing would change.", true
    elseif FUNGAL.sig(hfroms, hto) == FUNGAL.sig(froms, to) then
      row.held, row.held_dim = {text = "same as without"}, true
      row.held_tip = "A flask or pouch in your hand changes nothing for this shift."
    elseif held == 0 and hto == stand_in_id then
      local _, long, first, more = FUNGAL.from_text(hfroms, hlabel)
      row.held = FUNGAL.cell(first, more, "X")
      row.held_tip = long .. " -> X, what is in your flask or pouch (gold: a random cheap material)"
    elseif held == 0 and #hfroms == 1 and hfroms[1] == stand_in_id then
      row.held = FUNGAL.cell("X", "", FUNGAL.name(hto))
      row.held_tip = "X, what is in your flask or pouch -> " .. FUNGAL.name(hto)
    else
      local _, long, first, more = FUNGAL.from_text(hfroms, hlabel)
      row.held = FUNGAL.cell(first, more, FUNGAL.name(hto))
      row.held_tip = long .. " -> " .. FUNGAL.name(hto)
    end
    t.rows[i] = row
  end
  -- each column as wide as its widest text
  t.heads = {"Shift", "Done", "Holding nothing", t.held_head}
  t.widths = {}
  for c = 1, 4 do t.widths[c] = (GuiGetTextDimensions(gui, t.heads[c])) end
  for _, row in ipairs(t.rows) do
    local cells = {row.num, "(+)", row.plain.text, row.held.text}
    for c = 1, 4 do t.widths[c] = math.max(t.widths[c], (GuiGetTextDimensions(gui, cells[c]))) end
  end
  t.cols = {0}
  for c = 2, 4 do t.cols[c] = t.cols[c - 1] + t.widths[c - 1] + FUNGAL.gap end
  return t
end

-- fits table t into avail pixels: when it is wider, the two shift columns are
-- cut short (their tooltips keep the whole text). Sets t.x (column offsets),
-- t.shown (the texts to draw) and t.fit_width.
function FUNGAL.fit(t, avail)
  avail = math.floor(avail)
  if t.fit_for == avail then return end
  t.fit_for = avail
  local room = math.max(avail - t.cols[3] - FUNGAL.gap, 80)
  local w3, w4 = FUNGAL.share(t.widths[3], t.widths[4], room)
  local clip = FUNGAL.clip
  t.x = {t.cols[1], t.cols[2], t.cols[3], t.cols[3] + w3 + FUNGAL.gap}
  t.shown = {heads = {t.heads[1], t.heads[2], clip(t.heads[3], w3), clip(t.heads[4], w4)},
    rows = {}, hints = {}}
  for i, row in ipairs(t.rows) do
    t.shown.rows[i] = {FUNGAL.fit_cell(row.plain, w3), FUNGAL.fit_cell(row.held, w4)}
  end
  t.fit_width = t.x[4] + w4
  for i, hint in ipairs(FUNGAL.hints) do
    t.shown.hints[i] = clip(hint, math.max(avail, 80))
    t.fit_width = math.max(t.fit_width, (GuiGetTextDimensions(gui, t.shown.hints[i])))
  end
end

-- draws the table with its top left corner at x0, y0 (gui coordinates);
-- iteration = shifts done so far
function FUNGAL.draw(x0, y0, iteration)
  local t = FUNGAL.table
  local s = t.shown
  local function cell(c, y, text, color)
    if color then GuiColorSetForNextWidget(gui, color[1], color[2], color[3], 1) end
    GuiText(gui, x0 + t.x[c], y, text)
  end
  for c = 1, 4 do cell(c, y0, s.heads[c], FUNGAL.HEAD) end
  for i, row in ipairs(t.rows) do
    local y = y0 + i * FUNGAL.row_h
    local done = i <= iteration
    local color = nil
    if done then color = FUNGAL.DONE elseif i == iteration + 1 then color = FUNGAL.NEXT end
    cell(1, y, row.num, color)
    cell(2, y, done and "(+)" or "(-)", color)
    cell(3, y, s.rows[i][1], color)
    GuiTooltip(gui, "Shift " .. row.num .. ", holding nothing", row.plain_tip)
    cell(4, y, s.rows[i][2], color or (row.held_dim and FUNGAL.DONE or nil))
    GuiTooltip(gui, "Shift " .. row.num .. ", " .. t.held_tip, row.held_tip)
  end
  local y = y0 + (#t.rows + 1) * FUNGAL.row_h + 4
  for i, hint in ipairs(s.hints) do
    GuiText(gui, x0, y + (i - 1) * FUNGAL.row_h, hint)
  end
end

-- Changed 2026-12-23: the convert-by-hand cheat has its own page now
local fungal_convert_panel = Panel{"convert", function()
  breadcrumbs(1, 0)
  localization_widget(31, 3)
  GuiLayoutBeginVertical(gui, 1, 12)
  GuiText(gui, 0, 0, "Turns all of one material into another, right now.")
  GuiText(gui, 0, 0, "A plain cheat: not a fungal shift, and not one of your 20.")
  GuiText(gui, 0, 0, " ")
  if GuiButton(gui, 0, 0, "FROM: " .. FUNGAL.name(fungal_conv.from), next_id()) then
    fungal_index = "from"
    enter_panel(fungal_material_panel)
  end
  if GuiButton(gui, 0, 0, "TO: " .. FUNGAL.name(fungal_conv.to), next_id()) then
    fungal_index = "to"
    enter_panel(fungal_material_panel)
  end
  if GuiButton(gui, 0, 0, "[Convert now]", next_id()) then
    if fungal_conv.from == fungal_conv.to then
      GamePrint("cheatgui: pick two different materials first")
    else
      GamePrint("Converting " .. FUNGAL.name(fungal_conv.from) .. " -> " .. FUNGAL.name(fungal_conv.to))
      fungal_force_convert(fungal_conv.from, fungal_conv.to)
    end
  end
  GuiLayoutEnd(gui)
end}

local fungal_panel = Panel{"fungal", label = "fungal shifts", function()
  breadcrumbs(1, 0)
  localization_widget(31, 3)
  local iteration = tonumber(GlobalsGetValue("fungal_shift_iteration", "0")) or 0
  local last = tonumber(GlobalsGetValue("fungal_shift_last_frame", "-1000000")) or -1000000
  local wait = last + FUNGAL.cooldown - GameGetFrameNum()
  -- held = the material the last column and [Do shift] go by; as_if = what
  -- [Do shift] tells the game is in your hand (nil = let the game look)
  local hand = fungal_held_material()
  local items_ok, items = pcall(fungal_inventory_items)
  if not items_ok then items = {} end
  local held, as_if = hand, nil
  if FUNGAL.use == "none" then
    held, as_if = 0, 0
  elseif FUNGAL.use ~= "hand" then
    held = nil
    for _, it in ipairs(items) do
      if it.item == FUNGAL.use then held = it.mat end
    end
    if held then as_if = held else FUNGAL.use, held = "hand", hand end -- it is gone
  end
  local key = held .. "|" .. tostring(localization_val.value) .. "|"
    .. tostring(SessionNumbersGetValue("NEW_GAME_PLUS_COUNT"))
  local t = FUNGAL.tables[key]
  if not t then
    t = FUNGAL.build(held)
    FUNGAL.tables[key] = t
  end
  FUNGAL.table = t

  local left_w = 0
  local function line(text, is_button)
    left_w = math.max(left_w, (GuiGetTextDimensions(gui, text)))
    if is_button then return GuiButton(gui, 0, 0, text, next_id()) end
    GuiText(gui, 0, 0, text)
  end
  local function mat_name(mat)
    return FUNGAL.clip(FUNGAL.name(CellFactory_GetName(mat)), FUNGAL.left_name_w)
  end
  GuiLayoutBeginVertical(gui, 1, 12)
  line(("Shifts done: %d of %d"):format(math.min(iteration, FUNGAL.max_shifts), FUNGAL.max_shifts))
  if iteration >= FUNGAL.max_shifts then
    line("No shifts left this run")
  elseif wait > 0 then
    local secs = math.ceil(wait / 60)
    line(("Next shift possible in %d:%02d"):format(math.floor(secs / 60), secs % 60))
  else
    line("Next shift: ready when you trip")
  end
  local next_row = t.rows[iteration + 1]
  if next_row then
    -- the yellow row; with a flask, the last column if it differs
    local will_do = next_row.plain.text
    if held ~= 0 and not next_row.held_dim then will_do = next_row.held.text end
    local clicked = line(("[Do shift #%d now]"):format(iteration + 1), true)
    GuiTooltip(gui, "Shift #" .. (iteration + 1) .. " now, "
      .. (held ~= 0 and t.held_tip or "holding nothing"), will_do)
    if clicked then
      local done, why = fungal_shift_now(as_if)
      if not done then GamePrint("cheatgui: no fungal shift: " .. tostring(why)) end
    end
    if FUNGAL.use == "hand" then
      line("  (the yellow row)")
    else
      line("  (yellow row, as if holding " .. (held ~= 0 and mat_name(held) or "nothing") .. ")")
    end
  end
  if line("[Reset shift timer]", true) then
    GlobalsSetValue("fungal_shift_last_frame", "-1000000")
  end
  if line("[Fungal shift spots ->]", true) then
    enter_panel(fungal_tp_panel)
  end
  if line("[Convert any material ->]", true) then
    enter_panel(fungal_convert_panel)
  end
  line(" ")
  line("Shift as if holding:")
  local function choice(label, use)
    if line((FUNGAL.use == use and "[*] " or "[ ] ") .. label, true) then FUNGAL.use = use end
  end
  choice("Your hand: " .. (hand ~= 0 and mat_name(hand) or "no flask or pouch"), "hand")
  choice("Nothing", "none")
  for _, it in ipairs(items) do
    choice(mat_name(it.mat) .. " " .. it.kind .. (it.in_hand and " (in hand)" or ""), it.item)
  end
  GuiLayoutEnd(gui)

  local sw, sh = GuiGetScreenDimensions(gui)
  local left_edge = sw * 0.01 + left_w + 12
  FUNGAL.fit(t, sw - 6 - left_edge)
  FUNGAL.draw(math.max(left_edge, sw - 6 - t.fit_width), sh * 0.12, iteration)
end}


console_panel = Panel{"console", function()
  breadcrumbs(1, 0)
  GuiLayoutBeginVertical(gui, 1, 11)
  if console_connected then
    if GuiButton( gui, 0, 0, "[Close console host]", next_id() ) then
      close_console_connections()
      console_connected = false
    end
  else
    if GuiButton( gui, 0, 0, "[Open console host]", next_id() ) then
      listen_console_connections()
      console_connected = true
    end
  end
  if GuiButton( gui, 0, 0, "[Open new console]", next_id() ) then
    open_console()
  end
  GuiText(gui, 0, 0, " ") -- just a spacer
  GuiText(gui, 0, 0, "----Active connections (click to close)----")
  local conns = get_console_connections()
  local sorted_conns = {}
  for addr, client in pairs(conns) do
    table.insert(sorted_conns, addr)
  end
  table.sort(sorted_conns)
  for _, addr in ipairs(sorted_conns) do
    local conn = conns[addr] or {stat_out=-1, stat_in=-1}
    local text = ("%s [in: %d, out: %d]"):format(addr, conn.stat_in or 0, conn.stat_out or 0)
    if GuiButton( gui, 0, 0, text, next_id() ) then
      if conns[addr] then conns[addr]:close() end
    end
  end
  GuiLayoutEnd(gui)
end}

-- Added 2026-12-23: the perks that are coming. The game makes one list of
-- perks per world seed (perk_get_spawn_order in data/scripts/perks/perk.lua,
-- which cheatgui loads too). Each Holy Mountain takes the next few from the
-- front of that list when the mountain is first made (perk_spawn_many,
-- TEMPLE_NEXT_PERK_INDEX), and the reroll machine takes them from the back
-- (perk_reroll_perks, TEMPLE_REROLL_PERK_INDEX). This page copies those
-- loops, and changes nothing in the game.
-- The perks you click are a plan: the page works out what comes after as if
-- you took them, the way perk_pickup and the perks' own code do it (stacking
-- counts, Extra Perk, Gamble, perks that rule out others).
local PERKS = {groups = 7, rerolls = 5, show_rerolls = false, row_h = 10,
  HEAD = {0.6, 0.85, 1.0}, NOW = {1.0, 0.85, 0.35}, PICK = {0.45, 1.0, 0.45},
  GONE = {0.55, 0.55, 0.55}, GAMBLE = {0.85, 0.65, 1.0},
  by_id = {}, plan = {}, plan_n = 0}
for _, p in ipairs(perk_list) do PERKS.by_id[p.id] = p end

-- `count` perks from deck[idx] on, step +1 (a mountain) or -1 (a reroll),
-- as the game's loops take them: "" (picked already) is skipped, and the
-- list wraps around. deck is used up: pass a fresh copy, as the game makes
-- the list again for each mountain and each reroll. Returns the perks, the
-- next index, and where in the list each perk was.
function PERKS.take(deck, idx, count, step)
  local got, at = {}, {}
  for _ = 1, count do
    local id = deck[idx]
    local guard = 0
    while (id == nil or id == "") and guard <= #deck + 1 do
      deck[idx] = "LEGGY_FEET" -- as the game does
      idx = idx + step
      if idx > #deck then idx = 1 elseif idx <= 0 then idx = #deck end
      id = deck[idx]
      guard = guard + 1
    end
    if id == nil or id == "" then break end
    got[#got + 1], at[#at + 1] = id, idx
    idx = idx + step
    if idx > #deck then idx = 1 elseif idx <= 0 then idx = #deck end
  end
  return got, idx, at
end

function PERKS.copy(t)
  local c = {}
  for i, v in ipairs(t) do c[i] = v end
  return c
end

-- the perk id of a perk lying in the world
function PERKS.id_of(e)
  for _, c in ipairs(EntityGetComponentIncludingDisabled(e, "VariableStorageComponent") or {}) do
    if ComponentGetValue2(c, "name") == "perk_id" then return ComponentGetValue2(c, "value_string") end
  end
end

-- A "sim" is the game as the plan would have it: how often each perk is
-- taken (counts, only those the plan changed), perks per mountain (count)
-- and the front of the list (idx).
function PERKS.taken(sim, id)
  if sim.counts[id] then return sim.counts[id] end
  return tonumber(GlobalsGetValue("PERK_PICKED_" .. id .. "_PICKUP_COUNT", "0")) or 0
end

-- the game's list as it is with the sim's counts. The game reads the counts
-- with GlobalsGetValue, so while it makes the list that is answered from
-- the sim (and put back right after: nothing in the game changes).
function PERKS.deck(sim)
  if sim.deck then return sim.deck end
  local real, counts = GlobalsGetValue, sim.counts
  if next(counts) then
    GlobalsGetValue = function(key, default)
      local id = type(key) == "string" and key:match("^PERK_PICKED_(.+)_PICKUP_COUNT$")
      if id and counts[id] then return tostring(counts[id]) end
      return real(key, default)
    end
  end
  local ok, deck = pcall(perk_get_spawn_order)
  GlobalsGetValue = real
  if not ok then error(deck, 0) end
  sim.deck = deck
  return deck
end

function PERKS.copy_sim(sim)
  local c = {counts = {}, count = sim.count, idx = sim.idx, deck = sim.deck}
  for k, v in pairs(sim.counts) do c.counts[k] = v end
  return c
end

-- what taking a perk does to what comes later, as perk_pickup and the perk's
-- own code do it: its count (and that of the perks it rules out) goes up,
-- Extra Perk makes the mountains one bigger, and Gamble takes perks from the
-- front of the list until it has 2 that are not Gamble, and you get those
-- too (perk_gamble_spawn.lua). Returns what Gamble gave, as perks for the
-- page.
function PERKS.pick(sim, id)
  local p = PERKS.by_id[id]
  sim.counts[id] = PERKS.taken(sim, id) + 1
  for _, other in ipairs(p and p.remove_other_perks or {}) do
    sim.counts[other] = PERKS.taken(sim, other) + 1
  end
  sim.deck = nil
  if id == "EXTRA_PERK" then sim.count = sim.count + 1 end
  if id ~= "GAMBLE" then return nil end
  local got, tries = {}, 0
  while #got < 2 and tries < 50 do
    tries = tries + 1
    local ids
    ids, sim.idx = PERKS.take(PERKS.copy(PERKS.deck(sim)), sim.idx, 1, 1)
    if ids[1] == nil then break end
    if ids[1] ~= "GAMBLE" then
      local t = PERKS.token(sim, ids[1])
      t.note = "Gamble gives you this one. " .. t.note
      got[#got + 1] = t
      PERKS.pick(sim, ids[1])
    end
  end
  return got
end

-- a perk on the page. key: how the plan knows it ("e" and the entity for a
-- perk lying in the world, "f" or "r" and its place in the list for one to
-- come or from a reroll); nil: not clickable.
function PERKS.token(sim, id, key)
  local p, n = PERKS.by_id[id], PERKS.taken(sim, id)
  local note = ""
  if p and p.stackable then
    note = p.stackable_maximum and ("Stacks, up to %d times."):format(p.stackable_maximum) or "Stacks."
    note = note .. (" Taken before this: %d."):format(n)
  elseif p then
    note = (n > 0) and "You have it already (it does not stack)." or "Does not stack: once per run."
  end
  return {id = id, key = key, note = note}
end

-- worked out again twice a second (picking a perk changes the list), and
-- right away when the plan changes
function PERKS.update()
  local now = GameGetFrameNum()
  if PERKS.made and now >= PERKS.made_frame and now - PERKS.made_frame < 30 then return end
  local sim = {counts = {},
    count = tonumber(GlobalsGetValue("TEMPLE_PERK_COUNT", "3")) or 3,
    idx = tonumber(GlobalsGetValue("TEMPLE_NEXT_PERK_INDEX", "1")) or 1}
  local deck = PERKS.deck(sim)
  local made = {count = sim.count, groups = {}, rerolls = {}}
  -- perks lying in the world now (made already), left to right
  local lying = {}
  for _, e in ipairs(EntityGetWithTag("perk") or {}) do
    local id = PERKS.id_of(e)
    if id then lying[#lying + 1] = {id = id, x = (EntityGetTransform(e)), e = e} end
  end
  table.sort(lying, function(a, b) return a.x < b.x end)
  -- a reroll makes as many perks as are lying there (all of them go); with
  -- none lying here, the rerolls are those of the next mountain
  made.n = (#lying > 0) and #lying or sim.count
  local ridx = tonumber(GlobalsGetValue("TEMPLE_REROLL_PERK_INDEX", tostring(#deck))) or #deck
  local done = tonumber(GlobalsGetValue("TEMPLE_PERK_REROLL_COUNT", "0")) or 0
  local from_rerolls = {}
  for r = 1, PERKS.rerolls do
    local got, at
    got, ridx, at = PERKS.take(PERKS.copy(deck), ridx, made.n, -1)
    local line = {}
    for i, id in ipairs(got) do
      line[i] = PERKS.token(sim, id, "r" .. at[i])
      from_rerolls[#from_rerolls + 1] = line[i]
    end
    made.rerolls[r] = {perks = line, cost = 200 * 2 ^ (done + r - 1)}
  end
  -- the planned pick of a group (the one clicked last), and what taking it
  -- does to the sim; Gamble shows what it would give if taken
  local keep = {}
  local function settle(g, also)
    local pick
    for _, list in ipairs{g.perks, also or {}} do
      for _, t in ipairs(list) do
        local want = PERKS.plan[t.key]
        if want and want.id == t.id and not keep[t.key] and (pick == nil or want.n > PERKS.plan[pick.key].n) then
          pick = t
        end
      end
    end
    for _, list in ipairs{g.perks, also or {}} do
      for _, t in ipairs(list) do
        if t.id == "GAMBLE" and t ~= pick then t.gamble = PERKS.pick(PERKS.copy_sim(sim), "GAMBLE") end
        if pick and t ~= pick then t.gone = true end
      end
    end
    if pick then
      keep[pick.key], pick.picked = PERKS.plan[pick.key], true
      g.gamble = PERKS.pick(sim, pick.id)
    end
    made.groups[#made.groups + 1] = g
  end
  if #lying > 0 then
    local g = {here = true, perks = {}}
    for i, p in ipairs(lying) do g.perks[i] = PERKS.token(sim, p.id, "e" .. p.e) end
    settle(g, from_rerolls)
  end
  for m = 1, PERKS.groups do
    local g = {number = m, perks = {}}
    local got, at
    got, sim.idx, at = PERKS.take(PERKS.copy(PERKS.deck(sim)), sim.idx, sim.count, 1)
    for i, id in ipairs(got) do g.perks[i] = PERKS.token(sim, id, "f" .. at[i]) end
    settle(g, (m == 1 and #lying == 0) and from_rerolls or nil)
  end
  -- a planned perk that is not there any more (taken, or moved off the
  -- page) leaves the plan
  PERKS.plan = keep
  PERKS.made, PERKS.made_frame = made, now
end

function PERKS.click(t)
  if PERKS.plan[t.key] then
    PERKS.plan[t.key] = nil
  else
    PERKS.plan_n = PERKS.plan_n + 1
    PERKS.plan[t.key] = {id = t.id, n = PERKS.plan_n}
  end
  PERKS.made = nil
end

function PERKS.name(id)
  local p = PERKS.by_id[id]
  if not (p and localization_val.value) then return id end
  local n = GameTextGetTranslatedOrNot(p.ui_name or id)
  if n == "" or n:sub(1, 1) == "$" then return id end
  return n
end

function PERKS.desc(id)
  local p = PERKS.by_id[id]
  local d = p and p.ui_description and GameTextGetTranslatedOrNot(p.ui_description) or ""
  if d:sub(1, 1) == "$" then return "" end
  return d
end

function PERKS.ordinal(n)
  local suffix = ({"st", "nd", "rd"})[n] or "th"
  return n .. suffix
end

-- tooltips do not wrap by themselves
function PERKS.wrap(s, n)
  n = n or 60
  local out = {}
  for para in (s .. "\n"):gmatch("(.-)\n") do
    local line = ""
    for word in para:gmatch("%S+") do
      if line ~= "" and #line + 1 + #word > n then
        out[#out + 1], line = line, word
      else
        line = (line == "") and word or (line .. " " .. word)
      end
    end
    out[#out + 1] = line
  end
  return table.concat(out, "\n")
end

function PERKS.tip(t)
  local lines = {}
  local d = PERKS.desc(t.id)
  if d ~= "" then lines[#lines + 1] = PERKS.wrap(d) end
  if t.note ~= "" then lines[#lines + 1] = t.note end
  if t.gamble then
    local names = {}
    for i, g in ipairs(t.gamble) do names[i] = PERKS.name(g.id) end
    lines[#lines + 1] = PERKS.wrap("Take it here and you also get: " .. table.concat(names, " and ") .. ".")
  end
  if t.key then
    lines[#lines + 1] = t.picked and "In your plan. Click again to take it out."
      or "Click: plan to take this one."
  end
  return table.concat(lines, "\n")
end

-- a label, then the perks after it (hover one to see what it does, click it
-- to plan it), going on to more lines when the screen is too narrow.
-- Returns the next line's y.
function PERKS.line(x0, x1, y, label, tokens, color, label_tip)
  local sw = GuiGetScreenDimensions(gui)
  if color then GuiColorSetForNextWidget(gui, color[1], color[2], color[3], 1) end
  GuiText(gui, x0, y, label)
  if label_tip then GuiTooltip(gui, label_tip[1], PERKS.wrap(label_tip[2])) end
  local x = x1
  if #tokens == 0 then GuiText(gui, x, y, "(none)") end
  for i, t in ipairs(tokens) do
    local name = PERKS.name(t.id)
    local text = (t.picked and ("[" .. name .. "]") or name) .. ((i < #tokens) and ", " or "")
    local w = GuiGetTextDimensions(gui, text)
    if x > x1 and x + w > sw - 4 then
      x, y = x1, y + PERKS.row_h
    end
    local c = t.picked and PERKS.PICK or t.gone and PERKS.GONE or color
    if c then GuiColorSetForNextWidget(gui, c[1], c[2], c[3], 1) end
    if t.key then
      if GuiButton(gui, x, y, text, next_id()) then PERKS.click(t) end
    else
      GuiText(gui, x, y, text)
    end
    GuiTooltip(gui, name, PERKS.tip(t))
    x = x + w
  end
  return y + PERKS.row_h
end

local perk_forecast_panel = Panel{"next perks", wrap_localized(function()
  breadcrumbs(1, 0)
  local sw, sh = GuiGetScreenDimensions(gui)
  local x0, y = sw * 0.01, sh * 0.11
  local ok, err = pcall(PERKS.update)
  if not ok then
    GuiText(gui, x0, y, "cheatgui could not work out the perks: " .. tostring(err))
    return
  end
  local m, h = PERKS.made, PERKS.row_h
  GuiText(gui, x0, y, "Perks to come, from this world's seed, as the game will make them.")
  GuiTooltip(gui, "Where this comes from", PERKS.wrap("The game's own perk list for this seed. Perks you have picked are left out, and so are stackable perks you have taken as often as they allow. Gamble takes perks from the same list."))
  y = y + h
  GuiText(gui, x0, y, ("Each Holy Mountain takes the next %d when it is made, which is when you come near it."):format(m.count))
  y = y + h
  local plan_text = "Click the perks you will take: what comes after changes to match."
  GuiText(gui, x0, y, plan_text)
  GuiTooltip(gui, "Your plan", PERKS.wrap("Click a perk to plan taking it, and the mountains after it are worked out as if you had: Gamble takes 2 more perks from the front of the list and gives them to you, Extra Perk makes the mountains after it one bigger, and a stackable perk taken as often as it allows (or a perk ruled out by one you take) does not come again. One perk per mountain: clicking another one there moves the pick. Nothing in the game changes."))
  if next(PERKS.plan) then
    local x = x0 + GuiGetTextDimensions(gui, plan_text) + 8
    if x + GuiGetTextDimensions(gui, "[Clear the plan]") > sw - 4 then
      x, y = x0, y + h
    end
    if GuiButton(gui, x, y, "[Clear the plan]", next_id()) then
      PERKS.plan, PERKS.made = {}, nil
    end
  end
  y = y + h + 4
  local x1 = x0 + 30
  for _, g in ipairs(m.groups) do
    if g.here then
      local label = "Near you now: "
      y = PERKS.line(x0, x0 + GuiGetTextDimensions(gui, label), y, label, g.perks, PERKS.NOW,
        {"Made already", "These perks are lying in the world near you, most likely in the Holy Mountain you are in. The mountains below come after them."})
    else
      y = PERKS.line(x0, x1, y, PERKS.ordinal(g.number), g.perks, (g.number == 1) and PERKS.HEAD or nil)
    end
    if g.gamble then
      local label = "Gamble gives you: "
      y = PERKS.line(x1, x1 + GuiGetTextDimensions(gui, label), y, label, g.gamble, PERKS.GAMBLE)
    end
  end
  y = y + 4
  if GuiButton(gui, x0, y, PERKS.show_rerolls and "[Hide what rerolls give]" or "[Show what rerolls give]", next_id()) then
    PERKS.show_rerolls = not PERKS.show_rerolls
  end
  GuiTooltip(gui, "Rerolls", PERKS.wrap("What the reroll machine in a Holy Mountain gives, one reroll after another. It takes perks from the other end of the same list, so rerolling does not change the mountains to come. Click a perk there to plan rerolling until it comes and taking it."))
  y = y + h + 2
  if PERKS.show_rerolls then
    GuiText(gui, x0, y, ("Each reroll swaps all %d perks %s for these:"):format(m.n,
      (m.groups[1] and m.groups[1].here) and "near you" or "of the next mountain"))
    y = y + h
    local labels, lw = {}, 0
    for r, rr in ipairs(m.rerolls) do
      labels[r] = ("%s reroll (%d gold)"):format(PERKS.ordinal(r), rr.cost)
      lw = math.max(lw, GuiGetTextDimensions(gui, labels[r]))
    end
    for r, rr in ipairs(m.rerolls) do
      y = PERKS.line(x0, x0 + lw + 8, y, labels[r], rr.perks, nil)
    end
  end
  GuiText(gui, x0, y + 4, "Hover a perk to see what it does; click it to plan taking it.")
end)}

-- Added 2026-12-23: wand recipes. One click makes a whole wand: the stats,
-- the look and every spell in its own slot (gaps kept), all uses full.
-- The recipes are the wands in data/hax/wand_recipes.lua (the 4 of the
-- 2026-12-21 run) and the ones saved with the page's button, which go one
-- per line into mods/cheatgui/wand_recipes_saved.txt and stay for every run.
local RECIPES = {file = "mods/cheatgui/wand_recipes_saved.txt", row_h = 11, fits = {}}
RECIPES.HEADER = {
  "# cheatgui wand recipes, saved with [Save the wand in your hand].",
  "# One wand per line, the fields split by ';': name; mana; mana charge;",
  "# slots; casts; recharge; cast delay; shuffle (1/0); spread; speed;",
  "# wand name; sprite; sprite x; sprite y; tip x; tip y; always casts;",
  "# spells slot by slot (',' between, empty slots left blank); saved on.",
  "# Times are in frames (60 a second).",
}

-- the spell the game knows by this id, or nil
function RECIPES.spell(id)
  if not RECIPES.by_id then
    RECIPES.by_id = {}
    for _, a in ipairs(actions) do RECIPES.by_id[a.id] = a end
  end
  return RECIPES.by_id[id]
end

function RECIPES.spell_name(id)
  local a = RECIPES.spell(id)
  if not a then return id .. " (unknown)" end
  if localization_val.value then
    local n = resolve_localized_name(a.name or id)
    if n and n ~= "" then return n end
  end
  return id:lower()
end

function RECIPES.num(v)
  v = tonumber(v) or 0
  if v == math.floor(v) then return ("%d"):format(v) end
  return ("%.2f"):format(v)
end

-- a recipe with every field there (one edited by hand may lack some)
function RECIPES.fill(r, i)
  r.name = tostring(r.name or ("Wand " .. i))
  r.spells = type(r.spells) == "table" and r.spells or {}
  r.always = type(r.always) == "table" and r.always or {}
  for n, v in ipairs(r.spells) do r.spells[n] = tostring(v) end
  for n, v in ipairs(r.always) do r.always[n] = tostring(v) end
  local defaults = {mana = 1000, recharge = 500, slots = math.max(#r.spells, 1), cast = 1,
    reload = 20, delay = 10, spread = 0, speed = 1}
  for k, v in pairs(defaults) do r[k] = tonumber(r[k]) or v end
  r.shuffle = (r.shuffle == true or r.shuffle == 1)
  for _, k in ipairs{"note", "line", "entity"} do
    if r[k] ~= nil then r[k] = tostring(r[k]) end
  end
  return r
end

-- the groups of recipes in data/hax/wand_recipes.lua (WAND_RECIPES, the
-- wands of a run, and FUN_WAND_RECIPES), each {title, list}
function RECIPES.groups()
  if RECIPES.base == nil then
    RECIPES.base = {}
    local ok, err = pcall(dofile_once, "data/hax/wand_recipes.lua")
    if not ok then RECIPES.base_err = tostring(err) end
    for _, src in ipairs{{WAND_RECIPES, "Your recipes:"}, {FUN_WAND_RECIPES, "Fun ones:"}} do
      if type(src[1]) == "table" then
        local g = {title = tostring(src[1].title or src[2]), list = {}}
        for i, r in ipairs(src[1]) do
          if type(r) == "table" then g.list[#g.list + 1] = RECIPES.fill(r, i) end
        end
        RECIPES.base[#RECIPES.base + 1] = g
      end
    end
    if ok and #RECIPES.base == 0 then RECIPES.base_err = "it has no WAND_RECIPES" end
  end
  return RECIPES.base
end

-- "1 spell", "8 spells"
function RECIPES.n_spells(n) return n .. ((n == 1) and " spell" or " spells") end

function RECIPES.count(r)
  local c = 0
  for _, id in ipairs(r.spells) do if id ~= "" then c = c + 1 end end
  return c
end

-- "Add mana x4, Reduce recharge time x2, empty, Chainsaw"
function RECIPES.summary(r)
  local parts, i, n = {}, 1, #r.spells
  while i <= n do
    local id, j = r.spells[i], i
    while j < n and r.spells[j + 1] == id do j = j + 1 end
    local name = (id == "") and "empty" or RECIPES.spell_name(id)
    if j > i then name = name .. " x" .. (j - i + 1) end
    parts[#parts + 1] = name
    i = j + 1
  end
  return table.concat(parts, ", ")
end

function RECIPES.tip(r)
  if r.entity then return RECIPES.tip_spells(r, r.note or "A wand the game itself has.") end
  local s = ("%s slots, casts %s, cast delay %.2f s, recharge %.2f s, mana %s, mana charge %s, spread %s, %s"):format(
    RECIPES.num(r.slots), RECIPES.num(r.cast), r.delay / 60, r.reload / 60, RECIPES.num(r.mana),
    RECIPES.num(r.recharge), RECIPES.num(r.spread), r.shuffle and "shuffles" or "no shuffle")
  if r.speed ~= 1 then s = s .. ", projectile speed x" .. RECIPES.num(r.speed) end
  return RECIPES.tip_spells(r, s .. ".")
end

-- the tooltip from the spells on
function RECIPES.tip_spells(r, s)
  if #r.always > 0 then
    local l = {}
    for i, id in ipairs(r.always) do l[i] = RECIPES.spell_name(id) end
    s = s .. " Always casts: " .. table.concat(l, ", ") .. "."
  end
  s = s .. " Spells, slot by slot: " .. (#r.spells > 0 and RECIPES.summary(r) or "none") .. "."
  if not r.entity and type(r.note) == "string" and r.note ~= "" then s = s .. " " .. r.note end
  if r.saved_on and r.saved_on ~= "" then s = s .. " Saved on " .. r.saved_on .. "." end
  return PERKS.wrap(s .. " Click: make it at your feet.", 60)
end

-- s cut to w pixels, with "..." when it is cut
function RECIPES.fit(s, w)
  local key = s .. "|" .. w
  if RECIPES.fits[key] then return RECIPES.fits[key] end
  local out = s
  if GuiGetTextDimensions(gui, s) > w then
    out = s
    while #out > 0 and GuiGetTextDimensions(gui, out .. "...") > w do out = out:sub(1, -2) end
    out = out:gsub("[, ]+$", "") .. "..."
  end
  RECIPES.fits[key] = out
  return out
end

-- makes the wand of recipe r at x, y; gives the wand, the number of spells
-- put in and the ones left out
function RECIPES.make(r, x, y)
  local wand
  if r.entity then
    -- the game's own wand: its file gives the look, the name and the stats
    if not ModDoesFileExist(r.entity) then error("the game has no " .. r.entity) end
    wand = EntityLoad(r.entity, x, y)
  else
    wand = RECIPES.build(r, x, y)
  end
  return RECIPES.fill_spells(r, wand, x, y)
end

-- a wand made by cheatgui's wand builder, then given the recipe's name and look
function RECIPES.build(r, x, y)
  local always = {}
  for _, id in ipairs(r.always) do if RECIPES.spell(id) then always[#always + 1] = id end end
  local wand = build_gun(x, y, {
    deck_capacity = r.slots, actions_per_round = r.cast, reload_time = r.reload,
    shuffle_deck_when_empty = r.shuffle and 1 or 0, fire_rate_wait = r.delay,
    spread_degrees = r.spread, speed_multiplier = r.speed,
    mana_max = r.mana, mana_charge_speed = r.recharge, always_casts = always,
  })
  if not wand or wand == 0 then error("the wand builder made no wand") end
  local ability = EntityGetFirstComponentIncludingDisabled(wand, "AbilityComponent")
  if ability and r.ui_name and r.ui_name ~= "" then ComponentSetValue2(ability, "ui_name", r.ui_name) end
  local s = r.sprite
  if s and s.file and s.file ~= "" and ModDoesFileExist(s.file) then
    SetWandSprite(wand, ability, s.file, s.x or 0, s.y or 0, s.tip_x or 0, s.tip_y or 0)
  end
  return wand
end

-- puts the recipe's spells into the wand, each in its slot
function RECIPES.fill_spells(r, wand, x, y)
  if not wand or wand == 0 then error("no wand was made") end
  local put, left = 0, {}
  for slot, id in ipairs(r.spells) do
    if id ~= "" then
      if slot > r.slots then
        left[#left + 1] = id .. " (no slot " .. slot .. ")"
      elseif not RECIPES.spell(id) then
        left[#left + 1] = id .. " (unknown)"
      else
        local card = CreateItemActionEntity(id, x, y)
        if card and card ~= 0 then
          EntityAddChild(wand, card)
          EntitySetComponentsWithTagEnabled(card, "enabled_in_world", false)
          local item = EntityGetFirstComponentIncludingDisabled(card, "ItemComponent")
          if item then ComponentSetValue2(item, "inventory_slot", slot - 1, 0) end
          put = put + 1
        end
      end
    end
  end
  for _, id in ipairs(r.entity and {} or r.always) do
    if not RECIPES.spell(id) then left[#left + 1] = id .. " (unknown, always cast)" end
  end
  return wand, put, left
end

-- makes the wands at the player's feet, side by side
function RECIPES.spawn(list)
  local player = get_player()
  if not player then
    GamePrint("cheatgui: no player to make the wand for.")
    return
  end
  local x, y = EntityGetTransform(player)
  for i, r in ipairs(list) do
    local ok, wand, put, left = pcall(RECIPES.make, r, x + (i - (#list + 1) / 2) * 12, y)
    if not ok then
      GamePrint("cheatgui: could not make " .. r.name .. ": " .. tostring(wand))
    elseif put == 0 and #left == 0 then
      GamePrint("Made " .. r.name .. ".")
    elseif #left > 0 then
      GamePrint(("Made %s with %s. Left out: %s"):format(r.name, RECIPES.n_spells(put), table.concat(left, ", ")))
    else
      GamePrint(("Made %s with %s."):format(r.name, RECIPES.n_spells(put)))
    end
  end
end

-- the recipe of a wand in the game
function RECIPES.from_wand(wand)
  local ab = EntityGetFirstComponentIncludingDisabled(wand, "AbilityComponent")
  if not ab then return nil end
  local function gun(f) return ComponentObjectGetValue2(ab, "gun_config", f) end
  local function act(f) return ComponentObjectGetValue2(ab, "gunaction_config", f) end
  local shuffle = gun("shuffle_deck_when_empty")
  local r = {
    mana = ComponentGetValue2(ab, "mana_max"), recharge = ComponentGetValue2(ab, "mana_charge_speed"),
    cast = gun("actions_per_round"), reload = gun("reload_time"), delay = act("fire_rate_wait"),
    spread = act("spread_degrees"), speed = act("speed_multiplier"), shuffle = (shuffle == true or shuffle == 1),
    ui_name = ComponentGetValue2(ab, "ui_name"), always = {}, spells = {},
  }
  local spr = EntityGetFirstComponentIncludingDisabled(wand, "SpriteComponent", "item")
  local hot = EntityGetFirstComponentIncludingDisabled(wand, "HotspotComponent", "shoot_pos")
  r.sprite = {file = "", x = 0, y = 0, tip_x = 0, tip_y = 0}
  if spr then
    r.sprite.file = ComponentGetValue2(spr, "image_file")
    r.sprite.x, r.sprite.y = ComponentGetValue2(spr, "offset_x"), ComponentGetValue2(spr, "offset_y")
  end
  if hot then r.sprite.tip_x, r.sprite.tip_y = ComponentGetValue2(hot, "offset") end
  local cards = {}
  for n, c in ipairs(EntityGetAllChildren(wand) or {}) do
    local ia = EntityGetFirstComponentIncludingDisabled(c, "ItemActionComponent")
    local ic = EntityGetFirstComponentIncludingDisabled(c, "ItemComponent")
    if ia and ic then
      local id = ComponentGetValue2(ia, "action_id")
      if ComponentGetValue2(ic, "permanently_attached") then
        r.always[#r.always + 1] = id
      else
        cards[#cards + 1] = {slot = ComponentGetValue2(ic, "inventory_slot") or 0, n = n, id = id}
      end
    end
  end
  r.slots = (gun("deck_capacity") or 0) - #r.always
  -- in slot order; a card whose slot is taken goes to the next free one
  table.sort(cards, function(a, b) if a.slot ~= b.slot then return a.slot < b.slot end return a.n < b.n end)
  local taken, last = {}, 0
  for _, c in ipairs(cards) do
    local s = math.max(1, c.slot + 1)
    while taken[s] do s = s + 1 end
    taken[s], last = c.id, math.max(last, s)
  end
  for s = 1, last do r.spells[s] = taken[s] or "" end
  return r
end

function RECIPES.split(s)
  local l = {}
  for v in ((s or "") .. ","):gmatch("([^,]*),") do l[#l + 1] = v:match("^%s*(.-)%s*$") end
  while #l > 0 and l[#l] == "" do l[#l] = nil end
  return l
end

function RECIPES.to_line(r)
  local function clean(v) return (tostring(v or ""):gsub("[;,\r\n]", " ")) end
  local s = r.sprite or {}
  return table.concat({clean(r.name), tostring(r.mana), tostring(r.recharge), tostring(r.slots),
    tostring(r.cast), tostring(r.reload), tostring(r.delay), r.shuffle and "1" or "0", tostring(r.spread),
    tostring(r.speed), clean(r.ui_name), clean(s.file), tostring(s.x or 0), tostring(s.y or 0),
    tostring(s.tip_x or 0), tostring(s.tip_y or 0), table.concat(r.always, ","), table.concat(r.spells, ","),
    clean(r.saved_on)}, ";")
end

function RECIPES.from_line(line)
  local f = {}
  for v in (line .. ";"):gmatch("([^;]*);") do f[#f + 1] = v:match("^%s*(.-)%s*$") end
  if #f < 18 then return nil end
  local function n(i) return tonumber(f[i]) end
  local r = {name = f[1], mana = n(2), recharge = n(3), slots = n(4), cast = n(5), reload = n(6),
    delay = n(7), shuffle = (f[8] == "1"), spread = n(9), speed = n(10), ui_name = f[11],
    sprite = {file = f[12], x = n(13) or 0, y = n(14) or 0, tip_x = n(15) or 0, tip_y = n(16) or 0},
    always = {}, spells = RECIPES.split(f[18]), saved_on = f[19] or ""}
  for _, id in ipairs(RECIPES.split(f[17])) do if id ~= "" then r.always[#r.always + 1] = id end end
  for _, k in ipairs{"mana", "recharge", "slots", "cast", "reload", "delay", "spread", "speed"} do
    if not r[k] then return nil end
  end
  if r.name == "" then r.name = "Saved wand" end
  return r
end

-- the saved file, line by line ({text, r} with r nil for other lines); a
-- new file starts with the help lines
function RECIPES.load_saved()
  RECIPES.lines, RECIPES.saved = {}, {}
  local f = io and io.open and io.open(RECIPES.file, "r")
  local text = ""
  if f then
    text = f:read("*a") or ""
    f:close()
  end
  if not text:find("%S") then
    for _, h in ipairs(RECIPES.HEADER) do RECIPES.lines[#RECIPES.lines + 1] = {text = h} end
    return
  end
  for line in (text .. "\n"):gmatch("([^\n]*)\n") do
    line = line:gsub("\r$", "")
    local r = (line:find("%S") and not line:find("^%s*#")) and RECIPES.from_line(line) or nil
    RECIPES.lines[#RECIPES.lines + 1] = {text = line, r = r}
    if r then RECIPES.saved[#RECIPES.saved + 1] = r end
  end
  while #RECIPES.lines > 0 and RECIPES.lines[#RECIPES.lines].text == "" do RECIPES.lines[#RECIPES.lines] = nil end
end

-- (changed 2026-12-29) a line read from the file is written back as it was
-- read, so a save, delete or rename leaves the other lines alone; only a
-- wand saved since the page was opened (no text yet) is made from its recipe
function RECIPES.write_saved()
  if not (io and io.open) then return false, "cheatgui may not write files here" end
  local out = {}
  for _, l in ipairs(RECIPES.lines) do out[#out + 1] = (l.r and l.text == "") and RECIPES.to_line(l.r) or l.text end
  local f, why = io.open(RECIPES.file, "w")
  if not f then return false, tostring(why) end
  local wrote, werr = f:write(table.concat(out, "\n") .. "\n")
  f:close()
  -- (a write that fails gives nil and why; a file that worked gives itself)
  if wrote == nil and werr ~= nil then return false, tostring(werr) end
  return true
end

function RECIPES.save_held()
  local player = get_player()
  local inv = player and EntityGetFirstComponentIncludingDisabled(player, "Inventory2Component")
  local item = inv and ComponentGetValue2(inv, "mActiveItem")
  if not item or item == 0 or not EntityHasTag(item, "wand") then
    GamePrint("cheatgui: take the wand you want to save in your hand first (close this menu to switch).")
    return
  end
  local r = RECIPES.from_wand(item)
  if not r then
    GamePrint("cheatgui: that wand could not be read.")
    return
  end
  local function same(a)
    local x = {}
    for k, v in pairs(a) do x[k] = v end
    x.name, x.saved_on = "", ""
    return RECIPES.to_line(x)
  end
  for _, s in ipairs(RECIPES.saved) do
    if same(s) == same(r) then
      GamePrint("cheatgui: this wand is saved already, as " .. s.name .. ".")
      return
    end
  end
  local top = 0
  for _, s in ipairs(RECIPES.saved) do top = math.max(top, tonumber(s.name:match("^Saved (%d+)$")) or 0) end
  r.name = "Saved " .. (top + 1)
  r.saved_on = (os and os.date) and os.date("%Y-%m-%d %H:%M") or ""
  local had = #RECIPES.lines
  RECIPES.lines[#RECIPES.lines + 1] = {text = "", r = r}
  local ok, why = RECIPES.write_saved()
  if not ok then
    RECIPES.lines[had + 1] = nil
    GamePrint("cheatgui: could not save the wand: " .. why)
    return
  end
  RECIPES.saved[#RECIPES.saved + 1] = r
  GamePrint(("Saved the wand in your hand as %s (%s)."):format(r.name, RECIPES.n_spells(RECIPES.count(r))))
end

function RECIPES.delete(r)
  local keep_lines, keep = {}, {}
  for _, l in ipairs(RECIPES.lines) do if l.r ~= r then keep_lines[#keep_lines + 1] = l end end
  local old = RECIPES.lines
  RECIPES.lines = keep_lines
  local ok, why = RECIPES.write_saved()
  if not ok then
    RECIPES.lines = old
    GamePrint("cheatgui: could not delete it: " .. why)
    return
  end
  for _, s in ipairs(RECIPES.saved) do if s ~= r then keep[#keep + 1] = s end end
  RECIPES.saved = keep
  GamePrint("Deleted the recipe " .. r.name .. ".")
end

-- Added 2026-12-29: [rename] on a saved wand. The name is typed into
-- RECIPES.rename_box (no Shift needed, Shift gives capitals; it needs the
-- keyboard reader). Enter or [save] writes the file, [cancel] or leaving
-- the page keeps the old name.
RECIPES.NAME_MAX = 32
RECIPES.rename_box = {value = "", caps = true}
function RECIPES.rename_box.on_change(self)
  local limit = self.limit or RECIPES.NAME_MAX
  if #self.value > limit then self.value = self.value:sub(1, limit) end
end
function RECIPES.rename_box.on_hit_enter(self) RECIPES.rename_done(true) end
function RECIPES.rename_box.on_lose_focus(self) RECIPES.renaming = nil end

-- a name the file can keep: no ';' or ',' (they split the fields), no '#'
-- at the start (a comment line), no spaces at the ends
function RECIPES.clean_name(s)
  local out = tostring(s or ""):gsub("[;,\r\n]", " "):gsub("^[%s#]+", ""):gsub("%s+$", "")
  return out
end

function RECIPES.rename_start(r)
  if not _keyboard_present then return end
  RECIPES.confirm = nil
  RECIPES.rename_box.value = r.name
  RECIPES.rename_box.limit = math.max(RECIPES.NAME_MAX, #r.name)
  set_type_target(RECIPES.rename_box)
  RECIPES.renaming = r
end

function RECIPES.rename_done(keep)
  local r = RECIPES.renaming
  RECIPES.renaming = nil
  set_type_target(nil)
  if not (keep and r) then return end
  local line
  for _, l in ipairs(RECIPES.lines or {}) do if l.r == r then line = l end end
  if not line then return end
  local name = RECIPES.clean_name(RECIPES.rename_box.value)
  if name == "" then
    GamePrint("cheatgui: the new name is empty, so it stays " .. r.name .. ".")
    return
  end
  if name == r.name then return end
  -- only the name changes: the rest of the line stays as the file has it
  local old, old_text = r.name, line.text
  r.name = name
  if line.text ~= "" then line.text = name .. (line.text:match("^[^;]*(;.*)$") or "") end
  local ok, why = RECIPES.write_saved()
  if not ok then
    r.name, line.text = old, old_text
    GamePrint("cheatgui: could not rename it: " .. why)
    return
  end
  GamePrint(("Renamed %s to %s."):format(old, name))
end

-- one recipe: [name] and its spells; saved ones get [rename] and [delete]
-- at the end ([save] and [cancel] while you rename it). Every row has the
-- same buttons in every frame, so the GUI ids do not move.
function RECIPES.row(x0, y, r, can_delete)
  local sw = GuiGetScreenDimensions(gui)
  local editing = can_delete and RECIPES.renaming == r
  local label = "[" .. (editing and (RECIPES.rename_box.value .. "_") or r.name) .. "]"
  local tip = RECIPES.tip(r)
  if GuiButton(gui, x0, y, label, next_id()) and not editing then RECIPES.spawn({r}) end
  if editing then
    GuiTooltip(gui, "Rename " .. r.name, PERKS.wrap("Type the new name, up to " .. RECIPES.NAME_MAX .. " characters. Hold Shift for a capital letter. Backspace takes off the last letter. Enter or [save] keeps it, [cancel] leaves the old name."))
  else
    GuiTooltip(gui, r.name, tip)
  end
  local x, right = x0 + GuiGetTextDimensions(gui, label) + 6, sw - 4
  if can_delete then
    local sure = not editing and RECIPES.confirm == r and GameGetFrameNum() <= (RECIPES.confirm_until or 0)
    local del = editing and "[cancel]" or (sure and "[Really delete?]" or "[delete]")
    -- with [rename], [delete] starts at the same place in every frame and
    -- [Really delete?] grows to the right, so it never covers [rename]
    right = right - GuiGetTextDimensions(gui, _keyboard_present and "[Really delete?]" or del)
    if GuiButton(gui, right, y, del, next_id()) then
      if editing then
        RECIPES.rename_done(false)
      elseif sure then
        RECIPES.confirm = nil
        RECIPES.delete(r)
      else
        RECIPES.confirm, RECIPES.confirm_until = r, GameGetFrameNum() + 180
      end
    end
    if editing then
      GuiTooltip(gui, "Cancel", "Keeps the old name, " .. r.name .. ".")
    else
      GuiTooltip(gui, "Delete " .. r.name, "Takes it out of the saved recipes. Click twice to delete.")
    end
    if _keyboard_present then
      local ren = editing and "[save]" or "[rename]"
      right = right - 6 - GuiGetTextDimensions(gui, ren)
      if GuiButton(gui, right, y, ren, next_id()) then
        if editing then RECIPES.rename_done(true) else RECIPES.rename_start(r) end
      end
      if editing then
        GuiTooltip(gui, "Save the name", PERKS.wrap("Renames it in the list and in " .. RECIPES.file .. "."))
      else
        GuiTooltip(gui, "Rename " .. r.name, PERKS.wrap("Click, then type the new name. The old name is there first: Backspace takes it off. Hold Shift for a capital letter. Enter or [save] keeps the new name."))
      end
    end
    right = right - 8
  end
  local text = r.line or (RECIPES.n_spells(RECIPES.count(r)) .. ": " .. RECIPES.summary(r))
  GuiText(gui, x, y, RECIPES.fit(text, right - x))
  GuiTooltip(gui, r.name, tip)
  return y + RECIPES.row_h
end

RECIPES.panel = Panel{"wand recipes", wrap_localized(function()
  breadcrumbs(1, 0)
  local sw, sh = GuiGetScreenDimensions(gui)
  local x0, y, h = sw * 0.01, sh * 0.11, RECIPES.row_h
  -- the saved file is read again each time the page is opened
  local now = GameGetFrameNum()
  if not RECIPES.saved or now > (RECIPES.shown or -10) + 1 then
    if RECIPES.renaming then RECIPES.rename_done(false) end
    RECIPES.load_saved()
  end
  RECIPES.shown = now
  local groups = RECIPES.groups()
  GuiText(gui, x0, y, "Click a wand to make it at your feet: its stats, its look, every spell in its slot.")
  GuiTooltip(gui, "Wand recipes", PERKS.wrap("Each wand is made new: full mana, and spells with few uses (Black Hole...) have all their uses. Hover a wand to see its stats and all its spells."))
  y = y + h + 4
  if RECIPES.base_err then
    GuiText(gui, x0, y, RECIPES.fit("data/hax/wand_recipes.lua could not be read: " .. RECIPES.base_err, sw - x0 - 4))
    y = y + h + 6
  end
  for _, g in ipairs(groups) do
    GuiText(gui, x0, y, g.title)
    y = y + h
    for _, r in ipairs(g.list) do y = RECIPES.row(x0, y, r, false) end
    if #g.list > 1 then
      if GuiButton(gui, x0, y, ("[Make all %d]"):format(#g.list), next_id()) then RECIPES.spawn(g.list) end
      GuiTooltip(gui, "Make all", "All of them at your feet, side by side.")
      y = y + h
    end
    y = y + 6
  end
  GuiText(gui, x0, y, "Saved in the game (kept for every run):")
  y = y + h
  for _, r in ipairs(RECIPES.saved) do y = RECIPES.row(x0, y, r, true) end
  if #RECIPES.saved == 0 then
    GuiText(gui, x0, y, "None yet.")
    y = y + h
  end
  if GuiButton(gui, x0, y, "[Save the wand in your hand]", next_id()) then RECIPES.save_held() end
  GuiTooltip(gui, "Save the wand in your hand", PERKS.wrap("Makes a recipe of the wand you hold: its stats, its look and its spells in their slots. It is added to the list above and kept in " .. RECIPES.file .. ", so it is there in every run."))
  y = y + h + 4
  GuiText(gui, x0, y, "Hover a wand to see all its spells.")
end)}

local main_panels = {
  perk_panel, perk_forecast_panel, cards_panel, flasks_panel, wands_panel, spawn_panel,
  SUMMON.panel, builder_panel, RECIPES.panel, health_panel, money_panel,
  teleport_panel, fungal_panel, info_panel, gui_grid_ref_panel
}

if _keyboard_present then table.insert(main_panels, console_panel) end

local function draw_main_panels()
  for idx, panel in ipairs(main_panels) do
    -- label (2026-12-23): a longer name for this menu; breadcrumbs use .name
    if GuiButton( gui, 0, 0, (panel.label or panel.name) .. "->", next_id() ) then
      enter_panel(panel)
    end
  end
end

-- Changed 2026-12-23: three columns, menus / one click / toggles
menu_panel = Panel{CHEATGUI_TITLE, function()
  breadcrumbs(1, 0)
  GuiLayoutBeginVertical( gui, 1, 11 )
  GuiText(gui, 0, 0, "----Menus----")
  draw_main_panels()
  GuiLayoutEnd(gui)
  GuiLayoutBeginVertical( gui, 24, 11 )
  GuiText(gui, 0, 0, "----One click----")
  draw_extra_buttons()
  GuiLayoutEnd(gui)
  GuiLayoutBeginVertical( gui, 52, 11 )
  TOGGLE.draw()
  GuiLayoutEnd(gui)
end}

register_cheat_button("[edit wands everywhere]", function()
  spawn_perk("EDIT_WANDS_EVERYWHERE", get_player())
end, "Gives you the perk: edit wands anywhere, not only in Holy Mountains.")

register_cheat_button("[refill spell uses]", function()
  GameRegenItemActionsInPlayer(get_player())
end, "Spells with limited uses (bombs, black holes...) get all their uses back.")

register_cheat_button("[full heal]", function() quick_heal() end, "Back to full health.")

register_cheat_button("[end fungal trip]", function()
  EntityRemoveIngestionStatusEffect(get_player(), "TRIP" )
end, "Stops the Tripping effect (and the fungal shift it would bring).")

register_cheat_button("[reset fungal shift timer]", function()
  GlobalsSetValue("fungal_shift_last_frame", "-1000000")
end, "Your next trip can shift at once, without the 5 minute wait.")

-- Changed 2026-12-23: there is no orb_12.xml in the game (it tried 0..13),
-- and it asks for a second click within 3 seconds: picked-up orbs stay in
-- your Progress for good. Tourist mode moved to the toggles.
local orb_spawn_armed = -1000
register_cheat_button(function()
  if GameGetFrameNum() - orb_spawn_armed < 180 then return "[spawn 13 orbs: click again]" end
  return "[spawn 13 orbs]"
end, function()
  local now = GameGetFrameNum()
  if now - orb_spawn_armed >= 180 then orb_spawn_armed = now return end
  orb_spawn_armed = -1000
  local x, y = get_player_pos()
  for n, id in ipairs{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13} do
    EntityLoad(("data/entities/items/orbs/orb_%02d.xml"):format(id), x + (n - 1) * 15, y - (n - 1) * 5)
  end
end, "Orbs of True Knowledge 0-11 and 13, next to you. Picking one up counts in your Progress.")

if _keyboard_present then
  register_cheat_button("[open console]", function()
    open_console()
    enter_panel(console_panel)
  end)
end

enter_panel(menu_panel)

-- widgets
local function StatsWidget(dispname, keyname, extra_pad)
  local width = math.ceil(#dispname * 0.9) + (extra_pad or 3)
  return {
    text = function()
      return ("%s: %s"):format(dispname, StatsGetValue(keyname) or "?")
    end,
    on_click = function()
      goto_subpanel(info_panel)
    end,
    width = width
  }
end

register_widget("playtime", StatsWidget("Playtime", "playtime_str", 6))
register_widget("visited", StatsWidget("Visited", "places_visited"))
register_widget("gold", StatsWidget("Gold", "gold_all"))
register_widget("hearts", StatsWidget("Hearts", "heart_containers"))
register_widget("items", StatsWidget("Items", "items"))
register_widget("projectiles", StatsWidget("Shot", "projectiles_shot", 3))
register_widget("kicks", StatsWidget("Kicked", "kicks"))
register_widget("kills", StatsWidget("Kills", "enemies_killed"))
register_widget("damage", StatsWidget("Damage taken", "damage_taken"))
register_widget("frame", {
  text = function()
    return ("Frame: %08d"):format(GameGetFrameNum())
  end,
  on_click = function()
    goto_subpanel(info_panel)
  end,
  width = 16
})

register_widget("position", {
  text = function()
    local x, y = get_player_pos()
    return ("X: %d, Y: %d"):format(x, y)
  end,
  on_click = function()
    goto_subpanel(info_panel)
  end,
  width = 15
})

local localize_alchemy = false

for _, recipe in ipairs{"LC", "AP"} do
  local maxwidth = math.max(
    #(alchemy_combos[recipe][true]), 
    #(alchemy_combos[recipe][false])
  )

  register_widget(recipe, {
    text = function()
      return ("%s: %s"):format(recipe, alchemy_combos[recipe][localize_alchemy])
    end,
    on_click = function()
      localize_alchemy = not localize_alchemy
    end,
    width = math.ceil(maxwidth * 0.75)
  })
end

-- Added 2026-12-20: while the menu is open, keys and mouse do not control the
-- player (typing does not move, open the inventory, kick, fire...), and other
-- mods can skip their hotkeys: GlobalsGetValue("CHEATGUI_MENU_OPEN_FRAME") is
-- the last frame on which the menu was open.
local CONTROLS_OFF_TAG = "cheatgui_controls_off"
local CONTROL_BUTTONS = {
  "Fire", "Fire2", "Action", "Throw", "Interact", "Left", "Right", "Up", "Down",
  "Jump", "Run", "Fly", "Dig", "ChangeItemR", "ChangeItemL", "Inventory",
  "HolsterItem", "DropItem", "Kick", "Eat", "LeftClick", "RightClick"
}

local function mouse_button_held()
  return InputIsMouseButtonDown(1) or InputIsMouseButtonDown(2)
end

local function block_player_input(block)
  for _, player in ipairs(EntityGetWithTag("player_unit") or {}) do
    local controls = EntityGetFirstComponentIncludingDisabled(player, "ControlsComponent")
    if controls then
      -- only ever touch controls that this code switched off itself
      if block and ComponentGetValue2(controls, "enabled") then
        ComponentSetValue2(controls, "enabled", false)
        ComponentAddTag(controls, CONTROLS_OFF_TAG)
      end
      if ComponentHasTag(controls, CONTROLS_OFF_TAG) then
        if block or mouse_button_held() then
          -- switched-off controls keep the buttons held at that moment: clear them
          for _, button in ipairs(CONTROL_BUTTONS) do
            ComponentSetValue2(controls, "mButtonDown" .. button, false)
          end
          ComponentSetValue2(controls, "mButtonCountChangeItemR", 0)
          ComponentSetValue2(controls, "mButtonCountChangeItemL", 0)
        else
          -- menu closed and mouse released (so the click on [-] does not fire)
          ComponentSetValue2(controls, "enabled", true)
          ComponentRemoveTag(controls, CONTROLS_OFF_TAG)
        end
      end
    end
  end
end

local input_block_error_shown = false
local function update_input_block()
  local menu_open = (_gui_frame_function ~= nil) and (_gui_frame_function ~= closed_panel.func)
  if menu_open then
    GlobalsSetValue("CHEATGUI_MENU_OPEN_FRAME", tostring(GameGetFrameNum()))
  end
  -- the "Menu blocks your controls" toggle (2026-12-23); while a name is
  -- typed ([rename]) the controls are blocked anyway: the letters would move you
  local happy, errstr = pcall(block_player_input, menu_open and (TOGGLE.state.block or _type_target == RECIPES.rename_box))
  if not happy and not input_block_error_shown then
    input_block_error_shown = true
    print("cheatgui input block error: " .. tostring(errstr))
    GamePrint("cheatgui input block error: " .. tostring(errstr))
  end
end

function _cheat_gui_main()
  if gui ~= nil then
    GuiStartFrame( gui )
  end

  if _gui_frame_function ~= nil then
    reset_id()
    handle_typing()
    local happy, errstr = pcall(_gui_frame_function)
    if not happy then
      print("Gui error: " .. errstr)
      GamePrint("cheatgui err: " .. errstr)
      if console_connected then
        send_all_consoles(errstr .. ":" .. debug.traceback())
      end
      hide_gui()
    end
  end

  update_input_block()

  -- Added 2026-12-23: toggles (see TOGGLE.update)
  local tg_ok, tg_err = pcall(TOGGLE.update)
  if not tg_ok then print("cheatgui toggles error: " .. tostring(tg_err)) end

  -- Added 2026-12-22: safe teleport (see update_safe_teleport)
  local tp_ok, tp_err = pcall(update_safe_teleport)
  if not tp_ok then
    SAFE_TP = nil
    print("cheatgui safe teleport error: " .. tostring(tp_err))
    GamePrint("cheatgui safe teleport error: " .. tostring(tp_err))
  end

  wake_up_waiting_threads(1) -- from coroutines.lua
  if console_connected and _socket_update then _socket_update() end
end

hide_gui()
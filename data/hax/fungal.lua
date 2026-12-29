local fungal_env = nil
local _predict_transform = nil

local STASH = cheatgui_stash

if not loadstring then
  local VIRT_PATH = "mods/cheatgui/_fake_fungal_shift.lua"
  function loadstring(buf)
    STASH.ModTextFileSetContent(VIRT_PATH, buf)
    return loadfile(VIRT_PATH)
  end
end

STASH.loadstring = loadstring

local function _dofile(fn)
  local src = STASH.ModTextFileGetContent(fn)
  if not src then return nil end
  src = STASH.loadstring(src)
  if not src then return nil end
  setfenv(src, fungal_env)
  return src()
end

local _done_files = {}
local function _dofile_once(fn)
  if _done_files[fn] then return _done_files[fn] end
  _done_files[fn] = _dofile(fn)
  return _done_files[fn]
end

local MOCKED_FUNCTIONS = {
  "GlobalsSetValue",
  "GameCreateParticle",
  "GamePrintImportant",
  "GamePrint",
  "EntityCreateNew",
  "EntityAddComponent",
  "EntityAddChild",
  "GameTriggerMusicFadeOutAndDequeueAll",
  "GameTriggerMusicEvent",
  "EntityLoad",
  "EntityRemoveIngestionStatusEffect",
  "print", -- stop fungal_shift from spamming the log!!!
}

local _fungal_iteration = 0
-- Added 2026-12-22: the game's own held-flask lookup, saved because
-- fungal_predict_shift swaps it out while it predicts
local _real_held_material = nil
local function load_fungal_env()
  fungal_env = {}

  for k, v in pairs(cheatgui_stash) do fungal_env[k] = v end
  fungal_env.dofile = _dofile
  fungal_env.dofile_once = _dofile_once
  setfenv(_dofile, fungal_env)
  setfenv(_dofile_once, fungal_env)

  for _, v in ipairs(MOCKED_FUNCTIONS) do
    fungal_env[v] = function(...)
      -- haha do nothing
    end
  end

  fungal_env.GlobalsGetValue = function(v, ...)
    if v == "fungal_shift_last_frame" then
      -- force it to always give an answer
      return -10000
    elseif v == "fungal_shift_iteration" then
      -- allow us to manipulate the iteration
      return tostring(_fungal_iteration)
    else
      return GlobalsGetValue(v, ...)
    end
  end

  local fungal_script_src = cheatgui_stash.ModTextFileGetContent("data/scripts/magic/fungal_shift.lua")
  local fscript = loadstring(fungal_script_src)
  setfenv(fscript, fungal_env)
  fscript()
  _real_held_material = fungal_env.get_held_item_material
end

local function get_player()
  return (EntityGetWithTag( "player_unit" ) or {})[1]
end

local function get_player_pos()
  local player = get_player()
  if not player then return 0, 0 end
  return EntityGetTransform(player)
end

local function predict_transform(iter_offset)
  _fungal_iteration = tonumber(GlobalsGetValue("fungal_shift_iteration", "0")) + iter_offset
  local _from, _to = nil, nil
  fungal_env.ConvertMaterialEverywhere = function(from_material, to_material)
    _from = CellFactory_GetUIName(from_material) --:gsub("$", "")
    _to = CellFactory_GetUIName(to_material) --:gsub("$", "")
  end
  pcall(fungal_env.fungal_shift, get_player(), get_player_pos())
  return _from, _to
end

local function to_material_int_type(v)
  if type(v) ~= "number" then
    v = CellFactory_GetType(v)
  end
  return v
end

function fungal_force_convert(from, to)
  ConvertMaterialEverywhere(
    to_material_int_type(from),
    to_material_int_type(to)
  )
end

function fungal_predict_transform(iter_offset)
  if not fungal_env then load_fungal_env() end
  if not fungal_env then return nil end
  return predict_transform(iter_offset)
end

-- Added 2026-12-22: predictions for the shift table in the fungal panel.

-- The material the game would use from the player's hand: the main material
-- of a held flask or pouch, or 0 for nothing (also a wand or an empty flask).
function fungal_held_material()
  if not fungal_env then load_fungal_env() end
  local player = get_player()
  if not (player and _real_held_material) then return 0 end
  local ok, mat = pcall(_real_held_material, player)
  if ok and type(mat) == "number" and mat > 0 then return mat end
  return 0
end

-- The material the game names a group of materials_from after, or nil when
-- mat is in no group (a held flask that became the "from" side).
local function _group_label(mat)
  for _, group in ipairs(fungal_env.materials_from or {}) do
    for _, m in ipairs(group.materials or {}) do
      if m == mat then return group.name_material or group.materials[1] end
    end
  end
  return nil
end

-- Runs the game's own fungal_shift for shift number iter (0 = the first shift
-- of a run) as if the player held material id held (0 = nothing), without
-- changing the world. Returns the material names that would change, the
-- material name they change into, and the one to name the shift after
-- (from the same list); nil when nothing would change.
function fungal_predict_shift(iter, held)
  if not fungal_env then load_fungal_env() end
  if not (fungal_env and fungal_env.fungal_shift) then return nil end
  _fungal_iteration = iter
  local froms, to = {}, nil
  fungal_env.ConvertMaterialEverywhere = function(from_material, to_material)
    froms[#froms + 1] = CellFactory_GetName(from_material)
    to = CellFactory_GetName(to_material)
  end
  fungal_env.get_held_item_material = function() return held or 0 end
  local x, y = get_player_pos()
  -- debug_no_limits = true skips the cooldown and the 20 shift limit
  pcall(fungal_env.fungal_shift, get_player() or 0, x, y, true)
  fungal_env.get_held_item_material = _real_held_material
  if #froms == 0 or not to then return nil end
  local label = _group_label(froms[1])
  local label_changes = false
  for _, m in ipairs(froms) do
    if m == label then label_changes = true end
  end
  if not label_changes then label = froms[1] end
  return froms, to, label
end

-- Added 2026-12-22: the [Do shift #N now] button. It runs the game's own
-- fungal_shift for real, the same call tripping makes
-- (data/scripts/status_effects/effect_trip_03.lua), in its own copy of the
-- game's functions. So it is the next shift this seed gives, a flask in your
-- hand counts as in the game, and the 20 shift limit stays; only the 5 minute
-- wait is skipped.
local real_shift_env = nil
local function load_real_shift_env()
  local env, loaded = {}, {}
  for k, v in pairs(STASH) do env[k] = v end
  local function run(fn)
    local src = STASH.ModTextFileGetContent(fn)
    local f = src and STASH.loadstring(src)
    if not f then error("cannot load " .. fn) end
    setfenv(f, env)
    return f()
  end
  env.dofile = run
  env.dofile_once = function(fn)
    if loaded[fn] == nil then loaded[fn] = run(fn) or true end
    return loaded[fn]
  end
  env.dofile_once("data/scripts/magic/fungal_shift.lua")
  if type(env.fungal_shift) ~= "function" then error("no fungal_shift in the game's script") end
  real_shift_env = env
end

-- returns true when a shift happened, or false and the reason.
-- held (changed 2026-12-23): nil = the game looks in your hand as usual;
-- a material id = as if you held a flask of it; 0 = as if you held nothing
function fungal_shift_now(held)
  local player = get_player()
  if not player then return false, "no player (polymorphed?)" end
  if not real_shift_env then
    local ok, err = pcall(load_real_shift_env)
    if not ok then return false, tostring(err) end
  end
  local iter = tonumber(GlobalsGetValue("fungal_shift_iteration", "0")) or 0
  if iter >= 20 then return false, "all 20 shifts are used" end
  local last = GlobalsGetValue("fungal_shift_last_frame", "-1000000")
  GlobalsSetValue("fungal_shift_last_frame", "-1000000")
  local x, y = get_player_pos()
  local game_held = real_shift_env.get_held_item_material
  if held then real_shift_env.get_held_item_material = function() return held end end
  local ok, err = pcall(real_shift_env.fungal_shift, player, x, y, false)
  real_shift_env.get_held_item_material = game_held
  if (tonumber(GlobalsGetValue("fungal_shift_iteration", "0")) or 0) > iter then return true end
  -- nothing happened: put the timer back
  GlobalsSetValue("fungal_shift_last_frame", last)
  if not ok then return false, tostring(err) end
  return false, "the game made no shift (is everything gold?)"
end

-- Added 2026-12-23: the flasks and pouches in the player's quick inventory
-- that hold something, in slot order. Each is {item = entity id,
-- mat = main material id, kind = "flask" or "pouch", in_hand = true/false}.
-- The game reads a flask in your hand the same way (get_held_item_material).
function fungal_inventory_items()
  local list = {}
  local player = get_player()
  if not player then return list end
  local active = 0
  local inv2 = EntityGetFirstComponentIncludingDisabled(player, "Inventory2Component")
  if inv2 then active = tonumber(ComponentGetValue(inv2, "mActiveItem")) or 0 end
  for _, child in ipairs(EntityGetAllChildren(player) or {}) do
    if EntityGetName(child) == "inventory_quick" then
      for _, item in ipairs(EntityGetAllChildren(child) or {}) do
        local pouch = EntityHasTag(item, "powder_stash")
        if pouch or EntityHasTag(item, "potion") then
          local mat = GetMaterialInventoryMainMaterial(item) or 0
          if mat > 0 then
            local slot = 99
            local ic = EntityGetFirstComponentIncludingDisabled(item, "ItemComponent")
            if ic then
              local ok, sx = pcall(ComponentGetValue2, ic, "inventory_slot")
              if ok and type(sx) == "number" then slot = sx end
            end
            list[#list + 1] = {item = item, mat = mat, slot = slot,
              kind = pouch and "pouch" or "flask", in_hand = item == active}
          end
        end
      end
    end
  end
  table.sort(list, function(a, b)
    if a.slot ~= b.slot then return a.slot < b.slot end
    return a.item < b.item
  end)
  return list
end

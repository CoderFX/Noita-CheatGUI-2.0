-- utils.lua has localize_material (cheatgui.lua loads it after this file)
dofile_once("data/hax/utils.lua")

materials_list = {}

local get_name = function(mat)
  return mat
end

if not DebugGetIsDevBuild() then
  -- Dev build likes to complain about translations
  -- Changed 2026-12-23: localize_material (utils.lua) gives the name the
  -- game shows, also for materials with no "$mat_" .. id text
  get_name = localize_material
end

-- Changed 2026-12-23: names that several materials share (water: water,
-- water_static, water_fading, water_temp; 14 kinds of spark...) get the
-- material id after them, so the list tells them apart
local name_count = {}
for _, category in ipairs{"Liquids", "Solids", "Sands", "Gases", "Fires"} do
  table.insert(materials_list, {"-- " .. category .. " --", "-- " .. category .. " --"})
  local mats = getfenv()["CellFactory_GetAll" .. category]()
  print("Got " .. #mats .. " " .. category)
  table.sort(mats)
  for _, mat in ipairs(mats) do
    local name = get_name(mat)
    name_count[name:lower()] = (name_count[name:lower()] or 0) + 1
    table.insert(materials_list, {mat, name})
  end
end
for _, entry in ipairs(materials_list) do
  local mat, name = entry[1], entry[2]
  if mat:sub(1, 1) ~= "-" and (name_count[name:lower()] or 0) > 1 and name ~= mat then
    entry[2] = name .. " (" .. mat .. ")"
  end
end

-- local getters = {
--   {"Fires", CellFactory_GetAllFires, 
--   CellFactory_GetAllGases,
--   CellFactory_GetAllSolids,
--   CellFactory_GetAllSands,
--   CellFactory_GetAllLiquids
-- }
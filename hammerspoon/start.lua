-- The entry point is loaded once by init.lua. Use Hammerspoon's Reload Config.
if rawget(_G, "windowsFriendly") then return end
local base = hs.configdir .. "/windows_friendly/"
local function loadFile(name)
  return dofile(base .. name .. ".lua")
end
local options = loadFile("options")
assert(type(options) == "table", "options.lua must return a table")

local state = {}
local function isPaused()
  return not state.controls or state.controls.isPaused()
end
local function startDisplay()
  local profile = loadFile("desk_profile")
  local desk, err = loadFile("desk").start(isPaused, profile)
  assert(desk, err)
  return desk
end
if options.displays ~= false and hs.fs.attributes(base .. "desk_profile.lua") then
  local ok, desk = pcall(startDisplay)
  if ok then
    state.desk = desk
  else
    hs.alert.show("工位配置未加载，请检查本地 desk_profile.lua")
  end
end
options.restoreDesk = state.desk and state.desk.restore or nil
state.controls = loadFile("shortcuts").start(options)
windowsFriendly = state

-- Run from the checkout root with Lua. No OS input or lock action is sent.
local permitted, active, front, handle = false, false
local locks, restores, alerts, moves, changes, filters = 0, 0, 0, 0, 0, 0
local oldCallback = function() changes = changes + 1 end
local keys = {tab = 100}
for i = 1, 26 do keys[string.char(i + 96)] = i end
hs = {
  keycodes = {map = keys},
  accessibilityState = function() return permitted end,
  accessibilityStateCallback = oldCallback,
  application = {frontmostApplication = function() return front end},
  alert = {show = function() alerts = alerts + 1 end},
  caffeinate = {lockScreen = function() locks = locks + 1 end},
  eventtap = {
    event = {types = {keyUp = 2, keyDown = 1}, properties = {keyboardEventAutorepeat = 1}},
    new = function(_, callback)
      handle = callback
      return {
        start = function() active = true end,
        stop = function() active = false end,
      }
    end,
  },
  window = {
    filter = {new = function()
      filters = filters + 1
      return {
        setDefaultFilter = function(self) return self end,
        pause = function() filters = filters - 1 end,
      }
    end},
    switcher = {new = function(_, ui)
      assert(not ui.showThumbnails and not ui.showSelectedThumbnail)
      return {
        next = function() moves = moves + 1 end,
        previous = function() moves = moves - 1 end,
      }
    end},
  },
}

local function focus(id, name)
  front = {bundleID = function() return id end, name = function() return name end}
end
local function flags(mods)
  local result = {}
  for item in mods:gmatch("%w+") do result[item] = true end
  return setmetatable(result, {__index = {containExactly = function(self, wanted)
    local count = 0
    for _ in pairs(self) do count = count + 1 end
    for _, flag in ipairs(wanted) do if not self[flag] then return false end end
    return count == #wanted
  end}})
end
local checked = 0
local function send(k, mods, edge, expected)
  assert(active)
  local original = flags(mods)
  local updated
  local consumed = handle({
    getType = function() return edge == "up" and 2 or 1 end,
    getKeyCode = function() return assert(keys[k]) end,
    getFlags = function() return original end,
    getProperty = function() return edge == "repeat" and 1 or 0 end,
    setFlags = function(_, new) updated = new end,
  })
  local label = mods .. "+" .. k .. " " .. edge
  assert(consumed == (expected == "block"), label)
  if expected == "map" then
    assert(updated and updated.cmd and not updated.ctrl, label)
  else
    assert(not updated, label)
  end
  checked = checked + 1
end
local function press(k, mods, expected, repeatKey)
  send(k, mods, "down", expected)
  if repeatKey then send(k, mods, "repeat", expected) end
  send(k, mods, "up", expected)
end

local module = dofile("hammerspoon/shortcuts.lua")
local cut = module.start({
  restoreDesk = function() restores = restores + 1 end,
  extraExcludedIDs = {"org.example.ByID"},
  extraExcludedNames = {"Remote Console"},
})
assert(not active and filters == 0)
permitted = true
hs.accessibilityStateCallback()
assert(active and filters == 1 and changes == 1)
press("c", "ctrl", "pass") -- unknown front app
focus("org.example.editor", "Editor")
for k in ("zxcvfhas"):gmatch(".") do
  press(k, "ctrl", "map", true)
  for _, mods in ipairs({"", "cmd", "ctrl shift", "ctrl alt", "ctrl cmd", "ctrl fn"}) do
    press(k, mods, "pass")
  end
end
press("w", "ctrl", "pass")
press("l", "alt", "block", true)
press("l", "alt shift", "pass")
assert(locks == 1)
send("c", "ctrl", "down", "map")
focus("com.apple.Terminal", "Example")
send("c", "", "up", "map")
for _, app in ipairs({
  {"com.apple.Terminal", "Example"}, {"com.googlecode.iterm2", "Example"},
  {"org.example.app", "Terminal"}, {"org.example.byid", "Example"},
  {"org.example.app", "REMOTE console"}, {"org.example.app", "Termius"},
}) do
  focus(app[1], app[2])
  press("c", "ctrl", "pass")
  press("l", "alt", "pass")
end
press("tab", "alt", "block", true)
press("tab", "cmd", "block")
assert(moves == 3)
press("tab", "alt shift", "block")
press("tab", "cmd shift", "block")
for _, m in ipairs({"ctrl", "alt cmd", "ctrl alt", "fn cmd", "shift", ""}) do
  press("tab", m, "pass")
end
assert(moves == 1)
press("r", "ctrl alt cmd", "block", true)
press("r", "ctrl alt cmd shift", "pass")
assert(restores == 1)
press("p", "ctrl shift", "block", true)
assert(cut.isPaused() and alerts == 1)
focus("org.example.editor", "Editor")
press("c", "ctrl", "pass")
press("tab", "cmd", "pass")
press("r", "ctrl alt cmd", "pass")
press("l", "alt", "pass")
assert(restores == 1 and locks == 1)
press("p", "ctrl shift", "block")
assert(not cut.isPaused() and alerts == 2)
press("c", "ctrl", "map")
permitted = false
hs.accessibilityStateCallback()
assert(not active)
permitted = true
hs.accessibilityStateCallback()
assert(active and filters == 1 and changes == 3)
cut.stop()
cut.stop()
assert(not active and filters == 0 and hs.accessibilityStateCallback == oldCallback)

cut = module.start({commandTab = false})
press("tab", "cmd", "pass")
press("tab", "cmd shift", "pass")
press("tab", "alt", "block")
press("r", "ctrl alt cmd", "pass")
focus("org.example.ByID", "Example")
press("c", "ctrl", "map")
cut.stop()
cut = module.start({switcher = false})
assert(filters == 0)
press("tab", "cmd", "pass")
press("tab", "alt", "pass")
local newer = function() end
hs.accessibilityStateCallback = newer
cut.stop()
assert(not active and hs.accessibilityStateCallback == newer)
print(("shortcuts: %d synthetic key events passed"):format(checked))

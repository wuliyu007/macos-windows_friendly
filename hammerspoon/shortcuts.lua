-- Editing shortcuts are app-specific. Pause and window switching are global.
local function exclusions(options)
  local ids, names = {}, {}
  local function add(set, entries)
    for _, value in ipairs(entries or {}) do set[value:lower()] = true end
  end
  add(ids, {
    "com.apple.Terminal", "com.googlecode.iterm2", "org.electerm.electerm",
    "com.netcatty.app", "com.termius.mac", "com.panic.prompt",
    "com.mitchellh.ghostty", "net.kovidgoyal.kitty", "org.alacritty",
    "com.github.wez.wezterm", "dev.warp.Warp-Stable", "com.royalapps.royaltsx",
    "org.tabby", "co.zeit.hyper",
  })
  add(names, {
    "Terminal", "终端", "iTerm", "iTerm2", "Warp", "WarpPreview", "Ghostty",
    "kitty", "Alacritty", "WezTerm", "Hyper", "Tabby", "Rio", "Terminator",
    "electerm", "Netcatty", "Termius", "FinalShell", "WindTerm", "Xshell",
    "SecureCRT", "Royal TSX", "ShellCraft", "ShellFish", "Prompt", "Prompt 3",
    "PortX", "ZOC", "ZOC8", "ZOC9", "Core Shell", "Remote Desktop Manager",
    "Termora", "XTerminal", "iShell", "SSH Client", "WebSSH", "RemoteShell",
  })
  add(ids, options.extraExcludedIDs)
  add(names, options.extraExcludedNames)
  return function()
    local app = hs.application.frontmostApplication()
    if not app then return true end
    return ids[(app:bundleID() or ""):lower()] or names[(app:name() or ""):lower()]
  end
end

local function start(options)
  options = options or {}
  local excluded = exclusions(options)
  local event, keys = hs.eventtap.event, hs.keycodes.map
  local remap, held = {}, {}
  for key in ("zxcvfhas"):gmatch(".") do remap[keys[key]] = true end
  local paused, stopped = false, false
  local windows, switcher

  local function handle(e)
    local code = e:getKeyCode()
    if not remap[code] and code ~= keys.p and code ~= keys.l
        and code ~= keys.tab and code ~= keys.r then return false end

    -- Match key-up even when focus or modifiers changed since key-down.
    local action = held[code]
    if e:getType() == event.types.keyUp then
      held[code] = nil
      if action == "command" then e:setFlags({cmd = true}) end
      return action == "consume"
    end

    local repeating = e:getProperty(event.properties.keyboardEventAutorepeat) == 1
    if repeating and action == "consume" and code ~= keys.tab then return true end
    held[code] = nil
    local mods = e:getFlags()
    if code == keys.p and mods:containExactly({"ctrl", "shift"}) then
      if not repeating then
        paused = not paused
        hs.alert.show(paused and "快捷键已暂停" or "快捷键已恢复", 0.9)
      end
      held[code] = "consume"
      return true
    end
    if paused then return false end

    if code == keys.r and type(options.restoreDesk) == "function"
        and mods:containExactly({"ctrl", "alt", "cmd"}) then
      held[code] = "consume"
      if not repeating then options.restoreDesk() end
      return true
    end

    if code == keys.tab and switcher and not mods.ctrl and not mods.fn
        and ((mods.alt and not mods.cmd) or (mods.cmd and not mods.alt and options.commandTab ~= false)) then
      held[code] = "consume"
      if mods.shift then switcher:previous() else switcher:next() end
      return true
    end

    if remap[code] and mods:containExactly({"ctrl"}) and not excluded() then
      held[code] = "command"
      e:setFlags({cmd = true})
    elseif code == keys.l and mods:containExactly({"alt"}) and not excluded() then
      held[code] = "consume"
      if not repeating then hs.caffeinate.lockScreen() end
      return true
    end
    return false
  end

  local tap = hs.eventtap.new({event.types.keyDown, event.types.keyUp}, handle)
  local function applyPermission()
    if stopped then return end
    if not hs.accessibilityState(false) then
      tap:stop()
      held = {}
      return
    end
    tap:start()
    if options.switcher ~= false and not switcher then
      windows = hs.window.filter.new():setDefaultFilter({})
      if windows.keepActive then windows:keepActive() end
      -- Titles and icons only, no screen recording.
      switcher = hs.window.switcher.new(windows, {
        showThumbnails = false, showSelectedThumbnail = false,
        showTitles = true, showSelectedTitle = false,
        thumbnailSize = 96, textSize = 14,
        backgroundColor = {0.12, 0.13, 0.16, 0.96},
        highlightColor = {0.16, 0.47, 0.88, 1},
        titleBackgroundColor = {0.08, 0.09, 0.11, 0.84},
      })
    end
  end

  -- Preserve any existing accessibility handler in the user's config.
  local previous = hs.accessibilityStateCallback
  local function permissionChanged(...)
    applyPermission()
    if previous then previous(...) end
  end
  applyPermission()
  hs.accessibilityStateCallback = permissionChanged

  local function stop()
    if stopped then return end
    stopped = true
    tap:stop()
    if windows then windows:pause() end
    if switcher and switcher.screenWatcher then switcher.screenWatcher:stop() end
    switcher, windows = nil, nil
    if hs.accessibilityStateCallback == permissionChanged then
      hs.accessibilityStateCallback = previous
    end
  end
  return {isPaused = function() return paused end, stop = stop}
end

return {start = start}

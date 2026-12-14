-- A saved profile belongs to one laptop and one external panel.
local M = {}

local function isUUID(id)
  return type(id) == "string" and #id == 36
    and id:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") ~= nil
end

local function validProfile(p)
  if type(p) ~= "table" or type(p.tool) ~= "string" or not p.tool:match("^/.*/displayplacer$")
    or not isUUID(p.external) or not isUUID(p.builtin) or p.external == p.builtin
    or type(p.layout) ~= "table" or #p.layout ~= 2 then
    return false
  end
  local expected = { [p.external] = true, [p.builtin] = true }
  for _, arg in ipairs(p.layout) do
    if type(arg) ~= "string" or arg:find('[%c"]') then return false end
    local id = arg:match("^id:(%S+) ")
    if not expected[id] then return false end
    expected[id] = nil
  end
  return next(expected) == nil
end

local function inspect(output, p)
  -- Mirroring combines IDs in the command, but still lists both physical panels.
  local ids, count, command = {}, 0, nil
  for line in output:gmatch("[^\r\n]+") do
    if line:match("^Persistent screen id:") then
      local id = line:match("^Persistent screen id: (%S+)%s*$")
      if not isUUID(id) or ids[id] then return end
      ids[id], count = true, count + 1
    end
    -- Ignore example commands inside displayplacer's rotation notes.
    command = line:match('^displayplacer ("id:.+")%s*$') or command
  end
  -- An asleep or disabled display must not trigger a layout write.
  if count == 0 or not command or command:find("enabled:false", 1, true) then return end
  local pair = count == 2 and ids[p.external] == true and ids[p.builtin] == true
  local correct = pair
  for _, arg in ipairs(p.layout) do
    correct = correct and command:find('"' .. arg .. '"', 1, true) ~= nil
  end
  return { attached = ids[p.external] == true, pair = pair, correct = correct }
end

function M.start(isPaused, profile)
  if not validProfile(profile) then return nil, "显示器配置无效，请重新采集" end
  local desk = {}
  local timer, job, asleep, waking, manual, verify, wakeRetry
  local generation = 0

  local function cancel()
    generation = generation + 1
    if timer then timer:stop(); timer = nil end
  end

  local function run(args, done)
    job = hs.task.new(profile.tool, function(code, output)
      job = nil
      done(code, output or "")
    end, args)
    if not job or not job:start() then
      job = nil
      done(-1, "")
    end
  end

  local schedule
  local function check()
    timer = nil
    if asleep then return end
    -- A pending read is invalidated by a newer event. Never run concurrent writes.
    if job then schedule(0.4); return end
    local stamp = generation
    run({"list"}, function(code, output)
      if stamp ~= generation or asleep then return end
      local now = code == 0 and inspect(output, profile) or nil
      local last = desk.state
      -- Give the monitor one extra chance to wake before concluding it is gone.
      if wakeRetry and not manual and (not now or (last and last.pair and not now.pair)) then
        wakeRetry = false
        schedule(5)
        return
      end
      local requested = manual
      manual = false
      if not now then
        hs.printf("displayplacer list: unreadable display state (exit %d)", code)
        if requested then hs.alert.show("无法读取显示器状态") end
        return
      end
      local connected = not last or not last.attached
      local repair = waking and last and last.pair and last.correct
      -- Remember the observation before writing to avoid a loop on our own events.
      desk.state, waking, wakeRetry = now, false, false
      local confirming = verify
      verify = false
      if isPaused() then return end
      if not now.pair then
        if requested then hs.alert.show("仅在指定外接屏和内屏同时在线且无第三屏时恢复") end
        return
      end
      if now.correct then
        if requested then hs.alert.show("已是工位布局") end
        return
      end
      if confirming and not requested then
        hs.alert.show("工位布局未恢复，可按 ⌃⌥⌘R 重试")
        return
      end
      if not (requested or connected or repair) then return end
      run(profile.layout, function(result)
        if result ~= 0 then hs.printf("displayplacer: restore failed (exit %d)", result) end
        if asleep then return end
        verify = true
        if not timer then schedule(1.5) end
      end)
    end)
  end

  schedule = function(delay)
    cancel()
    if not asleep then timer = hs.timer.doAfter(delay, check) end
  end
  desk.restore = function()
    if not asleep and not isPaused() then manual = true; schedule(0.05) end
  end
  local power = hs.caffeinate.watcher
  desk.screen = hs.screen.watcher.new(function() schedule(waking and 3 or 1.5) end):start()
  desk.power = power.new(function(event)
    if event == power.systemWillSleep or event == power.screensDidSleep then
      asleep, manual, waking, verify, wakeRetry = true, false, false, false, false
      cancel()
    elseif event == power.systemDidWake or event == power.screensDidWake then
      asleep, waking, wakeRetry = false, true, true
      schedule(3)
    end
  end):start()
  schedule(1.5)
  return desk
end

return M

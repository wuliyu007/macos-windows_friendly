-- Run from the repository root with Lua. No display or Hammerspoon process needed.
local function uuid(n) return ("00000000-0000-4000-8000-%012d"):format(n) end
local panel, laptop, projector = uuid(1), uuid(2), uuid(3)
local tool = "/test/bin/displayplacer"
local external = "id:" .. panel .. " res:1600x900 hz:60 enabled:true origin:(0,0)"
local internal = "id:" .. laptop .. " res:1280x800 hz:60 enabled:true origin:(1600,0)"
local profile = {tool=tool, external=panel, builtin=laptop, layout={external,internal}}

local function listing(ids, command)
  local physical = "Persistent screen id: " .. table.concat(ids, "\nPersistent screen id: ")
  local example = 'Rotation notes: `displayplacer "id:' .. laptop .. ' degree:90"`'
  return physical .. "\n" .. example .. '\ndisplayplacer "' .. command .. '"\n'
end

local normal = listing({laptop,panel}, internal .. '" "' .. external)
local mirror = listing({laptop,panel}, "id:" .. panel .. "+" .. laptop .. " res:1280x800")
local swapped = normal:gsub("origin:%(0,0%)","origin:(1280,0)"):gsub("origin:%(1600,0%)","origin:(0,0)")
local alone = listing({laptop},internal)
local other = listing({projector,laptop},"id:" .. projector .. "+" .. laptop)
local third = listing({projector,laptop,panel},"id:" .. projector .. "+" .. laptop .. "+" .. panel)

local timer, screen, signal, paused, source, broken, defer, deferred
local writes, reads, alerts, checks = 0, 0, 0, 0
local function watcher() return {start=function(self) return self end} end
local power = {systemWillSleep=1, screensDidSleep=2, systemDidWake=3, screensDidWake=4}
power.new = function(f) signal=f; return watcher() end
hs = {
  printf = function() end,
  alert = {show=function() alerts=alerts+1 end},
  caffeinate = {watcher=power},
  screen = {watcher={new=function(f) screen=f; return watcher() end}},
  timer = {doAfter=function(_,f)
    assert(not timer,"overlapping timers")
    timer = f
    return {stop=function() timer=nil end}
  end},
  task = {new=function(bin,done,args)
    assert(bin == tool)
    return {start=function()
      if args[1] == "list" then
        reads = reads + 1
        if defer then deferred = done; return true end
        done(0,source)
      else
        assert(#args == 2 and args[1] == external and args[2] == internal)
        writes = writes + 1
        if not broken then source = normal end
        done(broken and 1 or 0, "")
      end
      return true
    end}
  end}
}

local function tick()
  local f = assert(timer)
  timer = nil
  f()
end

local function drain()
  for _ = 1, 4 do
    if not timer then return end
    tick()
  end
  assert(not timer, "unexpected timer loop")
end

local function check(name, state, trigger, expected)
  local before = writes
  source = state
  trigger()
  drain()
  assert(writes - before == expected, name .. ": writes=" .. (writes - before))
  checks = checks + 1
end

local start = dofile("hammerspoon/desk.lua").start
local function isPaused() return paused end
assert(not start(isPaused, {}))
assert(not start(isPaused, {tool=tool, external=panel, builtin=laptop, layout={external,external}}))
local desk
local function load() desk = assert(start(isPaused,profile)) end
local function wake()
  signal(power.screensDidSleep)
  signal(power.systemWillSleep)
  screen()
  signal(power.systemDidWake)
  signal(power.screensDidWake)
  screen()
end

check("startup with reversed argument order",normal,load,0)
assert(desk.state.correct)
check("disconnect",alone,screen,0)
check("projector",other,screen,0)
check("known external attached",mirror,screen,1)
check("manual main change",swapped,screen,0)
check("manual main survives wake",swapped,wake,0)
check("restore on demand",swapped,desk.restore,1)
check("main changed during sleep",swapped,wake,1)
check("mirrored during sleep",mirror,wake,1)
check("wake without drift",normal,wake,0)
check("manual mirror",mirror,screen,0)
check("manual mirror survives wake",mirror,wake,0)
check("late wake after manual mirror",alone,function()
  wake(); tick(); source=mirror; screen()
end,0)
check("manual key",mirror,desk.restore,1)
check("manual when correct",normal,desk.restore,0)
check("clamshell",listing({panel},external),screen,0)
check("third display",third,desk.restore,0)
check("absent",alone,screen,0)
check("three on attach",third,screen,0)
check("unknown projector only",other,desk.restore,0)
check("dock during sleep",swapped,wake,1)
check("empty result","",screen,0)
check("incomplete result","Persistent screen id: "..panel,screen,0)
check("duplicate screen",listing({panel,laptop,panel},external),screen,0)
check("no retrigger after bad read",mirror,screen,0)
paused=true
check("unplug while paused",alone,screen,0)
check("plug while paused",mirror,screen,0)
check("hotkey while paused",mirror,desk.restore,0)
paused=false
check("resuming does not rearrange",mirror,screen,0)
check("unplug",alone,screen,0)
broken=true
local prior = alerts
check("failed write has no retry loop",swapped,screen,1)
assert(alerts==prior+1)
broken=false
check("manual retry",swapped,desk.restore,1)
local before = reads
check("event burst",normal,function() for _=1,10 do screen() end end,0)
assert(reads==before+1)
check("stale read",alone,function()
  defer=true; screen(); drain(); screen(); defer=false; deferred(0,mirror)
end,0)
assert(not desk.state.attached)
check("startup with projector",other,load,0)
local sleeping=listing({panel,laptop},"id:"..panel..' enabled:false" "id:'..laptop.." enabled:false")
check("startup while asleep",sleeping,load,0)
check("manual restore when disabled",sleeping,desk.restore,0)
check("startup at desk",mirror,load,1)
print(("desk: %d scenarios passed, %d simulated writes"):format(checks,writes))

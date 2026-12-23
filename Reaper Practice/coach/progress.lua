-- What you have earned: stars, XP, ranks, medals and the day streak.
-- Saved in REAPER's own settings, next to the clean passes from earlier versions.
return function(M, EXT)
local r = reaper
local G = {pop={}, news={}}
local floor = math.floor

G.ranks = {{0,"Bedroom"}, {150,"Garage"}, {400,"Basement show"}, {800,"Dive bar"}, {1400,"Opening act"},
  {2200,"Support slot"}, {3200,"Touring"}, {4500,"Headliner"}, {6500,"Festival closer"}, {9000,"Legend"}}

local function num(k) return tonumber(r.GetExtState(EXT, k)) or 0 end
local function save(k, v) r.SetExtState(EXT, k, tostring(v), true) end
local function id(level) return level.key.."_"..level.level end

function G.clean(level) return math.min(2, num("clean_"..id(level))) end
function G.played(level) return num("piece_"..id(level)) end
-- One star for playing the piece to the end, one for each clean pass.
function G.stars(level)
  local c = G.clean(level)
  return c+((c > 0 or G.played(level) > 0) and 1 or 0)
end
function G.worldStars(w)
  local n = 0
  for _, l in ipairs(w.levels) do n = n+G.stars(l) end
  return n
end
-- The first level without two clean passes.
function G.nextLevel(w)
  for _, l in ipairs(w.levels) do if G.clean(l) < 2 then return l end end
  return w.levels[#w.levels]
end

function G.rank()
  local xp, at = G.xp, 1
  for i, v in ipairs(G.ranks) do if xp >= v[1] then at = i end end
  local here, after = G.ranks[at], G.ranks[at+1]
  return at, here[2], after and (xp-here[1])/(after[1]-here[1]) or 1, after
end

local function today()
  local d = os.date("*t")
  return floor(os.time({year=d.year, month=d.month, day=d.day, hour=12})/86400+0.5)
end
function G.streakNow()                                    -- a missed day ends it
  return today()-num("day") <= 1 and num("streak") or 0
end

local function allClean(w)
  for _, l in ipairs(w.levels) do if G.clean(l) < 2 then return false end end
  return true
end
local function world(key) for _, w in ipairs(M.workouts) do if w.key == key then return w end end end
local function cleans(w) local n = 0 for _, l in ipairs(w.levels) do if G.clean(l) >= 2 then n = n+1 end end return n end

G.medals = {
  {"note",  "First song", "Play any piece to the end",
    function() for _, w in ipairs(M.workouts) do for _, l in ipairs(w.levels) do if G.stars(l) > 0 then return true end end end end},
  {"hand",  "Right hand", "Finish 100 loops", function() return num("loops") >= 100 end},
  {"eye",   "By heart", "Finish 12 loops with the notes hidden", function() return num("blind") >= 12 end},
  {"bolt",  "Up to speed", "Let a Build loop climb to its target tempo", function() return num("full") > 0 end},
  {"seven", "Odd one out", "Play the piece in 7/8 to the end", function() return G.stars(world("rhythm").levels[5]) > 0 end},
  {"tri",   "Shape shifter", "Two clean passes on four levels of Dyads and triads", function() return cleans(world("dyads")) >= 4 end},
  {"cal",   "Seven day run", "Practice seven days in a row", function() return num("best") >= 7 end},
  {"clock", "Ten hours in", "Play for ten hours in total", function() return num("seconds") >= 36000 end},
  {"anvil", "The Foundry", "Clear every level of Rhythm", function() return allClean(world("rhythm")) end},
  {"bell",  "The Sunken Hall", "Clear every level of Dyads and triads", function() return allClean(world("dyads")) end},
  {"crow",  "The Storm Spire", "Clear every level of Lead", function() return allClean(world("lead")) end},
  {"crown", "Headliner", "Clear all 24 levels",
    function() for _, w in ipairs(M.workouts) do if not allClean(w) then return false end end return true end},
}
function G.has(m) return num("medal_"..m[1]) > 0 end
local function checkMedals(quiet)
  for _, m in ipairs(G.medals) do
    if not G.has(m) and m[4]() then
      save("medal_"..m[1], 1)
      if not quiet then G.news[#G.news+1] = {medal=m} end
    end
  end
end

function G.add(amount, why)
  local before = G.rank()
  G.xp = G.xp+amount
  save("xp", G.xp)
  local d = today()
  if num("day") ~= d then
    save("streak", G.streakNow()+1)
    save("day", d)
    if num("streak") > num("best") then save("best", num("streak")) end
  end
  G.pop[#G.pop+1] = {text="+"..amount.." XP", why=why, at=r.time_precise()}
  local after, name = G.rank()
  if after > before then G.news[#G.news+1] = {rank=name} end
  checkMedals()
end

function G.loop(level, sec, hidden)
  save("loops", num("loops")+1)
  if hidden then save("blind", num("blind")+1) end
  G.add(#sec.bars >= 8 and 10 or 5, "Loop")
end
function G.faster(level, atTarget)
  if atTarget then save("full", 1) end
  G.add(5, "Faster")
end
function G.pieceDone(level)
  local first = G.stars(level) == 0
  save("piece_"..id(level), G.played(level)+1)
  G.add(first and 60 or 30, "Piece")
end
function G.cleanDone(level, count)
  save("clean_"..id(level), count)
  G.add(count == 2 and 120 or 80, "Clean pass")
end

local kept = 0
function G.playing(dt)                                    -- total time with the band running
  kept = kept+dt
  if kept >= 15 then G.flush() end
end
function G.flush()
  if kept > 0 then save("seconds", floor(num("seconds")+kept)) kept = 0 checkMedals() end
end
function G.seconds() return num("seconds")+kept end
function G.count(k) return num(k) end

G.xp = num("xp")
if G.xp == 0 then                                         -- credit for work done before there was XP
  local n = 0
  for _, w in ipairs(M.workouts) do for _, l in ipairs(w.levels) do n = n+G.clean(l)*100 end end
  if n > 0 then G.xp = n save("xp", n) checkMedals(true) end
end
return G
end

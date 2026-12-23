-- Metal Drum Browser for REAPER
-- Pick a pattern, then double-click it, press Insert, or drag it onto a track.
-- It uses the pictures, type and buttons of Reaper Guitar Practice, in the coach folder next to this one.
-- Needs no extensions. Notes follow the MT Power Drum Kit / General MIDI drum map.

local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local lib = dofile(HERE .. "library.lua")
local EXT = "MetalDrumBrowser"
local SEP = package.config:sub(1,1)
local COACH = HERE:gsub("[^\\/]+[\\/]$", "") .. "coach" .. SEP
local K = dofile(COACH .. "pixel.lua")(COACH)

-- Change a number on the right if your drum plug-in uses a different note.
local DRUM_MAP = {
  [36]=36, -- kick
  [37]=37, -- side stick
  [38]=38, -- snare
  [41]=41, -- floor tom
  [42]=42, -- closed hi-hat
  [45]=45, -- mid tom
  [46]=46, -- open hi-hat
  [48]=48, -- high tom
  [49]=49, -- crash 1
  [51]=51, -- ride
  [52]=52, -- china
  [53]=53, -- ride bell
  [57]=57, -- crash 2
}
local KIT_NAME = "MT-PowerDrumKit"

local LANES = {
  {name="Kick",    notes={[36]=true}},
  {name="Snare",   notes={[37]=true,[38]=true}},
  {name="Toms",    notes={[41]=true,[45]=true,[48]=true}},
  {name="Cymbals", notes={[42]=true,[46]=true,[49]=true,[51]=true,[52]=true,[53]=true,[57]=true}},
}
local ROWS = { {49,"Crash 1"},{57,"Crash 2"},{52,"China"},{53,"Bell"},{51,"Ride"},{46,"Open hat"},{42,"Hi-hat"},
  {48,"High tom"},{45,"Mid tom"},{41,"Floor tom"},{37,"Rim"},{38,"Snare"},{36,"Kick"} }
local PARTS = {"All","Intro","Groove","Half-time","Breakdown","Build","Fill","Outro"}
local COL = { Intro={156,208,255}, Groove={118,226,192}, ["Half-time"]={255,212,98}, Breakdown={246,88,70},
  Build={156,208,255}, Fill={255,150,64}, Outro={176,178,190} }                        -- item colors in REAPER
local INK = { Intro="ice", Groove="teal", ["Half-time"]="gold", Breakdown="red", Build="ice", Fill="ember", Outro="quiet" }

-- The worlds of Reaper Guitar Practice, and which of them each style lives in.
local WORLD = {
  camp    = {bg=0, color="gold",  boss="rhythm"},
  foundry = {bg=1, color="ember", boss="rhythm"},
  hall    = {bg=2, color="teal",  boss="dyads"},
  spire   = {bg=3, color="ice",   boss="lead"},
}
local HOME = {
  ["Workout Grooves"]="camp", ["Heavy Metal"]="foundry", ["Power and Speed Metal"]="spire", ["Thrash Metal"]="foundry",
  ["Crossover and Hardcore"]="foundry", ["Death Metal"]="hall", ["Brutal Death and Slam"]="hall", ["Technical Death Metal"]="spire",
  ["Melodic Death Metal"]="spire", ["Black Metal"]="spire", ["Atmospheric Black and Blackgaze"]="spire", ["Doom Metal"]="hall",
  ["Funeral Doom"]="hall", ["Sludge Metal"]="hall", ["Stoner and Desert Rock"]="foundry", ["Groove Metal"]="foundry",
  ["Nu Metal"]="foundry", ["Metalcore"]="foundry", ["Deathcore"]="hall", ["Mathcore"]="spire", ["Djent"]="spire",
  ["Progressive Metal"]="spire", ["Grindcore"]="foundry", ["Post-Metal"]="hall", ["Industrial Metal"]="foundry",
  ["Folk Metal"]="hall", ["Symphonic and Gothic Metal"]="hall", ["Noise Rock"]="foundry",
}
local SHORT = { ["Heavy Metal"]="Heavy Metal", ["Power and Speed Metal"]="Power and Speed", ["Crossover and Hardcore"]="Crossover",
  ["Brutal Death and Slam"]="Brutal and Slam", ["Technical Death Metal"]="Technical Death", ["Melodic Death Metal"]="Melodic Death",
  ["Atmospheric Black and Blackgaze"]="Atmospheric Black", ["Stoner and Desert Rock"]="Stoner and Desert",
  ["Symphonic and Gothic Metal"]="Symphonic, Gothic" }
local function short(name) return SHORT[name] or name:gsub(" Metal$", "") end

for _, p in ipairs(lib.patterns) do
  p.notes = {}
  for t, n, v in p.ev:gmatch("(%d+),(%d+),(%d+)") do
    p.notes[#p.notes+1] = {t=tonumber(t), n=tonumber(n), v=tonumber(v)}
  end
  p.meter = p.num .. "/" .. p.den
  p.search = (p.style.." "..p.part.." "..p.name.." "..p.meter.." "..p.desc):lower()
end
local METERS, seen = {}, {}
for _, p in ipairs(lib.patterns) do
  if not seen[p.meter] then seen[p.meter] = true; METERS[#METERS+1] = p.meter end
end
table.sort(METERS, function(a, b)
  local an,ad = a:match("(%d+)/(%d+)"); local bn,bd = b:match("(%d+)/(%d+)")
  if ad ~= bd then return tonumber(ad) < tonumber(bd) end
  return tonumber(an) < tonumber(bn)
end)
table.insert(METERS, 1, "All")

local function get(k, d) local v = reaper.GetExtState(EXT, k); if v == "" then return d end; return v end
local function flag(k, d) return get(k, d and "1" or "0") == "1" end
local S = { style=1, part="All", meter=1, query="", sel=nil, scroll=0, sscroll=0, msg="Drag a pattern onto a track, double-click it, or press Add to track.", untilTime=reaper.time_precise()+10,
  sig=flag("sig",true), tempo=flag("tempo",false), split=flag("split",false) }
local list = {}

local function refilter(keep)
  list = {}
  local st = S.style > 0 and lib.styles[S.style].name
  local q, still = S.query:lower(), false
  for _, p in ipairs(lib.patterns) do
    -- Typing looks through every style.
    if (q ~= "" or not st or p.style == st) and (S.part == "All" or p.part == S.part)
      and (S.meter == 1 or p.meter == METERS[S.meter]) and (q == "" or p.search:find(q, 1, true)) then
      list[#list+1] = p
      still = still or p == S.sel
    end
  end
  S.scroll = 0
  if not (keep and still) then S.sel = list[1] end
end

---------------------------------------------------------------- inserting
local function setMeter(pos, num, den, bpm)
  local idx = -1
  for i = 0, reaper.CountTempoTimeSigMarkers(0) - 1 do
    local _, t = reaper.GetTempoTimeSigMarker(0, i)
    if math.abs(t - pos) < 0.0005 then idx = i; break end
  end
  reaper.SetTempoTimeSigMarker(0, idx, pos, -1, -1, bpm, num, den, false)
end
local function markerAt(pos)
  for i = 0, reaper.CountTempoTimeSigMarkers(0) - 1 do
    local _, t = reaper.GetTempoTimeSigMarker(0, i)
    if math.abs(t - pos) < 0.0005 then return true end
  end
end
local function snapToBar(t)
  local _, bar = reaper.TimeMap2_timeToBeats(0, t)
  local a = reaper.TimeMap2_beatsToTime(0, 0, bar)
  local b = reaper.TimeMap2_beatsToTime(0, 0, bar + 1)
  return (t - a <= b - t) and a or b
end
local function ext(track, key, value)
  local _, v = reaper.GetSetMediaTrackInfo_String(track, "P_EXT:" .. EXT .. "_" .. key, value or "", value ~= nil)
  return v
end
local function owner(track)
  local id = ext(track, "owner")
  if id ~= "" then
    for i = 0, reaper.CountTracks(0) - 1 do
      local t = reaper.GetTrack(0, i)
      if reaper.GetTrackGUID(t) == id then return t end
    end
  end
  return track
end
local function laneTrack(main, lane, order)
  local id = reaper.GetTrackGUID(main)
  for i = 0, reaper.CountTracks(0) - 1 do
    local t = reaper.GetTrack(0, i)
    if ext(t, "owner") == id and ext(t, "lane") == lane.name then return t end
  end
  -- Go below the main track and any lanes that come before this one.
  local at = math.floor(reaper.GetMediaTrackInfo_Value(main, "IP_TRACKNUMBER"))
  for i = 0, reaper.CountTracks(0) - 1 do
    local t = reaper.GetTrack(0, i)
    if ext(t, "owner") == id then
      for j = 1, order - 1 do if ext(t, "lane") == LANES[j].name then at = math.max(at, i + 1) end end
    end
  end
  reaper.InsertTrackAtIndex(at, false)
  local t = reaper.GetTrack(0, at)
  reaper.GetSetMediaTrackInfo_String(t, "P_NAME", "Drums: " .. lane.name, true)
  ext(t, "owner", id); ext(t, "lane", lane.name)
  reaper.SetMediaTrackInfo_Value(t, "B_MAINSEND", 0)
  local s = reaper.CreateTrackSend(t, main)
  reaper.SetTrackSendInfo_Value(t, 0, s, "I_SRCCHAN", -1) -- MIDI only; the kit stays on the main track
  return t
end
local function makeItem(track, p, qn, only, label)
  local count = 0
  for _, e in ipairs(p.notes) do if not only or only[e.n] then count = count + 1 end end
  if count == 0 then return end
  local item = reaper.CreateNewMIDIItemInProj(track, qn, qn + p.len/480, true)
  local take = item and reaper.GetActiveTake(item)
  if not take then return end
  for _, e in ipairs(p.notes) do
    if not only or only[e.n] then
      local a = math.floor(reaper.MIDI_GetPPQPosFromProjQN(take, qn + e.t/480) + 0.5)
      local b = math.floor(reaper.MIDI_GetPPQPosFromProjQN(take, qn + (e.t+36)/480) + 0.5)
      reaper.MIDI_InsertNote(take, false, false, a, b, 9, DRUM_MAP[e.n] or e.n, e.v, true)
    end
  end
  reaper.MIDI_Sort(take)
  local title = p.style .. " | " .. p.part .. " | " .. p.name .. " | " .. p.meter .. " | " .. p.bpm .. " BPM"
  reaper.GetSetMediaItemTakeInfo_String(take, "P_NAME", label and (title .. " | " .. label) or title, true)
  reaper.GetSetMediaItemInfo_String(item, "P_NOTES", p.desc, true)
  local c = COL[p.part]
  reaper.SetMediaItemInfo_Value(item, "I_CUSTOMCOLOR", reaper.ColorToNative(c[1],c[2],c[3]) | 0x1000000)
  return item
end
-- The drums that come with Reaper Guitar Practice, for when MT Power Drum Kit is not installed.
local function addBuiltIn(track)
  local from = io.open(COACH .. "pc_drums.jsfx", "rb")
  if not from then return false end
  local data = from:read("a"); from:close()
  local dir = reaper.GetResourcePath() .. SEP .. "Effects" .. SEP .. "PracticeCoach"
  if not reaper.file_exists(dir .. SEP .. "pc_drums.jsfx") then
    reaper.RecursiveCreateDirectory(dir, 0)
    local to = io.open(dir .. SEP .. "pc_drums.jsfx", "wb")
    if not to then return false end
    to:write(data); to:close()
  end
  return reaper.TrackFX_AddByName(track, "JS: PracticeCoach/pc_drums.jsfx", false, 1) >= 0
end
local function addKit(track)
  local fx = reaper.TrackFX_AddByName(track, KIT_NAME, false, 1)
  if fx < 0 then
    local ok = addBuiltIn(track)
    S.msg = ok and "The built-in drums are on this track. MT Power Drum Kit was not found."
      or "MT Power Drum Kit was not found. Add your drum plug-in to this track by hand."
    return ok
  end
  S.msg = "MT Power Drum Kit is on this track."
  return true
end
local function newDrumTrack()
  local n = reaper.CountTracks(0)
  reaper.InsertTrackAtIndex(n, true)
  local t = reaper.GetTrack(0, n)
  reaper.GetSetMediaTrackInfo_String(t, "P_NAME", "Metal Drums", true)
  addKit(t)
  return t
end

local function insert(p, track, time, moveCursor)
  if not p then return end
  reaper.Undo_BeginBlock()
  reaper.PreventUIRefresh(1)
  local ok, e = pcall(function()
    S.msg = ""
    local main = track and owner(track) or newDrumTrack()
    local start = snapToBar(time)
    local num, den, bpm = reaper.TimeMap_GetTimeSigAtTime(0, start)
    local newBpm = S.tempo and p.bpm or bpm
    local newNum, newDen = num, den
    if S.sig then newNum, newDen = p.num, p.den end
    local changed = newNum ~= num or newDen ~= den or math.abs(newBpm - bpm) > 0.001
    if changed then setMeter(start, newNum, newDen, newBpm) end
    local qn = reaper.TimeMap2_timeToQN(0, start)
    local finish = reaper.TimeMap2_QNToTime(0, qn + p.len/480)
    -- Put the old meter and tempo back afterwards, unless something is already set there.
    if changed and not markerAt(finish) then setMeter(finish, num, den, bpm) end
    if S.split then
      for i, lane in ipairs(LANES) do
        local any = false
        for _, ev in ipairs(p.notes) do if lane.notes[ev.n] then any = true; break end end
        if any then makeItem(laneTrack(main, lane, i), p, qn, lane.notes, lane.name) end
      end
    else
      makeItem(main, p, qn)
    end
    reaper.SetOnlyTrackSelected(main)
    if moveCursor then reaper.SetEditCurPos(finish, true, false) end
    if S.msg == "" or S.msg:find("on this track%.") then
      S.msg = "Added " .. p.name .. " (" .. p.meter .. ", " .. p.bars .. (p.bars == 1 and " bar)." or " bars).")
      if reaper.TrackFX_GetCount(main) == 0 then
        S.msg = S.msg .. " This track has no drum sound yet. Press Drum kit."
      end
    end
  end)
  reaper.PreventUIRefresh(-1)
  reaper.UpdateTimeline()
  reaper.UpdateArrange()
  reaper.Undo_EndBlock("Insert drum pattern: " .. p.name, -1)
  if not ok then S.msg = "Could not add the pattern: " .. tostring(e) end
  S.untilTime = reaper.time_precise() + 6
end
local function insertAtCursor() insert(S.sel, reaper.GetSelectedTrack(0, 0), reaper.GetCursorPosition(), true) end
local function dropAt(p, mx, my)
  local track = reaper.GetTrackFromPoint(mx, my)
  local _, info = reaper.GetThingFromPoint(mx, my)
  info = info or ""
  if not track and not info:find("arrange") then S.msg = "Drop the pattern on a track in the arrange view."; S.untilTime = reaper.time_precise() + 6; return end
  local t
  if info:find("arrange") then t = reaper.GetSet_ArrangeView2(0, false, mx, mx + 1, 0, 0)
  else t = reaper.GetCursorPosition() end
  insert(p, track, math.max(0, t), false)
end

---------------------------------------------------------------- the window

local floor, max, min = math.floor, math.max, math.min
local STRIP, FOOT, ROW, SROW = 94, 152, 18, 15
local drag, fresh, shownRows, styleRows = nil, true, 1, 1

local function fit(s, w)
  if K.measure(s) <= w then return s end
  while #s > 1 and K.measure(s .. "...") > w do s = s:sub(1, -2) end
  return s .. "..."
end
local function save(k) reaper.SetExtState(EXT, k, S[k] and "1" or "0", true) end
local function world() return WORLD[S.query == "" and S.style > 0 and HOME[lib.styles[S.style].name] or "camp"] end
local function pickStyle(i)
  S.style, S.query = max(0, min(#lib.styles, i)), ""
  if S.style < S.sscroll then S.sscroll = S.style
  elseif S.style >= S.sscroll + styleRows then S.sscroll = S.style - styleRows + 1 end
  refilter()
end
local function pickPattern(by)
  for i, p in ipairs(list) do
    if p == S.sel then
      local j = max(1, min(#list, i + by))
      S.sel = list[j]
      if j <= S.scroll then S.scroll = j - 1 elseif j > S.scroll + shownRows then S.scroll = j - shownRows end
      return
    end
  end
end
local function addKitHere()
  local t = reaper.GetSelectedTrack(0, 0)
  reaper.Undo_BeginBlock()
  if t then addKit(owner(t)) else newDrumTrack() end
  reaper.Undo_EndBlock("Add drum kit", -1)
  S.untilTime = reaper.time_precise() + 6
end

-- A thin bar that shows where a list is.
local function slider(x, y, h, at, shown, total)
  if total <= shown then return end
  K.rect(x, y, 2, h, {38,38,56})
  local len = max(8, floor(h * shown / total))
  K.rect(x, y + floor((h - len) * at / (total - shown) + 0.5), 2, len, {150,150,170})
end
local function wheel(x, y, w, h)
  if gfx.mouse_wheel == 0 or K.mx < x or K.mx >= x+w or K.my < y or K.my >= y+h then return 0 end
  local by = gfx.mouse_wheel > 0 and -3 or 3
  gfx.mouse_wheel = 0
  return by
end

local function header(w)
  K.scene(w.bg, 0, 0, K.w, STRIP, 322, 0.30)
  -- The guitarist and the boss nod at the speed of the pattern.
  local frame = 0
  if K.motion then
    local beat = K.t * (S.sel and S.sel.bpm or 100) / 60
    frame = ({2, 3, 0, 1})[floor((beat % 1) * 4) + 1]
  end
  local bw = K.actorSize(w.boss)
  K.actor("hero", frame, 44, STRIP)
  K.actor(w.boss, frame, K.w - bw/2 - 2, STRIP + 8)

  local x, right = 92, K.w - bw - 6
  local st = S.style > 0 and lib.styles[S.style]
  local name = S.query ~= "" and "Search" or st and st.name or "All styles"
  local about = S.query ~= "" and "Looking through every style." or st and st.desc or "Every pattern in the library."
  K.text(name:upper(), x, 9, w.color, "big")
  K.wrap(about, x, 25, right - x, "bone", 2)
  local bx = K.button("", x, 66, function() S.meter = (S.meter - 2) % #METERS + 1; refilter(true) end, {id="meterback", sign="previous"})
  K.button("Time: " .. METERS[S.meter], bx, 66, function() S.meter = 1; refilter(true) end, {id="meter", w=74, on=S.meter > 1, color=w.color})
  bx = K.button("", bx + 78, 66, function() S.meter = S.meter % #METERS + 1; refilter(true) end, {id="meternext", sign="next"})
  -- the search field
  local fw = right - bx - 6
  K.rect(bx + 4, 66, fw, 19, {8,8,16}); K.rect(bx + 5, 67, fw - 2, 17, {24,23,38})
  if S.query == "" then K.text("Type to search", bx + 11, 71, "dim")
  else
    local tw = K.text(fit(S.query, fw - 40), bx + 11, 71, "bone")
    if K.t % 1 < 0.55 then K.rect(bx + 13 + tw, 70, 1, 11, "gold") end
    K.button("", bx + fw - 21, 66, function() S.query = ""; refilter(true) end, {id="clear", sign="clear", flat=true, w=20})
  end
end

local function styles(w, x, y, wide, h)
  K.panel(x, y, wide, h, w.color)
  styleRows = floor((h - 12) / SROW)
  local total = #lib.styles + 1
  S.sscroll = max(0, min(max(0, total - styleRows), S.sscroll + wheel(x, y, wide, h)))
  for r = 1, styleRows do
    local i = r - 1 + S.sscroll
    if i > #lib.styles then break end
    local ry = y + 6 + (r-1)*SROW
    local lit = K.area("style"..i, x+4, ry, wide-10, SROW, function() pickStyle(i) end)
    local on = S.query == "" and i == S.style
    local c = i == 0 and "gold" or WORLD[HOME[lib.styles[i].name]].color
    if on then
      K.rect(x+5, ry, wide-13, SROW-1, c); K.rect(x+5, ry, wide-13, 1, {255,255,255}, 0.5)
    elseif lit then K.rect(x+5, ry, wide-13, SROW-1, {52,52,76}) end
    K.rect(x+9, ry+5, 3, 4, on and "dark" or c)
    K.text(i == 0 and "All styles" or short(lib.styles[i].name), x+17, ry+3, on and "dark" or lit and "bone" or "quiet", nil, nil, on)
  end
  slider(x+wide-5, y+6, h-12, S.sscroll, styleRows, total)
end

local function patterns(w, x, y, wide, h, clickedTwice)
  K.panel(x, y, wide, h, w.color)
  shownRows = floor((h - 10) / ROW)
  S.scroll = max(0, min(max(0, #list - shownRows), S.scroll + wheel(x, y, wide, h)))
  if #list == 0 then K.text("No patterns here. Try another part, time or word.", x+wide/2, y+floor(h/2)-6, "quiet", nil, "center") end
  local mixed = S.query ~= "" or S.style == 0
  for r = 1, shownRows do
    local p = list[r + S.scroll]
    if not p then break end
    local ry = y + 5 + (r-1)*ROW
    local on = p == S.sel
    local lit = K.area("pattern"..r, x+4, ry, wide-10, ROW, function()
      S.sel = p
      drag = {p=p, x=gfx.mouse_x, y=gfx.mouse_y}
    end, function() drag = nil; insertAtCursor() end)
    if on or lit then K.rect(x+5, ry, wide-13, ROW-1, on and {62,62,92} or {40,40,60}) end
    if on then K.rect(x+5, ry, 2, ROW-1, INK[p.part]) end
    K.text(p.part, x+13, ry+4, INK[p.part])
    local right = x + wide - 14
    K.text(p.bars .. (p.bars == 1 and " bar" or " bars"), right, ry+4, "quiet", nil, "right")
    K.text(p.bpm .. " BPM", right-50, ry+4, "quiet", nil, "right")
    K.text(p.meter, right-110, ry+4, p.meter == "4/4" and "quiet" or "gold", nil, "right")
    local room = right - 140 - (x+94)
    local tw = K.text(fit(p.name, room), x+94, ry+4, "bone")
    if mixed and room - tw > 40 then K.text(fit(short(p.style), room-tw-10), x+104+tw, ry+4, "dim") end
  end
  slider(x+wide-5, y+6, h-12, S.scroll, shownRows, #list)
end

local function grid(p, x, y, w, h)
  local used, rows, at = {}, {}, {}
  for _, e in ipairs(p.notes) do used[e.n] = true end
  for _, row in ipairs(ROWS) do if used[row[1]] then rows[#rows+1] = row end end
  local rh = min(13, floor(h / #rows))
  local gx, gw = x + 64, w - 64
  local bars = min(p.bars, 2)
  local bar = p.len / p.bars
  local span = bar * bars
  for i, row in ipairs(rows) do
    local ry = y + (i-1)*rh
    at[row[1]] = ry
    K.rect(gx, ry, gw, rh-1, i % 2 == 1 and {30,29,46} or {24,23,38})
    if rh >= 10 or i % 2 == 1 then K.text(row[2], x, ry + floor((rh-10)/2), "quiet") end
  end
  for t = 0, span - 1, p.den >= 8 and 240 or 480 do
    K.rect(gx + floor(t/span*gw), y, 1, #rows*rh - 1, t % bar == 0 and {150,150,170} or {58,57,80})
  end
  for _, e in ipairs(p.notes) do
    if e.t < span then
      local nx, nw = gx + floor(e.t/span*gw) + 1, max(2, min(5, floor(60/span*gw)))
      K.rect(nx, at[e.n]+1, nw, rh-3, INK[p.part], 0.35 + 0.65*e.v/127)
      if e.v > 110 then K.rect(nx, at[e.n]+1, nw, 1, {255,255,255}, 0.6) end
    end
  end
end

local function foot(w, x, y, wide, h)
  K.panel(x, y, wide, h, w.color)
  local p = S.sel
  local ix, iw = x + 12, wide - 24
  if p then
    K.text(fit(p.name:upper(), iw), ix, y+9, "bone", "big")
    local info = p.meter .. "   " .. p.bpm .. " BPM"
    if K.measure(p.name, "big") + K.measure(info) + 20 < iw then K.text(info, x+wide-12, y+8, "gold", nil, "right") end
    if S.msg ~= "" and reaper.time_precise() < S.untilTime then K.wrap(S.msg, ix, y+24, iw, "gold", 2)
    else K.wrap(p.desc, ix, y+24, iw, "bone", 2) end
    grid(p, ix, y+55, iw, 66)
  end
  local by = y + h - 25
  local bx = K.button("Add to track", ix, by, insertAtCursor, {on=true, color="gold", id="add", sign="add", off=not p})
  bx = K.button("Drum kit", bx, by, addKitHere, {id="kit"})
  for _, o in ipairs({
      {"sig", "Set time", "%s: the project changes to the pattern's time signature, then back."},
      {"tempo", "Set tempo", "%s: the project changes to the pattern's tempo, then back."},
      {"split", "4 tracks", "%s: kick, snare, toms and cymbals go on their own tracks."}}) do
    bx = K.button(o[2], bx, by, function()
      S[o[1]] = not S[o[1]]; save(o[1])
      S.msg = o[3]:format(S[o[1]] and "On" or "Off"); S.untilTime = reaper.time_precise() + 6
    end, {id=o[1], on=S[o[1]], color="teal"})
  end
end

local function draw()
  local w = world()
  header(w)
  K.rect(0, STRIP, K.w, K.h - STRIP, {13,12,22})
  local top = STRIP + 4
  local side = 146
  styles(w, 6, top, side, K.h - top - 6)
  local x = 6 + side + 5
  local wide = K.w - x - 6
  local bx = x
  for _, part in ipairs(PARTS) do
    bx = K.button(part, bx, top, function() S.part = part; refilter(true) end,
      {id="part"..part, on=S.part == part, color=part == "All" and w.color or INK[part] == "quiet" and "bone" or INK[part], w=K.measure(part)+12}) - 1
  end
  local ly = top + 24
  local fy = K.h - FOOT - 6
  patterns(w, x, ly, wide, fy - ly - 5)
  foot(w, x, fy, wide, FOOT)
  if drag and drag.on then
    local label = drag.p.name .. "  " .. drag.p.meter
    local lw = K.measure(label) + 16
    K.panel(min(K.mx + 8, K.w - lw), min(K.my + 8, K.h - 22), lw, 20, INK[drag.p.part] , 1)
    K.text(label, min(K.mx + 8, K.w - lw) + 8, min(K.my + 8, K.h - 22) + 5, "bone")
  end
end

local mouse = 0
local lastId, lastAt = nil, 0
local function tip(s, x, y) reaper.TrackCtl_SetToolTip(s, x or 0, y or 0, true) end

local function loop()
  local ch = gfx.getchar()
  if ch < 0 then return end
  local now = reaper.time_precise()
  K.begin(now, gfx.mouse_x, gfx.mouse_y)
  draw()
  local down = gfx.mouse_cap & 1 == 1
  if down and mouse & 1 == 0 then
    local b = K.at(K.mx, K.my)
    if b then
      local again = b.twice and lastId == b.id and now - lastAt < 0.4
      lastId, lastAt = b.id, again and 0 or now
      if again then b.twice() else b.go() end
    end
  end
  mouse = gfx.mouse_cap

  if ch == 27 then
    if drag and drag.on then drag = nil; tip("")
    elseif S.query ~= "" then S.query = ""; refilter(true)
    else gfx.quit(); return end
  elseif ch == 8 then S.query = S.query:sub(1, -2); refilter(true)
  elseif ch == 13 then insertAtCursor()
  elseif ch == 30064 then pickPattern(-1)
  elseif ch == 1685026670 then pickPattern(1)
  elseif ch == 1818584692 then pickStyle(S.style - 1)
  elseif ch == 1919379572 then pickStyle(S.style + 1)
  elseif ch >= 32 and ch < 127 then S.query = S.query .. string.char(floor(ch)); refilter() end

  if drag then
    if down then
      if not drag.on and math.abs(gfx.mouse_x - drag.x) + math.abs(gfx.mouse_y - drag.y) > 8 then drag.on = true end
      if drag.on then
        local mx, my = reaper.GetMousePosition()
        local out = gfx.mouse_x < 0 or gfx.mouse_y < 0 or gfx.mouse_x >= gfx.w or gfx.mouse_y >= gfx.h
        if out then tip(drag.p.name .. "  " .. drag.p.meter, mx + 16, my + 16) else tip("") end
      end
    else
      local d = drag
      drag = nil
      if d.on then
        tip("")
        if gfx.mouse_x < 0 or gfx.mouse_y < 0 or gfx.mouse_x >= gfx.w or gfx.mouse_y >= gfx.h then
          dropAt(d.p, reaper.GetMousePosition())
        end
      end
    end
  end
  gfx.mouse_wheel = 0
  gfx.update()
  reaper.defer(loop)
end

-- Toolbar button: a second click closes the window, and the button is lit while it is open.
if reaper.set_action_options then reaper.set_action_options(1|4) end
-- Moving scenery and scan lines follow the Options of Reaper Guitar Practice.
K.motion = reaper.GetExtState("PracticeCoach", "motion") ~= "0"
K.lines = reaper.GetExtState("PracticeCoach", "scanlines") ~= "0"

local d, x, y, w, h = get("window", ""):match("(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+)")
if not d then
  local l, t, r, b = reaper.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, true)
  if r - l < 400 then l, t, r, b = 0, 0, 1280, 900 end
  w, h = min(1280, floor((r-l)*0.95)), min(860, floor((b-t)*0.9))
  d, x, y = 0, l + (r-l-w)//2, t + (b-t-h)//2
end
gfx.init("Metal Drum Browser", tonumber(w), tonumber(h), tonumber(d), tonumber(x), tonumber(y))
if not K.load() then reaper.MB("The pictures are missing. Keep this folder together with the rest of Reaper Guitar Practice.", "Metal Drum Browser", 0) end
refilter()
reaper.atexit(function()
  if reaper.set_action_options then reaper.set_action_options(8) end
  local dock, wx, wy, ww, wh = gfx.dock(-1, 0, 0, 0, 0)
  if ww and ww > 200 then
    reaper.SetExtState(EXT, "window", table.concat({floor(dock),floor(wx),floor(wy),floor(ww),floor(wh)}, ","), true)
  end
  tip("")
  gfx.quit()
end)
loop()

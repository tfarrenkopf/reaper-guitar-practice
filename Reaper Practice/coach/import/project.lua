-- Lays an imported song out as a REAPER project: tempo map, named tracks in folders,
-- instruments, MIDI on the channels the file uses, and a region for every part.
-- T holds the track helpers of Practice Coach.lua.
return function(T, L)
local r = reaper
local P = {}
local X = dofile(debug.getinfo(1, "S").source:match("^@(.*[/\\])").."dexed.lua")
local floor, max, min = math.floor, math.max, math.min

-- The kinds of sound pc_song.jsfx can make, in the order of its slider1, and how loud each starts.
P.kinds = {[0]={"overdriven", "overdriven guitar", -23}, {"clean", "clean guitar", -15}, {"acoustic", "acoustic guitar", -15},
  {"bass", "bass", -16}, {"keys", "keys", -16}, {"organ", "organ", -18}, {"strings", "strings", -15}, {"lead", "lead", -17}}
function P.soundFile(kind) return "pc_song_"..P.kinds[kind][1]..".jsfx" end

-- Same choice as kind_of in pc_song.jsfx.
function P.kindOf(p)
  if p == 24 or p == 25 or p == 46 or p >= 104 and p <= 107 then return 2 end
  if p >= 26 and p <= 28 or p == 31 then return 1 end
  if p == 29 or p == 30 then return 0 end
  if p >= 32 and p <= 39 then return 3 end
  if p >= 16 and p <= 23 then return 5 end
  if p >= 40 and p <= 55 and p ~= 45 and p ~= 47 or p >= 88 and p <= 95 then return 6 end
  if p >= 56 and p <= 87 then return 7 end
  return 4
end
function P.instrument(t) return t.drums and "Drum kit" or L.programs[t.program] or "Program "..t.program end

---------------------------------------------------------------- the synths

-- Drums play through MT Power Drum Kit, everything else through Dexed. A synth that is not
-- installed leaves its tracks on the small built-in sounds.
P.synths = {dexed={title="Dexed", word="dexed", filter="pc_dexed.jsfx"},
  kit={title="MT Power Drum Kit", word="powerdrumkit", filter="pc_mtkit.jsfx"}}
local function squash(s) return (s:lower():gsub("[^%w]", "")) end

local found = {}
local function find(s)                                    -- the synth's name in REAPER's list of effects
  if found[s] ~= nil then return found[s] end
  found[s] = false
  if not r.APIExists("EnumInstalledFX") then return false end
  local best, i = 0, 0
  while true do
    local ok, name = r.EnumInstalledFX(i)
    if not ok then break end
    local kind = name:match("^(%w+):")
    local rank = ({VST3i=4, VST3=4, VSTi=3, VST=3, CLAPi=2, CLAP=2, AUi=1, AU=1})[kind or ""] or 0
    if rank > best and squash(name:gsub("^%w+:", "")):find(s.word, 1, true) then best, found[s] = rank, name end
    i = i+1
  end
  return found[s]
end
function P.lookAgain() found = {} end                      -- a synth may have been installed since
local function has(tr, s)                                 -- the synth's place on a track
  for i = 0, r.TrackFX_GetCount(tr)-1 do
    local _, name = r.TrackFX_GetFXName(tr, i, "")
    if not name:find("^JS") and not name:find("Practice Coach", 1, true) and squash(name):find(s.word, 1, true) then return i end
  end
end
local function synthOf(t) return t.drums and P.synths.kit or P.synths.dexed end

-- The program that plays most of a track's notes. Dexed keeps one sound for the whole track.
local function mainProgram(t)
  if #t.programs == 0 then return t.program end
  local count, best = {}, t.program
  for _, n in ipairs(t.notes) do
    local p = t.program
    for _, c in ipairs(t.programs) do if c.qn <= n.qn+1e-6 then p = c.program end end
    count[p] = (count[p] or 0)+1
    if count[p] > (count[best] or 0) then best = p end
  end
  return best
end

-- Puts a track's synth on it, behind the small effect that fits the song's MIDI to it.
local function addSynth(tr, t)
  local s = synthOf(t)
  local name = find(s)
  if not name then return false end
  local before = r.TrackFX_GetCount(tr)
  local ok = T.addSound(tr, s.filter)
  if ok then
    -- The list shows "VST3i: Name (Maker) (16 out)". Try that, then less and less of it.
    local short = name:gsub("^%w+: *", "")
    local fx = -1
    for _, try in ipairs({name, short, (short:gsub(" *%(%d+ out%)$", "")), (short:gsub(" *%(.*$", ""))}) do
      if fx < 0 then fx = r.TrackFX_AddByName(tr, try, false, -1) end
    end
    if fx >= 0 then
      r.TrackFX_Show(tr, fx, 2)
      r.TrackFX_Show(tr, fx, 0)
      if s == P.synths.kit or X.load(tr, fx, X.kindOf(mainProgram(t))) > 100 then return true end
    end
  end
  for i = r.TrackFX_GetCount(tr)-1, before, -1 do r.TrackFX_Delete(tr, i) end
  return false
end

-- Which synths an imported song would use, and which of those REAPER doesn't have.
function P.missing(song)
  local out, seen = {}, {}
  for _, t in ipairs(song.tracks) do
    local s = synthOf(t)
    if not seen[s] and not find(s) then out[#out+1] = s.title end
    seen[s] = true
  end
  return out
end
-- Whether some track of an open song still plays through a built-in sound that a synth can replace.
local function builtIn(tr)
  local list = {}
  for i = 0, r.TrackFX_GetCount(tr)-1 do
    local _, name = r.TrackFX_GetFXName(tr, i, "")
    if name:find("Practice Coach", 1, true) or name:find("pc_", 1, true) then list[#list+1] = i end
  end
  return list
end
function P.canSwitch(song, tracks)
  for i, t in ipairs(song.tracks) do
    local tr = tracks[i]
    if tr and #builtIn(tr) > 0 and not has(tr, synthOf(t)) and find(synthOf(t)) then return true end
  end
  return false
end
-- Moves an open song from the built-in sounds to the synths. Notes, takes and other effects stay.
function P.switch(song, tracks)
  local n = 0
  for i, t in ipairs(song.tracks) do
    local tr = tracks[i]
    local old = tr and not has(tr, synthOf(t)) and builtIn(tr) or {}
    if #old > 0 and addSynth(tr, t) then
      for k = #old, 1, -1 do r.TrackFX_Delete(tr, old[k]) end
      n = n+1
    end
  end
  return n
end

local families = {
  {"guitar", "Guitars", {220,120,70}}, {"bass", "Basses", {120,90,170}}, {"drums", "Drums", {130,130,130}},
  {"other", "Keys and others", {90,150,140}}}

-- The bar of clicks before the song, in quarter notes.
function P.countIn(song)
  local b = song.bars[1]
  local len = b.num*4/b.den
  return len >= 3 and len <= 6 and len or 4
end

-- A time signature that is exactly as long as the bar. Pickup bars are shorter than what is written.
local function meter(bar)
  if math.abs(bar.num*4/bar.den-bar.len) < 1e-6 then return bar.num, bar.den end
  for _, den in ipairs({4, 8, 16, 32, 64}) do
    local n = bar.len*den/4
    if math.abs(n-floor(n+0.5)) < 1e-6 then return floor(n+0.5), den end
  end
  return bar.num, bar.den
end

-- Tempo and time signature changes on REAPER's time line. The tempo counts quarter notes.
function P.tempoMap(song)
  local count = P.countIn(song)
  local list = {}
  local first = song.bars[1]
  local num, den = first.num, first.den
  if first.num*4/first.den ~= count then num, den = 4, 4 end
  list[1] = {qn=0, bpm=song.tempos[1].bpm, num=num, den=den}
  local t = 1
  local bpm = song.tempos[1].bpm
  for _, bar in ipairs(song.bars) do
    local n, d = meter(bar)
    local mark
    if n ~= num or d ~= den then
      mark = {qn=count+bar.qn, bpm=bpm, num=n, den=d}
      num, den = n, d
      list[#list+1] = mark
    end
    while song.tempos[t] and song.tempos[t].qn < bar.qn+bar.len-1e-6 do
      local m = song.tempos[t]
      if m.bpm ~= bpm then
        bpm = m.bpm
        if mark and m.qn <= bar.qn+1e-6 then mark.bpm = bpm
        else list[#list+1] = {qn=count+m.qn, bpm=bpm, num=0, den=0} end
      end
      t = t+1
    end
  end
  local time, last = 0, list[1]
  for _, m in ipairs(list) do
    time = time+(m.qn-last.qn)*60/last.bpm
    m.time, last = time, m
  end
  return list, count
end

local function insert(take, chan, status, a, b, at)
  r.MIDI_InsertCC(take, false, false, at, status, chan, a, b)
end
local function wheel(take, chan, at, semis)
  local v = max(0, min(16383, floor(8192+semis/12*8192+0.5)))
  insert(take, chan, 0xE0, v&127, v>>7, at)
end

local function writeTrack(proj, take, song, t, count)
  local function ppq(qn) return floor(r.MIDI_GetPPQPosFromProjQN(take, qn)+0.5) end
  local channels = t.drums and {t.channel} or {t.channel, t.channel2}
  if not t.drums then
    for _, c in ipairs(channels) do
      insert(take, c, 0xB0, 0, min(127, t.bank), 0)
      insert(take, c, 0xC0, t.program, 0, 1)
      -- Tell any synth that the pitch wheel spans twelve half-steps, as pc_song.jsfx does.
      -- These only work in this order, so each gets its own tick.
      for i, cc in ipairs({{101, 0}, {100, 0}, {6, 12}, {38, 0}}) do insert(take, c, 0xB0, cc[1], cc[2], 1+i) end
    end
    for _, p in ipairs(t.programs) do
      for _, c in ipairs(channels) do insert(take, c, 0xC0, p.program, 0, ppq(count+p.qn)) end
    end
  end
  local plucked = not t.drums and P.kindOf(t.program) < 4
  local strings = {}
  for _, n in ipairs(t.notes) do
    local vel = n.vel
    if plucked then                                       -- 64 and lower means palm-muted there
      if n.dead then vel = 36 elseif n.palm then vel = 46+floor(vel/127*18) else vel = 66+floor(vel/127*61) end
    end
    local chan = n.bent and t.channel2 or t.channel
    local a = max(0, ppq(count+n.qn))
    local b = max(a+10, ppq(count+n.qn+n.len*(n.bent and 1 or 0.98)))
    if n.bent then b = max(a+10, b-4) end                 -- off just before the wheel goes back
    r.MIDI_InsertNote(take, false, false, a, b, chan, n.pitch, max(1, min(127, vel)), true)
    if n.string then strings[#strings+1] = string.format("%.0f:%d:%d=%d", a, n.pitch, chan, n.string) end
  end
  for _, w in ipairs(t.wheel) do wheel(take, t.channel2, max(0, ppq(count+w.qn)-2), w.semis) end
  for _, label in ipairs(t.labels) do
    r.MIDI_InsertTextSysexEvt(take, false, false, ppq(count+label.qn), label.chord and 1 or 6, label.text)
  end
  r.MIDI_Sort(take)
  if t.open and #t.open == 6 and #strings > 0 then        -- strings for Guitar Tab View, which knows six
    table.sort(strings)
    r.GetSetMediaItemTakeInfo_String(take, "P_EXT:GUITAR_TAB_TUNING_V1", table.concat(t.open, ","), true)
    r.GetSetMediaItemTakeInfo_String(take, "P_EXT:GUITAR_TAB_STRINGS_V1", "v1;"..table.concat(strings, ";"), true)
  end
end

-- Fills an empty project. Returns false when a built-in sound did not load.
function P.build(proj, song)
  local complete = true
  local map, count = P.tempoMap(song)
  r.SetCurrentBPM(proj, map[1].bpm, false)
  for _, m in ipairs(map) do
    r.SetTempoTimeSigMarker(proj, -1, m.time, -1, -1, m.bpm, m.num, m.den, false)
  end
  r.GetSetProjectInfo_String(proj, "PROJECT_TITLE", song.title or "", true)
  r.GetSetProjectInfo_String(proj, "PROJECT_AUTHOR", song.artist or "", true)

  local mine = T.addTrack(proj, "My guitar", {90,160,230}, "mine")
  r.SetMediaTrackInfo_Value(mine, "I_RECINPUT", 0)
  r.SetMediaTrackInfo_Value(mine, "I_RECMON", 0)
  r.SetMediaTrackInfo_Value(mine, "I_RECARM", 1)

  local total = count+song.length
  local clicks = T.addTrack(proj, "Count-in", {80,80,80}, "count")
  if not T.addSound(clicks, "pc_drums.jsfx") then complete = false end
  local _, take = T.addItem(proj, clicks, count, "Count-in")
  local beat = map[1].den == 8 and map[1].num%3 == 0 and 1.5 or 4/map[1].den
  for q = 0, count-0.01, beat do T.addNote(take, q, 0.12, 37, q == 0 and 120 or 95) end
  r.MIDI_Sort(take)

  for _, f in ipairs(families) do
    local set = {}
    for _, t in ipairs(song.tracks) do if t.family == f[1] then set[#set+1] = t end end
    if #set > 1 then
      r.SetMediaTrackInfo_Value(T.addTrack(proj, f[2], f[3], "folder"), "I_FOLDERDEPTH", 1)
    end
    for i, t in ipairs(set) do
      local tr = T.addTrack(proj, t.name, t.color or f[3], "song"..t.index)
      if #set > 1 and i == #set then r.SetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH", -1) end
      r.SetMediaTrackInfo_Value(tr, "D_VOL", min(1.6, max(0, (t.volume or 0.8)/0.8)))
      r.SetMediaTrackInfo_Value(tr, "D_PAN", t.pan)
      if t.mute then r.SetMediaTrackInfo_Value(tr, "B_MUTE", 1) end
      local ok = addSynth(tr, t)
      if t.drums then
        ok = ok or T.addSound(tr, "pc_drums.jsfx")
        for pitch, name in pairs(L.drumNames) do r.SetTrackMIDINoteNameEx(proj, tr, pitch, -1, name) end
      else
        local kind = P.kindOf(t.program)
        ok = ok or T.addSound(tr, P.soundFile(kind), {[2]=P.kinds[kind][3]})
      end
      if not ok then complete = false end
      local _, tk = T.addItem(proj, tr, total,
        string.format("%s, channel %d", t.name == P.instrument(t) and t.name or t.name.." - "..P.instrument(t), t.channel+1))
      writeTrack(proj, tk, song, t, count)
    end
  end

  for _, s in ipairs(song.sections) do
    r.AddProjectMarker2(proj, true, r.TimeMap2_QNToTime(proj, count+s.qn), r.TimeMap2_QNToTime(proj, count+s.endQN), s.title, -1, 0)
  end
  r.SetEditCurPos2(proj, 0, true, false)
  return complete
end

return P
end

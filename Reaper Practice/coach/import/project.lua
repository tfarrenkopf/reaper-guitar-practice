-- Lays an imported song out as a REAPER project: tempo map, named tracks in folders,
-- instruments, MIDI on the channels the file uses, and a region for every part.
-- T holds the track helpers of Reaper Guitar Practice.lua.
return function(T, L)
local r = reaper
local P = {}
local HERE = debug.getinfo(1, "S").source:match("^@(.*[/\\])")
local X = dofile(HERE.."dexed.lua")
local F = dofile(HERE.."bake.lua")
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
P.synths = {dexed={title="Dexed", word="dexed"},
  kit={title="MT Power Drum Kit", word="powerdrumkit"}}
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
-- Our own effects, by the names they have or had.
local function ours(name)
  return name:find("Reaper Guitar Practice", 1, true) or name:find("Practice Coach", 1, true) or name:find("pc_%a+[%w_]*%.jsfx")
end
local function has(tr, s)                                 -- the synth's place on a track
  for i = 0, r.TrackFX_GetCount(tr)-1 do
    local _, name = r.TrackFX_GetFXName(tr, i, "")
    if not name:find("^JS") and not ours(name) and squash(name):find(s.word, 1, true) then return i end
  end
end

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

-- What a track should play through: {synth, sound for Dexed, its loudness}, and how its MIDI is written:
-- the half-steps of the pitch wheel, and plucked where no program tells a guitar or bass.
local function wantedBySong(t)
  if t.drums then return {synth=P.synths.kit} end
  return {synth=P.synths.dexed, sound=X.kindOf(mainProgram(t)), wheel=12}
end
-- The tracks of a level, by their role. The loudness follows that of the built-in sounds.
P.levelTracks = {
  guide={synth=P.synths.dexed, sound="overdriven", gain=0.45},
  harmony={synth=P.synths.dexed, sound="overdriven", gain=0.36},
  backing={synth=P.synths.dexed, sound="overdriven", gain=0.16},
  bass={synth=P.synths.dexed, sound="bass", gain=0.78},
  drums={synth=P.synths.kit}}

-- Puts a synth at the end of a track. P.fit makes the track's MIDI right for it.
function P.addSynth(tr, want)
  local s = want.synth
  local name = find(s)
  if not name then return false end
  local before = r.TrackFX_GetCount(tr)
  -- The list shows "VST3i: Name (Maker) (16 out)". Try that, then less and less of it.
  local short = name:gsub("^%w+: *", "")
  local fx = -1
  for _, try in ipairs({name, short, (short:gsub(" *%(%d+ out%)$", "")), (short:gsub(" *%(.*$", ""))}) do
    if fx < 0 then fx = r.TrackFX_AddByName(tr, try, false, -1) end
  end
  if fx >= 0 then
    r.TrackFX_Show(tr, fx, 2)
    r.TrackFX_Show(tr, fx, 0)
    if s == P.synths.kit or X.load(tr, fx, want.sound, want.gain) > 100 then return true end
  end
  for i = r.TrackFX_GetCount(tr)-1, before, -1 do r.TrackFX_Delete(tr, i) end
  return false
end

-- The tracks of an open song or level that a synth should play, as {track, wanted}.
function P.wanted(cur)
  local out = {}
  if cur.song then
    for i, t in ipairs(cur.song.tracks) do if cur.tracks[i] then out[#out+1] = {cur.tracks[i], wantedBySong(t)} end end
  else
    for role, want in pairs(P.levelTracks) do if cur[role] then out[#out+1] = {cur[role], want} end end
  end
  return out
end
-- Which of the synths a song or a level uses are not in REAPER's list.
local function missing(wants)
  local out, seen = {}, {}
  for _, want in ipairs(wants) do
    local s = want.synth
    if not seen[s] and not find(s) then out[#out+1] = s.title end
    seen[s] = true
  end
  return out
end
function P.missing(song)
  local wants = {}
  for _, t in ipairs(song.tracks) do wants[#wants+1] = wantedBySong(t) end
  return missing(wants)
end
function P.missingFor(cur)
  local wants = {}
  for _, w in ipairs(P.wanted(cur)) do wants[#wants+1] = w[2] end
  return missing(wants)
end
function P.missingForLevels() return missing({P.levelTracks.guide, P.levelTracks.drums}) end

-- The built-in sounds on a track.
local function builtIn(tr)
  local list = {}
  for i = 0, r.TrackFX_GetCount(tr)-1 do
    local _, name = r.TrackFX_GetFXName(tr, i, "")
    if ours(name) then list[#list+1] = i end
  end
  return list
end
function P.canSwitch(cur)
  for _, w in ipairs(P.wanted(cur)) do
    if #builtIn(w[1]) > 0 and not has(w[1], w[2].synth) and find(w[2].synth) then return true end
  end
  return false
end
-- Moves an open song or level from the built-in sounds to the synths. Notes, takes and other
-- effects stay. Returns how many tracks moved, and how many had to stay.
function P.switch(cur)
  local moved, stayed = 0, 0
  for _, w in ipairs(P.wanted(cur)) do
    local tr = w[1]
    local old = not has(tr, w[2].synth) and builtIn(tr) or {}
    if #old > 0 then
      if P.addSynth(tr, w[2]) then
        for k = #old, 1, -1 do r.TrackFX_Delete(tr, old[k]) end
        -- Into the place of the old sound, before any effects the player added behind it.
        local last = r.TrackFX_GetCount(tr)-1
        if old[1] < last then r.TrackFX_CopyToTrack(tr, last, tr, old[1], true) end
        moved = moved+1
      else stayed = stayed+1 end
    end
  end
  return moved, stayed
end

-- Tracks that have their synth, but also one of our own effects or MIDI that was not written for the synth.
-- Up to version 2.5 a small effect in front of the synth did what F does to the MIDI.
function P.canFit(cur)
  for _, w in ipairs(P.wanted(cur)) do
    local tr = w[1]
    if has(tr, w[2].synth) then
      if #builtIn(tr) > 0 then return true end
      for i = 0, r.CountTrackMediaItems(tr)-1 do
        local take = r.GetActiveTake(r.GetTrackMediaItem(tr, i))
        if take and r.TakeIsMIDI(take) and not F.done(take) then return true end
      end
    end
  end
  return false
end
-- Fits the MIDI of every track to its synth, and leaves the synth as the only one of the two effects.
function P.fit(cur)
  local w = cur.workout
  for _, it in ipairs(P.wanted(cur)) do
    local tr, want = it[1], it[2]
    if has(tr, want.synth) then
      F.track(tr, {kit=want.synth == P.synths.kit, wheel=want.wheel or 2, plucked=not cur.song, bpm=w and (w.start+w.target)/2})
      local list = builtIn(tr)
      for k = #list, 1, -1 do r.TrackFX_Delete(tr, list[k]) end
    end
  end
end

-- Moves the band of an open song or level, all but its drums, to by half-steps from how it was built.
local function pitched(cur)
  local out = {}
  if cur.song then
    for i, t in ipairs(cur.song.tracks) do if cur.tracks[i] and not t.drums then out[#out+1] = cur.tracks[i] end end
  else for _, role in ipairs({"guide", "harmony", "backing", "bass", "home"}) do out[#out+1] = cur[role] end end
  return out
end
-- song: the song at its new pitch, for the chord names.
function P.move(cur, by, song)
  local index = {}
  for i, tr in pairs(cur.tracks or {}) do index[tr] = i end
  return F.move(pitched(cur), by, song and function(tr, take)
    local out = {}
    for _, label in ipairs(song.tracks[index[tr]].labels) do
      if label.chord then out[floor(r.MIDI_GetPPQPosFromProjQN(take, P.countIn(song)+label.qn)+0.5)] = label.text end
    end
    return out
  end)
end
-- How far the band stands from how it was built. The takes hold this, so REAPER's undo takes it along.
function P.moved(cur)
  for _, tr in ipairs(pitched(cur)) do
    for i = 0, r.CountTrackMediaItems(tr)-1 do
      local take = r.GetActiveTake(r.GetTrackMediaItem(tr, i))
      if take and r.TakeIsMIDI(take) then return F.moved(take) end
    end
  end
  return 0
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

  local tracks = {}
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
      tracks[t.index] = tr
      if #set > 1 and i == #set then r.SetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH", -1) end
      r.SetMediaTrackInfo_Value(tr, "D_VOL", min(1.6, max(0, (t.volume or 0.8)/0.8)))
      r.SetMediaTrackInfo_Value(tr, "D_PAN", t.pan)
      if t.mute then r.SetMediaTrackInfo_Value(tr, "B_MUTE", 1) end
      local ok = P.addSynth(tr, wantedBySong(t))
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

  P.fit({song=song, tracks=tracks})
  for _, s in ipairs(song.sections) do
    r.AddProjectMarker2(proj, true, r.TimeMap2_QNToTime(proj, count+s.qn), r.TimeMap2_QNToTime(proj, count+s.endQN), s.title, -1, 0)
  end
  r.SetEditCurPos2(proj, 0, true, false)
  return complete
end

return P
end

-- @description Reaper Guitar Practice
-- @version 2.15.0
-- @about
--   Play-along guitar workouts in C standard, as a game in one window. Builds a
--   REAPER project for each level, then shows the music, the neck and the reason
--   for each part. It also imports Guitar Pro songs.
-- Copyright (C) 2026 tfarrenkopf. SPDX-License-Identifier: GPL-3.0-only
-- Free software under the GNU General Public License, version 3, without any warranty. See LICENSE.
local r = reaper
local VERSION = "2.15.0"
local TITLE = "Reaper Guitar Practice"
local EXT = "PracticeCoach"                               -- the old name: progress and projects are kept under it
local here = debug.getinfo(1, "S").source:match("^@(.*[/\\])") or ""
local sep = package.config:sub(1,1)
local M = dofile(here.."coach"..sep.."levels.lua")
local S = dofile(here.."coach"..sep.."score.lua")
local page = dofile(here.."coach"..sep.."page.lua")(here.."coach"..sep, S, M)
for _, w in ipairs(M.workouts) do for _, level in ipairs(w.levels) do M.layout(level) end end

local K = dofile(here.."coach"..sep.."pixel.lua")(here.."coach"..sep)
local G = dofile(here.."coach"..sep.."progress.lua")(M, EXT)

local ui = {mouse=0, status=nil, untilTime=0, screen="title"}
local st = {section=1, notes="all", guide="auto", ramp=true, passes=0, view="stage"}
local cur = {}            -- project, workout or song, tracks, items
local songs               -- the imported songs, set up once the window's tools exist

local E                   -- what the other files get to work with

local function say(text) ui.status, ui.untilTime = text, r.time_precise()+6 end

---------------------------------------------------------------- project building

local function installSounds()
  local dir = r.GetResourcePath()..sep.."Effects"..sep..EXT
  r.RecursiveCreateDirectory(dir, 0)
  local function install(name, target, change)
    local f = io.open(here.."coach"..sep..name, "rb")
    if not f then return false, "Missing file: coach"..sep..name end
    local data = f:read("a") f:close()
    if change then data = change(data) end
    local old = io.open(dir..sep..target, "rb")
    local same = old and old:read("a") == data
    if old then old:close() end
    if not same then
      local out = io.open(dir..sep..target, "wb")
      if not out then return false, "Could not write to "..dir end
      out:write(data) out:close()
    end
    return true
  end
  for _, name in ipairs({"pc_guitar.jsfx", "pc_bass.jsfx", "pc_drums.jsfx"}) do
    local ok, err = install(name, name)
    if not ok then return false, err end
  end
  -- A slider set from Lua does not stick on a new effect, so every kind of instrument in a
  -- song gets its own file, with that kind as the slider's default.
  for kind, k in pairs(songs.soundKinds) do
    local ok, err = install("pc_song.jsfx", songs.soundFile(kind), function(data)
      return (data:gsub("desc:[^\r\n]*", "desc:Reaper Guitar Practice "..k[2], 1):gsub("slider1:0<", "slider1:"..kind.."<", 1))
    end)
    if not ok then return false, err end
  end
  return true
end

local function addTrack(proj, name, color, role)
  local index = r.CountTracks(proj)
  r.InsertTrackAtIndex(index, false)
  local tr = r.GetTrack(proj, index)
  r.GetSetMediaTrackInfo_String(tr, "P_NAME", name, true)
  r.GetSetMediaTrackInfo_String(tr, "P_EXT:"..EXT, role, true)
  r.SetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR", r.ColorToNative(color[1],color[2],color[3])|0x1000000)
  return tr
end

local function addSound(tr, file, params)
  local fx = r.TrackFX_AddByName(tr, "JS: "..EXT.."/"..file, false, -1)
  if fx < 0 then fx = r.TrackFX_AddByName(tr, EXT.."/"..file, false, -1) end
  if fx < 0 then fx = r.TrackFX_AddByName(tr, "JS:"..EXT.."/"..file, false, -1) end
  if fx < 0 then return false end
  for index, value in pairs(params or {}) do r.TrackFX_SetParam(tr, fx, index, value) end
  r.TrackFX_Show(tr, fx, 2)               -- close the plugin window if REAPER floated it
  r.TrackFX_Show(tr, fx, 0)
  return true
end

-- A level's track plays through a synth, or through a built-in sound if REAPER doesn't have it.
local function addBand(tr, role, file, params)
  return songs.addSynth(tr, songs.levelTracks[role]) or addSound(tr, file, params)
end

local function addItem(proj, tr, totalQN, name)
  local a = r.TimeMap2_QNToTime(proj, 0)
  local b = r.TimeMap2_QNToTime(proj, totalQN)
  local item = r.CreateNewMIDIItemInProj(tr, a, b, false)
  r.SetMediaItemInfo_Value(item, "B_LOOPSRC", 0)
  local take = r.GetActiveTake(item)
  r.GetSetMediaItemTakeInfo_String(take, "P_NAME", name, true)
  return item, take
end

local function addNote(take, qn, len, pitch, vel)
  local a = r.MIDI_GetPPQPosFromProjQN(take, qn)
  local b = r.MIDI_GetPPQPosFromProjQN(take, qn+len)
  a, b = math.floor(a+0.5), math.floor(b+0.5)
  r.MIDI_InsertNote(take, false, false, a, b, 0, pitch, vel, true)
  return a
end

-- Pitch wheel moves for bends, slides and vibrato, in half-steps over beats.
local function wheel(take, qn, semis)
  local v = math.max(0, math.min(16383, math.floor(8192+semis/2*8191+0.5)))
  r.MIDI_InsertCC(take, false, false, math.floor(r.MIDI_GetPPQPosFromProjQN(take, qn)+0.5), 0xE0, 0, v&127, v>>7)
end
local function writeTechnique(take, qn, len, tech, from)
  if tech == "bend" then
    for i = 0, 8 do wheel(take, qn+i*0.05, 2*i/8) end
  elseif tech == "slide" then
    for i = 0, 6 do wheel(take, qn+i*0.03, from*(1-i/6)) end
  elseif tech == "vibrato" then
    for q = 0.3, len-0.1, 1/16 do wheel(take, qn+q, 0.3*math.sin((q-0.3)*2*math.pi*2.5)) end
  else return end
  wheel(take, qn+len*0.98, 0)
end

-- Writes guitar events and stores tuning and string choices for Guitar Tab View.
local function writeGuitar(take, sections, field, keep)
  local strings = {}
  for _, sec in ipairs(sections) do
    for _, ev in ipairs(sec[field] or {}) do
      if not keep or keep(ev) then
        local from, to = M.swung(sec, ev.qn), M.swung(sec, ev.qn+ev.len)
        local vel = ev.mute and 60 or (ev.single and (ev.pick == "D" and 108 or 96) or 112)
        if ev.slur then vel = 78 end
        for _, n in ipairs(ev.notes) do
          local a = addNote(take, sec.startQN+from, (to-from)*(ev.mute and 0.8 or 0.97), n[3], vel)
          strings[#strings+1] = string.format("%.0f:%d:%d=%d", a, n[3], 0, n[1])
        end
        if ev.tech then writeTechnique(take, sec.startQN+from, to-from, ev.tech, ev.slideFrom) end
      end
    end
  end
  r.MIDI_Sort(take)
  table.sort(strings)
  r.GetSetMediaItemTakeInfo_String(take, "P_EXT:GUITAR_TAB_TUNING_V1", table.concat(M.tuning, ","), true)
  r.GetSetMediaItemTakeInfo_String(take, "P_EXT:GUITAR_TAB_STRINGS_V1", "v1;"..table.concat(strings, ";"), true)
end

local function has(level, field)
  for _, sec in ipairs(level.sections) do if sec[field] then return true end end
end

local function buildProject(proj, w)
  local missing
  r.SetCurrentBPM(proj, w.start, false)
  if w.odd then
    for _, m in ipairs(w.meters) do
      local seven = m[2] == 3.5
      r.SetTempoTimeSigMarker(proj, -1, m[1]*60/w.start, -1, -1, w.start, seven and 7 or 4, seven and 8 or 4, false)
    end
  end

  local mine = addTrack(proj, "My guitar", {90,160,230}, "mine")
  r.SetMediaTrackInfo_Value(mine, "I_RECINPUT", 0)
  r.SetMediaTrackInfo_Value(mine, "I_RECMON", 0)
  r.SetMediaTrackInfo_Value(mine, "I_RECARM", 1)

  local guide = addTrack(proj, "Guide guitar", {220,120,70}, "guide")
  if not addBand(guide, "guide", "pc_guitar.jsfx", {[1]=60,[2]=-19}) then missing = true end
  local _, take = addItem(proj, guide, w.totalQN, w.title.." "..w.level.." - all notes")
  writeGuitar(take, w.sections, "events")

  local harmony, backing
  if has(w, "harmony") then
    local tr = addTrack(proj, "Harmony guitar", {190,160,80}, "harmony")
    harmony = tr
    if not addBand(tr, "harmony", "pc_guitar.jsfx", {[1]=60,[2]=-21}) then missing = true end
    local _, ht = addItem(proj, tr, w.totalQN, "Harmony guitar")
    writeGuitar(ht, w.sections, "harmonyEvents")
  end

  if has(w, "backing") then
    local back = addTrack(proj, "Backing guitar", {150,110,90}, "backing")
    backing = back
    if not addBand(back, "backing", "pc_guitar.jsfx", {[1]=45,[2]=-25}) then missing = true end
    local _, bt = addItem(proj, back, w.totalQN, "Backing guitar")
    writeGuitar(bt, w.sections, "backingEvents")
  end

  local bass = addTrack(proj, "Bass", {120,90,170}, "bass")
  if not addBand(bass, "bass", "pc_bass.jsfx") then missing = true end
  local _, bt = addItem(proj, bass, w.totalQN, "Bass")
  for _, sec in ipairs(w.sections) do
    for _, ev in ipairs(sec.backingEvents or sec.events) do
      local from, to = M.swung(sec, ev.qn), M.swung(sec, ev.qn+ev.len)
      addNote(bt, sec.startQN+from, (to-from)*0.95, 24+ev.root, ev.mute and 88 or 115)
    end
  end
  r.MIDI_Sort(bt)

  local drums = addTrack(proj, "Drums", {130,130,130}, "drums")
  if not addBand(drums, "drums", "pc_drums.jsfx") then missing = true end
  local _, dt = addItem(proj, drums, w.totalQN, "Drums")
  for _, sec in ipairs(w.sections) do
    for _, d in ipairs(M.drums(sec)) do addNote(dt, sec.startQN+d[1], 0.12, d[2], d[3]) end
  end
  r.MIDI_Sort(dt)

  local home = addTrack(proj, "Home notes (screen only)", {80,80,80}, "home")
  r.SetMediaTrackInfo_Value(home, "B_MUTE", 1)
  local _, ht = addItem(proj, home, w.totalQN, w.title.." "..w.level.." - home notes only")
  writeGuitar(ht, w.sections, "events", function(ev) return ev.home and not ev.mute end)

  songs.fit({workout=w, guide=guide, harmony=harmony, backing=backing, bass=bass, drums=drums})
  for _, sec in ipairs(w.sections) do
    r.AddProjectMarker2(proj, true, r.TimeMap2_QNToTime(proj, sec.startQN),
      r.TimeMap2_QNToTime(proj, sec.endQN), sec.title, -1, 0)
  end
  r.SetProjExtState(proj, EXT, "workout", w.key)
  r.SetProjExtState(proj, EXT, "level", tostring(w.level))
  r.SetProjExtState(proj, EXT, "version", VERSION)
  r.SetEditCurPos2(proj, 0, true, false)
  return not missing
end

-- Which level a project tab holds. Projects from the first version have no level saved.
local function identify(proj)
  local _, key = r.GetProjExtState(proj, EXT, "workout")
  local _, level = r.GetProjExtState(proj, EXT, "level")
  return key, tonumber(level) or 1
end

local function openWorkout(w)
  ui.screen = "stage"
  r.SetExtState(EXT, "last", w.key.."|"..w.level, true)
  local dir = here.."Projects"
  local path = dir..sep..w.file..".rpp"
  -- Already open in a tab? Switch to it.
  local i = 0
  while true do
    local proj, name = r.EnumProjects(i, "")
    if not proj then break end
    local key, level = identify(proj)
    if key == w.key and level == w.level then r.SelectProjectInstance(proj) return true end
    i = i+1
  end
  if r.GetPlayState() ~= 0 then r.OnStopButton() end
  local ok, err = installSounds()
  if not ok then say(err) return end
  if r.file_exists(path) then
    r.Main_OnCommand(41929, 0)              -- new project tab, ignoring the default template
    r.Main_openProject("noprompt:"..path)
    return true
  end
  r.RecursiveCreateDirectory(dir, 0)
  r.Main_OnCommand(41929, 0)
  local proj = r.EnumProjects(-1, "")
  r.PreventUIRefresh(1)
  local ran, result = xpcall(buildProject, debug.traceback, proj, w)
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  if not ran then
    r.ShowConsoleMsg("Reaper Guitar Practice could not build the project:\n"..tostring(result).."\n")
    say("This level could not be made. REAPER's console window has the details.")
    return
  end
  local without = songs.missingForLevels()
  if #without == 0 then r.SetProjExtState(proj, EXT, "synths", "2")
  else say("REAPER doesn't have "..table.concat(without, " or ")..", so simpler built-in sounds are used.") end
  r.Main_SaveProjectEx(proj, path, 8)      -- 8: the tab becomes this file
  if not result then
    say("The band sounds did not load. Restart REAPER, delete Projects/"..w.file..".rpp, and open it again.")
  end
end

---------------------------------------------------------------- reading the project

local function attach()
  local proj = r.EnumProjects(-1, "")
  local key, level = identify(proj)
  local songfile = songs.identify(proj)
  if songfile ~= "" then
    if cur.project ~= proj or cur.songfile ~= songfile then
      cur = songs.attach(proj)
      ui.pitch = nil
      st.result = nil
    end
    return
  end
  if cur.project == proj and not cur.songfile and cur.key == key and cur.level == level
    and (key == "" or r.ValidatePtr2(proj, cur.guide, "MediaTrack*")) then return end
  cur = {project=proj, key=key, level=level}
  for _, w in ipairs(M.workouts) do if w.key == key then cur.workout = w.levels[level] end end
  if not cur.workout then return end
  for i = 0, r.CountTracks(proj)-1 do
    local tr = r.GetTrack(proj, i)
    local _, role = r.GetSetMediaTrackInfo_String(tr, "P_EXT:"..EXT, "", false)
    if role ~= "" then cur[role] = tr end
  end
  if not cur.guide then cur.workout = nil return end
  local _, clean = r.GetProjExtState(proj, EXT, "clean")
  cur.clean = math.max(tonumber(clean) or 0, G.clean(cur.workout))
  st.section, st.passes, st.lastQN, st.result, st.cursor = 1, 0, nil, nil, nil
  ui.pitch = nil
  st.notes = "all"
  cur.needSelect = true
end

local function selectView()
  local proj = cur.project
  r.SelectAllMediaItems(proj, false)
  local tr = st.notes == "all" and cur.guide or st.notes == "home" and cur.home or nil
  local item = tr and r.GetTrackMediaItem(tr, 0)
  if item then r.SetMediaItemSelected(item, true) end
  r.UpdateArrange()
end

local function bpm() return r.Master_GetTempo() end
local function section() return cur.workout.sections[st.section] end
local function setLoop()
  local sec, proj = section(), cur.project
  r.GetSet_LoopTimeRange2(proj, true, true, r.TimeMap2_QNToTime(proj, sec.startQN),
    r.TimeMap2_QNToTime(proj, sec.endQN), false)
end
local function setTempo(value)
  value = math.max(30, math.min(220, value))
  local proj = cur.project
  if cur.workout.odd then
    -- Tempo lives on the time signature markers here, so change each and keep our place.
    local rolling = r.GetPlayStateEx(proj)&1 ~= 0
    local at = r.TimeMap2_timeToQN(proj, rolling and r.GetPlayPositionEx(proj) or r.GetCursorPositionEx(proj))
    r.PreventUIRefresh(1)
    for i = 0, r.CountTempoTimeSigMarkers(proj)-1 do
      local ok, _, measure, beat, _, num, den = r.GetTempoTimeSigMarker(proj, i)
      if ok then r.SetTempoTimeSigMarker(proj, i, -1, measure, beat, value, num, den, false) end
    end
    r.PreventUIRefresh(-1)
    r.UpdateTimeline()
    r.SetEditCurPos2(proj, r.TimeMap2_QNToTime(proj, at), false, rolling)
  else
    local at = r.TimeMap2_timeToQN(proj, r.GetCursorPositionEx(proj))
    r.SetCurrentBPM(proj, value, false)
    r.SetEditCurPos2(proj, r.TimeMap2_QNToTime(proj, at), false, false)   -- on the same note as before
  end
  setLoop()
end
local function playing() return r.GetPlayStateEx(cur.project)&1 ~= 0 end

local function play()
  local proj, sec = cur.project, section()
  setLoop()
  r.GetSetRepeatEx(proj, sec.loop and 1 or 0)
  r.SetEditCurPos2(proj, r.TimeMap2_QNToTime(proj, sec.countQN), true, false)
  st.passes, st.lastQN, st.result, st.whole = 0, nil, nil, not sec.loop
  r.OnPlayButtonEx(proj)
end
-- Records one time through a part, from its count-in, onto the track that record.lua holds.
local function record()
  local proj, sec = cur.project, section()
  if playing() then r.OnStopButtonEx(proj) end
  setLoop()
  r.GetSetRepeatEx(proj, 0)
  r.SetEditCurPos2(proj, r.TimeMap2_QNToTime(proj, sec.countQN), true, false)
  st.passes, st.lastQN, st.result, st.whole = 0, nil, nil, not sec.loop
  E.rec.arm()
  r.Main_OnCommand(1013, 0)
end
local function recording() return r.GetPlayStateEx(cur.project)&4 ~= 0 end
local function stop() st.whole = nil r.OnStopButtonEx(cur.project) end
local function toggle() if playing() then stop() else play() end end

local function pickSection(i)
  local was = playing()
  st.result = nil
  if was then stop() end
  st.section = i
  setLoop()
  r.GetSetRepeatEx(cur.project, section().loop and 1 or 0)   -- so REAPER's record button behaves too
  if was then play() else
    r.SetEditCurPos2(cur.project, r.TimeMap2_QNToTime(cur.project, section().countQN), true, false)
  end
end

local function cleanPass()
  local w = cur.workout
  if bpm() < w.target-0.5 then
    say("A clean run counts at "..w.target.." BPM. You are at "..string.format("%.0f", bpm())..".")
    return
  end
  if cur.clean >= 2 then say("You already have both clean runs here.") return end
  cur.clean = cur.clean+1
  r.SetProjExtState(cur.project, EXT, "clean", tostring(cur.clean))
  r.MarkProjectDirty(cur.project)
  G.cleanDone(w, cur.clean)
  if cur.clean == 2 then
    if playing() then stop() end
    st.result, ui.status = {clear=true}, nil
  else say("One clean run. Do it once more in a row.") end
end

local function guideOn(sec, qn)
  if st.guide ~= "auto" then return st.guide == "on" end
  if sec.key == "learn" then return true end
  if sec.key == "build" then return not qn or qn < sec.startQN+sec.guideQN end
  return false
end

-- The last Rhythm level hands its recording to the last Lead level.
local function sendTake()
  local proj, sec = cur.project, cur.workout.sections[#cur.workout.sections]
  local from, to = r.TimeMap2_QNToTime(proj, sec.startQN), r.TimeMap2_QNToTime(proj, sec.endQN)
  local best, most = nil, (to-from)*0.5
  local mine = E.rec.track()
  for i = 0, mine and r.CountTrackMediaItems(mine)-1 or -1 do
    local item = r.GetTrackMediaItem(mine, i)
    local a = r.GetMediaItemInfo_Value(item, "D_POSITION")
    local b = a+r.GetMediaItemInfo_Value(item, "D_LENGTH")
    local take = r.GetActiveTake(item)
    local shared = math.min(b, to)-math.max(a, from)
    if take and not r.TakeIsMIDI(take) and shared >= most then best, most = {take=take, a=a, b=b}, shared end
  end
  if not best then say("There is no recording of the Piece yet. Pick Piece, press Record, and play it through.") return end
  local file = r.GetMediaSourceFileName(r.GetMediaItemTake_Source(best.take), "")
  local rate = r.GetMediaItemTakeInfo_Value(best.take, "D_PLAYRATE")
  local _, saved = r.GetProjExtState(proj, EXT, "takebpm")
  local tempo = rate == 1 and tonumber(saved) or bpm()/rate
  local late = math.max(0, best.a-from)
  local offset = r.GetMediaItemTakeInfo_Value(best.take, "D_STARTOFFS")+math.max(0, from-best.a)*rate
  r.SetExtState(EXT, "take", string.format("%.4f|%.6f|%.6f|%.6f|%s", tempo, late*rate, offset, most*rate, file), true)
  r.SetExtState(EXT, "takepitch", tostring(songs.pitch()), true)
  say("Sent. Now open Lead level 8, then Options, and press Use it here.")
end

local function useTake()
  local tempo, late, offset, length, file = r.GetExtState(EXT, "take"):match("^([^|]+)|([^|]+)|([^|]+)|([^|]+)|(.+)$")
  if not file or not r.file_exists(file) then
    say("Nothing sent yet. Record the Piece in Rhythm level 8, then press Send to Lead 8 in Options.") return
  end
  if playing() then stop() end
  local proj, sec = cur.project, cur.workout.sections[#cur.workout.sections]
  setTempo(tonumber(tempo))
  songs.setPitch(tonumber(r.GetExtState(EXT, "takepitch")) or 0)   -- a recording doesn't move, so the band goes to it
  if not cur.take then cur.take = addTrack(proj, "My rhythm take", {90,200,160}, "take") end
  for i = r.CountTrackMediaItems(cur.take)-1, 0, -1 do
    r.DeleteTrackMediaItem(cur.take, r.GetTrackMediaItem(cur.take, i))
  end
  local item = r.AddMediaItemToTrack(cur.take)
  local take = r.AddTakeToMediaItem(item)
  r.SetMediaItemTake_Source(take, r.PCM_Source_CreateFromFile(file))
  r.SetMediaItemTakeInfo_Value(take, "D_STARTOFFS", tonumber(offset))
  r.SetMediaItemInfo_Value(item, "D_POSITION", r.TimeMap2_QNToTime(proj, sec.startQN)+tonumber(late))
  r.SetMediaItemInfo_Value(item, "D_LENGTH", tonumber(length))
  r.SetMediaItemInfo_Value(item, "C_BEATATTACHMODE", 1)    -- stretch with the tempo
  r.Main_OnCommand(40047, 0)                               -- build any missing peaks
  r.UpdateArrange()
  say("Your own rhythm guitar now plays in the Piece, at "..string.format("%.0f", tonumber(tempo)).." BPM.")
end

-- Where REAPER's playhead stands while nothing plays, in quarter notes: the edit cursor, or the place of a pause.
local function cursor()
  local proj = cur.project
  return r.TimeMap2_timeToQN(proj, r.GetPlayStateEx(proj)&2 ~= 0 and r.GetPlayPositionEx(proj) or r.GetCursorPositionEx(proj))
end
-- The page of a level goes where the player puts the cursor in REAPER, also into another section.
local function followCursor()
  local at, tempo = cursor(), bpm()
  local moved = st.cursor and st.cursorTempo == tempo and math.abs(at-st.cursor) > 0.001
  st.cursor, st.cursorTempo = at, tempo
  if moved and not st.result then
    for i, sec in ipairs(cur.workout.sections) do
      if i ~= st.section and at >= sec.countQN-0.001 and at < sec.endQN-0.001 then
        st.section, st.passes = i, 0
        setLoop()
        r.GetSetRepeatEx(cur.project, sec.loop and 1 or 0)
        break
      end
    end
  end
  st.at = math.abs(at-section().countQN) > 0.01 and at or nil   -- waiting to start isn't a place in the music
end

local function follow()
  if cur.song then songs.follow() return end
  if not cur.workout then return end
  if cur.needSelect then cur.needSelect = nil selectView() setLoop() end
  local proj, sec, qn = cur.project, section(), nil
  if playing() then
    qn = r.TimeMap2_timeToQN(proj, r.GetPlayPositionEx(proj))
    if sec.loop and st.lastQN and qn < st.lastQN-4 and st.lastQN > sec.endQN-2 then
      st.passes = st.passes+1
      G.loop(cur.workout, sec, st.notes == "hidden")
      if sec.ramp and st.ramp and bpm() < cur.workout.target then
        local faster = math.min(cur.workout.target, bpm()+5)
        setTempo(faster)
        say("Faster: "..string.format("%.0f", faster).." BPM")
        G.faster(cur.workout, faster >= cur.workout.target)
      end
    end
    st.lastQN = qn
    if cur.workout.key == "rhythm" and cur.workout.level == 8 and r.GetPlayStateEx(proj)&4 ~= 0 then
      r.SetProjExtState(proj, EXT, "takebpm", string.format("%.4f", bpm()))
    end
    if qn >= sec.endQN and (not sec.loop or r.GetPlayStateEx(proj)&4 ~= 0) then
      local whole = st.whole
      stop()
      if whole then                                       -- played from the top to the end
        G.pieceDone(cur.workout)
        st.result = {tempo=bpm()}
      end
    end
  end
  local mute = guideOn(sec, qn) and 0 or 1
  if r.GetMediaTrackInfo_Value(cur.guide, "B_MUTE") ~= mute then
    r.SetMediaTrackInfo_Value(cur.guide, "B_MUTE", mute)
  end
  if cur.take and cur.backing then
    local quiet = sec.key == "piece" and 1 or 0
    if r.GetMediaTrackInfo_Value(cur.backing, "B_MUTE") ~= quiet then
      r.SetMediaTrackInfo_Value(cur.backing, "B_MUTE", quiet)
    end
  end
  st.qn = qn
  if playing() then st.cursor, st.at = nil, nil else followCursor() end
end

---------------------------------------------------------------- the window

local function openEditor()
  local path = here.."Guitar Tab View"..sep.."Guitar Tab View.lua"
  local id = r.AddRemoveReaScript(true, 0, path, true)
  if id and id > 0 then r.Main_OnCommand(id, 0) if cur.workout then selectView() elseif cur.song then songs.selectPart() end
  else say("The note editor did not open. You can also start Guitar Tab View from REAPER's action list.") end
end

E = {M=M, S=S, G=G, K=K, page=page, st=st, ui=ui, EXT=EXT, say=say, cur=function() return cur end,
  bpm=bpm, section=section, playing=playing, recording=recording, record=record, toggle=toggle, play=play, stop=stop,
  pickSection=pickSection, setTempo=setTempo, cleanPass=cleanPass, selectView=selectView, openWorkout=openWorkout,
  cursor=cursor, sendTake=sendTake, useTake=useTake, guideOn=guideOn, openEditor=openEditor}
songs = dofile(here.."coach"..sep.."songs.lua")(E, here.."coach"..sep, {addTrack=addTrack, addSound=addSound,
  addItem=addItem, addNote=addNote, installSounds=installSounds, version=VERSION})
E.songs = songs
E.scroll = dofile(here.."coach"..sep.."scroll.lua")(E)
E.rec = dofile(here.."coach"..sep.."record.lua")(E, {addTrack=addTrack})
E.tuning = dofile(here.."coach"..sep.."tuning.lua")(E)
E.board = dofile(here.."coach"..sep.."board.lua")(E, here.."coach"..sep)
local screens = dofile(here.."coach"..sep.."screens.lua")(E, here.."coach"..sep)

local function saved(k, default) local v = r.GetExtState(EXT, k) return v == "" and default or v end
K.motion, K.lines = saved("motion", "1") == "1", saved("scanlines", "1") == "1"
st.view = saved("view", "stage")

local KEYS = {up=30064, down=1685026670, left=1818584692, right=1919379572}
local lastTime = r.time_precise()
local function frame()
  local ch, letter = gfx.getchar()
  if ch < 0 then return end
  local now = r.time_precise()
  local dt = math.min(0.25, now-lastTime)
  lastTime = now
  attach()
  songs.modernize()
  songs.pitchWatch()
  follow()
  E.rec.follow()
  if (cur.workout or cur.song) and playing() then G.playing(dt) end
  if gfx.mouse_x ~= ui.mx or gfx.mouse_y ~= ui.my then K.keys = false end
  ui.mx, ui.my = gfx.mouse_x, gfx.mouse_y
  K.begin(now, gfx.mouse_x, gfx.mouse_y)
  screens.draw(dt)
  local clicked = gfx.mouse_cap&1 ~= 0 and ui.mouse&1 == 0
  ui.mouse = gfx.mouse_cap
  if clicked then
    local b = K.at(K.mx, K.my)
    if b then
      local again = b.twice and ui.lastClick == b.id and now-ui.lastAt < 0.4
      ui.lastClick, ui.lastAt, K.focus = b.id, now, b.id
      if again then b.twice() else b.go() end
    end
  elseif ch > 0 and not E.board.asking() and songs.type(ch, letter) then           -- typing in a text field
  elseif ch > 0 then
    if ch == KEYS.up then K.keys = true K.move(0, -1)
    elseif ch == KEYS.down then K.keys = true K.move(0, 1)
    elseif ch == KEYS.left then K.keys = true K.move(-1, 0)
    elseif ch == KEYS.right then K.keys = true K.move(1, 0)
    elseif ch == 13 then
      local b = K.keys and K.focused()
      if b then (b.twice or b.go)() else screens.enter() end
    else screens.key(ch) end
  end
  local dropped = {}                                      -- Guitar Pro files or a folder dropped on the window
  while true do
    local there, path = gfx.getdropfile(#dropped)
    if there < 1 then break end
    dropped[#dropped+1] = path
  end
  if #dropped > 0 then
    gfx.getdropfile(-1)
    songs.drop(dropped)
  end
  songs.work()
  gfx.update()
  r.defer(frame)
end

-- Toolbar button: a second click closes the window, and the button is lit while it is open.
if r.set_action_options then r.set_action_options(1|4) end
local function openWindow()
  local w, h, x, y = saved("window", ""):match("^(%d+),(%d+),(%-?%d+),(%-?%d+)$")
  if not w then
    local l, t, rt, b = r.my_getViewport(0, 0, 0, 0, 0, 0, 0, 0, true)
    if rt-l < 400 then l, t, rt, b = 0, 0, 1280, 860 end
    w, h = math.min(1600, math.floor((rt-l)*0.9)), math.min(1000, math.floor((b-t)*0.86))
    x, y = l+(rt-l-w)//2, t+(b-t-h)//2
  end
  gfx.init(TITLE, tonumber(w), tonumber(h), tonumber(saved("dock", "0")) or 0, tonumber(x), tonumber(y))
end
openWindow()
dofile(here.."coach"..sep.."rename.lua")(here, sep, TITLE)
if not page.load() or not songs.load() then say("The music symbols are missing. Check that coach/glyphs.png and coach/symbols.png are there.") end
if not K.load() then say("The pictures are missing. Check that the coach/art folder is there.") end
r.atexit(function()
  if r.set_action_options then r.set_action_options(8) end
  G.flush()
  local dock, x, y, w, h = gfx.dock(-1, 0, 0, 0, 0)
  r.SetExtState(EXT, "dock", tostring(dock), true)
  if dock == 0 and w and w > 200 then
    r.SetExtState(EXT, "window", string.format("%d,%d,%d,%d", w, h, x, y), true)
  end
  if cur.workout and cur.guide and r.ValidatePtr2(cur.project, cur.guide, "MediaTrack*") then
    r.SetMediaTrackInfo_Value(cur.guide, "B_MUTE", 0)
  end
  gfx.quit()
end)
frame()

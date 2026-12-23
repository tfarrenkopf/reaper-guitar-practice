-- The Metal Drum Browser: opens it from the app's folder, browses, searches, and adds patterns to tracks.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local r = reaper
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
S() press("drums")                                        -- the button finds the script, or AddRemoveReaScript raises

-- What only the browser asks of REAPER. The project stays in 4/4.
local selected, guids = nil, 0
local function bar() return 4*60/CURP().bpm end
r.GetSelectedTrack = function() return selected end
r.SetOnlyTrackSelected = function(t) selected = t end
r.GetCursorPosition = function() return r.TimeMap2_QNToTime(CURP(), CURP().cursor) end
r.SetEditCurPos = function(t) r.SetEditCurPos2(CURP(), t) end
r.GetTrackGUID = function(t) if not t.guid then guids = guids+1 t.guid = "{"..guids.."}" end return t.guid end
r.TimeMap2_timeToBeats = function(_, t) return 0, math.floor(t/bar()+1e-6) end
r.TimeMap2_beatsToTime = function(_, _, b) return b*bar() end
r.TimeMap_GetTimeSigAtTime = function() return 4, 4, CURP().bpm end
r.GetSetMediaItemInfo_String = function() return true end
r.Undo_BeginBlock = function() end r.Undo_EndBlock = function() end
r.TrackCtl_SetToolTip = function() end r.GetMousePosition = function() return 0, 0 end
r.CreateTrackSend = function() return 0 end r.SetTrackSendInfo_Value = function() end
local markers = {}
r.CountTempoTimeSigMarkers = function() return #markers end
r.GetTempoTimeSigMarker = function(_, i) return true, markers[i+1][1] end
r.SetTempoTimeSigMarker = function(_, _, t, _, _, bpm, n, d) markers[#markers+1] = {t, n, d, bpm} end
for _, name in ipairs({"CountTracks", "GetTrack", "TimeMap2_QNToTime", "TimeMap2_timeToQN"}) do
  local old = r[name] r[name] = function(p, ...) return old(p == 0 and CURP() or p, ...) end
end
local item = r.CreateNewMIDIItemInProj
r.CreateNewMIDIItemInProj = function(t, a, b, qn)
  if qn then a, b = r.TimeMap2_QNToTime(CURP(), a), r.TimeMap2_QNToTime(CURP(), b) end
  return item(t, a, b)
end
local add = r.TrackFX_AddByName
r.TrackFX_AddByName = function(t, n, ...)
  if n ~= "MT-PowerDrumKit" then return add(t, n, ...) end
  if NOSYNTHS then return -1 end
  t.fx[#t.fx+1] = {n=n} return #t.fx-1
end

os.remove(TMP.."/res/Effects/PracticeCoach/pc_drums.jsfx")
r.InsertTrackAtIndex(0) local lib = dofile(SRC.."/Metal Drum Browser/library.lua")
for _, p in ipairs(lib.patterns) do
  local where = p.style..", "..p.name
  assert(#p.ev > 0 and p.len == p.bars*p.num*1920//p.den, where..": the length does not fit its bars")
  for t, n, v in p.ev:gmatch("(%d+),(%d+),(%d+)") do
    assert(tonumber(t) < p.len and tonumber(v) > 0 and tonumber(v) < 128 and n+0 >= 35 and n+0 <= 57, where..": a note is out of range")
  end
end
CURP().tracks = {}
dofile(SRC.."/Metal Drum Browser/Metal Drum Browser.lua")
S() shot("drums_start")
local function track(i) return CURP().tracks[i] end
press("style1") press("add") S()
assert(#CURP().tracks == 1 and track(1).fx[1].n == "MT-PowerDrumKit" and #track(1).items == 1 and #track(1).items[1].take.notes > 10, "no pattern on a new drum track")
press("partFill") press("add") S()
assert(#CURP().tracks == 1 and #track(1).items == 2 and track(1).items[2].a >= track(1).items[1].b-0.01, "the next pattern follows the last")
press("split") press("partGroove") press("add") S() assert(#CURP().tracks >= 4, "no tracks for the parts of the kit") press("split")
press("partAll") for c in ("breakdown"):gmatch(".") do key(c:byte()) end S() shot("drums_search") key(27)
press("style5") press("pattern3") for _ = 1, 400 do S() end shot("drums")
NOSYNTHS, selected = true, nil
press("add") S()
local new = selected
assert(new.fx[1].n:find("pc_drums.jsfx", 1, true), "without the kit, the built-in drums should play")
print("ALL OK", #lib.patterns, "patterns", #lib.styles, "styles")

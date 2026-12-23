-- Record and play: My guitar is picked, another track can be, and only that one is armed.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function has(id) for _, b in ipairs(K.buttons) do if b.id == id then return true end end end
local function track(name) for _, t in ipairs(CURP().tracks) do if t.s.P_NAME == name then return t end end end
local function armed()
  local out = {}
  for _, t in ipairs(CURP().tracks) do if (t.v.I_RECARM or 0) ~= 0 then out[#out+1] = t.s.P_NAME end end
  return table.concat(out, ", ")
end
local function tries()
  local p = CURP()
  press("rec") S() shot("record_"..#PROJS)
  assert(has("track1") and not has("track2"), "only My guitar to start with, not the band")
  press("recordplay") S()
  assert(p.play and p.rec and armed() == "My guitar", "My guitar should record: "..armed())
  press("rec") S() assert(not p.play, "Record stops a recording")

  -- a track of the player's own, set to MIDI, and one more that is armed
  reaper.InsertTrackAtIndex(#p.tracks) p.tracks[#p.tracks].s.P_NAME = "ToneX" p.tracks[#p.tracks].v.I_RECINPUT = 4096
  reaper.InsertTrackAtIndex(#p.tracks) p.tracks[#p.tracks].s.P_NAME = "Voice" p.tracks[#p.tracks].v.I_RECARM = 1
  press("rec") S() assert(has("track3") and not has("track4"))
  press("track2") S() shot("record_own_"..#PROJS) press("recordplay") S()
  assert(p.rec and armed() == "ToneX" and track("ToneX").v.I_RECINPUT == 0, "the picked track should record: "..armed())
  local n = 0
  while p.play do S(.2) n = n+1 assert(n < 100000, "a recording stops at the end") end
  S() assert(armed() == "ToneX, Voice", "the other track gets its arming back: "..armed())
  press("rec") press("newtrack") S()
  assert(track("My guitar 2") and armed() == "Voice, My guitar 2", armed())
  press("recordplay") S() assert(armed() == "My guitar 2", armed())
  press("rec") S()
  press("rec") key(27) S() assert(has("rec"), "Esc goes back")
end
S() press("map") press("world1") press("level1") press("start") S()
press("section2") tries()                                 -- a part that loops: recorded once through
press("section3") press("rec") press("recordplay") S()
local p = CURP()
while p.play do S(.2) end S() assert(has("result1"), "a recorded piece counts as played") press("result2")
if os.getenv("PC_SONG") then
  DROP = os.getenv("PC_SONG") S() S() press("build") S() tries()
end
print("ALL OK")

-- The tuning under Options, and moving the pitch of levels and songs while they play.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function role(t) return t.s["P_EXT:PracticeCoach"] or "" end
-- Every note of every track, with what Guitar Tab View keeps about it.
local function snap()
  local out = {}
  for i, t in ipairs(CURP().tracks) do
    local item = t.items[1]
    if item then
      local list = {}
      for _, n in ipairs(item.take.notes) do list[#list+1] = {n[1], n[2], n[3], n[4], n[5]} end
      table.sort(list, function(a, b) for k = 1, 5 do if a[k] ~= b[k] then return (a[k] or 0) < (b[k] or 0) end end return false end)
      local text = {}
      for _, x in ipairs(item.take.txt or {}) do text[#text+1] = x[1]..x[3] end
      out[i] = {role=role(t), name=t.s.P_NAME, notes=list, tuning=item.take.s["P_EXT:GUITAR_TAB_TUNING_V1"] or "",
        strings=item.take.s["P_EXT:GUITAR_TAB_STRINGS_V1"] or "", text=table.concat(text, "|")}
    end
  end
  return out
end
local still = {drums=true, count=true, mine=true}
local function compare(a, b, by)
  local moved = 0
  for i, t in pairs(a) do
    local u = b[i]
    assert(#t.notes == #u.notes, "notes went missing on "..t.name)
    local drums = still[t.role] or t.kit
    local d = drums and 0 or by
    for k, n in ipairs(t.notes) do
      local m = u.notes[k]
      assert(n[1] == m[1] and n[2] == m[2] and n[3]+d == m[3] and n[4] == m[4] and n[5] == m[5], t.name.." note "..k)
      moved = moved+1
    end
    assert(t.tuning:gsub("%d+", function(p) return tostring(math.tointeger(tonumber(p))+d) end) == u.tuning, "tuning of "..t.name)
    -- each string entry must still name a note that is there
    local there = {}
    for _, n in ipairs(u.notes) do there[n[1]..":"..n[3]..":"..(n[5] or 0)] = true end
    for id in u.strings:gmatch("(%d+:%d+:%d+)=") do assert(there[id], t.name.." string entry "..id) end
  end
  assert(moved > 0)
end
local function kits(s) for i, t in pairs(s) do for _, fx in ipairs(CURP().tracks[i].fx) do if fx.n:find("PowerDrum") then t.kit = true end end end return s end

S() press("map") press("world1") press("level5") press("start") S()
local plain = kits(snap())
press("section2") press("play") run(3)
press("pitch") for _ = 1, 3 do press("pitchup") end S() shot("pitch_level")
assert(CURP().play, "keeps playing") compare(plain, snap(), 3)
key(93) compare(plain, snap(), 4)
key(91) press("pitchzero") S() compare(plain, snap(), 0)
for _ = 1, 20 do key(91) end compare(plain, snap(), -12)
press("pitchmine") compare(plain, snap(), 0) press("pitchdone") press("play")

-- a guitar in E standard: this level and the next follow, and their projects are saved
key(27) S() press("back") S()
local function options() for _, b in ipairs(K.buttons) do if b.id == "options" or b.id == "Options" then press(b.id) return end end error("no options") end
options() S() shot("options") press("option1") S() shot("tuning")
press("preset1") assert(ES.tuning == "64,59,55,50,45,40") press("up6") press("down6") press("tuned") S()
compare(plain, snap(), 4)
key(27) press("map") press("world2") press("level3") press("start") S() S()
assert(CURP().tracks[2].items[1].take.s["P_EXT:PRACTICE_MOVED_V1"] == "4", "a new level follows the tuning") shot("level_in_e")
-- moved by hand: stays, also when the tuning changes
press("pitch") press("pitchdown") S() assert(CURP().ext.pitch == "own") press("pitchdone")
press("more") press("option1") press("preset3") press("tuned") key(27) S()
assert(CURP().tracks[2].items[1].take.s["P_EXT:PRACTICE_MOVED_V1"] == "3")
press("pitch") press("pitchmine") S() assert(CURP().tracks[2].items[1].take.s["P_EXT:PRACTICE_MOVED_V1"] == "2" and CURP().ext.pitch == "")
press("pitchdone")

if os.getenv("PC_SONG") and os.getenv("PC_SONG") ~= "" then
  DROP = os.getenv("PC_SONG") S() S() shot("import_d")
  press("tuning") press("preset2") press("tuned") S() shot("import_eb")
  press("build") S()
  local p, before = CURP(), kits(snap())
  local built = tonumber(p.ext.songshift)
  print("built at", built)
  press("play") run(4) press("pitch") press("pitchup") press("pitchup") S() shot("pitch_song")
  assert(p.play) compare(before, snap(), 2)
  local names = false
  for i, t in pairs(before) do if t.text ~= snap()[i].text then names = true end end
  print("chord names moved", names)
  -- an undo in REAPER puts the notes back: the page follows
  for _, t in ipairs(p.tracks) do local m = t.items[1] and t.items[1].take.s if m and m["P_EXT:PRACTICE_MOVED_V1"] then m["P_EXT:PRACTICE_MOVED_V1"] = "1" end end
  S() shot("song_undo")
  for _, t in ipairs(p.tracks) do local m = t.items[1] and t.items[1].take.s if m and m["P_EXT:PRACTICE_MOVED_V1"] then m["P_EXT:PRACTICE_MOVED_V1"] = "2" end end
  S() press("pitchmine") S() compare(before, snap(), 0)
  for i, t in pairs(before) do assert(t.text == snap()[i].text, "chord names come back") end
  press("pitchzero") S() compare(before, snap(), -built) press("pitchdone") press("play")
  local clock = os.clock() for _ = 1, 6 do key(93) end print("one step takes about", string.format("%.3f s", (os.clock()-clock)/18))
end
print("ALL OK")

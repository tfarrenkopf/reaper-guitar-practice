-- Levels built on the built-in sounds move to Dexed and MT Power Drum Kit when they are opened again.
SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local M = dofile(SRC.."/coach/levels.lua")
local function names(t)
  local out = {}
  for _, fx in ipairs(t.fx) do out[#out+1] = fx.n:gsub("^PracticeCoach/", "") end
  return table.concat(out, " > ")
end
local function byRole(p)
  local out = {}
  for _, t in ipairs(p.tracks) do out[t.s["P_EXT:PracticeCoach"]] = t end
  return out
end
local GUITAR = "VST3i: Dexed (Digital Suburban)"
local want = {guide=GUITAR, harmony=GUITAR, backing=GUITAR, bass=GUITAR,
  drums="VST3i: MT-PowerDrumKit (MANDA AUDIO) (16 out)"}

S() press("map")
local other = PROJS[1]
local n = 0
for w, W in ipairs(M.workouts) do
  for l = 1, #W.levels do
    NOSYNTHS = true
    press("world"..w) press("level"..l) press("start") S()
    local p = CURP()
    local by = byRole(p)
    assert(names(by.guide) == "pc_guitar.jsfx" and names(by.drums) == "pc_drums.jsfx", "should start on the built-in sounds")
    table.insert(by.guide.fx, {n="VST: ReaEQ"})
    by.mine.fx[1] = {n="VST: ToneX"}
    by.mine.items[1] = {v={}, take={v={}}}
    p.dirty = n%2 == 1
    local saves = SAVES or 0
    NOSYNTHS = false
    reaper.SelectProjectInstance(other) S() reaper.SelectProjectInstance(p)
    p.play = true S() assert(names(by.bass) == "pc_bass.jsfx", "not while it plays")
    p.play = false S() S()
    for role, chain in pairs(want) do
      if by[role] then assert(names(by[role]) == chain..(role == "guide" and " > VST: ReaEQ" or ""), W.key..l.." "..role..": "..names(by[role])) end
    end
    assert(names(by.mine) == "VST: ToneX" and #by.mine.items == 1, "the player's track changed")
    assert((SAVES or 0) == saves+(p.dirty and 0 or 1), "only a project without unsaved work is saved")
    assert(p.dirty or reaper.file_exists(p.name.."-before-synths"), "no copy of the old project")
    -- Up to 2.5 a small effect stood in front of each synth. It goes, and the MIDI does its work.
    local before = p.dirty and "" or p.name.."-before-one-effect"
    for role in pairs(want) do
      if by[role] then
        table.insert(by[role].fx, 1, {n=role == "drums" and "JS: Practice Coach to MT Power Drum Kit" or "JS: Practice Coach to Dexed (levels)"})
        by[role].items[1].take.s["P_EXT:PRACTICE_FITTED_V1"] = nil
      end
    end
    p.ext.synths = "1"
    reaper.SelectProjectInstance(other) S() reaper.SelectProjectInstance(p) S() S()
    for role, chain in pairs(want) do
      if by[role] then
        assert(names(by[role]) == chain..(role == "guide" and " > VST: ReaEQ" or ""), W.key..l.." "..role.." kept: "..names(by[role]))
        assert(by[role].items[1].take.s["P_EXT:PRACTICE_FITTED_V1"], "the MIDI was not fitted")
      end
    end
    assert(p.ext.synths == "2" and (before == "" or reaper.file_exists(before)), "no copy of the project with two effects")
    -- Going back by hand is the player's choice.
    by.bass.fx = {{n="PracticeCoach/pc_bass.jsfx"}}
    reaper.SelectProjectInstance(other) S() reaper.SelectProjectInstance(p) S() S()
    assert(names(by.bass) == "pc_bass.jsfx", "moved a second time")
    n = n+1
    S()
  end
end
print("ALL OK", n, "levels moved over")

-- Imports, builds and plays the Guitar Pro files that run.sh passes in PC_SONGS, one on each line.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function has(id) for _, b in ipairs(K.buttons) do if b.id == id then return true end end end
S()
local function write(text) for _, c in utf8.codes(text) do key(c < 256 and c or 117<<24|c) end end
local function wipe() key(6647396) for _ = 1, 120 do key(8) end end
-- The effects on the tracks that hold the song's parts.
local function chains(p)
  local out = {}
  for _, t in ipairs(p.tracks) do
    if (t.s["P_EXT:PracticeCoach"] or ""):match("^song%d") then
      local names = {}
      for _, fx in ipairs(t.fx) do names[#names+1] = fx.n:gsub("^PracticeCoach/", "") end
      out[#out+1] = table.concat(names, " > ")
    end
  end
  return out
end
local fits = {["pc_dexed.jsfx > VST3i: Dexed (Digital Suburban)"]=true, ["pc_mtkit.jsfx > VST3i: MT-PowerDrumKit (MANDA AUDIO) (16 out)"]=true}
local count = 0
for file in os.getenv("PC_SONGS"):gmatch("[^\n]+") do
  DROP = file
  S() S()
  assert(has("build"), "could not import "..file)
  count = count+1
  shot("song"..count.."_import")
  press("field_title") wipe() write("Test Söng "..count) key(9) wipe() write("Łatwy riff") key(1818584692) write("!") key(13)
  shot("song"..count.."_named")
  NOSYNTHS = count%2 == 0                                 -- every other song starts on the built-in sounds
  press("build") S()
  assert(CURP().info.PROJECT_TITLE == "Test Söng "..count and CURP().notes == "Łatwy rif!f", "name or description of "..file)
  for _, c in ipairs(chains(CURP())) do
    assert(NOSYNTHS and (c:match("^pc_song_%a+%.jsfx$") or c == "pc_drums.jsfx") or not NOSYNTHS and fits[c], c)
  end
  local p, depth = CURP(), 0
  for _, t in ipairs(p.tracks) do depth = depth+(t.v.I_FOLDERDEPTH or 0) end
  assert(depth == 0, "folders do not close in "..file)
  press("play") run(p.regions[#p.regions][2]+1)
  assert(not p.play, "does not stop at the end: "..file)
  press("later") press("slower") press("play") run(9, .37)
  assert(p.play, "a section should loop: "..file)
  shot("song"..count.."_play")
  if has("part") then press("part") press("notes") press("view") S() press("view") end
  press("play")
  press("edit") key(6647396) write(" two") key(13)
  assert(not has("switch"), "nothing to switch")
  if NOSYNTHS then                                        -- installing the synths offers to switch
    NOSYNTHS = false
    press("back") press("edit") key(6647396) write(" two") key(13) S()
    if #chains(p) > 0 then
      press("switch")
      for _, c in ipairs(chains(p)) do assert(fits[c], c) end
      S() assert(not has("switch"), "switched already")
    end
  end
  shot("song"..count.."_edit")
  press("save") S()
  assert(p.info.PROJECT_TITLE == "Test Söng "..count.." two", "renaming "..file)
  key(27) S()
end
shot("song_list")
print("ALL OK", count, "songs")

-- Imports, builds and plays the Guitar Pro files that run.sh passes in PC_SONGS, one on each line.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function has(id) for _, b in ipairs(K.buttons) do if b.id == id then return true end end end
S()
local count = 0
for file in os.getenv("PC_SONGS"):gmatch("[^\n]+") do
  DROP = file
  S() S()
  assert(has("build"), "could not import "..file)
  count = count+1
  shot("song"..count.."_import")
  press("build") S()
  local p, depth = CURP(), 0
  for _, t in ipairs(p.tracks) do depth = depth+(t.v.I_FOLDERDEPTH or 0) end
  assert(depth == 0, "folders do not close in "..file)
  press("play") run(p.regions[#p.regions][2]+1)
  assert(not p.play, "does not stop at the end: "..file)
  press("later") press("slower") press("play") run(9, .37)
  assert(p.play, "a section should loop: "..file)
  shot("song"..count.."_play")
  if has("part") then press("part") press("notes") press("view") S() press("view") end
  press("play") key(27) S()
end
print("ALL OK", count, "songs")

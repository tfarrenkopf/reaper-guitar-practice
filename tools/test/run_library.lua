-- Imports the folder that run.sh passes in PC_FOLDER, then searches, picks favorites and opens a song.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local clock = reaper.time_precise                         -- the import works by the clock, so let it run on
reaper.time_precise = function() return clock()+os.clock() end
local LIST = SRC.."/Projects/Songs/"
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function has(id) for _, b in ipairs(K.buttons) do if b.id == id then return true end end end
local function lines(file)
  local out, f = {}, io.open(LIST..file)
  if f then for l in f:lines() do out[#out+1] = l end f:close() end
  return out
end
local function write(text) for c in text:gmatch(".") do key(c:byte()) end end
local function finish() local n = 0 while has("stop") do S() n = n+1 assert(n < 100000, "the import does not end") end end

S() press("songs") shot("library_empty")
DROP = os.getenv("PC_FOLDER")
S() S()
assert(has("stop"), "the import did not start")
for _ = 1, 3 do S() end
shot("library_busy")
press("stop") S()
assert(has("continue"), "a stopped import should wait")
press("continue") finish()
shot("library_done")
local songs, looked = #lines("library.txt"), #lines("imported files.txt")
assert(songs > 0 and not has("continue"))
press("ok") S()

-- the same folder again brings in nothing
DROP = os.getenv("PC_FOLDER")
S() S() finish() press("ok") S()
assert(#lines("library.txt") == songs and #lines("imported files.txt") == looked, "a second import added songs")

press("star2") S()
assert(#lines("library.txt") == songs+1 and lines("library.txt")[songs+1]:match("^[^\t]+\t1\t"), "favorite not saved")
shot("library_favorite")
local title = lines("library.txt")[1]:match("^[^\t]+\t%d\t[^\t]+\t%x+\t([^\t]+)")
write(title:gsub("[^%w ]", " "):upper()) S() shot("library_search")
key(13) S()
assert(has("song1"), "search did not find "..title)
press("song1") S()
assert(has("build"), "a new song starts on the import screen")
local before = #lines("library.txt")
press("build") S()
assert(has("play") and CURP().info.PROJECT_TITLE, "the song did not open")
press("play") run(4) press("play")
press("songs") S() press("song1") S()
assert(has("play"), "a built song opens straight away")
assert(#lines("library.txt") == before+1, "building saves the song once")
print("ALL OK", songs, "songs from", looked, "files")

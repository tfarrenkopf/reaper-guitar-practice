-- Imports the folder that run.sh passes in PC_FOLDER, then searches, picks favorites and opens a song.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local clock = reaper.time_precise                         -- the import works by the clock, so let it run on
reaper.time_precise = function() return clock()+os.clock() end
local LIST = SRC.."/Projects/Songs/"
local FOLDER = os.getenv("PC_FOLDER")
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function has(id) for _, b in ipairs(K.buttons) do if b.id == id then return true end end end
local function lines(file)
  local out, f = {}, io.open(LIST..file)
  if f then for l in f:lines() do out[#out+1] = l end f:close() end
  return out
end
local function write(text) for c in text:gmatch(".") do key(c:byte()) end end
local function finish() local n = 0 while has("pause") do S() n = n+1 assert(n < 100000, "the import does not end") end end
local function read(path) local f = assert(io.open(path, "rb")) local d = f:read("a") f:close() return d end
local function save(path, data) local f = assert(io.open(path, "wb")) f:write(data) f:close() end

-- picking the folder, starting one above it
reaper.SetExtState("PracticeCoach", "folder", FOLDER:match("^(.+)/[^/]+$") or "/", true)
S() press("songs") shot("library_empty")
press("folder") S() shot("library_pick")
press("up") press("folder1") press("up") S()
assert(has("importfolder"))
key(27) S() press("folder") S()
local names = {}
for name in io.popen('find "'..(FOLDER:match("^(.+)/[^/]+$") or "/")..'" -mindepth 1 -maxdepth 1 -type d -printf "%f\n"'):lines() do names[#names+1] = name end
table.sort(names, function(a, b) return a:lower() < b:lower() end)
local row
for i, name in ipairs(names) do if name == FOLDER:match("[^/]+$") then row = i end end
while not has("folder"..row) do row = row-math.max(1, (K.h-106-44)//25) press("later") S() assert(row > 0) end
press("folder"..row) S() shot("library_picked")
press("importfolder") S()
assert(has("pause"), "the import did not start")
for _ = 1, 3 do S() end
shot("library_busy")

-- pausing, and going on from the list of imports
press("pause") S()
assert(has("imports"), "a paused import should wait")
shot("library_paused")
press("back") press("songs") S()
assert(not has("pause"), "a paused import waits for the player")
press("imports") S() shot("imports_paused")
press("continue2") press("back") S()
finish()
shot("library_done")
local songs, looked = #lines("library.txt"), #lines("imported files.txt")
assert(songs > 0)
press("ok") S()
local unreadable = has("imports")                         -- the folder may hold a bad file itself

-- the same folder again brings in nothing
DROP = FOLDER
S() S() finish() press("ok") S()
assert(#lines("library.txt") == songs and #lines("imported files.txt") == looked, "a second import added songs")

-- files that broke off stay out with a reason, and come in once they are whole
local good
for path in io.popen('find "'..FOLDER..'" -type f -name "*.gp*" -size -200k | sort'):lines() do
  local L = dofile(SRC.."/coach/import/song.lua")
  if L.read(read(path)) then good = read(path) break end
end
local bad = TMP.."/broken"
os.execute('mkdir -p "'..bad..'"')
save(bad.."/cut.gp5", good:sub(1, #good//2))
save(bad.."/zeros.gp5", good:sub(1, #good//2)..("\0"):rep(#good-#good//2))
save(bad.."/empty.gp5", "")
DROP = bad
S() S() finish() shot("library_failed") press("ok") press("imports") S() shot("imports_failed")
assert(#lines("library.txt") == songs, "a broken file became a song")
assert(has("again"), "broken files should be listed")
for _, n in ipairs{"cut", "zeros", "empty"} do save(bad.."/"..n..".gp5", good) end
press("again") press("back") S() finish() press("ok") S()
assert(unreadable or not has("imports"), "whole files should leave the list")
assert(#lines("library.txt") == songs, "copies of a song came in twice")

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

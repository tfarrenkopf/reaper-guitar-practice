-- Makes slightly changed copies of the .gpx file with the most bars in PC_FOLDER, imports them, and checks that
-- the copies leave the list, that other versions and the player's own songs stay, and that a copy can be put back.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local COACH = SRC.."/coach/"
local L = dofile(COACH.."import/song.lua")
local D = dofile(COACH.."import/describe.lua")(L, function(s) return s end)
local C = dofile(COACH.."import/container.lua")
local clock = reaper.time_precise
reaper.time_precise = function() return clock()+os.clock() end
local LIST = SRC.."/Projects/Songs/"
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function has(id) for _, b in ipairs(K.buttons) do if b.id == id then return true end end end
local function finish() local n = 0 while has("pause") do S() n = n+1 assert(n < 100000, "it does not end") end end
local function lines(file) local out, f = {}, io.open(LIST..file) if f then for l in f:lines() do out[#out+1] = l end f:close() end return out end

local xml, most = nil, 0
for path in io.popen('find "'..os.getenv("PC_FOLDER")..'" -type f -name "*.gpx" -size -300k'):lines() do
  local f = io.open(path, "rb") local ok, x = pcall(C.gpif, f:read("a")) f:close()
  local raw = ok and x and L.read(x)
  local _, n = D.bars(raw or {tracks={}})
  if n > most then xml, most = x, n end
end
assert(most >= 12, "PC_FOLDER needs a .gpx file with more different bars")
local first, count = D.bars(L.read(xml))
-- changes frets one after the other until the copy is as unlike as it should be
local function changed(want)
  local n, total = 0, select(2, xml:gsub("<Fret>%d+</Fret>", ""))
  for k = 1, total do
    n = 0
    local x = xml:gsub("<Fret>(%d+)</Fret>", function(f) n = n+1 if want and n == k or not want and n%3 == 0 then return "<Fret>"..(tonumber(f)+1).."</Fret>" end end)
    local set, m = D.bars(L.read(x))
    if D.print(L.read(x)) ~= D.print(L.read(xml)) and D.alike(first, count, set, m) == (want ~= nil) then return x, k end
    if not want then break end
  end
  error("no such copy")
end
local near, at = changed(1)
local far = changed()
local dir = TMP.."/copies"
os.execute('mkdir -p "'..dir..'"')
local function save(name, data) local f = assert(io.open(dir.."/"..name..".gpx", "wb")) f:write(data) f:close() end
save("Tune", xml) save("Tune (ver 2)", near) save("Tune (ver 3)", far)
save("Another name", (near:gsub("<Title>.-</Title>", "<Title></Title>"):gsub("<Fret>(%d+)</Fret>", function(f) return "<Fret>"..f.."</Fret>" end, 1)).." ")

S() press("songs") DROP = dir S() S() shot("doubles_busy") finish() shot("doubles_done")
assert(#lines("library.txt") == 3, "the same music comes in once")      -- Another name is exactly ver 2
assert(#lines("duplicates.txt") == 3)
local function out() local n = 0 for _, l in ipairs(lines("duplicates.txt")) do if l:match("\t[^\t%-][^\t]*\t$") then n = n+1 end end return n end
assert(out() == 1, "one near copy")
press("ok") press("imports") S() shot("doubles_list")
local row for i = 1, 9 do if has("putback"..i) then row = i end end
press("putback"..assert(row)) S() assert(not has("putback"..row)) press("back") S()
assert(#lines("duplicates.txt") == 5)
assert(has("star3"), "all three are in the list")

-- the library as another start of the program sees it
local function library(keep)
  return dofile(COACH.."library.lua")(LIST:sub(1, -2), L, {here=COACH, sep="/", plain=function(s) return s end, keep=keep,
    tidy=function(s) return (s:gsub("%c+", " ")) end, folderName=function(s) return (s:gsub('[/\\:*?"<>|]', " "):sub(1, 60)) end})
end
local function compared(B) B.refresh() B.compare() while B.job do B.work() end return #B.songs, #B.doubles() end
local a, b = compared(library()) assert(a == 3 and b == 0, "a song that was put back stays")
os.remove(LIST.."duplicates.txt")
a, b = compared(library()) assert(a == 2 and b == 1, "songs from before are compared")
a, b = compared(library()) assert(a == 2 and b == 1, "it is remembered")
local B = library() B.refresh() B.start(dir) while B.job do B.work() end
assert(#B.songs == 2 and #lines("library.txt") == 3, "importing again brings nothing back")
os.remove(LIST.."duplicates.txt")
a, b = compared(library(function() return true end)) assert(a == 3 and b == 0, "songs on the board stay")
B = library() B.refresh() for _, s in ipairs(B.songs) do B.put(s.folder, {favorite=true}) end
a, b = compared(library()) assert(a == 3 and b == 0, "favorites stay")
print("ALL OK", count, "bars, note", at, "changed")

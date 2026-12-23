-- Imports a small folder over and over, and ends the program at another write each time.
-- Halfway through a write, too. After a restart every song has to be there once, whole and readable.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local COACH = SRC.."/coach/"
local L = dofile(COACH.."import/song.lua")
local ROOT = TMP.."/crash"
local realOpen, realRename, realMkdir = io.open, os.rename, reaper.RecursiveCreateDirectory
local left                                                -- writes until the crash
local function tick() if left then left = left-1 if left < 0 then error("CRASH", 0) end end end
io.open = function(path, mode)
  local f, err = realOpen(path, mode)
  if not f or not mode or not mode:match("[wa]") or not path:find(ROOT, 1, true) then return f, err end
  return {close=function() return f:close() end, write=function(_, ...)
    local text = table.concat({...})
    local ok, crash = pcall(tick)
    if not ok then f:write(text:sub(1, #text//2)) f:close() error(crash, 0) end
    return f:write(text)
  end}
end
os.rename = function(a, b) tick() return realRename(a, b) end
reaper.RecursiveCreateDirectory = function(...) tick() return realMkdir(...) end
local function library()
  return dofile(COACH.."library.lua")(ROOT, L, {here=COACH, sep="/", plain=function(s) return s end,
    tidy=function(s) return (s:gsub("%c+", " ")) end, folderName=function(s) return (s:gsub('[/\\:*?"<>|]', " "):sub(1, 60)) end})
end
local function names(kind)
  local out = {}
  for l in io.popen('cd "'..ROOT..'" && find . -mindepth 1 '..kind):lines() do out[#out+1] = l end
  return out
end
local expected
for crash = 0, 100000 do
  os.execute('rm -r "'..ROOT..'" 2>/dev/null; mkdir -p "'..ROOT..'"')
  left = expected and crash-1 or nil
  local B = library()
  local ok, err = pcall(function() B.start(os.getenv("PC_FOLDER")) while B.job do B.work() end end)
  if not ok and err ~= "CRASH" then error(err) end
  local crashed = not ok
  left = nil
  if crashed then
    B = library()
    B.refresh()
    if not B.waiting() then B.queue(os.getenv("PC_FOLDER")) end
    B.start() while B.job do B.work() end
  end
  B = library() B.refresh()
  local prints, count = {}, 0
  for _, song in ipairs(B.songs) do
    local raw = L.read(assert(B.data(song), "no file for "..song.folder))
    local print = B.print(assert(raw, "a broken copy in "..song.folder))
    assert(print == song.print and not prints[print], "a song is there twice, or is not itself: "..song.folder)
    prints[print], count = true, count+1
  end
  expected = expected or count
  assert(count == expected, "crash "..crash..": "..count.." songs, not "..expected)
  assert(#names("-type d") == count, "crash "..crash.." left a folder without a song")
  assert(#names("-name '*.part'") == 0, "crash "..crash.." left an unfinished copy")
  if crash > 0 and not crashed then print("ALL OK", count, "songs after each of", crash-1, "crashes") return end
end

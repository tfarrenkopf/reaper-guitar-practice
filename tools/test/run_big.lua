-- A library of thousands of made-up songs: how long opening, searching and paging take, and picking by
-- genre and type. PC_COUNT sets how many. The times are for this machine, without REAPER's own drawing.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
local SRC, COUNT = os.getenv("PC_SRC"), tonumber(os.getenv("PC_COUNT") or "") or 6000
local ROOT = SRC.."/Projects/Songs"
local places = {{"Tabs/Blues/Grassroots", "Blues"}, {"Tabs/Metal/2. Genres/5. Thrash metal", "Thrash metal"}, {"Tabs/Metal/1. Main", "Metal"},
  {"Tabs/Rock (and roll!)", "Rock"}, {"Tabs/Acoustic fingerstyle", "Fingerstyle"}, {"Tabs/Popular", nil}, {"Tabs/Lessons & theory", nil}}
local ends = {"", "", "", "", "", " (ver 2)", " (solo)", " (intro)", " Riffs", " Scale Exercise"}
local catalog, looked, dirs = {}, {}, {}
for i = 1, COUNT do
  local place = places[i%#places+1]
  local title, artist = "Song number "..i..ends[i%#ends+1], "Band "..i%#places.."-"..i%(#places*20)
  local folder = title.." - "..artist
  local style = place[2]
  dirs[i] = folder
  catalog[i] = table.concat({folder, "0", folder..".gp5", string.format("%x", i), title, artist..". "..(style and style..", " or "")..60+i%140 .." BPM, 3:"..10+i%50 ..", E standard. 2 guitars, bass, drums. Slides, bends."}, "\t")
  looked[i] = "/music/"..place[1].."/"..artist.."/"..title..".gp5\t"..folder.."\t"
end
os.execute('mkdir -p "'..ROOT..'"')
local function put(name, list) local f = assert(io.open(ROOT.."/"..name, "wb")) f:write(table.concat(list, "\n"), "\n") f:close() end
put("library.txt", catalog) put("imported files.txt", looked)
local f = assert(io.popen('cd "'..ROOT..'" && xargs -d "\\n" mkdir', "w")) f:write(table.concat(dirs, "\n")) f:close()

dofile(HERE.."fake_reaper.lua")
local now = os.clock
local function took(what, limit, go)
  local a = now() go() local ms = (now()-a)*1000
  print(string.format("%-34s %6.1f ms", what, ms))
  assert(ms < limit, what.." is too slow")
end
local function frames(n) for _ = 1, n do S() end end
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
S()
took("open the library", 2000, function() press("songs") S() end)
shot("big")
took("60 pictures of the list", 3000, function() frames(60) end)
for c in ("number 59"):gmatch(".") do took("type "..(c == " " and "a space" or c), 250, function() key(c:byte()) S() end) end
key(27) S()
took("page through", 400, function() press("on10") S() end)
shot("big_page")
took("open the genres", 250, function() press("genre") S() end)
shot("big_genres")
took("pick a genre", 250, function() press("pick2") S() end)
shot("big_genre")
press("kind") S() shot("big_types") press("pick3") S() shot("big_both")
for i = 1, 3 do took("another order", 250, function() press("order") S() end) shot("big_order"..i) end

-- a genre for everything that was found, and back
local function chosen() local n = 0 for l in io.lines(ROOT.."/genres and types.txt") do assert(l:match("^[^\t]+\t[^\t]*\t[^\t]*\t$")) n = n+1 end return n end
press("change") S() shot("big_change")
press("genre") S() shot("big_pick") press("pick5") S() press("kind5") S() shot("big_change2")
took("change them all", 400, function() press("save") S() end)
shot("big_changed")
local n = chosen()
assert(n > 10)
press("undo") S() shot("big_undone")
assert(chosen() == 2*n, "undo writes the old choices")
press("clear") S()

-- one song
press("edit1") S() shot("big_edit")
press("kind4") for _, c in ipairs{9, 9} do key(c) end press("field_genre")
for _ = 1, 20 do key(8) end for c in ("doom metal"):gmatch(".") do key(c:byte()) end
shot("big_edit2") press("save") S()
local last for l in io.lines(ROOT.."/genres and types.txt") do last = l end
assert(last:match("\tDoom metal\tLesson\t$"), last)

-- dragging the bar at the side
took("drag through the list", 1500, function()
  gfx.mouse_cap = 1
  for i = 0, 20 do gfx.mouse_x, gfx.mouse_y = (K.w/2+math.min(720, K.w-20)/2-7)*K.u, (170+i*8)*K.u S() end
end)
shot("big_drag") gfx.mouse_cap = 0 gfx.mouse_x = 0 S()
took("a star", 250, function() press("star1") S() end)
print("ALL OK", COUNT, "songs")

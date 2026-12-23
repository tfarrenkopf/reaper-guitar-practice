-- The practice board: adding levels and songs, dragging, moving, taking off, and reading it again.
-- PC_FOLDER is a folder with at least one Guitar Pro file.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
local realdo = dofile
dofile(HERE.."fake_reaper.lua")
local clock = reaper.time_precise
reaper.time_precise = function() return clock()+os.clock() end
local FILE = SRC.."/Projects/practice board.txt"
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function button(id) for _, b in ipairs(K.buttons) do if b.id == id then return b end end end
local function board()                                    -- the file, read as the app should read it
  local at = {}
  for l in io.lines(FILE) do
    local c, _, key, place = l:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t$")
    if c then at[key] = {c, tonumber(place)} end
  end
  return at
end
local function mouse(x, y, cap) gfx.mouse_x, gfx.mouse_y, gfx.mouse_cap = x*K.u, y*K.u, cap S() end
local function drag(id, x, y, name)
  local b = assert(button(id), id)
  mouse(b.x+20, b.y+10, 0) mouse(b.x+20, b.y+10, 1) mouse(b.x+30, b.y+14, 1) mouse(x, y, 1)
  if name then shot(name) end
  mouse(x, y, 0) mouse(0, 0, 0)
end

S() press("board") shot("board_empty")
press("addlevel") press("level3") press("board") shot("board_ask") press("board_want") S()
press("level4") press("board") press("board_want") press("level5") press("board") press("board_now")
shot("board_map")
press("world2") press("level8") press("board") press("board_cancel")
assert(not board()["dyads_8"], "Cancel adds nothing")
press("board") key(27) S() assert(button("start"), "Esc closes the question only")
press("back") press("board") shot("board_levels")
assert(board().rhythm_3[1] == "want" and board().rhythm_5[1] == "now")

-- the last one added is on top. Drag it below the other, then to Done
assert(board().rhythm_4[2] < board().rhythm_3[2])
local b = button("want2")
drag("want1", b.x+20, b.y+b.h-2)
assert(board().rhythm_4[2] > board().rhythm_3[2], "not dragged down")
local before = io.open(FILE):read("a")
drag("want1", b.x+20, b.y-46) assert(io.open(FILE):read("a") == before, "a card put back where it was changes nothing")
drag("want1", K.w-60, 200, "board_drag") assert(board().rhythm_3[1] == "done", "not dragged to Done")
press("move_now1") shot("board_move") press("board_off") assert(board().rhythm_5[1] == "-") assert(not button("now1"))

-- a click opens the level, and the level has the button too
press("want1") S() assert(CURP().ext.workout == "rhythm" and CURP().ext.level == "4", "the card did not open its level")
shot("board_stage") press("board") key(32) assert(not CURP().play, "keys wait for the question") press("board_now")
assert(board().rhythm_4[1] == "now")
press("map") press("back")

-- songs
press("songs") DROP = os.getenv("PC_FOLDER") S() S()
local n = 0 while button("pause") do S() n = n+1 assert(n < 100000) end
press("ok") S() press("board1") key(97) press("board_want") shot("board_library")
local folder for k, v in pairs(board()) do if v[1] == "want" then folder = k end end
assert(folder, "the song is not on the board")
press("back") press("board") shot("board_song")
press("want1") S() press("build") S() assert(button("play")) shot("board_song_stage")
press("board") press("board_done") assert(board()[folder][1] == "done")

-- many cards, a cut-off line and a song that is gone, read by a fresh start
local f = io.open(FILE, "ab")
for i = 1, 200 do f:write("want\tsong\tGone "..i.."\t", i, "\t\n") end
f:write("done\tlevel\trhythm_1\t3") f:close()
EXIT() realdo(SRC.."/Reaper Guitar Practice.lua") S()
press("board") shot("board_many")
assert(button("later_want") and not button("done3"), "the cut-off line counts for nothing")
press("later_want") press("want1") S() assert(button("addsong"), "a song that is gone stays on the board")
press("move_want1") press("board_off") S()
press("move_now1") press("board_done") S()
assert(board().rhythm_4[1] == "done", "a line after the cut-off one is lost")
for _ = 1, 3 do key(1919379572) end key(13)
print("ALL OK")

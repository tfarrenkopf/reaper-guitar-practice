-- Scrolls the sheet music of a level and of a made-up song. SCROLL is what the page last asked scroll.lua.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
local TMP = os.getenv("PC_TMP")
local concat = table.concat

-- A guitar part of 48 bars in three sections, one of them in 7/8.
local function property(name, inner) return '<Property name="'..name..'">'..inner..'</Property>' end
local master, bars, voices, beats, notes = {}, {}, {}, {}, {}
for b = 0, 47 do
  local ids, odd = {}, b >= 36
  for i = 1, odd and 7 or 8 do
    local id = #beats
    notes[#notes+1] = '<Note id="'..id..'"><Properties>'..property("String", "<String>"..(b+i)%6 .."</String>")..property("Fret", "<Fret>"..b%12 .."</Fret>").."</Properties></Note>"
    beats[#beats+1] = '<Beat id="'..id..'"><Rhythm ref="0"/><Notes>'..id.."</Notes></Beat>"
    ids[i] = id
  end
  voices[#voices+1] = '<Voice id="'..b..'"><Beats>'..concat(ids, " ").."</Beats></Voice>"
  bars[#bars+1] = '<Bar id="'..b..'"><Clef>G2</Clef><Voices>'..b.." -1 -1 -1</Voices></Bar>"
  master[#master+1] = "<MasterBar><Key><AccidentalCount>-3</AccidentalCount><Mode>Minor</Mode></Key><Time>"..(odd and "7/8" or "4/4").."</Time>"
    ..(b%16 == 0 and "<Section><Letter></Letter><Text>Part "..b//16+1 .."</Text></Section>" or "").."<Bars>"..b.."</Bars></MasterBar>"
end
local xml = '<?xml version="1.0"?><GPIF><GPVersion>7</GPVersion><Score><Title>Long Example</Title><Artist>Nobody</Artist></Score>'
  .."<MasterTrack><Tracks>0</Tracks><Automations><Automation><Type>Tempo</Type><Linear>false</Linear><Bar>0</Bar><Position>0</Position><Value>120 2</Value></Automation></Automations></MasterTrack>"
  .."<Tracks><Track id=\"0\"><Name>Guitar</Name><Properties>"..property("Tuning", "<Pitches>36 41 46 51 55 60</Pitches>").."</Properties></Track></Tracks><MasterBars>"..concat(master).."</MasterBars>"
  .."<Bars>"..concat(bars).."</Bars><Voices>"..concat(voices).."</Voices><Beats>"..concat(beats).."</Beats>"
  .."<Notes>"..concat(notes)..'</Notes><Rhythms><Rhythm id="0"><NoteValue>Eighth</NoteValue></Rhythm></Rhythms></GPIF>'
local file = assert(io.open(TMP.."/Long Example.gp", "wb")) file:write(xml) file:close()

dofile(HERE.."fake_reaper.lua")
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local function has(id) for _, b in ipairs(K.buttons) do if b.id == id then return true end end end
local function rest() for _ = 1, 60 do S() end end
local function near(a, b) return math.abs(a-b) < 1e-6 end
-- The line with the playhead has to be on the page, and while it plays the next one too.
local function seen(ahead)
  local o = SCROLL
  local at, after
  for i = 0, o.slots-1 do
    local line = o.show(o.at+i)
    if line == o.now then at = i end
    if at and i == at+1 then after = line end
  end
  assert(at, "line "..o.now.." is not on the page, which starts at "..o.at)
  if ahead and o.total > o.slots and o.now < o.final then assert(after == o.now+1, "the next line is missing at "..o.now) end
end
-- Plays on, and checks that the page never jumps by more than part of a line, other than around the loop.
local function follow(beats, loop)
  local last, line, turns = SCROLL.at, SCROLL.now, 0
  for _ = 1, beats/.05 do
    S(.05)
    local moved = SCROLL.at-last
    if SCROLL.now < line then turns = turns+1 assert(loop, "went back") moved = moved+(SCROLL.final-SCROLL.first+1) end
    if SCROLL.playing and turns < 1 or loop then assert(moved > -0.001 and moved < 0.9, "a jump of "..moved.." at line "..SCROLL.now) end
    last, line = SCROLL.at, SCROLL.now
  end
  return turns
end

---------------------------------------------------------------- a level
S() press("map") press("world1") press("level5") press("start") S()
local M = dofile(os.getenv("PC_SRC").."/coach/levels.lua")
local w = M.workouts[1].levels[5] M.layout(w)
local p, piece = CURP(), w.sections[4]
assert(not SCROLL.pos, "no playhead before the start")
p.cursor = piece.startQN+piece.barAt[7]+1 rest()          -- the cursor is put into the Piece, in bar 7
assert(near(p.loop[1], piece.startQN) and SCROLL.now == 4 and near(SCROLL.pos, piece.barAt[7]+1), "the page did not go with the cursor")
seen() shot("level_cursor")
gfx.mouse_wheel = -240 rest() assert(has("follow")) local top = SCROLL.at shot("level_wheel")
key(1885828464) rest() assert(SCROLL.at < top, "Page up")
press("follow") rest() assert(not has("follow")) seen()
local cursor = p.cursor
press("faster") S() assert(near(p.cursor, cursor) and SCROLL.now == 4, "the tempo moved the playhead")
press("section4") rest() assert(not SCROLL.pos and near(SCROLL.at, 1))
press("play") run(4.2) follow(30) seen(true) shot("level_plays")
press("play") rest() assert(near(p.cursor, piece.countQN) and SCROLL.now == 1)
p.play, p.pos, p.cursor = true, w.sections[4].startQN+9, w.sections[4].startQN+9 rest() assert(SCROLL.now == 2) seen() -- REAPER's own play button
p.play = false p.cursor = w.sections[1].startQN S() S() assert(near(p.loop[1], piece.startQN), "a stop must not pick a section")
p.cursor = w.sections[2].startQN+1 S() S() assert(near(p.loop[1], w.sections[2].startQN))
press("map") press("back")

---------------------------------------------------------------- a song
press("songs") DROP = TMP.."/Long Example.gp" S() S() press("build") S() rest()
p = CURP()
local before = p.regions[1][1]
assert(SCROLL.total > 6 and near(SCROLL.at, 1) and not SCROLL.pos, "the start of the song: "..SCROLL.total.." lines, at "..SCROLL.at)
p.cursor = before+4*20+2 rest() seen() assert(near(SCROLL.pos, 82)) shot("song_cursor")
local reached = {}
key(1885828464) for _ = 1, 40 do key(1885828464) end rest() assert(near(SCROLL.at, 1))
for _ = 1, 200 do for i = 0, SCROLL.slots-1 do local n = SCROLL.show(math.floor(SCROLL.at)+i) if n then reached[n] = true end end gfx.mouse_wheel = -60 S() S() S() end
rest() assert(#reached == SCROLL.total and near(SCROLL.at, SCROLL.total-SCROLL.slots+1), "the wheel does not reach every line") shot("song_end")
gfx.mouse_x, gfx.mouse_y, gfx.mouse_cap = gfx.w-7*K.u, 112*K.u, 1 S() S() rest() assert(near(SCROLL.at, 1), "the bar at the side") gfx.mouse_cap = 0 S()
key(string.byte("f")) rest() seen() assert(not has("follow"))
press("play") run(4.2) follow(40) seen(true) shot("song_plays")
for _ = 1, 40 do S(.05) if SCROLL.at%1 > .3 and SCROLL.at%1 < .7 then break end end
gfx.mouse_wheel = -600 rest() local free = SCROLL.at S(2) S(2) S(2) assert(near(SCROLL.at, free), "it must stay where the player looks")
press("follow") rest() seen(true)
press("play") press("later") press("view") S() press("view") press("play") run(4.2)
local n = SCROLL.final-SCROLL.first+1
local turns = follow(140, true) assert(turns == 2, "turns "..turns) assert(n > SCROLL.slots, "the loop should not fit")
while SCROLL.now ~= SCROLL.final do S(.05) end for _ = 1, 20 do S(.02) end
assert(SCROLL.show(SCROLL.at+1) == SCROLL.first, "the loop's first line should follow its last") shot("song_loop")
press("view") run(8) seen() shot("song_no_neck") press("view")
K.motion = false run(20, .3) seen(true) K.motion = true
press("play") p.cursor = before+4*48-10 rest() assert(SCROLL.now == SCROLL.total or SCROLL.pos) seen() shot("song_outside")
print("ALL OK")

-- Takes the pictures in the README. The songs and bands are made up, and so is the progress shown:
-- never use a player's own library here.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
local SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
local concat = table.concat

---------------------------------------------------------------- a made-up song, as a Guitar Pro score

-- A bar is a list of beats: length, then notes as string (0 is the lowest) and fret. "m" palm-mutes the beat.
local parts = {bars={}, voices={}, beats={}, notes={}, master={}}
local names = {[2]="Half", [4]="Quarter", [8]="Eighth", [16]="16th"}
local function add(kind, text) local t = parts[kind] t[#t+1] = text:gsub("ID", #t, 1) return #t-1 end
local function property(name, inner) return '<Property name="'..name..'">'..inner..'</Property>' end
local function bar(beats, drums)
  local ids = {}
  for _, b in ipairs(beats) do
    local notes = {}
    for _, n in ipairs(b.n or {}) do
      local inner = drums and property("Midi", "<Number>"..n.."</Number>")
        or property("String", "<String>"..n[1].."</String>")..property("Fret", "<Fret>"..n[2].."</Fret>")
      notes[#notes+1] = add("notes", '<Note id="ID"><Properties>'..inner..(b.m and property("PalmMuted", "<Enable/>") or "").."</Properties></Note>")
    end
    ids[#ids+1] = add("beats", '<Beat id="ID"><Rhythm ref="'..b[1]..'"/>'..(#notes > 0 and "<Notes>"..concat(notes, " ").."</Notes>" or "").."</Beat>")
  end
  local voice = add("voices", '<Voice id="ID"><Beats>'..concat(ids, " ").."</Beats></Voice>")
  return add("bars", '<Bar id="ID"><Clef>G2</Clef><Voices>'..voice.." -1 -1 -1</Voices></Bar>")
end
local function chug(len) return {len, n={{0, 0}}, m=true} end
local function five(len, f) return {len, n={{0, f}, {1, f+2}, {2, f+2}}} end   -- a power chord on the lowest three strings
local function one(len, s, f) return {len, n={{s, f}}} end
local low = {{chug(8), chug(8), five(8, 3), chug(8), chug(8), five(8, 5), chug(8), chug(8)},
  {chug(8), chug(8), five(8, 3), chug(8), five(4, 6), five(4, 5)}}
local high = {{one(8, 3, 5), one(8, 4, 5), one(8, 5, 3), one(8, 4, 5), one(8, 4, 8), one(8, 4, 5), one(4, 3, 7)},
  {one(4, 5, 3), one(8, 5, 6), one(8, 5, 3), one(2, 4, 5)}}
local bass = {{one(8, 0, 0), one(8, 0, 0), one(8, 0, 3), one(8, 0, 0), one(8, 0, 0), one(8, 0, 5), one(8, 0, 0), one(8, 0, 0)},
  {one(8, 0, 0), one(8, 0, 0), one(8, 0, 3), one(8, 0, 0), one(4, 0, 6), one(4, 0, 5)}}
local kit = {{8, n={36, 42}}, {8, n={36, 42}}, {8, n={38, 42}}, {8, n={42}}, {8, n={36, 42}}, {8, n={36, 42}}, {8, n={38, 42}}, {8, n={42}}}
for i = 1, 16 do
  local k = (i-1)%2+1
  local section = ({[1]="Intro", [5]="Verse", [9]="Chorus", [13]="Outro"})[i]
  parts.master[i] = "<MasterBar><Key><AccidentalCount>-3</AccidentalCount><Mode>Minor</Mode></Key><Time>4/4</Time>"
    ..(section and "<Section><Letter></Letter><Text>"..section.."</Text></Section>" or "")
    .."<Bars>"..concat({bar(low[k]), bar(high[k]), bar(bass[k]), bar(kit, true)}, " ").."</Bars></MasterBar>"
end
local function track(id, name, program, pitches)
  return '<Track id="'..id..'"><Name>'..name.."</Name>"
    ..(pitches and "<GeneralMidi><Program>"..program.."</Program><PrimaryChannel>"..id.."</PrimaryChannel></GeneralMidi><Properties>"
      ..property("Tuning", "<Pitches>"..pitches.."</Pitches>").."</Properties>"
      or '<GeneralMidi table="Percussion"><Program>0</Program><PrimaryChannel>9</PrimaryChannel></GeneralMidi>').."</Track>"
end
local rhythms = {}
for v, name in pairs(names) do rhythms[#rhythms+1] = '<Rhythm id="'..v..'"><NoteValue>'..name.."</NoteValue></Rhythm>" end
local xml = '<?xml version="1.0"?><GPIF><GPVersion>7</GPVersion><Score><Title>Tide of Rust</Title><Artist>Example Band</Artist></Score>'
  .."<MasterTrack><Tracks>0 1 2 3</Tracks><Automations><Automation><Type>Tempo</Type><Linear>false</Linear><Bar>0</Bar><Position>0</Position><Value>110 2</Value></Automation></Automations></MasterTrack>"
  .."<Tracks>"..track(0, "Rhythm guitar", 30, "36 41 46 51 55 60")..track(1, "Lead guitar", 30, "36 41 46 51 55 60")
  ..track(2, "Bass", 33, "24 29 34 39")..track(3, "Drums").."</Tracks><MasterBars>"..concat(parts.master).."</MasterBars>"
  .."<Bars>"..concat(parts.bars).."</Bars><Voices>"..concat(parts.voices).."</Voices><Beats>"..concat(parts.beats).."</Beats>"
  .."<Notes>"..concat(parts.notes).."</Notes><Rhythms>"..concat(rhythms).."</Rhythms></GPIF>"

---------------------------------------------------------------- a made-up library

local ROOT = SRC.."/Projects/Songs"
local library, looked = {}, {}
for i, s in ipairs({
  {"Ash Wednesday Riot", "Paper Furnace", "Hardcore", "168 BPM, 2:31, C standard. 2 guitars, bass, drums. Palm mutes, tremolo picking."},
  {"Copper Moon", "Slow Orchard", "Stoner rock", "78 BPM, 6:12, C standard. 2 guitars, bass, drums. Bends, slides.", true},
  {"Etude in Three Strings", "Example Studies", "Classical", "90 BPM, 1:20, E standard. 1 guitar. Hammer-ons, let ring."},
  {"Glass Harbor", "Example Trio", "Jazz", "132 BPM, 4:05, E standard. 1 guitar, bass, drums. Seventh chords."},
  {"Hollow Engine", "Paper Furnace", "Metalcore", "145 BPM, 3:18, Drop C. 2 guitars, bass, drums. Palm mutes, harmonics.", true},
  {"Low Country Shuffle", "The Back Porch Example", "Blues", "104 BPM, 3:47, E standard. 1 guitar, bass, drums. Bends, vibrato."},
  {"Mountain Without a Name", "Slow Orchard", "Doom metal", "62 BPM, 8:40, C standard. 2 guitars, bass, drums. Bends."},
  {"Salt and Wire", "Night Example", "Progressive metal", "118 BPM, 5:26, D standard. 2 guitars, bass, drums. 7/8, tapping."},
  {"Sweep Exercise", "Example Studies", "Metal", "100 BPM, 0:45, E standard. 1 guitar. Arpeggios."},
}) do
  local folder = s[1].." - "..s[2]
  os.execute('mkdir -p "'..ROOT.."/"..folder..'"')
  library[i] = concat({folder, s[5] and "1" or "0", folder..".gp5", string.format("%x", i), s[1], s[2]..". "..s[3]..", "..s[4]}, "\t")
  looked[i] = "/music/"..s[3].."/"..s[2].."/"..s[1]..".gp5\t"..folder.."\t"
end
local function put(path, text) local f = assert(io.open(path, "wb")) f:write(text) f:close() end
put(ROOT.."/library.txt", concat(library, "\n").."\n")
put(ROOT.."/imported files.txt", concat(looked, "\n").."\n")
put(TMP.."/Tide of Rust.gp", xml)

---------------------------------------------------------------- the pictures

dofile(HERE.."fake_reaper.lua")
local function shot(name) S(nil, TMP.."/sh_"..name..".txt") end
local clean = {rhythm={2, 2, 2, 1}, dyads={2, 1}, lead={2}, theory={1}}
for key, list in pairs(clean) do for i, n in ipairs(list) do ES["clean_"..key.."_"..i], ES["piece_"..key.."_"..i] = n, 1 end end
G.xp = 960 ES.xp = 960
S() shot("title")
press("map") press("world1") press("level5") for _ = 1, 60 do S() end shot("map")
press("board") press("board_want")
press("level4") press("board") press("board_now") press("level1") press("board") press("board_done")
press("world2") press("level2") press("board") press("board_now") press("world3") press("level2") press("board") press("board_want")
press("world4") press("level2") press("board") press("board_want")
press("world2") press("level5") press("start") S() press("section3") for _ = 1, 240 do S() end press("play") run(9.0) shot("level") press("play")
press("map") press("back") press("songs") S()
DROP = TMP.."/Tide of Rust.gp" S() S() press("build") S()
press("play") run(12.6) shot("song") press("play")
press("songs") S() S() shot("library")
press("board1") press("board_now") press("board2") press("board_want")
press("back") press("board") S() shot("board")
print("ALL OK")

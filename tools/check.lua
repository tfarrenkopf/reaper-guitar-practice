-- Checks every level without REAPER: all code parses, all bars compile, every bar
-- can be engraved, and each bar's written notes and rests add up to its length.
-- Also imports a small made-up Guitar Pro song.
-- Run from the top of the repo:  lua5.4 tools/check.lua
local app = "Reaper Practice/"
local problems = 0
local function problem(...) problems = problems+1 print("PROBLEM: "..string.format(...)) end

for _, name in ipairs({"Reaper Guitar Practice", "Practice Coach", "coach/record", "coach/board", "coach/signs", "coach/tuning", "coach/rename", "coach/import/bake", "coach/import/describe", "Guitar Tab View/Guitar Tab View", "Metal Drum Browser/Metal Drum Browser", "Metal Drum Browser/library", "coach/dyads", "coach/glyphs", "coach/ink",
  "coach/lead", "coach/level1", "coach/levels", "coach/neck", "coach/page", "coach/pixel", "coach/progress",
  "coach/library", "coach/rhythm", "coach/score", "coach/screens", "coach/scroll", "coach/songpage", "coach/songs", "coach/staff", "coach/symbols", "coach/theory", "coach/worlds",
  "coach/import/binary", "coach/import/dexed", "coach/import/container", "coach/import/gpif", "coach/import/project", "coach/import/song", "coach/art/art"}) do
  local ok, err = loadfile(app..name..".lua")
  if not ok then problem("%s", err) end
end

local M = dofile(app.."coach/levels.lua")
local S = dofile(app.."coach/score.lua")
local W = dofile(app.."coach/worlds.lua")
local levels, bars = 0, 0
for _, w in ipairs(M.workouts) do
  if not W[w.key] or #W[w.key].about ~= #w.levels then problem("worlds.lua does not match the levels of %s", w.key) end
  for _, level in ipairs(w.levels) do
    levels = levels+1
    local where = w.title.." "..level.level
    local ok, err = pcall(M.layout, level)
    if not ok then problem("%s: %s", where, err) else
      for _, sec in ipairs(level.sections) do
        for b = 1, #sec.bars do
          bars = bars+1
          local at = string.format("%s, %s, bar %d", where, sec.title, b)
          if not sec.why[b] then problem("%s: no why line", at) end
          local good, bar = pcall(S.bar, sec, b)
          if not good then problem("%s: %s", at, bar) else
            local pos = 0
            for _, it in ipairs(bar.items) do
              if it.a ~= pos then problem("%s: gap or overlap at sixteenth %d", at, pos) end
              pos = it.b
            end
            if pos ~= bar.length then problem("%s: the bar does not add up", at) end
          end
        end
        for _, field in ipairs({"backing", "harmony"}) do
          if sec[field] and #sec[field] ~= #sec.bars then problem("%s, %s: %s has %d bars, not %d", where, sec.title, field, #sec[field], #sec.bars) end
        end
      end
    end
  end
end

-- One guitar in drop D, a bar of 4/4 played twice and a bar of 3/4: low D, a fifth on it, a rest.
local function property(name, inner) return '<Property name="'..name..'">'..inner..'</Property>' end
local function note(id, string, fret)
  return '<Note id="'..id..'"><Properties>'..property("String", "<String>"..string.."</String>")..property("Fret", "<Fret>"..fret.."</Fret>").."</Properties></Note>"
end
local xml = '<?xml version="1.0"?><GPIF><GPVersion>7</GPVersion><Score><Title>Check</Title><Artist>Nobody</Artist></Score>'
  ..'<MasterTrack><Tracks>0</Tracks><Automations><Automation><Type>Tempo</Type><Linear>false</Linear><Bar>0</Bar><Position>0</Position><Value>90 2</Value></Automation></Automations></MasterTrack>'
  ..'<Tracks><Track id="0"><Name>Riff</Name><Properties>'..property("Tuning", "<Pitches>38 45 50 55 59 64</Pitches>")..'</Properties></Track></Tracks>'
  ..'<MasterBars><MasterBar><Key><AccidentalCount>-1</AccidentalCount><Mode>Minor</Mode></Key><Time>4/4</Time><Section><Letter></Letter><Text>Verse</Text></Section><Repeat start="true" end="true" count="2"/><Bars>0</Bars></MasterBar>'
  ..'<MasterBar><Key><AccidentalCount>-1</AccidentalCount><Mode>Minor</Mode></Key><Time>3/4</Time><Section><Letter></Letter><Text>End</Text></Section><Bars>1</Bars></MasterBar></MasterBars>'
  ..'<Bars><Bar id="0"><Clef>G2</Clef><Voices>0 -1 -1 -1</Voices></Bar><Bar id="1"><Clef>G2</Clef><Voices>1 -1 -1 -1</Voices></Bar></Bars>'
  ..'<Voices><Voice id="0"><Beats>0 1</Beats></Voice><Voice id="1"><Beats>1 2</Beats></Voice></Voices>'
  ..'<Beats><Beat id="0"><Rhythm ref="0"/><Notes>0</Notes></Beat><Beat id="1"><Rhythm ref="0"/><Notes>0 1</Notes></Beat><Beat id="2"><Rhythm ref="1"/></Beat></Beats>'
  ..'<Notes>'..note(0, 0, 0)..note(1, 1, 0)..'</Notes>'
  ..'<Rhythms><Rhythm id="0"><NoteValue>Half</NoteValue></Rhythm><Rhythm id="1"><NoteValue>Quarter</NoteValue></Rhythm></Rhythms></GPIF>'
local good, err = pcall(function()
  local L = dofile(app.."coach/import/song.lua")
  local raw = assert(L.read(xml))
  local shift, low = L.fit(raw.tracks[1])
  assert(shift == -4 and low == 34, "drop D should move down four half-steps, with a low Bb")
  local song = L.build(raw, {shift=shift})
  assert(#song.bars == 3 and song.length == 11, "the repeat should be written out")
  assert(song.tempos[1].bpm == 90 and song.sections[1].title == "Verse", "tempo or section")
  local pitches = {}
  for _, n in ipairs(song.tracks[1].notes) do pitches[#pitches+1] = n.pitch end
  table.sort(pitches)
  assert(table.concat(pitches, " ") == "34 34 34 34 34 41 41 41", "pitches: "..table.concat(pitches, " "))
  -- The same guitar in C standard, read as in E: the page keeps its key and notes at any pitch.
  local own = xml:gsub("38 45 50 55 59 64", "36 41 46 51 55 60"):gsub("<Properties><Property name=\"Tuning", "<Transpose><Chromatic>-4</Chromatic><Octave>-1</Octave></Transpose>%0")
    :gsub('(<Note id="0">.-</Properties>)', "%1<RightFingering>P</RightFingering>")
    :gsub("<Voices>0 %-1", "<Voices>0 0")
  local two = assert(L.read(own))
  assert(two.tracks[1].bars[1].voices[1][1].notes[1].finger == "p", "right-hand finger")
  assert(L.fit(two.tracks[1]) == 0, "already fits")
  for _, by in ipairs({0, 3}) do
    local t = L.build(two, {shift=by}).tracks[1]
    assert(t.lift == 4-by and t.notes[1].pitch+t.lift == 40, "a transposed part should stay as written")
    assert(#t.notes == 8, "a note in both voices should sound once, not "..#t.notes)
  end
  gfx = setmetatable({x=0, y=0, measurestr=function(s) return #s*7, 14 end}, {__index=function() return function() return 1 end end})
  reaper = {time_precise=os.clock}
  local scroll = dofile(app.."coach/scroll.lua")({K={}})
  dofile(app.."coach/songpage.lua")(app.."coach/", S).draw({song=song, track=song.tracks[1], bar=1, qn=1, scroll=scroll}, 0, 0, 1200, 400)
end)
local X = dofile(app.."coach/import/dexed.lua")
for program = 0, 127 do
  local kind = X.kindOf(program)
  if not X.patches[kind] or #X.patches[kind] ~= 6 then problem("no Dexed sound for program %d", program) end
end
for kind in pairs(X.patches) do
  for name, v in pairs(X.settings(kind)) do if v < 0 or v > 1 then problem("Dexed sound %s: %s is out of range", kind, name) end end
end
if not good then problem("song import: %s", err) end
print(string.format("%d levels, %d bars, %d problems", levels, bars, problems))
os.exit(problems == 0)

-- Turns a Guitar Pro file into a song on a time line: repeats written out, notes with a
-- start, a length and a pitch, a tempo map, and the named parts of the song.
-- All times are quarter notes from the first bar. Nothing here needs REAPER.
--
-- gpif.lua and binary.lua both hand over plain tables:
--   raw     title, artist, format, pickup, bars, tempos {bar, pos 0-1, bpm, linear}, tracks
--   bar     num, den, key (sharps above 0, flats below), minor, section, open, close (times played),
--           endings (bit 0 is ending 1), dirs (set of names such as DaCapoAlFine), feel, double
--   track   name, program, bank, port, channel, channel2, volume 0-1, pan -1 to 1, mute, drums,
--           tuning (string 1, the highest, first), capo, bars {clef, voices {beats}},
--           transpose (half-steps from what is written to what sounds, or 0)
--   beat    value (4 is a quarter), dots, tn over td (tuplet), grace, dyn 1-8, notes, text, chord, ...
--   note    string and fret, or pitch; tie, dead, palm, ring, ghost, accent, bend, slides, harmonic,
--           finger (right hand: p i m a c), ...
local here = debug.getinfo(1, "S").source:match("^@(.*[/\\])") or ""
local container = dofile(here.."container.lua")
local readBinary, readGpif = dofile(here.."binary.lua"), dofile(here.."gpif.lua")
local L = {}
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local EPS = 1e-6

-- How far a harmonic sounds above the open string, from the fret it is touched at.
-- Strings divide in 2 to 8 parts. The nearest dividing point wins, simple ones first.
local steps = {[2]=12, [3]=19, [4]=24, [5]=28, [6]=31, [7]=34, [8]=36}
local function harmonicAt(fret)
  local best, off = 12, 0.7
  for parts = 2, 8 do
    for k = 1, parts-1 do
      local at = -12*math.log(1-k/parts, 2)
      if abs(at-fret) < off-0.15 then best, off = steps[parts], abs(at-fret) end
    end
  end
  return best
end
L.harmonicAt = harmonicAt

-- Returns the raw score, or nil and a sentence for the player.
local hole = ("\0"):rep(4096)
function L.read(data)
  if #data < 40 then return nil, "This file is empty." end
  -- A download that broke off can have the right size, with nothing but zeros where the rest should be.
  if not data:sub(-32):find("[^%z]") or data:find(hole, 1, true) then return nil, "Part of this file is missing. It may not be fully downloaded." end
  local locked
  local ok, raw = pcall(function()
    if data:sub(2, 19) == "FICHIER GUITAR PRO" then return readBinary(data, harmonicAt) end
    local xml = container.gpif(data)
    locked = xml and not xml:find("<GPIF", 1, true) and data:find("editLocked", 1, true) ~= nil
    return xml and not locked and readGpif(xml, harmonicAt)
  end)
  if locked then return nil, "This file is locked with a password. Unlock it in Guitar Pro, save it and import it again." end
  if not ok then return nil, "This Guitar Pro file could not be read: "..tostring(raw):gsub("^.-:%d+: ", "").."." end
  if not raw then
    if data:find("<gpx", 1, true) then return nil, "This .gpx is a GPS track, not a Guitar Pro song." end
    return nil, "This is not a Guitar Pro file. It reads .gp, .gpx, .gp5, .gp4 and .gp3."
  end
  if #raw.bars == 0 or #raw.tracks == 0 then return nil, "This file has no music in it." end
  return raw
end

---------------------------------------------------------------- tuning

L.guitar = {60, 55, 51, 46, 41, 36}                       -- the player's guitar: C standard, until tuning.lua sets another
local letters = {[0]="C","C#","D","Eb","E","F","F#","G","Ab","A","Bb","B"}
function L.noteName(pitch) return letters[pitch%12] end

-- How far to move a song so its frets sound right on the player's guitar. The lowest
-- strings may differ, as in drop tunings. Returns half-steps, and what to retune string 6 to.
function L.fit(track)
  local t = track.tuning
  if not t or #t < 6 or #t > 8 or t[1] < 48 then return end
  local shift = L.guitar[1]-t[1]-(track.capo or 0)
  for s = 2, 5 do if L.guitar[s]-t[s]-(track.capo or 0) ~= shift then return end end
  local low = t[6]+(track.capo or 0)+shift
  return shift, low ~= L.guitar[6] and low or nil
end

function L.tuningName(track)
  local t, names = track.tuning, {}
  if not t then return end
  for s = #t, 1, -1 do names[#names+1] = L.noteName(t[s]) end
  local list = table.concat(names, " ")
  local known = {["F Bb Eb Ab C F"]="F standard", ["E A D G B E"]="E standard", ["Eb Ab C# F# Bb Eb"]="Eb standard", ["D G C F A D"]="D standard",
    ["C# F# B E Ab C#"]="C# standard", ["C F Bb Eb G C"]="C standard", ["B E A D F# B"]="B standard",
    ["D A D G B E"]="Drop D", ["C# Ab C# F# Bb Eb"]="Drop C#", ["C G C F A D"]="Drop C", ["B F# B E Ab C#"]="Drop B",
    ["Bb F Bb Eb G C"]="Drop Bb", ["A E A D F# B"]="Drop A", ["B E A D G B E"]="7-string, B standard",
    ["E A D G"]="Bass, E standard", ["B E A D G"]="5-string bass, B standard", ["C F Bb Eb"]="Bass, C standard",
    ["D G C F"]="Bass, D standard", ["Eb Ab C# F#"]="Bass, Eb standard", ["D A D G"]="Bass, drop D"}
  return known[list] or list
end

-- A chord name moved with the music. key is the written key, which decides on sharps or flats.
local roots = {C=0, D=2, E=4, F=5, G=7, A=9, B=11}
local sharpNames = {[0]="C","C#","D","D#","E","F","F#","G","G#","A","A#","B"}
local flatNames = {[0]="C","Db","D","Eb","E","F","Gb","G","Ab","A","Bb","B"}
function L.moveChord(name, shift, key)
  if shift%12 == 0 then return name end
  local k = (key+7*shift)%12
  local list = k >= 1 and k <= 5 and sharpNames or flatNames
  local function move(letter, sign)
    return list[(roots[letter]+(sign == "#" and 1 or sign == "b" and -1 or 0)+shift)%12]
  end
  return (name:gsub("^([A-G])([#b]?)", move):gsub("/([A-G])([#b]?)", function(a, b) return "/"..move(a, b) end))
end

---------------------------------------------------------------- instruments

L.programs = {[0]="Acoustic Grand Piano","Bright Acoustic Piano","Electric Grand Piano","Honky-tonk Piano","Electric Piano 1",
  "Electric Piano 2","Harpsichord","Clavinet","Celesta","Glockenspiel","Music Box","Vibraphone","Marimba","Xylophone","Tubular Bells",
  "Dulcimer","Drawbar Organ","Percussive Organ","Rock Organ","Church Organ","Reed Organ","Accordion","Harmonica","Tango Accordion",
  "Nylon Guitar","Steel Guitar","Jazz Guitar","Clean Guitar","Muted Guitar","Overdriven Guitar","Distortion Guitar",
  "Guitar Harmonics","Acoustic Bass","Fingered Bass","Picked Bass","Fretless Bass","Slap Bass 1","Slap Bass 2","Synth Bass 1",
  "Synth Bass 2","Violin","Viola","Cello","Contrabass","Tremolo Strings","Pizzicato Strings","Harp","Timpani","String Ensemble 1",
  "String Ensemble 2","Synth Strings 1","Synth Strings 2","Choir Aahs","Voice Oohs","Synth Voice","Orchestra Hit","Trumpet","Trombone",
  "Tuba","Muted Trumpet","French Horn","Brass Section","Synth Brass 1","Synth Brass 2","Soprano Sax","Alto Sax","Tenor Sax",
  "Baritone Sax","Oboe","English Horn","Bassoon","Clarinet","Piccolo","Flute","Recorder","Pan Flute","Blown Bottle","Shakuhachi",
  "Whistle","Ocarina","Square Lead","Saw Lead","Calliope Lead","Chiff Lead","Charang Lead","Voice Lead","Fifths Lead","Bass + Lead",
  "New Age Pad","Warm Pad","Polysynth Pad","Choir Pad","Bowed Pad","Metallic Pad","Halo Pad","Sweep Pad","Rain","Soundtrack",
  "Crystal","Atmosphere","Brightness","Goblins","Echoes","Sci-fi","Sitar","Banjo","Shamisen","Koto","Kalimba","Bagpipe","Fiddle",
  "Shanai","Tinkle Bell","Agogo","Steel Drums","Woodblock","Taiko Drum","Melodic Tom","Synth Drum","Reverse Cymbal","Guitar Fret Noise",
  "Breath Noise","Seashore","Bird Tweet","Telephone Ring","Helicopter","Applause","Gunshot"}
L.drumNames = {[35]="Kick 2",[36]="Kick",[37]="Side stick",[38]="Snare",[39]="Hand clap",[40]="Snare 2",[41]="Floor tom low",
  [42]="Hi-hat closed",[43]="Floor tom",[44]="Hi-hat pedal",[45]="Tom low",[46]="Hi-hat open",[47]="Tom mid",[48]="Tom high",
  [49]="Crash",[50]="Tom highest",[51]="Ride",[52]="China",[53]="Ride bell",[54]="Tambourine",[55]="Splash",[56]="Cowbell",
  [57]="Crash 2",[58]="Vibraslap",[59]="Ride 2",[60]="Bongo high",[61]="Bongo low",[62]="Conga muted",[63]="Conga open",
  [64]="Conga low",[65]="Timbale high",[66]="Timbale low",[67]="Agogo high",[68]="Agogo low",[69]="Cabasa",[70]="Maracas",
  [75]="Claves",[76]="Woodblock high",[77]="Woodblock low",[80]="Triangle muted",[81]="Triangle",[82]="Shaker"}

local function family(t)
  local p = t.program
  if t.drums then return "drums" end
  if p >= 32 and p <= 39 then return "bass" end
  if p >= 24 and p <= 31 or p >= 104 and p <= 107 then return "guitar" end
  return "other"
end

---------------------------------------------------------------- the order bars are played in

local jumps = {{"DaCapo"}, {"DaCapoAlCoda", nil, "DaCoda", "Coda"}, {"DaCapoAlDoubleCoda", nil, "DaDoubleCoda", "DoubleCoda"},
  {"DaCapoAlFine", nil, "Fine"}, {"DaSegno", "Segno"}, {"DaSegnoAlCoda", "Segno", "DaCoda", "Coda"},
  {"DaSegnoAlDoubleCoda", "Segno", "DaDoubleCoda", "DoubleCoda"}, {"DaSegnoAlFine", "Segno", "Fine"},
  {"DaSegnoSegno", "SegnoSegno"}, {"DaSegnoSegnoAlCoda", "SegnoSegno", "DaCoda", "Coda"},
  {"DaSegnoSegnoAlDoubleCoda", "SegnoSegno", "DaDoubleCoda", "DoubleCoda"}, {"DaSegnoSegnoAlFine", "SegnoSegno", "Fine"}}

local function playOrder(bars)
  local order, n = {}, #bars
  local function find(name, from, forwards)
    local a, b, c, d = from, 1, from, n
    if forwards then a, b, c, d = from, n, from, 1 end
    for i = a, b, a <= b and 1 or -1 do if bars[i].dirs and bars[i].dirs[name] then return i end end
    for i = c, d, c <= d and 1 or -1 do if bars[i].dirs and bars[i].dirs[name] then return i end end
  end
  -- The pass a repeat ends on, for playing it once after a jump.
  local function lastPass(i)
    local top = 1
    local from = i
    while from > 1 and not bars[from].open do from = from-1 end
    for k = from, n do
      if k > from and bars[k].open then break end
      top = max(top, bars[k].close or 1)
    end
    return top
  end
  local function lastClosing(i)
    for k = i+1, n do
      if bars[k].open then return true end
      if bars[k].close then return false end
    end
    return true
  end
  local repeats = false                                   -- without a repeat sign, endings mean nothing
  for _, bar in ipairs(bars) do repeats = repeats or bar.close ~= nil end
  local i, start, pass, ending = 1, 1, 1, nil
  local over = false                                      -- the repeat is finished: endings no longer choose
  local taken, jump = {}, nil
  local done = {}                                         -- times each closing has sent us back
  while i <= n and #order < 6000 do
    local bar = bars[i]
    if bar.open and i ~= start then start, pass, ending, done, over = i, jump and lastPass(i) or 1, nil, {}, false end
    ending = repeats and not over and (bar.endings or ending) or nil
    local play = not ending or ending&(1<<(pass-1)) ~= 0
    if play then order[#order+1] = {bar=i, pass=pass} end
    local go = i+1
    local again = play and bar.close and not jump
    if again and (ending and pass or (done[i] or 0)+1) < bar.close then
      done[i] = (done[i] or 0)+1
      for k in pairs(done) do if k < i then done[k] = nil end end
      go, pass, ending = start, pass+1, nil
    elseif play and bar.dirs then
      if jump then
        if jump[3] and bar.dirs[jump[3]] then
          if not jump[4] then break end
          local to = find(jump[4], i, true)
          if to then go, jump, start, pass, ending, done, over = to, nil, to, 1, nil, {}, false end
        end
      elseif not taken[i] then
        for _, j in ipairs(jumps) do
          local to = bar.dirs[j[1]] and (not j[2] and 1 or find(j[2], i))
          if to then
            taken[i], jump, go, start, ending, over = true, j, to, to, nil, false
            pass = lastPass(to)
            break
          end
        end
      end
    end
    if go == i+1 and bar.close and not jump and lastClosing(i) then over, pass, start = true, 1, i+1 end
    i = go
  end
  return order
end
L.playOrder = playOrder

---------------------------------------------------------------- beats

local function lengthOf(beat)
  local len = 4/beat.value
  len = len*(2-0.5^(beat.dots or 0))
  if beat.tn then len = len*beat.td/beat.tn end
  return len
end

local feels = {["8th"]={0.5, 2/3}, ["16th"]={0.25, 2/3}, ["dotted 8th"]={0.5, 0.75}, ["dotted 16th"]={0.25, 0.75},
  ["scottish 8th"]={0.5, 0.25}, ["scottish 16th"]={0.25, 0.25}}

-- Places the beats of a voice inside the bar: `at` and `len` as written, `on` and `off` as played.
local function place(voice, bar, length)
  local out, at = {}, 0
  local waiting = {}
  for _, beat in ipairs(voice) do
    if beat.grace then waiting[#waiting+1] = beat
    elseif at < length-EPS then
      local len = min(lengthOf(beat), length-at)
      out[#out+1] = {beat=beat, at=at, len=len, on=at, off=at+len, graces=#waiting > 0 and waiting or nil}
      waiting = {}
      at = at+len
    end
  end
  local feel = feels[bar.feel]
  if feel then
    local unit, long = feel[1], feel[2]
    for i = 1, #out-1 do
      local a, b = out[i], out[i+1]
      if abs(a.len-unit) < EPS and abs(b.len-unit) < EPS and abs(a.at/(2*unit)-floor(a.at/(2*unit)+0.5)) < EPS then
        a.off = a.at+2*unit*long
        b.on = a.off
      end
    end
  end
  return out, at
end

---------------------------------------------------------------- the song

-- options: shift, half-steps to move everything but the drums.
function L.build(raw, options)
  local shift = options and options.shift or 0
  local song = {title=raw.title, artist=raw.artist, album=raw.album, format=raw.format, shift=shift, bars={}, tempos={}, sections={}, tracks={}}
  if not song.title or song.title == "" then song.title = nil end

  -- Written bars: how long they are and where they start on paper.
  local paper = 0
  for i, bar in ipairs(raw.bars) do
    bar.length = bar.num*4/bar.den
    if i == 1 and raw.pickup then
      local longest = 0
      for _, t in ipairs(raw.tracks) do
        for _, v in ipairs(t.bars[1] and t.bars[1].voices or {}) do
          local _, stop = place(v, bar, bar.length)
          longest = max(longest, stop)
        end
      end
      if longest > EPS then bar.length = longest end
    end
    bar.paper = paper
    paper = paper+bar.length
  end

  -- Each note's pitch, what a tie holds on to, and which notes are slurred.
  local key = raw.bars[1].key
  for _, t in ipairs(raw.tracks) do
    t.placed = {}
    local last = {}
    for i, bar in ipairs(raw.bars) do
      t.placed[i] = {}
      for v, voice in ipairs(t.bars[i] and t.bars[i].voices or {}) do
        local placed = place(voice, bar, bar.length)
        placed.staff = voice.staff or 1
        t.placed[i][v] = placed
        for _, p in ipairs(placed) do
          local set = {}
          for _, g in ipairs(p.graces or {}) do set[#set+1] = g end
          set[#set+1] = p.beat
          p.beat.chordName = p.beat.chord and ((t.transpose or 0) ~= 0 and p.beat.chord or L.moveChord(p.beat.chord, shift, bar.key))
          for _, beat in ipairs(set) do
            for _, n in ipairs(beat.notes) do
              local lane = n.string or n.pitch or 0
              local before = last[lane]
              if n.tie and before and n.string then n.fret, n.dead = before.fret, before.dead end
              if n.tie and not n.harmonic and before then n.harmonic = before.harmonic end
              n.slur = not n.tie and before and (before.hammer or before.slideOut == "legato") or nil
              n.after = before
              if n.string and not t.drums and t.tuning then
                local open = t.tuning[n.string]+(t.capo or 0)
                n.base = open+n.fret+shift
                n.sound = n.harmonic and (n.harmonic.type == "natural" and open+shift or n.base)+n.harmonic.semis or n.base
              else
                n.base = (n.pitch or 60)+(t.drums and 0 or shift)
                n.sound = n.base
              end
              n.sound = max(0, min(127, n.sound))
              if before then before.next = n end
              last[lane] = n
            end
          end
        end
      end
    end
  end

  -- The tempo on paper, as steps. A gradual change becomes a step every beat.
  local marks = {}
  for _, m in ipairs(raw.tempos) do
    local bar = raw.bars[m.bar]
    if bar then marks[#marks+1] = {at=bar.paper+min(m.pos*bar.num*4/bar.den, bar.length), bpm=m.bpm, linear=m.linear} end
  end
  for _, t in ipairs(raw.tracks) do
    for i, bar in ipairs(raw.bars) do
      for _, placed in ipairs(t.placed[i]) do
        for _, p in ipairs(placed) do
          if p.beat.tempo then marks[#marks+1] = {at=bar.paper+p.at, bpm=p.beat.tempo.bpm, over=p.beat.tempo.over} end
        end
      end
    end
  end
  for i, m in ipairs(marks) do m.order = i end
  table.sort(marks, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.order < b.order end)
  local tempo = {}
  for i, m in ipairs(marks) do
    local after, before = marks[i+1], tempo[#tempo]
    if (m.over or 0) > 0 and before then
      local room = after and after.at-m.at or m.over
      for k = 0, min(m.over, floor(room+EPS))-1 do
        tempo[#tempo+1] = {at=m.at+k, bpm=before.bpm+(m.bpm-before.bpm)*(k+1)/m.over}
      end
    else
      tempo[#tempo+1] = {at=m.at, bpm=m.bpm}
      if m.linear and after and after.at-m.at > 1 then
        local span = after.at-m.at
        for k = 1, math.ceil(span)-1 do tempo[#tempo+1] = {at=m.at+k, bpm=m.bpm+(after.bpm-m.bpm)*k/span} end
      end
    end
  end
  if not tempo[1] or tempo[1].at > EPS then table.insert(tempo, 1, {at=0, bpm=tempo[1] and tempo[1].bpm or 120}) end

  -- Write out the repeats.
  local at, now = 0, nil
  for b, step in ipairs(playOrder(raw.bars)) do
    local bar = raw.bars[step.bar]
    song.bars[b] = {number=step.bar, qn=at, len=bar.length, num=bar.num, den=bar.den, key=bar.key, minor=bar.minor,
      section=bar.section, double=bar.double, feel=bar.feel}
    local first
    for _, t in ipairs(tempo) do
      if t.at <= bar.paper+EPS then first = t.bpm
      elseif t.at < bar.paper+bar.length-EPS then
        if first and first ~= now then song.tempos[#song.tempos+1] = {qn=at, bpm=first} now = first end
        first = nil
        if t.bpm ~= now then song.tempos[#song.tempos+1] = {qn=at+t.at-bar.paper, bpm=t.bpm} now = t.bpm end
      else break end
    end
    if first and first ~= now then song.tempos[#song.tempos+1] = {qn=at, bpm=first} now = first end
    at = at+bar.length
  end
  song.length = at

  -- Named parts: the file's own sections, or text written over a bar, or groups of eight bars.
  local function name(i)
    local bar = song.bars[i]
    if raw.sectioned then return bar.section end
    for _, t in ipairs(raw.tracks) do
      for _, placed in ipairs(t.placed[bar.number]) do
        if placed[1] and placed[1].beat.text then return placed[1].beat.text end
      end
    end
  end
  for _, bar in ipairs(raw.bars) do raw.sectioned = raw.sectioned or bar.section ~= nil end
  local seen = {}
  local function open(i, title)
    title = title:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    if #title > 60 then title = title:sub(1, utf8.offset(title, 0, 57)-1).."..." end
    seen[title] = (seen[title] or 0)+1
    local s = {title=title..(seen[title] > 1 and " ("..seen[title]..")" or ""), first=i, qn=song.bars[i].qn}
    local before = song.sections[#song.sections]
    if before then before.last, before.endQN = i-1, s.qn end
    song.sections[#song.sections+1] = s
  end
  for i = 1, #song.bars do local title = name(i) if title and title:match("%S") then open(i, title) end end
  if #song.sections == 0 or not raw.sectioned and #song.sections < 2 then
    song.sections, seen = {}, {}
    for i = 1, #song.bars, 8 do open(i, #song.bars <= 8 and "Whole song" or "Bars "..i.." to "..min(#song.bars, i+7)) song.sections[#song.sections].auto = true end
  elseif song.sections[1].first > 1 then
    table.insert(song.sections, 1, {title="Start", first=1, qn=0, last=song.sections[1].first-1, endQN=song.sections[1].qn})
  end
  local final = song.sections[#song.sections]
  final.last, final.endQN = #song.bars, song.length

  for i, t in ipairs(raw.tracks) do song.tracks[i] = L.perform(song, raw, t, i) end
  -- The part to practice: the first guitar that plays, or else the first track with frets.
  for _, want in ipairs({"guitar", "bass", "any"}) do
    for i, t in ipairs(song.tracks) do
      if not song.part and t.tuning and #t.notes > 0 and (t.family == want or want == "any") then song.part = i end
    end
  end
  return song
end

---------------------------------------------------------------- what a track plays

local function tempoAt(song, qn)
  local bpm = song.tempos[1].bpm
  for _, t in ipairs(song.tempos) do if t.qn <= qn+EPS then bpm = t.bpm else break end end
  return bpm
end

-- Makes the MIDI of a track. notes: {qn, len, pitch, vel, string, bent, ...}.
-- wheel: pitch wheel moves for the bent notes, {qn, half-steps}.
function L.perform(song, raw, t, index)
  local out = {index=index, name=t.name ~= "" and t.name or L.programs[t.program] or "Track "..index, program=t.program, bank=t.bank or 0,
    channel=max(0, t.channel or 0)%16, port=t.port or 0, volume=t.volume, pan=max(-1, min(1, t.pan or 0)), mute=t.mute,
    drums=t.drums, tuning=t.tuning, capo=t.capo or 0, family=family(t),
    lift=(t.transpose or 0) ~= 0 and -t.transpose-song.shift or 0,   -- from what sounds to what the page shows. It stays as written at any pitch
    notes={}, wheel={}, labels={}, programs={}, bars={}}
  if t.drums then out.channel = 9 elseif out.channel == 9 then out.channel = 0 end
  local second = t.channel2 and t.channel2 >= 0 and t.channel2%16 or out.channel+1
  if second == out.channel or second == 9 then second = (out.channel+1)%16 end
  if second == 9 then second = 10 end
  out.channel2 = second
  if t.tuning then
    out.open = {}
    for s, p in ipairs(t.tuning) do out.open[s] = p+out.capo+song.shift end
  end

  local notes = out.notes
  local held, ringing = {}, {}                            -- the last event on each string, and those left to ring
  local struck = {}                                       -- all events on each string, by time: two voices can share a string
  local program = t.program

  local function strike(n, beat, on, off, more)
    local vel = 15+16*((beat.dyn or 5)-1)
    if n.accent then vel = vel+(n.accent == 2 and 24 or 12) end
    if n.ghost then vel = vel-24 end
    if n.slur then vel = vel-14 end
    local ev = {qn=on, len=off-on, pitch=n.sound, vel=max(8, min(127, vel)), string=n.string, fret=n.fret, palm=n.palm, dead=n.dead}
    for k, v in pairs(more or {}) do ev[k] = v end
    local lane = n.string or n.sound
    local list = struck[lane] or {}
    struck[lane] = list
    local k = #list
    while k > 0 and list[k].qn > on+EPS do k = k-1 end
    local before, after = list[k], list[k+1]
    if before and before.qn > on-EPS and before.pitch == ev.pitch then   -- written in both voices, but it is one note
      before.len, before.vel = max(before.len, ev.len), max(before.vel, ev.vel)
      return before
    end
    if before and before.qn+before.len > on then before.len = max(0.02, on-before.qn) end
    if after then ev.len = min(ev.len, max(0.02, after.qn-on)) end
    table.insert(list, k+1, ev)
    held[lane] = list[#list]
    notes[#notes+1] = ev
    return ev
  end
  local function turn(ev, qn, semis)                      -- a pitch wheel move that belongs to a note
    ev.bent = ev.bent or {}
    ev.bent[#ev.bent+1] = {qn, semis}
  end
  local function points(ev, list, on, len)
    for i, p in ipairs(list) do
      local q = list[i+1]
      turn(ev, on+p[1]*len, p[2])
      if q and q[2] ~= p[2] then
        local many = max(1, min(12, floor((q[1]-p[1])*len*16)))
        for k = 1, many-1 do turn(ev, on+(p[1]+(q[1]-p[1])*k/many)*len, p[2]+(q[2]-p[2])*k/many) end
      end
    end
  end
  local function shake(ev, on, off, depth, rest)
    local speed = 5.5*60/tempoAt(song, on)                -- waves in a beat
    local from = on+min(0.25, (off-on)*0.3)
    for q = from, off-0.03, 1/16 do turn(ev, q, rest+depth*math.sin((q-from)*2*math.pi*speed)) end
  end

  for b, bar in ipairs(song.bars) do
    local voices = t.placed[bar.number]
    out.bars[b] = voices
    for _, p in ipairs(t.programs or {}) do
      if p.bar == bar.number and p.program ~= program then
        program = p.program
        out.programs[#out.programs+1] = {qn=bar.qn+p.pos*bar.len, program=program}
      end
    end
    for v, voice in ipairs(voices) do
      ringing[v] = ringing[v] or {}
      for _, p in ipairs(voice) do
        local beat, on, off = p.beat, bar.qn+p.on, bar.qn+p.off
        if beat.program and beat.program ~= program then
          program = beat.program
          out.programs[#out.programs+1] = {qn=on, program=program}
        end
        if beat.chord then out.labels[#out.labels+1] = {qn=on, text=beat.chordName, chord=true} end
        if beat.text then out.labels[#out.labels+1] = {qn=on, text=beat.text} end

        -- Grace notes borrow their time from before the beat, or from its start.
        if p.graces then
          local each = min(0.125, (off-on)/(2*#p.graces))
          local g = on
          if p.graces[1].grace == "on" then on = on+each*#p.graces else g = on-each*#p.graces end
          for _, grace in ipairs(p.graces) do
            for _, n in ipairs(grace.notes) do strike(n, {dyn=grace.dyn or beat.dyn}, g, g+each) end
            g = g+each
          end
        end

        local ring = false
        for _, n in ipairs(beat.notes) do ring = ring or n.ring end
        if not ring then                                  -- anything left ringing stops here
          for _, ev in ipairs(ringing[v]) do ev.len = min(ev.len, max(on-ev.qn, ev.own)) end
          ringing[v] = {}
        end

        local order = {}
        for i, n in ipairs(beat.notes) do order[i] = n end
        if beat.brush and #order > 1 then
          table.sort(order, function(x, y)
            local a, c = x.string and -x.string or x.sound, y.string and -y.string or y.sound
            if beat.brush == "up" then return a > c end
            return a < c
          end)
        end
        for i, n in ipairs(order) do
          local from = on
          if beat.brush then from = on+min(0.04, (off-on)/(4*#order))*(i-1) end
          local lane = n.string or n.sound
          local before = held[lane]
          local ev
          if n.tie and before and before.qn+before.len >= on-0.05 and before.pitch == n.sound then
            ev = before
            ev.len = max(ev.len, off-ev.qn)
          elseif beat.tremolo and not n.tie then
            local gap = ({0.5, 0.25, 0.125})[beat.tremolo] or 0.125
            local q = from
            repeat ev = strike(n, beat, q, min(off, q+gap)) q = q+gap until q >= off-0.02
          elseif n.trill and n.string and t.tuning then
            local gap, q, up = 4/n.trill.speed, from, false
            repeat
              ev = strike(n, beat, q, min(off, q+gap), up and {pitch=max(0, min(127, out.open[n.string]+n.trill.fret))} or nil)
              if q > from then ev.vel = max(8, ev.vel-14) end
              q, up = q+gap, not up
            until q >= off-0.02
          else
            local stop = off
            if n.dead then stop = min(off, from+0.12)
            elseif n.staccato then stop = from+(off-from)/2
            elseif n.palm then stop = from+(off-from)*0.85 end
            ev = strike(n, beat, from, stop)
          end
          if n.ring and not n.dead then                   -- until its string is played again, two bars at most
            ev.own = off-ev.qn
            ev.len = min(song.length-ev.qn, max(ev.own, 8))
            ringing[v][#ringing[v]+1] = ev
          end

          -- Pitch: bends, slides, the whammy bar and vibrato.
          local rest = ev.bent and ev.bent[#ev.bent][2] or 0
          if n.bend then points(ev, n.bend, from, off-from) rest = n.bend[#n.bend][2] end
          if beat.whammy then points(ev, beat.whammy, from, off-from) rest = beat.whammy[#beat.whammy][2] end
          if n.slideIn then
            for k = 0, 4 do turn(ev, from+k*0.03, (n.slideIn == "below" and -3 or 3)*(1-k/4)) end
          end
          local depth = max(n.vibrato or 0, beat.vibrato or 0)
          if depth > 0 then shake(ev, from, off, depth == 2 and 0.6 or 0.3, rest) end
          if n.slideOut then
            local goal = n.slideOut == "down" and -5 or n.slideOut == "up" and 5
              or n.next and not n.next.dead and n.next.sound-n.sound
            if goal and goal ~= 0 and abs(goal) <= 12 then
              local span = min(0.25, (off-from)/2)
              for k = 0, 6 do turn(ev, off-span+k*span/6.2, rest+(goal-rest)*k/6) end
            end
          end
        end
      end
    end
  end

  -- One pitch wheel serves a whole channel, so bent notes go to the second one.
  table.sort(notes, function(x, y) if x.qn ~= y.qn then return x.qn < y.qn end return x.pitch < y.pitch end)
  local moves = {}
  for i, ev in ipairs(notes) do
    if ev.bent then
      if ev.bent[1][1] > ev.qn+EPS then moves[#moves+1] = {ev.qn, 0, i, 0} end
      for k, m in ipairs(ev.bent) do moves[#moves+1] = {m[1], max(-12, min(12, m[2])), i, k} end
      moves[#moves+1] = {ev.qn+ev.len, 0, i, #ev.bent+1, done=true}
    end
  end
  table.sort(moves, function(x, y)
    if abs(x[1]-y[1]) > EPS then return x[1] < y[1] end
    if x[3] ~= y[3] then return x[3] < y[3] end
    return x[4] < y[4]
  end)
  local owner
  for _, m in ipairs(moves) do
    if m[4] == 0 or notes[m[3]].bent[1][1] == m[1] and m[4] == 1 then owner = m[3] end
    if not (m.done and owner ~= m[3]) then out.wheel[#out.wheel+1] = {qn=m[1], semis=m[2]} end
  end
  return out
end

return L

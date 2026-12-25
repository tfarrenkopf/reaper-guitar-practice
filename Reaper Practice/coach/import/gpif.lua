-- Reads score.gpif, the XML inside Guitar Pro 6, 7 and 8 files.
-- Returns the same plain tables as binary.lua; song.lua describes them.

---------------------------------------------------------------- XML

local entities = {lt="<", gt=">", amp="&", quot='"', apos="'"}
local function clean(s)
  if not s:find("&", 1, true) then return s end
  return (s:gsub("&(#?x?)(%w+);", function(kind, v)
    if kind == "" then return entities[v] end
    local n = tonumber(v, kind == "#x" and 16 or 10)
    return n and n < 0x110000 and utf8.char(n) or nil
  end))
end

-- A node is {tag=, text=, attr={}, children...}.
local function parse(xml)
  local root = {tag="", attr={}, text=""}
  local stack, at = {root}, 1
  while true do
    local open = xml:find("<", at, true)
    if not open then break end
    local top = stack[#stack]
    if open > at and xml:find("%S", at) < open then top.text = top.text..clean(xml:sub(at, open-1)) end
    if xml:sub(open, open+8) == "<![CDATA[" then
      local a = xml:find("]]>", open, true) or error("damaged file")
      top.text = top.text..xml:sub(open+9, a-1)
      at = a+3
    elseif xml:sub(open, open+3) == "<!--" then
      local _, e = xml:find("-->", open, true)
      at = (e or error("damaged file"))+1
    else
      local e = xml:find(">", open, true) or error("damaged file")
      local first = xml:sub(open+1, open+1)
      if first == "/" then
        if #stack > 1 then stack[#stack] = nil end
      elseif first ~= "?" and first ~= "!" then
        local body = xml:sub(open+1, e-1)
        local node = {tag=body:match("^[^%s/]+") or "", attr={}, text=""}
        if body:find("=", 1, true) then
          for k, v in body:gmatch('([%w_:]+)%s*=%s*"([^"]*)"') do node.attr[k] = clean(v) end
        end
        top[#top+1] = node
        if body:sub(-1) ~= "/" then stack[#stack+1] = node end
      end
      at = e+1
    end
  end
  return root
end

local none = {tag="", attr={}, text=""}
local function child(node, ...)
  for _, tag in ipairs({...}) do
    local found = none
    for _, c in ipairs(node) do if c.tag == tag then found = c break end end
    node = found
  end
  return node
end
local function word(node, ...) return (child(node, ...).text:gsub("^%s+", ""):gsub("%s+$", "")) end
local function number(node, ...) return tonumber(word(node, ...)) end
local function list(s) local out = {} for v in s:gmatch("%S+") do out[#out+1] = v end return out end
local function byId(node) local out = {} for _, c in ipairs(node) do if c.attr.id then out[c.attr.id] = c end end return out end
local function properties(node)
  local out = {}
  for _, p in ipairs(child(node, "Properties")) do if p.attr.name then out[p.attr.name] = p end end
  return out
end

---------------------------------------------------------------- the score

local values = {Long=0.25, DoubleWhole=0.5, Whole=1, Half=2, Quarter=4, Eighth=8, ["16th"]=16, ["32nd"]=32, ["64th"]=64,
  ["128th"]=128, ["256th"]=256}
local dynamics = {PPP=1, PP=2, P=3, MP=4, MF=5, F=6, FF=7, FFF=8}
local beatUnits = {0.5, 1, 1.5, 2, 3}                     -- what a tempo counts: eighth, quarter, dotted quarter...
-- Version 6 names a drum by element and variation. These are the drum keys they stand for.
local drums = {[0]={36,36,36}, {38,38,37}, {56,56,56}, {56,56,56}, {56,56,56}, {43,43,43}, {45,45,45}, {47,47,47}, {48,48,48},
  {50,50,50}, {42,46,46}, {44,44,44}, {57,57,57}, {49,49,49}, {55,55,55}, {51,51,53}, {52,52,52}}
-- Version 7 and 8 number the ways to hit a drum. Those above the usual drum map stand for these keys.
local hits = {[91]=38, [92]=46, [93]=51, [94]=51, [95]=55, [96]=52, [97]=49, [98]=57, [99]=56, [100]=56, [101]=56, [102]=56,
  [103]=56, [104]=60, [105]=60, [106]=61, [107]=61, [108]=64, [109]=64, [110]=63, [111]=54, [112]=54, [113]=54, [114]=43,
  [115]=49, [116]=49, [117]=69, [118]=70, [119]=70, [120]=70, [122]=82, [123]=53, [124]=62, [125]=62}

-- Bends and the whammy bar share a layout: a start, one or two middle points and an end.
local function curve(value)
  local from, to = value("OriginValue") or 0, value("DestinationValue") or 0
  local mid, m1, m2 = value("MiddleValue"), value("MiddleOffset1"), value("MiddleOffset2")
  local points = {{0, from/50}}
  local start = value("OriginOffset") or 0
  if start > 0 then points[2] = {start/100, from/50} end
  if mid and (mid ~= 0 or m1 or m2) then
    if not m1 and not m2 then m1 = 50 end
    if m1 then points[#points+1] = {m1/100, mid/50} end
    if m2 and m2 ~= m1 then points[#points+1] = {m2/100, mid/50} end
  end
  local stop = value("DestinationOffset") or 100
  points[#points+1] = {stop/100, to/50}
  if stop < 100 then points[#points+1] = {1, to/50} end
  table.sort(points, function(p, q) return p[1] < q[1] end)
  for _, p in ipairs(points) do if p[2] ~= 0 then return points end end
end

return function(xml, harmonic)
  local root = child(parse(xml), "GPIF")
  if root == none then error("damaged file") end
  local score = child(root, "Score")
  local raw = {bars={}, tracks={}, tempos={}, title=word(score, "Title"), artist=word(score, "Artist"), album=word(score, "Album")}
  raw.format = "Guitar Pro "..(word(root, "GPVersion"):match("^%d+") or "6")
  local master = child(root, "MasterTrack")
  raw.pickup = child(master, "Anacrusis") ~= none
  for _, a in ipairs(child(master, "Automations")) do
    if word(a, "Type") == "Tempo" then
      local v = list(word(a, "Value"))
      local bpm = tonumber(v[1])
      if bpm and bpm > 0 then
        raw.tempos[#raw.tempos+1] = {bar=(number(a, "Bar") or 0)+1, pos=number(a, "Position") or 0,
          bpm=bpm*(beatUnits[tonumber(v[2])] or 1), linear=word(a, "Linear") == "true"}
      end
    end
  end

  -- Tracks, in the order the score lists them.
  local tracks = byId(child(root, "Tracks"))
  for _, id in ipairs(list(word(master, "Tracks"))) do
    local node = tracks[id]
    if node then
      local t = {name=word(node, "Name"), short=word(node, "ShortName"), staves={}, bars={}}
      local gm = child(node, "GeneralMidi")
      local midi = gm ~= none and gm or child(node, "MidiConnection")
      t.port, t.channel, t.channel2 = number(midi, "Port") or 0, number(midi, "PrimaryChannel") or 0, number(midi, "SecondaryChannel")
      t.program = number(gm, "Program") or number(node, "Sounds", "Sound", "MIDI", "Program") or 0
      t.bank = number(node, "Sounds", "Sound", "MIDI", "MSB")
      t.sounds = {}
      for _, s in ipairs(child(node, "Sounds")) do
        t.sounds[word(s, "Path")..";"..word(s, "Name")..";"..word(s, "Role")] = number(s, "MIDI", "Program")
      end
      t.programs = {}
      for _, a in ipairs(child(node, "Automations")) do
        if word(a, "Type") == "Sound" and t.sounds[word(a, "Value")] then
          t.programs[#t.programs+1] = {bar=(number(a, "Bar") or 0)+1, pos=number(a, "Position") or 0, program=t.sounds[word(a, "Value")]}
        end
      end
      local kit = word(node, "InstrumentSet", "Type")
      t.drums = gm.attr.table == "Percussion" or kit == "drumKit" or kit == "percussion"
        or child(node, "Instrument").attr.ref == "drmkt"
      t.mute = word(node, "PlaybackState") == "Mute"
      local strip = list(word(node, "RSE", "ChannelStrip", "Parameters"))
      t.pan, t.volume = (tonumber(strip[12]) or 0.5)*2-1, tonumber(strip[13]) or 0.8
      if t.drums then                                     -- the kit lists what each hit sounds like
        t.kit = {}
        for _, e in ipairs(child(node, "InstrumentSet", "Elements")) do
          for _, a in ipairs(child(e, "Articulations")) do t.kit[#t.kit+1] = number(a, "OutputMidiNumber") or 38 end
        end
      end
      local function strings(from)
        local p = properties(from)
        local s = {capo=p.CapoFret and number(p.CapoFret, "Fret") or 0, chords={}}
        local pitches = p.Tuning and list(word(p.Tuning, "Pitches")) or {}
        if #pitches > 0 then
          s.tuning = {}
          for i = #pitches, 1, -1 do s.tuning[#s.tuning+1] = tonumber(pitches[i]) end
        end
        for _, name in ipairs({"DiagramCollection", "ChordCollection"}) do
          for _, item in ipairs(p[name] and child(p[name], "Items") or none) do
            if item.attr.id then s.chords[item.attr.id] = item.attr.name end
          end
        end
        return s
      end
      for _, staff in ipairs(child(node, "Staves")) do t.staves[#t.staves+1] = strings(staff) end
      if #t.staves == 0 then
        t.staves[1] = strings(node)
        if word(node, "Instrument") == "" and (child(node, "Instrument").attr.ref or ""):match("%-gs$") then
          t.staves[2] = t.staves[1]                        -- a piano on two staves
        end
      end
      local first = t.staves[1]
      for _, s in ipairs(t.staves) do
        s.other = s.tuning and first.tuning and (table.concat(s.tuning, " ") ~= table.concat(first.tuning, " ") or s.capo ~= first.capo)
      end
      -- A part written at another pitch than it sounds, such as a guitar tuned down but read as in E standard.
      t.transpose = not t.drums and number(node, "Transpose", "Chromatic") or 0
      t.tuning, t.capo = not t.drums and t.staves[1].tuning or nil, t.staves[1].capo
      raw.tracks[#raw.tracks+1] = t
    end
  end

  local bars, voices, beats = byId(child(root, "Bars")), byId(child(root, "Voices")), byId(child(root, "Beats"))
  local notes, rhythms = byId(child(root, "Notes")), byId(child(root, "Rhythms"))

  local function readNote(node, t, staff)
    local p = properties(node)
    local function on(name) return p[name] and child(p[name], "Enable") ~= none or nil end
    local n = {dead=on("Muted"), palm=on("PalmMuted"), hammer=on("HopoOrigin"), tapped=on("Tapped")}
    local string, fret = p.String and number(p.String, "String"), p.Fret and number(p.Fret, "Fret")
    if t.drums then
      local hit = number(node, "InstrumentArticulation")
      local element = p.Element and number(p.Element, "Element")
      if element then n.pitch = (drums[element] or drums[1])[(p.Variation and number(p.Variation, "Variation") or 0)+1] or 38
      elseif hit then n.pitch = t.kit[hit+1] or hits[hit] or hit
      else n.pitch = p.Midi and number(p.Midi, "Number") or fret or 38 end
      if n.pitch <= 0 or n.pitch > 127 then n.pitch = 38 end
    elseif string and fret and staff.tuning and staff.tuning[#staff.tuning-string] then
      n.string, n.fret = #staff.tuning-string, fret
      if staff.other then                                  -- only the first staff's strings are kept: this one needs its pitch
        n.pitch = staff.tuning[n.string]+(staff.capo or 0)+fret
        n.string, n.fret = nil, nil
      end
    elseif p.Midi then n.pitch = number(p.Midi, "Number")
    elseif p.Tone then n.pitch = (p.Octave and number(p.Octave, "Number") or 0)*12+(number(p.Tone, "Step") or 0) end
    if not n.fret and not n.pitch then return end
    n.tie = child(node, "Tie").attr.destination == "true" or nil
    n.ring = child(node, "LetRing") ~= none or nil
    n.ghost = word(node, "AntiAccent") ~= "" or nil
    n.vibrato = ({Slight=1, Wide=2})[word(node, "Vibrato")]
    n.finger = ({P="p", I="i", M="m", A="a", C="c"})[word(node, "RightFingering")]
    local accent = number(node, "Accent") or 0
    n.staccato = accent&1 ~= 0 or nil
    n.accent = accent&4 ~= 0 and 2 or accent&8 ~= 0 and 1 or nil
    local slide = p.Slide and number(p.Slide, "Flags") or 0
    n.slideOut = slide&1 ~= 0 and "shift" or slide&2 ~= 0 and "legato" or slide&4 ~= 0 and "down" or slide&8 ~= 0 and "up" or nil
    n.slideIn = slide&16 ~= 0 and "below" or slide&32 ~= 0 and "above" or nil
    local kind = p.HarmonicType and word(p.HarmonicType, "HType"):lower()
    if kind and kind ~= "" and kind ~= "noharmonic" then
      n.harmonic = {type=kind, semis=harmonic(p.HarmonicFret and number(p.HarmonicFret, "HFret") or 12, true)}
    end
    if p.Bended then
      n.bend = curve(function(k) return p["Bend"..k] and number(p["Bend"..k], "Float") end)
    end
    local trill = number(node, "Trill")
    if trill and n.string then
      n.trill = {fret=trill-staff.tuning[n.string]-(staff.capo or 0), speed=32}
      if n.trill.fret < 0 then n.trill = nil end
    end
    return n
  end

  local function readBeat(node, t, staff)
    local rhythm = rhythms[child(node, "Rhythm").attr.ref] or none
    local tuplet = child(rhythm, "PrimaryTuplet").attr
    local b = {value=values[word(rhythm, "NoteValue")] or 4, dots=tonumber(child(rhythm, "AugmentationDot").attr.count) or 0, notes={}}
    local tn, td = tonumber(tuplet.num), tonumber(tuplet.den)
    if tn and td and tn > 0 and td > 0 and tn ~= td then b.tn, b.td = tn, td end
    b.dyn = dynamics[word(node, "Dynamic")]
    b.grace = ({OnBeat="on", BeforeBeat="before"})[word(node, "GraceNotes")]
    b.text = word(node, "FreeText")
    if b.text == "" then b.text = nil end
    local chord = word(node, "Chord")
    if chord ~= "" then b.chord = staff.chords[chord] end
    b.tremolo = ({["1/2"]=1, ["1/4"]=2, ["1/8"]=3})[word(node, "Tremolo")]
    b.brush = ({Up="up", Down="down"})[word(node, "Arpeggio")]
    b.fade = ({FadeIn="in", FadeOut="out", VolumeSwell="swell"})[word(node, "Fadding")]
    local p = properties(node)
    if p.Brush then b.brush = word(p.Brush, "Direction"):lower() end
    if p.PickStroke then b.pick = word(p.PickStroke, "Direction") == "Up" and "U" or "D" end
    b.hit = p.Slapped and "slap" or p.Popped and "pop" or nil
    if p.VibratoWTremBar then b.vibrato = word(p.VibratoWTremBar, "Strength") == "Wide" and 2 or 1 end
    local whammy = child(node, "Whammy")
    if whammy ~= none then
      b.whammy = curve(function(k) return tonumber(whammy.attr[k:sub(1,1):lower()..k:sub(2)]) end)
    elseif p.WhammyBar then
      b.whammy = curve(function(k) return p["WhammyBar"..k] and number(p["WhammyBar"..k], "Float") end)
    end
    for _, id in ipairs(list(word(node, "Notes"))) do
      local n = notes[id] and readNote(notes[id], t, staff)
      if n then
        if n.tapped then b.hit = "tap" end
        b.notes[#b.notes+1] = n
      end
    end
    return b
  end

  for i, node in ipairs(child(root, "MasterBars")) do
    local num, den = word(node, "Time"):match("(%d+)/(%d+)")
    local bar = {num=tonumber(num) or 4, den=tonumber(den) or 4, key=number(node, "Key", "AccidentalCount") or 0,
      minor=word(node, "Key", "Mode") == "Minor", double=child(node, "DoubleBar") ~= none}
    if child(node, "Section") ~= none then
      local letter, title = word(node, "Section", "Letter"), word(node, "Section", "Text")
      bar.section = title ~= "" and letter ~= "" and letter..": "..title or title ~= "" and title or letter
    end
    local rep = child(node, "Repeat").attr
    bar.open = rep.start == "true"
    if rep["end"] == "true" then bar.close = tonumber(rep.count) or 2 end
    for _, e in ipairs(list(word(node, "AlternateEndings"))) do
      if tonumber(e) then bar.endings = (bar.endings or 0)|1<<(tonumber(e)-1) end
    end
    for _, d in ipairs(child(node, "Directions")) do bar.dirs = bar.dirs or {} bar.dirs[word(d)] = true end
    bar.feel = ({Triplet8th="8th", Triplet16th="16th", Dotted8th="dotted 8th", Dotted16th="dotted 16th",
      Scottish8th="scottish 8th", Scottish16th="scottish 16th"})[word(node, "TripletFeel")]
    raw.bars[i] = bar

    local ids, k = list(word(node, "Bars")), 0
    for _, t in ipairs(raw.tracks) do
      local out = {clef="G2", voices={}}
      for s, staff in ipairs(t.staves) do
        k = k+1
        local b = bars[ids[k]]
        if b then
          -- "Play the last bar again", or the last two.
          local mark = word(b, "SimileMark")
          local copy = t.bars[mark == "Simple" and i-1 or mark ~= "" and i-2 or 0]
          if copy then
            for _, v in ipairs(copy.voices) do if (v.staff or 1) == s then out.voices[#out.voices+1] = v end end
          end
          if s == 1 then out.clef, out.ottava = word(b, "Clef"), word(b, "Ottavia") end
          for _, id in ipairs(copy and {} or list(word(b, "Voices"))) do
            if voices[id] then
              local voice = {staff=s}
              for _, beat in ipairs(list(word(voices[id], "Beats"))) do
                if beats[beat] then voice[#voice+1] = readBeat(beats[beat], t, staff) end
              end
              out.voices[#out.voices+1] = voice
            end
          end
        end
      end
      t.bars[i] = out
    end
  end
  return raw
end

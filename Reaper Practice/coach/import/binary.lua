-- Reads the scores of Guitar Pro 3, 4 and 5 (.gp3, .gp4, .gp5): one long run of bytes.
-- Returns the same plain tables as gpif.lua; song.lua describes them.
local unpack = string.unpack

-- These files keep text in the Windows alphabet of whoever wrote them. Western is the best guess.
local high = {[0x80]=0x20AC, [0x85]=0x2026, [0x91]=0x2018, [0x92]=0x2019, [0x93]=0x201C, [0x94]=0x201D, [0x96]=0x2013, [0x97]=0x2014}
local function text(s)
  s = s:gsub("%z.*", "")
  if utf8.len(s) then return s end
  return (s:gsub("[\128-\255]", function(c) return utf8.char(high[c:byte()] or c:byte()) end))
end

local values = {[-2]=1, [-1]=2, [0]=4, 8, 16, 32, 64}
local tuplets = {[3]=2, [5]=4, [6]=4, [7]=4, [9]=8, [10]=8, [11]=8, [12]=8, [13]=8}
local directions = {"Coda", "DoubleCoda", "Segno", "SegnoSegno", "Fine", "DaCapo", "DaCapoAlCoda", "DaCapoAlDoubleCoda",
  "DaCapoAlFine", "DaSegno", "DaSegnoAlCoda", "DaSegnoAlDoubleCoda", "DaSegnoAlFine", "DaSegnoSegno", "DaSegnoSegnoAlCoda",
  "DaSegnoSegnoAlDoubleCoda", "DaSegnoSegnoAlFine", "DaCoda", "DaDoubleCoda"}
local drumKeys = {[27]=42, [28]=60, [29]=59, [30]=49, [31]=40, [32]=40, [33]=37, [34]=38, [83]=53, [84]=53}   -- Guitar Pro's own numbers below the usual drum map

return function(data, harmonic)
  local at = 1
  local function take(format, size)
    if at+size-1 > #data then error("the file ends too early") end
    local v = unpack(format, data, at)
    at = at+size
    return v
  end
  local function u8() return take("B", 1) end
  local function i8() return take("b", 1) end
  local function i16() return take("<i2", 2) end
  local function i32() return take("<i4", 4) end
  local function skip(n) at = at+n end
  local function chars(n)
    if n < 0 or at+n-1 > #data then error("the file ends too early") end
    local s = data:sub(at, at+n-1)
    at = at+n
    return s
  end
  local function fixed(size) local n = u8() return text(chars(size):sub(1, n)) end
  local function long()                                    -- length in both an int, which counts the byte too, and a byte
    local whole, n = i32()-1, u8()
    if whole > 255 and whole&255 == n then n = whole end   -- too long for the byte
    return text(chars(n))
  end
  local function plain() return text(chars(i32())) end                      -- length in an int
  local function short() local n = i32() skip(1) return text(chars(math.max(0, n-1))) end
  local function count(n, most) if n < 0 or n > most then error("damaged file") end return n end

  local a, b = fixed(30):match("v?(%d+)%.(%d+)")
  if not a then error("damaged file") end
  local version = tonumber(a)*100+tonumber(b)
  if version < 300 or version >= 600 then error("Guitar Pro "..a.." files are too old to read") end
  local v4, v5, v51 = version >= 400, version >= 500, version >= 510

  local raw = {format="Guitar Pro "..tonumber(a), bars={}, tracks={}, tempos={}}
  raw.title = long() long() raw.artist = long() raw.album = long()
  long() if v5 then long() end long() long() long()
  for _ = 1, count(i32(), 1000) do long() end
  local feel = not v5 and u8() ~= 0 and "8th" or nil
  if v4 then i32() for _ = 1, 5 do i32() plain() end end
  if v51 then skip(19) end
  if v5 then skip(30) for _ = 1, 10 do short() end short() end
  raw.tempos[1] = {bar=1, pos=0, bpm=i32()}
  if v51 then skip(1) end
  skip(v4 and 5 or 4)
  local channels = {}
  for i = 0, 63 do channels[i] = {program=i32(), volume=u8(), pan=u8()} skip(6) end
  local marks = {}
  if v5 then
    for _, name in ipairs(directions) do
      local bar = i16()
      if bar > 0 then marks[bar] = marks[bar] or {} marks[bar][name] = true end
    end
    skip(4)
  end
  local barCount, trackCount = count(i32(), 5000), count(i32(), 256)

  for n = 1, barCount do
    local old = raw.bars[n-1] or {num=4, den=4, key=0}
    local flags = u8()
    local bar = {num=old.num, den=old.den, key=old.key, minor=old.minor, dirs=marks[n]}
    if flags&1 ~= 0 then bar.num = u8() end
    if flags&2 ~= 0 then bar.den = u8() end
    bar.open = flags&4 ~= 0
    if flags&8 ~= 0 then bar.close = u8()+(v5 and 0 or 1) end
    if flags&16 ~= 0 and not v5 then                      -- "up to ending n": minus the endings already used
      local used, k = 0, n-1
      while k >= 1 do
        if raw.bars[k].close and k ~= n-1 then break end
        used = used|(raw.bars[k].endings or 0)
        if raw.bars[k].open then break end
        k = k-1
      end
      local top, mask = u8(), 0
      for i = 0, 7 do if top > i and used&(1<<i) == 0 then mask = mask|1<<i end end
      bar.endings = mask
    end
    if flags&32 ~= 0 then bar.section = short() skip(4) end
    if flags&64 ~= 0 then bar.key = i8() bar.minor = u8() == 1 end
    if v5 and flags&3 ~= 0 then skip(4) end
    if v5 then
      bar.endings = u8()
      bar.feel = ({"8th", "16th"})[u8()]
      skip(1)
    else bar.feel = feel end
    if bar.endings == 0 then bar.endings = nil end
    bar.double = flags&128 ~= 0
    raw.bars[n] = bar
  end

  for n = 1, trackCount do
    local flags = u8()
    local t = {name=fixed(40), drums=flags&1 ~= 0, mute=flags&32 ~= 0, tuning={}, bars={}}
    local strings = count(i32(), 7)
    for i = 1, 7 do local p = i32() if i <= strings then t.tuning[i] = p end end
    local port, main, second = i32()-1, i32()-1, i32()-1
    skip(4)
    local c = channels[port*16+main] or channels[0]
    t.port, t.channel, t.channel2 = port, main, second
    t.program, t.volume, t.pan = math.max(0, math.min(127, c.program)), math.min(16, c.volume)/16, math.min(16, c.pan)/8-1
    if main == 9 then t.drums = true end
    t.capo = i32()
    skip(4)                                               -- the track's color
    if v5 then
      skip(3) t.bank = u8() skip(1)
      t.clef = i32() == 12 and "F4" or nil
      skip(8+12+16)
      if v51 then skip(4) short() short() end
    end
    if t.drums then t.tuning = nil
    elseif (t.tuning[strings] or 60) < 35 then t.clef = "F4" end
    raw.tracks[n] = t
  end

  local function bend()
    skip(5)
    local points = {}
    for i = 1, count(i32(), 240) do points[i] = {i32()/60, i32()/50} skip(1) end
    return #points > 0 and points or nil
  end
  local function chord()
    local name
    if v5 then skip(17) name = fixed(21) skip(4+4+28+1+5+26)
    elseif u8() ~= 0 then
      if v4 then skip(16) name = fixed(21) skip(4+4+28+1+5+26)
      else skip(25) name = fixed(34) skip(4+24+36) end
    else
      name = short()
      if i32() > 0 then skip(4*(version >= 406 and 7 or 6)) end
    end
    return name ~= "" and name or nil
  end
  local function grace(t, note, beat)
    local fret = i8()
    local g = {string=note.string, fret=fret, dead=fret < 0}
    local dyn, move = i8(), i8()
    skip(1)
    if move == 1 then g.slideOut = "legato" elseif move == 3 then g.hammer = true end
    local kind = "before"
    if v5 then
      local f = u8()
      g.dead = g.dead or f&1 ~= 0
      if f&2 ~= 0 then kind = "on" end
    end
    beat.graces = beat.graces or {value=32, dots=0, grace=kind, dyn=dyn > 0 and dyn or nil, notes={}}
    beat.graces.notes[#beat.graces.notes+1] = g
  end
  local function noteEffects(t, note, beat)
    local f = u8()
    local g = v4 and u8() or 0
    if f&1 ~= 0 then note.bend = bend() end
    if f&16 ~= 0 then grace(t, note, beat) end
    if g&4 ~= 0 then beat.tremolo = u8() end
    if g&8 ~= 0 then
      local s = i8()
      if v5 then
        note.slideOut = s&1 ~= 0 and "shift" or s&2 ~= 0 and "legato" or s&4 ~= 0 and "down" or s&8 ~= 0 and "up" or nil
        note.slideIn = s&16 ~= 0 and "below" or s&32 ~= 0 and "above" or nil
      else
        note.slideOut = ({"shift", "legato", "down", "up"})[s]
        note.slideIn = s == -1 and "below" or s == -2 and "above" or nil
      end
    elseif not v4 and f&4 ~= 0 then note.slideOut = "shift" end
    if g&16 ~= 0 then
      local kind = u8()
      if kind == 1 then note.harmonic = {type="natural", semis=harmonic(note.fret)}
      elseif v5 and kind == 2 then
        local tone, sign, octave = u8(), i8(), u8()
        local base = (note.fret+(t.tuning and t.tuning[note.string] or 0))%12
        local goal = tone+sign+octave*12
        if goal < base then goal = goal+12 end
        note.harmonic = {type="artificial", semis=harmonic(goal-base)}
      elseif v5 and kind == 3 then note.harmonic = {type="tap", semis=harmonic(u8())}
      elseif kind == 15 or kind == 17 or kind == 22 then
        note.harmonic = {type="artificial", semis=harmonic(kind == 15 and 5 or kind == 17 and 7 or 12)}
      else note.harmonic = {type=kind == 3 and "tap" or kind == 4 and "pinch" or "semi", semis=12} end
    end
    if g&32 ~= 0 then note.trill = {fret=u8(), speed=({16, 32, 64})[u8()] or 32} end
    note.ring = f&8 ~= 0 or nil
    note.hammer = f&2 ~= 0 or nil
    note.vibrato = g&64 ~= 0 and 1 or nil
    note.palm = g&2 ~= 0 or nil
    note.staccato = g&1 ~= 0 or nil
  end
  local function readNote(t, string, beat)
    local note = {string=string}
    local f = u8()
    note.accent = f&2 ~= 0 and 2 or f&64 ~= 0 and 1 or nil
    note.ghost = f&4 ~= 0 or nil
    local kind = f&32 ~= 0 and u8()
    if kind == 3 then note.dead = true elseif kind == 2 then note.tie = true end
    if f&1 ~= 0 and not v5 then skip(2) end
    if f&16 ~= 0 then beat.dyn = math.max(1, math.min(8, i8())) end
    if f&32 ~= 0 then
      note.fret = i8()
      if t.drums then note.pitch = drumKeys[note.fret] or note.fret
      elseif note.fret < 0 then note.fret, note.dead = 0, true end
    end
    if f&128 ~= 0 then skip(2) end
    if v5 then if f&1 ~= 0 then skip(8) end skip(1) end
    local shown = note.fret
    note.fret = note.fret or 0
    if f&8 ~= 0 then noteEffects(t, note, beat) end
    if shown then beat.notes[#beat.notes+1] = note end
  end
  local function readBeat(t)
    local beat = {dots=0, notes={}}
    local f = u8()
    if f&1 ~= 0 then beat.dots = 1 end
    if f&64 ~= 0 then beat.empty = u8()&2 == 0 end
    beat.value = values[i8()] or 4
    if f&32 ~= 0 then
      local n = i32()
      if tuplets[n] then beat.tn, beat.td = n, tuplets[n] end
    end
    if f&2 ~= 0 then beat.chord = chord() end
    if f&4 ~= 0 then beat.text = long() end
    local all
    if f&8 ~= 0 then
      local e = u8()
      local g = v4 and u8() or 0
      if not v4 and e&1 ~= 0 or e&2 ~= 0 then beat.vibrato = 1 end
      if e&16 ~= 0 then beat.fade = "in" end
      if e&32 ~= 0 then beat.hit = ({"tap", "slap", "pop"})[i8()] if not v4 then skip(4) end end
      if g&4 ~= 0 then beat.whammy = bend() end
      if e&64 ~= 0 then
        local one, two = u8(), u8()
        local up, down = v5 and one or two, v5 and two or one
        beat.brush = up > 0 and "up" or down > 0 and "down" or nil
      end
      if g&2 ~= 0 then beat.pick = ({"U", "D"})[i8()] end
      if not v4 then all = e&4 ~= 0 and "natural" or e&8 ~= 0 and "artificial" end
    end
    if f&16 ~= 0 then
      local program = i8()
      if program >= 0 then beat.program = program end
      if v5 then skip(16) end
      local changes = {}
      for i = 1, 6 do changes[i] = i8() end
      if v5 then short() end
      local tempo = i32()
      for i = 1, 6 do if changes[i] >= 0 then skip(1) end end
      if tempo >= 0 then
        if tempo > 0 then beat.tempo = {bpm=tempo, over=i8()} else skip(1) end
        if v51 then skip(1) end
      end
      if v4 then skip(1) end
      if v5 then skip(1) end
      if v51 then short() short() end
    end
    local strings = u8()
    for i = 6, 0, -1 do
      if strings&(1<<i) ~= 0 and (t.drums or 7-i <= #t.tuning) then
        readNote(t, 7-i, beat)
        local n = beat.notes[#beat.notes]
        if all and n then n.harmonic = {type=all, semis=all == "natural" and harmonic(n.fret) or 12} end
      end
    end
    if v5 then
      local g = i16()
      if g&0x800 ~= 0 then skip(1) end
    end
    return beat
  end

  for n = 1, barCount do
    for _, t in ipairs(raw.tracks) do
      local bar = {clef=t.clef or "G2", voices={}}
      if v5 then skip(1) end
      for v = 1, v5 and 2 or 1 do
        local voice, heard = {}, false
        for _ = 1, count(i32(), 1000) do
          local beat = readBeat(t)
          if beat.graces then voice[#voice+1] = beat.graces beat.graces = nil end
          voice[#voice+1] = beat
          heard = heard or not beat.empty
        end
        if v == 1 or heard then bar.voices[#bar.voices+1] = voice end
      end
      t.bars[n] = bar
    end
  end
  return raw
end

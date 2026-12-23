-- Engraving rules: turns the events of a bar into written notes, rests, beams and ties.
-- Time inside a bar is counted in sixteenths. Heights are staff positions:
-- 0 is the bottom line, 4 the middle line, 8 the top line. The clef is the
-- guitar's treble clef, which sounds an octave lower than written.
local S = {}

local letters = {[0]={0,0}, [1]={1,-1}, [2]={1,0}, [3]={2,-1}, [5]={3,0}, [6]={4,-1}, [7]={4,0}, [8]={5,-1}, [10]={6,-1}}
local keyFlats = {[2]=true, [5]=true, [6]=true}         -- C minor: E, A and B are flat
S.keySignature = {4, 7, 3}                              -- where those flats are written: B, E, A

-- Staff position and alteration of a sounding pitch.
function S.place(pitch)
  local l = assert(letters[pitch%12], "no C minor spelling for pitch "..pitch)
  return (pitch//12)*7+l[1]-(4*7+2), l[2], l[1]          -- MIDI 52, the E below middle C, is position 0
end

local values = {[24]={1,1}, [16]={1,0}, [12]={2,1}, [8]={2,0}, [6]={4,1}, [4]={4,0}, [3]={8,1}, [2]={8,0}, [1]={16,0}}

-- Where the beats of a bar fall. Eighth-note bars of three go in threes; 7/8 takes
-- the first grouping that no note rings across.
local function groupsOf(length, spans, num, den)
  if den and not (num == 7 and den == 8) then
    local unit = den == 8 and num%3 == 0 and 6 or 4
    local out = {}
    for p = 0, length-1, unit do out[#out+1] = p end
    out[#out+1] = length
    return out
  end
  if length == 16 then return {0, 4, 8, 12, 16} end
  for _, g in ipairs({{0,6,10,14}, {0,4,8,14}, {0,4,10,14}}) do
    local ok = true
    for _, s in ipairs(spans) do
      for i = 2, #g-1 do if s.a < g[i] and s.b > g[i] then ok = false end end
    end
    if ok then return g end
  end
  return {0,6,10,14}
end

-- Can this span be written as one note without hiding the beat?
local function clear(a, b, length, groups)
  if not values[b-a] then return false end
  if length == 16 then
    if a == 0 then return true end
    if a < 8 and b > 8 then return a == 4 and b == 12 end       -- only a half note on beat 2 may cover beat 3
    if a%2 == 1 and a//4 ~= (b-1)//4 then return false end      -- off a sixteenth: show the next beat
    if b%2 == 1 and a//4 ~= (b-1)//4 then return false end
    return true
  end
  local starts, ends = false, false
  for i = 1, #groups-1 do
    if a >= groups[i] and b <= groups[i+1] then return true end
    starts, ends = starts or a == groups[i], ends or b == groups[i+1]
  end
  return starts and ends
end

-- The strongest beat inside a span, where a long note is split and tied.
local function strongest(a, b, length, groups)
  if length == 16 then
    for _, unit in ipairs({8, 4, 2, 1}) do
      local p = (a//unit+1)*unit
      if p < b then return p end
    end
  end
  for i = 2, #groups-1 do if groups[i] > a and groups[i] < b then return groups[i] end end
  return (a//2+1)*2 < b and (a//2+1)*2 or a+1
end

local function splitNote(a, b, length, groups, out)
  if clear(a, b, length, groups) then out[#out+1] = {a=a, b=b} return out end
  local p = strongest(a, b, length, groups)
  splitNote(a, p, length, groups, out)
  return splitNote(p, b, length, groups, out)
end

-- Rests always sit on their own beat and are never dotted.
local function splitRest(a, b, length, groups, out)
  if a == 0 and b == length then out[#out+1] = {a=a, b=b, whole=true} return out end
  while a < b do
    local stop = b
    if length ~= 16 then for i = 2, #groups do if groups[i] > a then stop = math.min(b, groups[i]) break end end end
    local from = 0
    if length ~= 16 then for i = 1, #groups do if groups[i] <= a then from = groups[i] end end end
    local n = 8
    while (a-from)%n ~= 0 or a+n > stop do n = n//2 end
    out[#out+1] = {a=a, b=a+n}
    a = a+n
  end
  return out
end

-- Engraves one bar of a section. Events that `show` rejects become rhythm slashes.
function S.bar(sec, bar, show)
  local at, length = sec.barAt[bar], math.floor(sec.barLen[bar]*4+0.5)
  local spans = {}
  for _, ev in ipairs(sec.events) do
    if ev.bar == bar then
      local a = math.floor((ev.qn-at)*4+0.5)
      local b = math.floor((ev.qn+ev.len-at)*4+0.5)
      assert(b <= length, "a note rings over the barline")
      spans[#spans+1] = {a=a, b=b, ev=ev}
    end
  end
  return S.engrave(spans, length, {show=show})
end

-- Engraves a list of spans {a, b, ev}, in order and not overlapping. Options:
-- show(ev), place(note) giving position, alteration and letter, key(letter) giving
-- the alteration in the key signature, and num and den for bars other than 4/4 and 7/8.
-- An event marked incoming or outgoing is tied over the barline.
function S.engrave(spans, length, o)
  local items = {}
  local groups = groupsOf(length, spans, o.num, o.den)
  local now = 0
  local function rests(upto)
    if upto > now then
      for _, p in ipairs(splitRest(now, upto, length, groups, {})) do
        local v = p.whole and {1,0} or values[p.b-p.a]
        items[#items+1] = {rest=true, a=p.a, b=p.b, value=v[1], dots=0, whole=p.whole}
      end
    end
  end
  for _, s in ipairs(spans) do
    rests(s.a)
    local parts = splitNote(s.a, s.b, length, groups, {})
    for i, p in ipairs(parts) do
      local v = values[p.b-p.a]
      items[#items+1] = {ev=s.ev, a=p.a, b=p.b, value=v[1], dots=v[2], first=i == 1, tied=i < #parts}
    end
    now = s.b
  end
  rests(length)
  return S.finish(items, groups, length, o)
end

-- The second half of engraving, once every written note and rest is known: accidentals, beams
-- and stems. items are {a, b, value, dots, ev, first, tied} or {a, b, value, rest}, in order.
-- o.stem gives all stems one direction, for bars with two voices.
function S.finish(items, groups, length, o)
  local show = o.show or function() return true end
  local place = o.place or function(n, lift) return S.place(n[3]+lift) end
  local keyOf = o.key or function(letter) return keyFlats[letter] and -1 or 0 end

  -- Pitches, and the accidentals the key signature does not already cover.
  local state = {}
  for _, it in ipairs(items) do
    if not it.rest and not show(it.ev) then
      it.slash, it.heads = true, {{pos=4}}
    elseif not it.rest then
      it.heads = {}
      local lift = it.ev.tech == "bend" and 2 or 0
      for _, n in ipairs(it.ev.notes) do
        local pos, alter, letter = place(n, lift)
        it.heads[#it.heads+1] = {pos=pos, alter=alter, letter=letter, string=n[1], fret=n[2], source=n.source, held=n.held}
      end
      table.sort(it.heads, function(p, q) return p.pos < q.pos end)
      if lift > 0 and it.first then
        it.grace = S.place(it.ev.notes[1][3])            -- the fretted note, before the bend
      end
      for _, h in ipairs(it.heads) do
        local current = state[h.pos]
        if current == nil then current = keyOf(h.letter) end
        if not it.ev.incoming and not h.held then
          if h.alter ~= current and it.first then
            h.accidental = ({[-2]="doubleflat", [-1]="flat", [0]="natural", [1]="sharp", [2]="doublesharp"})[h.alter]
          end
          state[h.pos] = h.alter
        end
      end
    end
  end

  -- Beams join the eighths and sixteenths of one beat. Four plain eighths share
  -- a beam across half a bar, never across the middle of the bar.
  local beams, i = {}, 1
  local function short(it) return it and not it.rest and it.value >= 8 end
  local function groupIndex(p)
    for g = 1, #groups-1 do if p >= groups[g] and p < groups[g+1] then return g end end
  end
  local function plainHalf(from)
    local n = 0
    for _, it in ipairs(items) do
      if it.a >= from and it.a < from+8 then
        if it.rest or it.value ~= 8 or it.dots > 0 then return false end
        n = n+1
      end
    end
    return n == 4
  end
  while i <= #items do
    local it = items[i]
    if short(it) then
      local stop
      if length == 16 and plainHalf(it.a//8*8) then stop = (it.a//8+1)*8
      else stop = groups[groupIndex(it.a)+1] end
      local set = {it}
      while short(items[i+1]) and items[i+1].a < stop do i = i+1 set[#set+1] = items[i] end
      if #set > 1 then
        beams[#beams+1] = set
        for _, v in ipairs(set) do v.beam = set end
      end
    end
    i = i+1
  end

  -- Stems: the note furthest from the middle line decides, ties go down.
  local function direction(low, high) return 4-low > high-4 and "up" or "down" end
  local function tip(it, dir)
    local reach = it.value >= 64 and 10 or it.value >= 32 and 8.5 or 7   -- a stem is three and a half spaces
    local low, high = it.heads[1].pos, it.heads[#it.heads].pos
    if dir == "up" then return math.max(high+reach, 4) end
    return math.min(low-reach, 4)
  end
  for _, it in ipairs(items) do
    if not it.rest and not it.beam then
      it.stem = o.stem or direction(it.heads[1].pos, it.heads[#it.heads].pos)
      if it.value > 1 then it.tip = tip(it, it.stem) end
    end
  end
  for _, set in ipairs(beams) do
    local low, high = 99, -99
    for _, it in ipairs(set) do
      low = math.min(low, it.heads[1].pos)
      high = math.max(high, it.heads[#it.heads].pos)
    end
    local dir = o.stem or direction(low, high)
    local first, last = set[1], set[#set]
    local y1, y2 = tip(first, dir), tip(last, dir)
    local slope = math.max(-2, math.min(2, y2-y1))/(last.a-first.a)
    for n = 2, #set-1 do                                -- a peak in the middle flattens the beam
      local t = tip(set[n], dir)
      if dir == "up" and t > math.max(y1, y2) or dir == "down" and t < math.min(y1, y2) then slope = 0 end
    end
    local base
    for _, it in ipairs(set) do
      local need = tip(it, dir)-slope*(it.a-first.a)
      if not base then base = need elseif dir == "up" then base = math.max(base, need) else base = math.min(base, need) end
    end
    for _, it in ipairs(set) do it.stem, it.tip = dir, base+slope*(it.a-first.a) end
    set.stem = dir
  end

  -- In a chord with neighbouring notes, one head moves to the other side of the stem.
  for _, it in ipairs(items) do
    if not it.rest then
      local h = it.heads
      local from, to, step = 2, #h, 1
      if it.stem == "down" then from, to, step = #h-1, 1, -1 end
      for n = from, to, step do
        local other = h[n-step]
        if math.abs(h[n].pos-other.pos) == 1 and not other.moved then h[n].moved = true end
      end
      -- Accidentals stack leftwards, from the top note down.
      local column = {}
      for n = #h, 1, -1 do
        if h[n].accidental then
          local c = 1
          while column[c] and column[c]-h[n].pos < 6 do c = c+1 end
          column[c], h[n].column = h[n].pos, c
        end
      end
    end
  end
  return {items=items, beams=beams, length=length, groups=groups}
end

-- Engraves a whole section and finds how far it reaches above and below the staff.
function S.section(sec, show)
  local score = {bars={}, high=9, low=-1}
  for b = 1, #sec.bars do
    local bar = S.bar(sec, b, show)
    for _, it in ipairs(bar.items) do
      if not it.rest then
        score.high = math.max(score.high, it.heads[#it.heads].pos+1, it.tip or 0)
        score.low = math.min(score.low, it.heads[1].pos-1, it.tip or 0)
      end
    end
    score.bars[b] = bar
  end
  return score
end

return S

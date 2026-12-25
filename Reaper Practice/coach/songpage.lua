-- Sheet music for imported songs: staff and tab for one track, in any key, meter and tuning.
-- Guitar Pro says how each beat is written, so the rhythm is taken as it stands. score.lua
-- adds accidentals, beams and stems, and ink.lua draws them.
return function(here, S)
local I = dofile(here.."ink.lua")(here)
local P = {load=I.load}
local INK, NOW, SOFT = I.INK, I.NOW, I.SOFT
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local color, glyph, curve, thick, widthOf = I.color, I.glyph, I.curve, I.thick, I.width
local paper = {250,249,245}
local sp                                                  -- one staff space, in pixels

---------------------------------------------------------------- keys and spelling

local natural = {[0]=0, 2, 4, 5, 7, 9, 11}                -- pitches of the letters C to B
local flatOrder, sharpOrder = {6,2,5,1,4,0,3}, {3,0,4,1,5,2,6}
local flatPlaces, sharpPlaces = {4,7,3,6,2,5,1}, {8,5,9,6,3,7,4}

-- The key after moving the music by some half-steps, as sharps (above 0) or flats (below 0).
function P.moveKey(key, shift)
  if shift%12 == 0 then return key end
  local k = (key+7*shift)%12
  return k > 5 and k-12 or k                              -- six flats rather than six sharps, for a flat tuning
end

-- Gives every pitch class a letter and an alteration. Notes outside the key are spelled the way
-- they are usually heard: a raised fourth, a raised seventh in minor, a lowered third, and so on.
local function speller(key, minor)
  local keyed = {}
  for i = 1, abs(key) do keyed[(key < 0 and flatOrder or sharpOrder)[i]] = key < 0 and -1 or 1 end
  local table12 = {}
  for letter = 0, 6 do table12[(natural[letter]+(keyed[letter] or 0))%12] = {letter, keyed[letter] or 0} end
  local tonic = (7*key+(minor and 9 or 0))%12
  local raise = minor and {[4]=true, [6]=key >= 0, [9]=true, [11]=true} or {[1]=key >= 0, [6]=true, [8]=key > 0}
  for step = 0, 11 do
    local pc = (tonic+step)%12
    if not table12[pc] then
      local from = table12[(pc+(raise[step] and -1 or 1))%12]
      local alter = from[2]+(raise[step] and 1 or -1)
      table12[pc] = {from[1], alter, true}
    end
  end
  return table12, keyed
end
P.speller = speller

---------------------------------------------------------------- from beats to written notes

local function snap(v) local n = floor(v+0.5) return abs(v-n) < 1e-3 and n or v end

local function groupsOf(bar)                              -- where beams break, in sixteenths
  local length = snap(bar.len*4)
  local out, at = {0}, 0
  local unit = 4
  if bar.den == 8 and bar.num%3 == 0 then unit = 6 elseif bar.den == 16 and bar.num%3 == 0 then unit = 3 end
  if bar.den == 8 and bar.num%2 == 1 and unit == 4 then at = 6 out[2] = min(6, length) end   -- 5/8 and 7/8 start with three
  while at+unit < length do at = at+unit out[#out+1] = at end
  if out[#out] < length then out[#out+1] = length end
  return out, length
end

local restValues = {{16,1}, {8,2}, {4,4}, {2,8}, {1,16}, {0.5,32}, {0.25,64}}
local function fill(items, at, length)                    -- rests for a bar the file leaves short
  while length-at > 0.24 do
    for _, r in ipairs(restValues) do
      if r[1] <= length-at+1e-6 and (at%r[1] < 1e-6 or r[1] <= 0.25) then
        items[#items+1] = {rest=true, a=at, b=at+r[1], value=r[2], dots=0}
        at = at+r[1]
        break
      end
    end
  end
end

local function tuplets(items)
  local out, set = {}, nil
  for _, it in ipairs(items) do
    if it.tn then
      if not set or set.n ~= it.tn or set.d ~= it.td then set = {n=it.tn, d=it.td, sum=0, top=0} out[#out+1] = set end
      set[#set+1] = it
      set.sum, set.top = set.sum+it.b-it.a, max(set.top, 16/it.value)
      if set.sum >= set.d*set.top-0.01 or abs(it.b/4-floor(it.b/4+0.5)) < 1e-3 then set = nil end
    else set = nil end
  end
  return out
end

-- Right-hand letters (p i m a) stand over a note, or under it in the lower of two voices.
local function fingers(it)
  local count = 0
  for _, n in ipairs(it.beat and it.beat.notes or {}) do if n.finger then count = count+1 end end
  return count
end
local function below(it, two) return two and it.stem == "down" end

local function engrave(song, t, b, show)
  local bar = song.bars[b]
  local lift = t.lift or 0
  local key = P.moveKey(bar.key, song.shift+lift)
  local spell, keyed = speller(key, bar.minor)
  local low = t.clef == "F" and 18 or 30                  -- the bottom line. Both clefs sound an octave below what is written
  local groups, length = groupsOf(bar)
  local function place(n)
    local s = spell[n[3]%12]
    return (n[3]-s[2])//12*7+s[1]-low, s[2], s[1]
  end
  local voices = {}
  for _, placed in ipairs(t.bars[b]) do
    local heard = false
    for _, p in ipairs(placed) do heard = heard or #p.beat.notes > 0 end
    if heard and (placed.staff or 1) == 1 and #voices < 2 then voices[#voices+1] = placed end
  end
  local out = {voices={}, length=length, bar=bar, key=key, keyed=keyed, place=place}
  if #voices == 0 then
    out.voices[1] = {items={{rest=true, whole=true, a=0, b=length, value=1, dots=0}}, beams={}, tuplets={}}
  end
  for v, placed in ipairs(voices) do
    local items = {}
    local last = 0
    for _, p in ipairs(placed) do
      local beat = p.beat
      local it = {a=snap(p.at*4), b=snap((p.at+p.len)*4), value=beat.value, dots=beat.dots or 0, tn=beat.tn, td=beat.td,
        first=true, on=p.on, off=p.off, beat=beat, graces=p.graces}
      if #beat.notes == 0 then
        it.rest = true
        if #placed == 1 then it.whole, it.value, it.dots, it.tn = true, 1, 0, nil end
      else
        it.ev = {notes={}}
        for i, n in ipairs(beat.notes) do
          local shown = n.harmonic and n.harmonic.type == "natural" and n.sound or n.base
          it.ev.notes[i] = {n.string, n.fret, shown+lift, source=n, held=n.tie}
        end
      end
      items[#items+1] = it
      last = it.b
    end
    fill(items, last, length)
    local bars = S.finish(items, groups, length, {place=place, key=function(l) return keyed[l] or 0 end,
      show=function() return show end, stem=#voices == 2 and (v == 1 and "up" or "down") or nil})
    for _, it in ipairs(items) do
      for _, h in ipairs(it.heads or {}) do
        if h.source then h.shape = h.source.dead and "x" or h.source.harmonic and "diamond" or nil end
      end
    end
    bars.tuplets = tuplets(items)
    out.voices[v] = bars
  end

  -- Room for each moment of the bar: longer notes get more, but not in proportion.
  local moments, seen = {}, {}
  for _, voice in ipairs(out.voices) do
    for _, it in ipairs(voice.items) do
      local extra = 0
      for _, h in ipairs(it.heads or {}) do extra = max(extra, (h.column or 0)*1.1) end
      if it.graces then for _ = 1, #it.graces do extra = extra+1.7 end extra = extra+0.4 end
      if it.beat and it.ev and it.beat.brush then extra = extra+0.5 end
      for _, h in ipairs(it.heads or {}) do if h.source and h.source.slideIn then extra = max(extra, 1.2) end end
      local m = seen[it.a]
      if not m then m = {a=it.a, extra=0} seen[it.a] = m moments[#moments+1] = m end
      m.extra = max(m.extra, extra)
    end
  end
  table.sort(moments, function(p, q) return p.a < q.a end)
  local x = 1.2
  for i, m in ipairs(moments) do
    local stop = moments[i+1] and moments[i+1].a or length
    x = x+m.extra
    m.x = x
    x = x+max(2.1, 4.4*((stop-m.a)/4)^0.55)
  end
  out.moments, out.width = moments, x+0.4
  out.high, out.low = 9, -1
  local over = #voices > 0 and out.voices[1].tuplets and #out.voices[1].tuplets > 0 and 2.5 or 0
  for _, voice in ipairs(out.voices) do
    for _, it in ipairs(voice.items) do
      if it.heads then
        out.high = max(out.high, it.heads[#it.heads].pos+1, it.tip or 0)
        out.low = min(out.low, it.heads[1].pos-1, it.tip or 0)
        local count = fingers(it)                         -- letters over the stems, or under those that point down
        if count > 0 and below(it, #out.voices == 2) then out.low = min(out.low, (it.tip or it.heads[1].pos)-1-2.4*count)
        elseif count > 0 then out.high = max(out.high, (it.stem == "up" and it.tip or it.heads[#it.heads].pos)+1+2.4*count+over) end
      end
    end
  end
  return out
end

-- Engraves a track once for each way of showing it. Bars that repeat are engraved once.
local function view(song, t, show)
  t.views = t.views or {}
  if t.views[show] then return t.views[show] end
  if not t.clef then
    local first
    for _, voices in ipairs(t.bars) do first = first or voices.clef end
    t.clef = (first == "F4" or t.family == "bass" or (t.open[#t.open] or 60) < 30) and "F" or "G"
  end
  local v = {bars={}, high=9, low=-1}
  local known = {}
  for b, bar in ipairs(song.bars) do
    known[bar.number] = known[bar.number] or engrave(song, t, b, show)
    v.bars[b] = known[bar.number]
    v.high, v.low = max(v.high, v.bars[b].high), min(v.low, v.bars[b].low)
  end
  for _, eng in pairs(known) do                           -- rows that this track never uses take no room
    for _, voice in ipairs(eng.voices) do
      for _, it in ipairs(voice.items) do
        for _, n in ipairs(it.beat and it.beat.notes or {}) do
          v.marks, v.bends = v.marks or n.palm or n.ring, v.bends or n.bend
        end
        v.chords = v.chords or it.beat and it.beat.chord
        for _, h in ipairs(it.heads or {}) do
          if h.source and h.pos > 6 and (h.source.accent or h.source.trill or it.beat.pick) then v.high = max(v.high, h.pos+4) end
        end
      end
    end
  end
  v.high, v.low = min(v.high, 22), max(v.low, -14)
  t.views[show] = v
  return v
end

---------------------------------------------------------------- drawing

local function round(v) return floor(v+0.5) end
local function setFont(size, style) gfx.setfont(1, "Arial", max(8, round(size*sp)), style or 0) end
local function words(s, x, y, c, size, style, align)      -- y is the middle of the text
  setFont(size, style)
  color(c)
  local w, h = gfx.measurestr(s)
  if align == "center" then x = x-w/2 elseif align == "right" then x = x-w end
  gfx.x, gfx.y = x, y-h/2
  gfx.drawstr(s)
  return w
end
local BOLD, ITALIC = 98, 105
local function white(x, y, w, h) gfx.set(paper[1]/255, paper[2]/255, paper[3]/255, 1) gfx.rect(x, y, w, h, 1) end
local function wave(x1, x2, y, c)
  color(c)
  for pass = 0, 1 do
    local px, py
    for x = x1, x2, 2 do
      local h = y+math.sin((x-x1)/sp*4.5)*0.26*sp+pass
      if px then gfx.line(px, py, x, h, 1) end
      px, py = x, h
    end
  end
end
local function heavy(x1, y1, x2, y2) gfx.line(x1, y1, x2, y2, 1) gfx.line(x1, y1+1, x2, y2+1, 1) end

-- Heights inside a line of music, in staff spaces from its top edge.
local GAP = 1.25                                          -- between tab strings
local function heights(v, strings)
  local m = {title=1.0, names=2.9}
  m.staff = (v.chords and 5.0 or 3.2)+(v.high-8)/2
  m.marks = m.staff+4-v.low/2+(v.marks and 1.0 or 0)      -- P.M. and let ring
  m.tab = m.marks+(v.bends and 3.0 or 2.2)
  m.total = m.tab+(strings-1)*GAP+1.1
  return m
end

local function timeSignature(x, ys, bar) I.timeSignature(x, ys, bar.num, bar.den) end

local function steps(semis)                               -- the size of a bend, as tab writes it
  local q = floor(abs(semis)*2+0.5)                       -- quarter-tones
  if q == 4 then return "full" end
  local whole, part = q//4, ({[0]="", "1/4", "1/2", "3/4"})[q%4]
  return whole == 0 and part or part == "" and tostring(whole) or whole.." "..part
end

local harmonicNames = {artificial="A.H.", pinch="P.H.", tap="T.H.", semi="S.H.", feedback="Fdbk."}

local function drawBar(o, line, b, x, stretch, y, m)
  local song, t, v = o.song, o.track, o.view
  local eng = v.bars[b]
  local bar = song.bars[b]
  local ys, yt = y+m.staff*sp, y+m.tab*sp
  local function py(pos) return ys+(8-pos)*sp/2 end
  local function wire(s) return yt+(s-1)*GAP*sp end
  local at = {}
  for _, mo in ipairs(eng.moments) do at[mo.a] = x+mo.x*sp*stretch end
  local stop = x+eng.width*sp*stretch
  local rel = o.qn and o.qn-bar.qn
  if rel and (rel < -1e-6 or rel >= bar.len) then rel = nil end
  local head = widthOf("black")
  local played = line.played                              -- where the last note of each string was drawn

  for _, voice in ipairs(eng.voices) do
    for _, it in ipairs(voice.items) do
      it.x = at[it.a]
      it.color = rel and it.on and rel >= it.on-1e-6 and rel < it.off-1e-6 and NOW or INK
    end
  end
  if rel then                                             -- where the music is now
    local cx
    local t1, x1, t2, x2 = 0, x, bar.len, stop            -- the moments before and after now, and where they stand
    if b < line.last then                                 -- the next bar's first note
      local turn = song.bars[b+1].num ~= bar.num or song.bars[b+1].den ~= bar.den
      local after = v.bars[b+1].moments[1]
      x2 = stop+((turn and 2.8 or 0)+(after and after.x or 0))*sp*stretch
    end
    for _, voice in ipairs(eng.voices) do
      for _, it in ipairs(voice.items) do
        if it.on and rel >= it.on-1e-6 then
          cx = max(cx or 0, it.x)
          if it.on >= t1 then t1, x1 = it.on, it.x end
        elseif it.on and it.on < t2 then t2, x2 = it.on, it.x end
      end
    end
    color(NOW, 0.8)                                       -- the playhead, moving on between the notes
    gfx.rect(round(x1+(x2-x1)*max(0, min(1, (rel-t1)/max(1e-6, t2-t1)))+head/2), y+(m.staff-1.5)*sp, thick(0.12), (m.total-m.staff+1)*sp, 1)
    if cx then
      color(NOW, 0.18)
      gfx.rect(cx-0.3*sp, y+(m.staff-1.5)*sp, 1.8*sp, (m.total-m.staff+1)*sp, 1)
    end
  end

  -- Words above the staff.
  local s = o.titles[b]
  if s then
    setFont(1.5, BOLD)
    local tw = gfx.measurestr(s)
    color(INK)
    local bx, by, bw, bh, line1 = x+0.1*sp, y+(m.title-0.95)*sp, tw+0.9*sp, 1.9*sp, thick(0.1)
    gfx.rect(bx, by, bw, line1, 1) gfx.rect(bx, by+bh-line1, bw, line1, 1)
    gfx.rect(bx, by, line1, bh, 1) gfx.rect(bx+bw-line1, by, line1, bh, 1)
    words(s, x+0.55*sp, y+m.title*sp, INK, 1.5, BOLD)
    line.wordsTo = x+0.1*sp+tw+1.4*sp
  end
  for _, c in ipairs(o.tempos[b] or {}) do
    local tx = max(line.wordsTo or 0, x+(at[0] and 0.2 or 0)*sp)
    glyph("met", tx, y+(m.title+0.7)*sp, INK, 0.6)
    line.wordsTo = tx+1.4*sp+words(string.format("= %.0f", c), tx+1.4*sp, y+m.title*sp, INK, 1.5, BOLD)+0.8*sp
  end
  if o.feels[b] then line.wordsTo = max(line.wordsTo or 0, x)+words(o.feels[b], max(line.wordsTo or 0, x), y+m.title*sp, INK, 1.5, BOLD)+0.8*sp end

  for vi, voice in ipairs(eng.voices) do
    local two = #eng.voices == 2
    for _, it in ipairs(voice.items) do
      local c = it.color
      if it.rest then
        local off = two and (vi == 1 and 4 or -4) or 0
        if it.whole then glyph("rest1", (x+stop)/2-0.6*sp, py(6+off))
        else
          I.rest(it, it.x, function(p) return py(p+off) end)
          if it.dots > 0 then for d = 1, it.dots do glyph("dot", it.x+(1.1+0.6*d)*sp, py(5+off), c) end end
        end
      else
        I.note(it, py, c)
        if it.dots > 1 then
          for _, h in ipairs(it.heads) do glyph("dot", it.x+it.wide+0.95*sp, py(h.pos%2 == 0 and h.pos+1 or h.pos), c) end
        end
      end
    end
    I.beams(voice, py)

    for _, set in ipairs(voice.tuplets) do
      local a, z = set[1], set[#set]
      local up = not (two and vi == 2) and (a.stem or "down") == "up" or a.rest or two and vi == 1
      local far = up and py(9)-0.4*sp or py(-1)+0.4*sp
      for _, it in ipairs(set) do
        if it.heads then
          for _, p in ipairs({it.tip or it.heads[1].pos, it.heads[1].pos, it.heads[#it.heads].pos}) do
            far = up and min(far, py(p)-0.9*sp) or not up and max(far, py(p)+0.9*sp) or far
          end
          if up then far = min(far, py(max(it.tip or 0, it.heads[#it.heads].pos))-(0.9+1.2*fingers(it))*sp) end
        end
      end
      local x1, x2 = a.x-0.1*sp, z.x+head+0.1*sp
      local mid = (x1+x2)/2
      if #set > 0 and not (a.beam and a.beam == z.beam and #a.beam == #set) then
        color(INK)
        local hook = up and 0.6*sp or -0.6*sp
        for _, e in ipairs({x1, x2}) do gfx.line(e, far, e, far+hook, 1) end
        gfx.line(x1, far, mid-0.8*sp, far, 1) gfx.line(mid+0.8*sp, far, x2, far, 1)
      end
      words(tostring(set.n), mid, far, INK, 1.35, ITALIC, "center")
    end

    for _, it in ipairs(voice.items) do
      local c, mid = it.color, it.x+head/2
      local beat = it.beat
      if it.ev then
        local slash = it.slash
        local up = it.stem == "up"
        local top = it.heads[#it.heads].pos
        -- accents and staccato dots sit on the side of the noteheads
        local accent, staccato, tremolo = 0, false, beat.tremolo
        for _, n in ipairs(beat.notes) do accent = max(accent, n.accent or 0) staccato = staccato or n.staccato end
        local over = min(py(9), py(max(top, not up and top or it.tip or top)))-0.9*sp
        if staccato then
          glyph("dot", mid-0.2*sp, up and py(it.heads[1].pos-2) or py(top+2), c)
        end
        if accent > 0 then
          local g = accent == 2 and "marcato" or "accent"
          glyph(g, mid-widthOf(g)/2, over, c) over = over-1.1*sp
        end
        if beat.pick then
          local g = beat.pick == "D" and "down" or "up"
          glyph(g, mid-widthOf(g)*0.42, over, c, 0.85) over = over-1.4*sp
        end
        if fingers(it) > 0 then                           -- in the order of the notes, the highest on top
          local under = below(it, two)
          local fy = under and py(min(it.tip or 99, it.heads[1].pos))+0.9*sp or py(max(up and it.tip or 0, top))-0.9*sp
          for k = 1, #it.heads do
            local n = it.heads[under and #it.heads+1-k or k].source
            if n and n.finger then
              words(n.finger, mid+(up and it.beam and 0.3*sp or 0), fy, c, 1.5, ITALIC, "center")
              fy = fy+(under and 1.2 or -1.2)*sp
            end
          end
        end
        if beat.chordName then words(beat.chordName, it.x, y+m.names*sp, INK, 1.6, BOLD) end
        if beat.text and beat.text ~= o.titles[b] then
          local tx = max(line.wordsTo or 0, it.x)
          line.wordsTo = tx+words(beat.text, tx, y+m.title*sp, INK, 1.35, ITALIC)+0.8*sp
        end
        if tremolo and it.tip then
          local g = "tremolo"..max(1, min(3, tremolo))
          glyph(g, it.sx, (py(it.tip)+py(up and top or it.heads[1].pos))/2, c)
        end

        -- grace notes, small and before the beat
        for g = 1, slash and 0 or #(it.graces or {}) do
          local grace = it.graces[g]
          local column = 0
          for _, h in ipairs(it.heads) do column = max(column, h.column or 0) end
          local gx = it.x-column*1.1*sp-(#it.graces-g+1)*1.7*sp-0.2*sp
          local topPos
          for _, n in ipairs(grace.notes) do
            local pos, alter, letter = eng.place({n.string, n.fret, n.base+(t.lift or 0)})
            topPos = max(topPos or -99, pos)
            glyph(n.dead and "xblack" or "black", gx, py(pos), c, 0.62)
            if alter ~= (eng.keyed[letter] or 0) then
              local a = ({[-2]="doubleflat", [-1]="flat", [0]="natural", "sharp", "doublesharp"})[alter]
              glyph(a, gx-0.75*sp, py(pos), c, 0.62)
            end
            color(c)
            for q = 10, pos, 2 do gfx.rect(gx-0.2*sp, py(q), head*0.62+0.4*sp, 1, 1) end
            for q = -2, pos, -2 do gfx.rect(gx-0.2*sp, py(q), head*0.62+0.4*sp, 1, 1) end
            local label = n.dead and "x" or tostring(n.fret)
            setFont(1.15, BOLD)
            local tw = gfx.measurestr(label)
            white(gx+head*0.31-tw/2-1, wire(n.string)-0.4*sp, tw+2, 0.8*sp)
            words(label, gx+head*0.31, wire(n.string), c, 1.15, BOLD, "center")
          end
          if topPos then
            color(c)
            local sx = gx+head*0.62-1
            gfx.rect(sx, py(topPos)-2.3*sp, thick(0.09), 2.3*sp, 1)
            if #it.graces == 1 then
              glyph("flag8up", sx, py(topPos)-2.3*sp, c, 0.62)
              if grace.grace ~= "on" then color(c) gfx.line(sx-0.6*sp, py(topPos)-1.0*sp, sx+0.8*sp, py(topPos)-1.9*sp, 1) end
            end
          end
        end

        if beat.brush and not slash and #beat.notes > 1 then
          local hi, lo = 99, 0
          for _, n in ipairs(beat.notes) do hi, lo = min(hi, n.string), max(lo, n.string) end
          local bx, y1, y2 = mid-1.15*sp, wire(hi)-0.3*sp, wire(lo)+0.3*sp
          color(c) gfx.rect(bx, y1, thick(0.1), y2-y1, 1)
          -- The arrow points the way the pick travels: a down-stroke goes from low strings to high.
          if beat.brush == "down" then gfx.triangle(bx-0.35*sp, y1, bx+0.4*sp, y1, bx, y1-0.6*sp)
          else gfx.triangle(bx-0.35*sp, y2, bx+0.4*sp, y2, bx, y2+0.6*sp) end
        end

        local above = yt-0.95*sp                          -- the next free height over the tab
        local function slur(x1, x2, before)               -- under the heads when both stems point up
          local lowest, highest = py(it.heads[1].pos), py(top)
          if up and (not before or before.up) then
            curve(x1, x2, max(before and before.low or lowest, lowest)+0.7*sp, 0.6*sp, c)
          else curve(x1, x2, min(before and before.high or highest, highest)-0.7*sp, -0.6*sp, c) end
        end
        local function note(text) words(text, mid, above, c, 1.2, 0, "center") above = above-1.15*sp end
        for hi, h in ipairs(it.heads) do
          local n = h.source
          if n then
            local ny, ty = py(h.pos), wire(n.string)
            local before = played[n.string]
            local side = #it.heads == 1 and not up or #it.heads > 1 and hi > #it.heads/2
            local lift, bulge = (side and -0.5 or 0.5)*sp, (side and -0.6 or 0.6)*sp
            if n.ghost then
              glyph("parenleft", it.x-((h.column or 0)*1.1+0.5)*sp, ny, c) glyph("parenright", it.x+it.wide+0.1*sp, ny, c)
            end
            if n.tie then
              local from = before and before.source == n.after and before.right or line.left
              curve(from+0.1*sp, it.x-0.1*sp, ny+lift, bulge, c)
            else
              local label = n.dead and "x" or tostring(n.fret)
              if n.harmonic and n.harmonic.type == "natural" then label = "<"..label..">" elseif n.ghost then label = "("..label..")" end
              setFont(1.5, BOLD)
              local tw = gfx.measurestr(label)
              white(mid-tw/2-1, ty-0.5*sp, tw+2, sp)
              words(label, mid, ty, c, 1.5, BOLD, "center")
              local half = tw/2+0.15*sp
              local prev = n.after
              local here = prev and before and before.source == prev
              if prev and prev.hammer then                -- hammer-on or pull-off
                local from, tabFrom = here and before.right or line.left, here and before.mid or line.left
                slur(from-head/2, mid, here and before)
                curve(tabFrom+0.4*sp, mid-0.3*sp, ty-0.6*sp, -0.4*sp, c)
                if here and mid-tabFrom > 1.4*sp then
                  words((prev.fret or 0) < n.fret and "H" or "P", (tabFrom+mid)/2, ty-1.4*sp, c, 1.05, 0, "center")
                end
              elseif prev and (prev.slideOut == "shift" or prev.slideOut == "legato") then
                local x1, y1 = here and before.right+0.2*sp or it.x-1.4*sp, here and before.y or ny+0.6*sp
                color(c)
                heavy(x1, y1, it.x-0.2*sp, ny)
                local rise = (prev.fret or 0) < n.fret and 1 or -1
                heavy(here and before.mid+before.half or mid-1.8*sp, ty+0.35*sp*rise, mid-half, ty-0.35*sp*rise)
                if prev.slideOut == "legato" and here then
                  slur(before.right-head/2, mid, before)
                end
              end
              if n.slideIn then
                local rise = n.slideIn == "below" and 1 or -1
                color(c)
                heavy(it.x-1.2*sp, ny+0.8*sp*rise, it.x-0.15*sp, ny+0.1*sp*rise)
                heavy(mid-half-1.0*sp, ty+0.4*sp*rise, mid-half, ty-0.2*sp*rise)
              end
              if n.slideOut == "down" or n.slideOut == "up" then
                local fall = n.slideOut == "down" and 1 or -1
                color(c)
                heavy(it.x+it.wide+0.15*sp, ny+0.1*sp*fall, it.x+it.wide+1.3*sp, ny+0.8*sp*fall)
                heavy(mid+half, ty-0.2*sp*fall, mid+half+1.1*sp, ty+0.4*sp*fall)
              end
              if n.harmonic and n.harmonic.type ~= "natural" then note(harmonicNames[n.harmonic.type] or "Harm.") end
              if n.trill then glyph("trill", mid-0.6*sp, over, c) over = over-1.6*sp end
              played[n.string] = {source=n, right=it.x+it.wide, mid=mid, half=half, y=ny, up=up, low=py(it.heads[1].pos), high=py(top)}
            end
            if n.tie then played[n.string] = {source=n, right=it.x+it.wide, mid=mid, half=0.3*sp, y=ny, up=up, low=py(it.heads[1].pos), high=py(top)} end
            -- A tie that goes on in the next line of music.
            if n.next and n.next.tie and b == line.last and it == voice.items[#voice.items] then
              curve(it.x+it.wide+0.1*sp, line.right-0.2*sp, ny+lift, bulge, c)
            end
            if n.bend then                                -- an arrow up to the highest point, and down when released
              local peak, first, final = 0, n.bend[1][2], n.bend[#n.bend][2]
              for _, p in ipairs(n.bend) do peak = max(peak, p[2]) end
              color(c)
              local ax, ay = mid+1.6*sp, yt-0.7*sp
              if first >= peak-0.01 and peak > 0 then ax = mid+0.9*sp gfx.line(ax, ty-0.3*sp, ax, ay, 1)
              else
                local x0, y0
                for k = 0, 8 do
                  local a = k/8*math.pi/2
                  local qx, qy = mid+0.7*sp+(ax-mid-0.7*sp)*math.sin(a), ty-(ty-ay)*(1-math.cos(a))
                  if x0 then gfx.line(x0, y0, qx, qy, 1) end
                  x0, y0 = qx, qy
                end
              end
              if peak > 0 then
                gfx.triangle(ax-0.35*sp, ay, ax+0.35*sp, ay, ax, ay-0.6*sp)
                words(steps(peak), ax, ay-1.25*sp, c, 1.15, 0, "center")
              end
              if final < peak-0.01 then
                color(c)
                local bx = ax+1.3*sp
                gfx.line(ax, ay, bx, ay+0.4*sp, 1) gfx.line(bx, ay+0.4*sp, bx, ty-0.7*sp, 1)
                gfx.triangle(bx-0.35*sp, ty-0.8*sp, bx+0.35*sp, ty-0.8*sp, bx, ty-0.2*sp)
              end
            end
          end
        end
        if not slash then
          local shaking = beat.vibrato
          for _, n in ipairs(beat.notes) do shaking = shaking or n.vibrato end
          if beat.hit then note(({tap="T", slap="S", pop="P"})[beat.hit]) end
          if beat.whammy then note("w/bar") end
          if shaking then
            local to = stop-0.4*sp
            for _, mo in ipairs(eng.moments) do if mo.a > it.a then to = at[mo.a]-0.3*sp break end end
            wave(it.x+0.2*sp, max(it.x+1.8*sp, to), above, c)
          end
        end
      end
    end

    -- P.M. and let ring, with a dashed line over the notes they cover
    if vi == 1 then
      local row = y+m.marks*sp
      for _, mark in ipairs({{"palm", "P.M."}, {"ring", "let ring"}}) do
        local function on(it)
          if not it or not it.ev or it.slash then return false end
          for _, n in ipairs(it.beat.notes) do if n[mark[1]] then return true end end
        end
        local n = 1
        local items = voice.items
        while n <= #items do
          if on(items[n]) then
            local e = n
            while on(items[e+1]) do e = e+1 end
            local x1, x2 = items[n].x-0.2*sp, items[e].x+head+0.1*sp
            local tw = words(mark[2], x1, row, INK, 1.15)
            color(INK)
            if x2-x1-tw > 0.8*sp then
              for dx = x1+tw+0.3*sp, x2-0.4*sp, sp do gfx.rect(dx, row, min(0.6*sp, x2-dx), 1, 1) end
              gfx.rect(x2, row-0.35*sp, 1, 0.7*sp+1, 1)
            end
            n = e
          end
          n = n+1
        end
        row = row+1.15*sp
      end
    end
  end
end

local CLEF = 3.6
local function leadOf(o, b)                               -- clef, key and time signature at the start of a line
  local bars = o.song.bars
  local keys = abs(o.view.bars[b].key)
  local meter = b == 1 or bars[b].num ~= bars[b-1].num or bars[b].den ~= bars[b-1].den
  return CLEF+keys*1.0+(meter and 3.0 or 0.6), meter
end

-- Which bars go on which line, once the size of a staff space is known.
local function lay(o, wide)
  local lines, b, n = {}, 1, #o.song.bars
  local bars = o.song.bars
  local function changed(i) return bars[i].num ~= bars[i-1].num or bars[i].den ~= bars[i-1].den end
  while b <= n do
    local lead = leadOf(o, b)
    local line = {first=b, last=b, lead=lead}
    local sum = o.view.bars[b].width
    while line.last < n and line.last-b < 5 do
      local i = line.last+1
      if o.view.bars[i].key ~= o.view.bars[b].key then break end
      if bars[line.last].double and o.titles[i] then line.ends = true break end   -- a section after a double bar starts its own line
      local more = o.view.bars[i].width+(changed(i) and 2.8 or 0)
      if sum+more > wide-lead then break end
      sum, line.last = sum+more, i
    end
    line.sum = sum
    line.warn = line.last < n and changed(line.last+1)
    line.stretch = (wide-lead-(line.warn and 2.8 or 0))/sum
    if line.last == n or line.ends then line.stretch = min(line.stretch, 1.35) end
    lines[#lines+1] = line
    b = line.last+1
  end
  return lines
end

local function drawLine(o, line, x, y, w, m)
  local song, t = o.song, o.track
  local ys, yt = y+m.staff*sp, y+m.tab*sp
  local strings = #t.open
  local eng = o.view.bars[line.first]
  local lead, meter = leadOf(o, line.first)
  local right = x+(lead+(line.warn and 2.8 or 0)+line.sum*line.stretch)*sp
  line.left, line.right, line.played, line.wordsTo = x+lead*sp, right, {}, nil
  -- sums of extra room for meter changes are kept unstretched
  local function rows(x1, x2)
    color(INK) for i = 0, 4 do gfx.rect(x1, ys+round(i*sp), x2-x1, thick(0.1), 1) end
    color(SOFT) for i = 0, strings-1 do gfx.rect(x1, yt+round(i*GAP*sp), x2-x1, thick(0.08), 1) end
  end
  rows(x, right)
  local bottom = yt+(strings-1)*GAP*sp
  local function barline(at, kind)
    color(INK)
    for _, r in ipairs({{ys, ys+4*sp}, {yt, bottom}}) do
      if kind == "final" then
        gfx.rect(at-thick(0.5), r[1], thick(0.5), r[2]-r[1]+1, 1)
        gfx.rect(at-thick(0.5)-thick(0.4)-thick(0.14), r[1], thick(0.14), r[2]-r[1]+1, 1)
      else
        gfx.rect(at-thick(0.14), r[1], thick(0.14), r[2]-r[1]+1, 1)
        if kind == "double" then gfx.rect(at-thick(0.14)-thick(0.45), r[1], thick(0.14), r[2]-r[1]+1, 1) end
      end
    end
  end
  color(INK)
  gfx.rect(x, ys, thick(0.14), bottom-ys+1, 1)
  if t.clef == "F" then glyph("bassclef", x+0.6*sp, ys+sp) else glyph("clef", x+0.6*sp, ys+3*sp) end
  glyph("tabclef", x+0.8*sp, (yt+bottom)/2, INK, min(1.25, 0.25*strings))
  local key = eng.key
  for i = 1, abs(key) do
    local pos = (key < 0 and flatPlaces or sharpPlaces)[i]-(t.clef == "F" and 2 or 0)
    glyph(key < 0 and "flat" or "sharp", x+(CLEF+(i-1)*1.0)*sp, ys+(8-pos)*sp/2)
  end
  if meter then timeSignature(x+(lead-2.6)*sp, ys, song.bars[line.first]) end
  words(tostring(song.bars[line.first].number), x, ys-1.9*sp, INK, 1.25)
  local at = x+lead*sp
  for b = line.first, line.last do
    if b > line.first and (song.bars[b].num ~= song.bars[b-1].num or song.bars[b].den ~= song.bars[b-1].den) then
      timeSignature(at+0.7*sp, ys, song.bars[b])
      at = at+2.8*sp*line.stretch
    end
    drawBar(o, line, b, at, line.stretch, y, m)
    at = at+o.view.bars[b].width*sp*line.stretch
    barline(at, b == #song.bars and "final" or song.bars[b].double and "double" or "single")
  end
  if line.warn then timeSignature(at+0.5*sp, ys, song.bars[line.last+1]) end
end

-- o: song, track, bar (the bar to show), qn (now, in quarter notes from the first bar, or nil),
-- loop {first, last} (the bars being practiced) or nil, turn (they repeat), show (false draws rhythm slashes), lines,
-- scroll (scroll.lua), playing
function P.draw(o, x, y, w, h)
  local song, t = o.song, o.track
  o.view = view(song, t, o.show ~= false)
  if not song.titles then                                 -- what stands over the bars, once for each song
    song.titles, song.tempoAt, song.feels = {}, {}, {}
    for _, s in ipairs(song.sections) do if not s.auto then song.titles[s.first] = s.title end end
    local k, feel = 1, nil
    for b, bar in ipairs(song.bars) do
      while song.tempos[k] and song.tempos[k].qn < bar.qn+bar.len-1e-6 do
        if #(song.tempoAt[b] or {}) == 0 then song.tempoAt[b] = {song.tempos[k].bpm} end
        k = k+1
      end
      local f = bar.feel or "straight"
      if f ~= feel and (feel or bar.feel) then
        song.feels[b] = ({["8th"]="Swing", ["16th"]="Swing 16ths", straight="Straight"})[f] or f:sub(1,1):upper()..f:sub(2).." feel"
      end
      feel = f
    end
  end
  o.titles, o.tempos, o.feels = song.titles, song.tempoAt, song.feels
  local m = heights(o.view, #t.open)
  local want = o.lines or 2
  local bar = max(1, min(#song.bars, o.bar or 1))
  local lines, count, pad, now, first, final
  local full, least = min(h/m.total, w/84), min(h/(want*m.total), w/84)
  for step = 0, 6 do                                      -- as large as shows all of a short loop, or else `want` lines
    sp = full*(least/full)^(step/6)
    count = max(1, floor(h/(m.total*sp)+0.01))
    pad = 1.2*sp
    local wide = (w-2*pad)/sp
    local id = string.format("%.2f", wide)
    o.view.lays = o.view.lays or {}
    if not o.view.lays[id] then o.view.lays[id] = lay(o, wide) end
    lines = o.view.lays[id]
    local function lineOf(b) for i, l in ipairs(lines) do if b <= l.last then return i end end return #lines end
    now, first, final = lineOf(bar), 1, #lines
    if o.loop then first, final = lineOf(o.loop.first), lineOf(o.loop.last) end
    if final-first+1 <= count then break end
  end
  I.sp = sp
  if now < first or now > final then first, final = 1, #lines end
  local slots = min(count, final-first+1)
  local each = h/slots
  local slack = (each-m.total*sp)/2
  local top, show = o.scroll.place({id=tostring(song).." "..tostring(t), now=now, first=first, final=final, total=#lines, slots=slots,
    turn=o.turn, playing=o.playing, pos=o.qn})
  o.scroll.open(w, h)
  white(0, 0, w, h)
  for n = floor(top), math.ceil(top)+slots-1 do
    local line = show(n)
    if line then drawLine(o, lines[line], pad, slack+(n-top)*each, w-2*pad, m) end
  end
  o.scroll.close(x, y)
end

return P
end

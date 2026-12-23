-- Standard notation for Guitar Tab View. It reads the notes of the take, works out
-- the written rhythm and draws it. draw() returns false when a row holds rhythms it
-- cannot write (triplets, thirty-seconds, unusual meters), so the caller can fall back.
return function(here)
local S = dofile(here.."score.lua")
local I = dofile(here.."ink.lua")(here)
local T = {ready=I.load()}
local letterIndex = {C=0, D=1, E=2, F=3, G=4, A=5, B=6}
local flats, sharps = {6,2,5,1,4,0,3}, {3,0,4,1,5,2,6}
local flatPlaces, sharpPlaces = {4,7,3,6,2,5,1}, {8,5,9,6,3,7,4}

local function near(v) return math.abs(v-math.floor(v+0.5)) end
local function round(v) return math.floor(v+0.5) end

-- A bar swings when every off-beat sits two thirds into its beat.
local function swings(starts)
  local found = false
  for _, q in ipairs(starts) do
    local f = q-math.floor(q+0.02)
    if math.abs(f-2/3) < 0.03 then found = true elseif math.abs(f) > 0.03 then return false end
  end
  return found
end
local function straight(q)
  local beat = math.floor(q+0.001)
  local f = q-beat
  return beat+(f <= 2/3 and f*0.75 or 0.5+(f-2/3)*1.5)
end

-- notes: {start, finish, note}. Returns the spans of one bar, or nil if they do not fit.
local function spansOf(bar, notes, length)
  local starts = {}
  for _, n in ipairs(notes) do if n.start >= bar.a-0.01 then starts[#starts+1] = n.start-bar.a end end
  local swing = swings(starts)
  local function sixteenth(q) q = q-bar.a return (swing and straight(q) or q)*4 end
  local at, list = {}, {}
  for _, n in ipairs(notes) do
    local incoming = n.start < bar.a-0.01
    local a = incoming and 0 or sixteenth(n.start)
    if near(a) > 0.13 then return nil end
    a = round(a)
    local over = n.finish > bar.b+0.05
    local b = over and length or math.min(length, math.max(a+1, round(sixteenth(math.min(n.finish, bar.b)))))
    if a < length then
      local span = at[a]
      if not span then
        span = {a=a, b=b, ev={notes={}, incoming=incoming, outgoing=over}}
        at[a], list[#list+1] = span, span
      end
      span.b = math.max(span.b, b)
      span.ev.outgoing = span.ev.outgoing or over
      span.ev.notes[#span.ev.notes+1] = {source=n}
    end
  end
  table.sort(list, function(p, q) return p.a < q.a end)
  for i = 1, #list-1 do                                   -- one voice: a new note ends the last one
    if list[i].b > list[i+1].a then list[i].b, list[i].ev.outgoing = list[i+1].a, false end
  end
  return list, swing
end

-- o: left, right, bars {a,b,num,den,tempo}, notes(bar), x(qn), spell(note) giving name and
-- degree, signature, light, top (top line), scale, offset, newTime, newTempo, words(text,x,y).
-- Coordinates are the caller's; scale and offset turn them into pixels.
function T.draw(o)
  if not T.ready then return false end
  local written = {}
  local signature = o.signature or 0
  local keyed = {}
  for i = 1, math.abs(signature) do keyed[(signature < 0 and flats or sharps)[i]] = signature < 0 and -1 or 1 end
  for i, bar in ipairs(o.bars) do
    local length = (bar.b-bar.a)*4
    if near(length) > 0.01 or (bar.den ~= 4 and bar.den ~= 8) or length > 24.1 then return false end
    length = round(length)
    if bar.den == 8 and length%2 ~= 0 then return false end
    local spans, swing = spansOf(bar, o.notes(bar), length)
    if not spans then return false end
    written[i] = S.engrave(spans, length, {num=bar.num, den=bar.den,
      place=function(n)
        local name, degree = o.spell(n.source)
        local mark = name:sub(2,2)
        return degree-37, mark == "b" and -1 or mark == "#" and 1 or 0, letterIndex[name:sub(1,1)]
      end,
      key=function(letter) return keyed[letter] or 0 end})
    written[i].swing = swing
  end

  local k = o.scale
  I.sp, I.base = 8*k, o.light and I.LIGHT or I.INK
  local function X(x) return x*k end
  local function Y(y) return y*k+o.offset end
  local ys = Y(o.top)
  local function py(pos) return ys+(8-pos)*I.sp/2 end

  I.glyph("clef", X(25), py(2))
  local places = signature < 0 and flatPlaces or sharpPlaces
  local count = math.abs(signature)
  local step = math.min(8, 34/math.max(1, count))
  for i = 1, count do I.glyph(signature < 0 and "flat" or "sharp", X(50+(i-1)*step), py(places[i])) end
  local first = o.bars[1]
  if o.newTime then I.timeSignature(X(o.left-17), ys, first.num, first.den) end
  if o.newTempo then
    I.glyph("met", X(26), Y(o.top-20), nil, 0.6)
    o.words("= "..string.format("%.0f", first.tempo), 38, o.top-34)
  end

  local function colorOf(it)
    for _, n in ipairs(it.ev.notes) do if n.source.picked then return I.NOW end end
    for _, n in ipairs(it.ev.notes) do if not n.source.quiet then return nil end end
    return I.SOFT
  end
  local swingShown = false
  for i, bar in ipairs(o.bars) do
    local b = written[i]
    local starts = X(o.x(bar.a))
    if b.swing and not swingShown then
      o.words("Swing", o.x(bar.a)+4, o.top-34) swingShown = true
    end
    for _, it in ipairs(b.items) do
      -- Line the heads up with the tab numbers, which sit 12 past the beat.
      local q = it.a/4
      if b.swing then local f = q%1 q = q-f+(f <= 0.5 and f*4/3 or 2/3+(f-0.5)*2/3) end
      it.x = X(o.x(bar.a+q)+12)-I.width("black")/2
      if it.rest then
        if it.whole then I.glyph("rest1", (starts+X(o.x(bar.b)))/2-0.6*I.sp, py(6)) else I.rest(it, it.x, py) end
      else
        for _, h in ipairs(it.heads) do
          if it.first then o.hit(h.source, it.x/k+I.width("black")/k/2, (py(h.pos)-o.offset)/k) end
        end
        I.note(it, py, colorOf(it))
      end
    end
    I.beams(b, py)
    I.ties(b, py, colorOf, starts+2, X(o.x(bar.b))-2)
    -- palm mutes, for takes the coach wrote
    local n = 1
    while n <= #b.items do
      local it = b.items[n]
      local function mute(v) return v and v.ev and v.ev.notes[1].source.mute end
      if mute(it) then
        local e = n
        while mute(b.items[e+1]) do e = e+1 end
        local x1, x2, y = it.x/k, b.items[e].x/k+9, o.muteY
        local w = o.words("P.M.", x1-2, y-8, true)
        I.color()
        for dx = x1+w+2, x2-4, 8 do gfx.rect(X(dx), Y(y), X(math.min(5, x2-dx)), 1, 1) end
        if x2 > x1+w+4 then gfx.rect(X(x2), Y(y-3), 1, X(7), 1) end
        n = e
      end
      n = n+1
    end
  end
  return true
end

return T
end

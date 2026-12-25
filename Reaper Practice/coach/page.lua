-- Draws the engraved bars as a staff with tab underneath, in lines of two bars. scroll.lua says which lines.
return function(here, S, M)
local I = dofile(here.."ink.lua")(here)
local P = {}
local INK, NOW, SOFT = I.INK, I.NOW, I.SOFT
local paper = {250,249,245}
local color, glyph, curve, thick, widthOf = I.color, I.glyph, I.curve, I.thick, I.width
local sp                                                  -- one staff space, in pixels

local function fillPaper(x, y, w, h) gfx.set(paper[1]/255, paper[2]/255, paper[3]/255, 1) gfx.rect(x, y, w, h, 1) end
local function round(v) return math.floor(v+0.5) end
local function words(s, x, y, c, size, bold, align)       -- y is the middle of the text
  gfx.setfont(1, "Arial", math.max(8, round(size*sp)), bold and 98 or 0)
  color(c)
  local w, h = gfx.measurestr(s)
  if align == "center" then x = x-w/2 elseif align == "right" then x = x-w end
  gfx.x, gfx.y = x, y-h/2
  gfx.drawstr(s)
  return w
end
local function wave(x1, x2, y, c)
  color(c)
  for pass = 0, 1 do
    local px0, py0
    for x = x1, x2, 2 do
      local py = y+math.sin((x-x1)/sp*4.5)*0.28*sp+pass
      if px0 then gfx.line(px0, py0, x, py, 1) end
      px0, py0 = x, py
    end
  end
end

-- Heights inside one line of music, in staff spaces from its top edge.
local function measure(score)
  local m = {}
  m.names = 1.1                                           -- chord names, tempo, bar number
  m.picks = 3.6                                           -- foot of the picking marks
  m.staff = 4.4+(score.high-8)/2                          -- top line of the staff
  m.mutes = m.staff+4-score.low/2+1.0
  m.tab = m.mutes+1.9
  m.gap = 1.25                                            -- between tab strings
  m.total = m.tab+5*m.gap+1.2
  return m
end

local function barline(x, ys, yt, m, kind)
  local top, bottom = {ys, yt}, {ys+4*sp, yt+5*m.gap*sp}
  for i = 1, 2 do
    local h = bottom[i]-top[i]
    color(INK)
    if kind == "single" then gfx.rect(x-thick(0.14), top[i], thick(0.14), h+1, 1)
    elseif kind == "open" then                            -- start repeat
      gfx.rect(x, top[i], thick(0.5), h+1, 1)
      gfx.rect(x+thick(0.5)+thick(0.4), top[i], thick(0.14), h+1, 1)
    else                                                  -- end repeat, or the final barline
      gfx.rect(x-thick(0.5), top[i], thick(0.5), h+1, 1)
      gfx.rect(x-thick(0.5)-thick(0.4)-thick(0.14), top[i], thick(0.14), h+1, 1)
    end
  end
  if kind == "open" or kind == "close" then
    local dx = kind == "open" and x+1.45*sp or x-1.85*sp
    for _, pos in ipairs({3, 5}) do glyph("dot", dx, ys+(8-pos)*sp/2) end
    for _, s in ipairs({1.5, 3.5}) do glyph("dot", dx, yt+s*m.gap*sp) end
  end
end

local function timeSignature(x, ys, seven) I.timeSignature(x, ys, seven and 7 or 4, seven and 8 or 4) end

local function drawBar(o, bar, x, y, w, m, lead)
  local sec, score = o.sec, o.score
  local ys, yt = y+m.staff*sp, y+m.tab*sp
  local b = score.bars[bar]
  local function py(pos) return ys+(8-pos)*sp/2 end
  local left = x+lead
  -- Leave room before the first note for its accidentals or grace note.
  local first, room = b.items[1], 1.2
  if first.heads then
    for _, h in ipairs(first.heads) do room = math.max(room, 1.2+(h.column or 0)*1.15) end
    if first.grace then room = room+2 elseif first.ev.tech == "slide" then room = room+1.4 end
  end
  left = left+room*sp
  local step = (x+w-0.6*sp-left)/b.length
  local rel = o.rel and (o.rel-sec.barAt[bar])*4
  if rel and (rel < 0 or rel >= b.length) then rel = nil end
  local head = widthOf("black")

  if rel then                                             -- where the music is now
    color(NOW, 0.18)
    gfx.rect(left+rel*step-0.2*sp, y+m.picks*sp, 1.6*sp, (m.total-m.picks-0.4)*sp, 1)
    color(NOW, 0.8)
    gfx.rect(round(left+rel*step+head/2), y+m.picks*sp, thick(0.12), (m.total-m.picks-0.4)*sp, 1)
  end

  for i, it in ipairs(b.items) do
    it.x = left+it.a*step
    it.color = rel and it.ev and rel >= (it.ev.qn-sec.barAt[bar])*4 and rel < (it.ev.qn+it.ev.len-sec.barAt[bar])*4 and NOW or INK
    local c = it.color
    if it.rest then
      if it.whole then glyph("rest1", (left+x+w)/2-0.6*sp, py(6))
      else I.rest(it, it.x, py) end
    else
      I.note(it, py, c)
      if it.grace and not it.slash then                   -- the fretted note, slurred into the bent one
        local gx, gy = it.x-2.1*sp-((it.heads[1].column or 0)*1.1*sp), py(it.grace)
        glyph("black", gx, gy, c, 0.62)
        color(c)
        local stemX = gx+head*0.62-1
        gfx.rect(stemX, gy-2.2*sp, thick(0.09), 2.2*sp, 1)
        gfx.line(stemX-0.6*sp, gy-1.1*sp, stemX+0.7*sp, gy-1.9*sp, 1)
        glyph("flag8up", stemX, gy-2.2*sp, c, 0.62)
        for pos = 10, it.grace, 2 do gfx.rect(gx-0.2*sp, py(pos), head*0.62+0.4*sp, 1, 1) end
        for pos = -2, it.grace, -2 do gfx.rect(gx-0.2*sp, py(pos), head*0.62+0.4*sp, 1, 1) end
        curve(gx+0.3*sp, it.x+0.3*sp, gy+0.7*sp, 0.6*sp, c)
      end
      -- picking, above the staff
      if it.first and not it.ev.slur then
        local mark = it.ev.pick == "D" and "down" or "up"
        glyph(mark, it.x+head/2-widthOf(mark)*0.42, y+m.picks*sp, c, 0.85)
      end
    end
  end

  I.beams(b, py)
  I.ties(b, py, function(it) return it.color end)

  -- everything that belongs to a played note: names, tab and techniques
  local before
  for i, it in ipairs(b.items) do
    if it.first then
      local ev, c, mid = it.ev, it.color, it.x+head/2
      local stop = left+(ev.qn+ev.len-sec.barAt[bar])*4*step
      if not it.slash then
        if not ev.single and not ev.mute then
          local label = ev.short or ev.label
          if label ~= o.lastName or it.a == 0 then words(label, it.x, y+m.names*sp, INK, 1.75, true) end
          o.lastName = label
        end
        for _, n in ipairs(ev.notes) do
          local s, ty = tostring(n[2]), yt+(n[1]-1)*m.gap*sp
          gfx.setfont(1, "Arial", math.max(8, round(1.55*sp)), 98)
          local tw = gfx.measurestr(s)
          fillPaper(mid-tw/2-1, ty-0.5*sp, tw+2, sp)
          words(s, mid, ty, c, 1.55, true, "center")
        end
        local n = ev.notes[1]
        local ty = yt+(n[1]-1)*m.gap*sp
        local prev = before and before.ev.single and not before.slash
          and math.abs(before.ev.qn+before.ev.len-ev.qn) < 1e-6 and before
        local same = prev and prev.ev.notes[1][1] == n[1] and prev
        if ev.slur and same then                          -- hammer-on or pull-off
          curve(same.x+head/2, mid, py(math.max(same.heads[1].pos, it.heads[1].pos))-0.7*sp, -0.7*sp, c)
          curve(same.x+head/2+0.5*sp, mid-0.5*sp, ty-0.55*sp, -0.45*sp, c)
          words(ev.tech == "hammer" and "H" or "P", (same.x+head/2+mid)/2, ty-1.55*sp, c, 1.3, false, "center")
        elseif ev.tech == "slide" then
          color(c)
          local rise = (not same or same.ev.notes[1][2] < n[2]) and 1 or -1
          local x1 = same and same.x+head+0.25*sp or it.x-1.3*sp
          local y1 = same and py(same.heads[1].pos) or py(it.heads[1].pos)+0.9*sp
          gfx.line(x1, y1, it.x-0.25*sp, py(it.heads[1].pos)+(same and 0 or 0.2*sp), 1)
          gfx.line(x1, y1+1, it.x-0.25*sp, py(it.heads[1].pos)+(same and 0 or 0.2*sp)+1, 1)
          local t1 = same and same.x+head/2+0.9*sp or mid-2*sp
          gfx.line(t1, ty+0.4*sp*rise, mid-0.9*sp, ty-0.4*sp*rise, 1)
          gfx.line(t1, ty+0.4*sp*rise+1, mid-0.9*sp, ty-0.4*sp*rise+1, 1)
        elseif ev.tech == "bend" then                     -- arrow up to "full"
          color(c)
          local ax, ay = mid+2*sp, yt-0.75*sp
          local x0, y0
          for k = 0, 10 do
            local t = k/10
            local qx, qy = mid+0.8*sp+(ax-mid-0.8*sp)*math.sin(t*math.pi/2), ty-(ty-ay)*(1-math.cos(t*math.pi/2))
            if x0 then gfx.line(x0, y0, qx, qy, 1) gfx.line(x0+1, y0, qx+1, qy, 1) end
            x0, y0 = qx, qy
          end
          gfx.triangle(ax-0.35*sp, ay, ax+0.45*sp, ay, ax+0.05*sp, ay-0.6*sp)
          words("full", ax+0.7*sp, ay-0.5*sp, c, 1.3)
        elseif ev.tech == "vibrato" then
          wave(it.x+head+0.6*sp, math.max(it.x+3*sp, stop-1.2*sp), y+(m.picks-0.6)*sp, c)
        end
      end
      before = it
    end
  end

  -- palm mutes: P.M. and a dashed line over each run
  local i = 1
  while i <= #b.items do
    local it = b.items[i]
    if it.ev and it.ev.mute then
      local e = i
      while b.items[e+1] and b.items[e+1].ev and b.items[e+1].ev.mute do e = e+1 end
      local my = y+m.mutes*sp
      local stop = b.items[e].x+head+0.1*sp
      local tight = b.items[e+1] and b.items[e+1].x-it.x < 2.9*sp
      local tw = words("P.M.", it.x-0.2*sp, my, INK, tight and 1.05 or 1.25, false)
      color(INK)
      local lx = it.x-0.2*sp+tw+0.3*sp
      if stop-lx > 0.5*sp then
        for dx = lx, stop-0.4*sp, sp do gfx.rect(dx, my, math.min(0.6*sp, stop-dx), 1, 1) end
        gfx.rect(stop, my-0.35*sp, 1, 0.7*sp+1, 1)
      end
      i = e
    end
    i = i+1
  end
end

local function drawLine(o, pair, x, y, w, m)
  local sec = o.sec
  local ys, yt = y+m.staff*sp, y+m.tab*sp
  local first = pair*2+1
  if first > #sec.bars then return end
  local last = math.min(first+1, #sec.bars)
  local lead = 8*sp
  local seven = sec.barLen[first] == 3.5
  local newTime = first == 1 or (sec.barLen[first-1] == 3.5) ~= seven
  if newTime then lead = lead+2.6*sp end
  local barW = (w-lead)/2
  local right = x+lead+barW*(last-first+1)
  color(INK)
  for i = 0, 4 do gfx.rect(x, ys+round(i*sp), right-x, thick(0.1), 1) end
  color(SOFT)
  for i = 0, 5 do gfx.rect(x, yt+round(i*m.gap*sp), right-x, thick(0.08), 1) end
  color(INK)
  gfx.rect(x, ys, thick(0.14), yt+5*m.gap*sp-ys+1, 1)
  glyph("clef", x+0.6*sp, ys+3*sp)
  glyph("tabclef", x+0.8*sp, yt+2.5*m.gap*sp, INK, 1.25)
  for i, pos in ipairs(S.keySignature) do glyph("flat", x+(3.9+(i-1)*1.05)*sp, ys+(8-pos)*sp/2) end
  if newTime then timeSignature(x+7.6*sp, ys, seven) end
  if first == 1 then
    glyph("met", x+0.3*sp, y+(m.names+0.7)*sp, INK, 0.6)
    words(string.format("= %.0f", o.bpm), x+1.7*sp, y+m.names*sp, INK, 1.6, true)
    if sec.swing then words("Swing", x+6.2*sp, y+m.names*sp, INK, 1.6, true) end
  else words(tostring(first), x, y+(m.staff-2.1)*sp, INK, 1.3) end
  o.lastName = nil
  for bar = first, last do
    local bx = x+lead+(bar-first)*barW
    local extra = 0
    if sec.loop and bar == 1 then barline(bx-0.4*sp, ys, yt, m, "open") extra = 1.6*sp end
    if bar > first and sec.barLen[bar] ~= sec.barLen[bar-1] then
      timeSignature(bx+0.7*sp, ys, sec.barLen[bar] == 3.5) extra = 2.8*sp
    end
    local ending = bar == #sec.bars and (sec.loop and 1.9*sp or 1.1*sp) or 0
    -- A change of time signature is announced at the end of the line before it.
    local warn = bar == last and bar < #sec.bars and sec.barLen[bar+1] ~= sec.barLen[bar]
    if warn then ending = 2.8*sp timeSignature(bx+barW-2.2*sp, ys, sec.barLen[bar+1] == 3.5) end
    drawBar(o, bar, bx, y, barW-ending, m, extra)
    if warn then barline(bx+barW-2.6*sp, ys, yt, m, "single")
    else barline(bx+barW, ys, yt, m, bar == #sec.bars and (sec.loop and "close" or "final") or "single") end
  end
end

P.load = I.load

-- o: sec, bar, rel (straight quarter notes into the section), bpm, notes ("all", "home", "hidden"),
--    lines (how many lines of music to show, 2 if not given), scroll (scroll.lua), playing
function P.draw(o, x, y, w, h)
  local sec = o.sec
  sec.scores = sec.scores or {}
  if not sec.scores[o.notes] then
    sec.scores[o.notes] = S.section(sec, function(ev) return o.notes == "all" or o.notes == "home" and ev.home end)
  end
  o.score = sec.scores[o.notes]
  local m = measure(o.score)
  local pairsTotal = (#sec.bars+1)//2
  local lines = math.min(o.lines or 2, pairsTotal)
  sp = math.min(h/(lines*m.total), w/104)
  I.sp = sp
  local pair = (math.max(1, math.min(o.bar, #sec.bars))-1)//2
  local lineH = h/lines
  local slack = (lineH-m.total*sp)/2
  local pad = 1.2*sp
  local at, show = o.scroll.place({id=tostring(sec), now=pair+1, first=1, final=pairsTotal, total=pairsTotal, slots=lines,
    turn=sec.loop, playing=o.playing, pos=o.rel})
  o.scroll.open(w, h)
  fillPaper(0, 0, w, h)
  for v = math.floor(at), math.ceil(at)+lines-1 do
    local line = show(v)
    if line then drawLine(o, line-1, pad, slack+(v-at)*lineH, w-2*pad, m) end
  end
  o.scroll.close(x, y)
end

return P
end

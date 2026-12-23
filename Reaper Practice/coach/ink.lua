-- Pen strokes shared by the coach page and the staff in Guitar Tab View:
-- music symbols, noteheads, stems, beams and ties.
return function(here)
local G, MORE = dofile(here.."glyphs.lua"), dofile(here.."symbols.lua")
local IMAGE, IMAGE_MORE = 11, 20
local I = {sp=8, base=1, INK=1, NOW=2, SOFT=3, LIGHT=4}
local rgb = {{20,20,22}, {214,84,0}, {140,140,144}, {236,236,232}}

local function round(v) return math.floor(v+0.5) end
function I.load()
  local more = gfx.loadimg(IMAGE_MORE, here.."symbols.png") >= 0
  return gfx.loadimg(IMAGE, here.."glyphs.png") >= 0 and more
end
for name in pairs(MORE.glyphs) do assert(not G.glyphs[name], name) end
local function find(name) return G.glyphs[name] or MORE.glyphs[name] end
function I.color(c, a) local v = rgb[c or I.base] gfx.set(v[1]/255, v[2]/255, v[3]/255, a or 1) end
function I.thick(v) return math.max(1, round(v*I.sp)) end
function I.width(name) return (find(name).w-2)/G.space*I.sp end
function I.glyph(name, x, y, c, size)
  local own = G.glyphs[name]
  local g, k, row = own or MORE.glyphs[name], I.sp/G.space*(size or 1), own and G.row or MORE.row
  gfx.set(1, 1, 1, 1)
  gfx.blit(own and IMAGE or IMAGE_MORE, 1, 0, g.x, ((c or I.base)-1)*row, g.w, g.h, x+g.ox*k, y+g.oy*k, g.w*k, g.h*k)
end
function I.curve(x1, x2, y, bulge, c)                     -- ties and slurs, thicker in the middle
  I.color(c)
  local n = math.max(6, round((x2-x1)/4))
  for pass = 0, 2 do
    local px0, py0
    for i = 0, n do
      local t = i/n
      local px, py = x1+(x2-x1)*t, y+(bulge+pass*0.09*I.sp*(bulge < 0 and 1 or -1))*4*t*(1-t)
      if px0 then gfx.line(px0, py0, px, py, 1) end
      px0, py0 = px, py
    end
  end
end

function I.timeSignature(x, ys, num, den)                 -- x is the left edge, ys the top line
  local function row(value, y)
    local s, w = string.format("%d", value), 0
    for d in s:gmatch("%d") do w = w+I.width("time"..d) end
    local dx = x+(1.8*I.sp-w)/2
    for d in s:gmatch("%d") do I.glyph("time"..d, dx, y) dx = dx+I.width("time"..d) end
  end
  row(num, ys+I.sp) row(den, ys+3*I.sp)
end

-- One note or chord: heads, accidentals, dots, ledger lines, stem and flag.
-- it.x is the left edge of the heads and py turns a staff position into a height.
function I.note(it, py, c)
  local sp = I.sp
  local up = it.stem == "up"
  local size = it.value == 1 and "whole" or it.value == 2 and "half" or "black"
  local name = it.slash and (it.value == 1 and "slashwhole" or it.value == 2 and "slashhalf" or "slash")
    or it.value < 1 and "doublewhole" or size
  it.wide = I.width(name)
  local low, high = it.heads[1].pos, it.heads[#it.heads].pos
  local anyMoved = false
  for _, h in ipairs(it.heads) do anyMoved = anyMoved or h.moved end
  for _, h in ipairs(it.heads) do
    local hx = it.x+(h.moved and (up and it.wide or -it.wide) or 0)
    I.glyph(h.shape and h.shape..size or name, hx, py(h.pos), h.color or c)      -- crosses and diamonds
    if h.accidental then
      I.glyph(h.accidental, it.x-(anyMoved and not up and it.wide or 0)-(h.column*1.1+0.1)*sp, py(h.pos), h.color or c)
    end
    if it.dots > 0 then
      I.glyph("dot", it.x+it.wide*(anyMoved and up and 2 or 1)+0.35*sp, py(h.pos%2 == 0 and h.pos+1 or h.pos), h.color or c)
    end
  end
  I.color(I.base)
  local out = 0.38*sp
  for pos = -2, low, -2 do gfx.rect(it.x-out, py(pos), it.wide+2*out, I.thick(0.13), 1) end
  for pos = 10, high, 2 do gfx.rect(it.x-out, py(pos), it.wide+2*out, I.thick(0.13), 1) end
  it.sx = up and it.x+it.wide-I.thick(0.12) or it.x
  if it.value > 1 then
    I.color(c)
    local y1, y2 = py(up and low or high), py(it.tip)
    gfx.rect(it.sx, math.min(y1, y2), I.thick(0.12), math.abs(y1-y2), 1)
    if it.value >= 8 and not it.beam then
      I.glyph("flag"..math.min(64, it.value)..(up and "up" or "down"), it.sx, y2, c)
    end
  end
end

function I.rest(it, x, py)
  I.glyph("rest"..it.value, x, py(it.value == 1 and 6 or 4))
end

function I.beams(bar, py)
  local sp = I.sp
  for _, set in ipairs(bar.beams) do
    local dir = set.stem == "up" and 1 or -1
    local function stroke(p, q, level)
      local x1, y1, x2, y2 = p.x, p.y, q.x, q.y
      local off, t = dir*level*0.75*sp, dir*0.5*sp
      gfx.triangle(x1, y1+off, x2, y2+off, x2, y2+off+t, x1, y1+off+t)
      gfx.line(x1, y1+off, x2, y2+off, 1)
      gfx.line(x1, y1+off+t, x2, y2+off+t, 1)
    end
    local pts = {}
    for n, it in ipairs(set) do pts[n] = {x=it.sx, y=py(it.tip)} end
    pts[#pts].x = pts[#pts].x+I.thick(0.12)
    I.color(I.base)
    stroke(pts[1], pts[#pts], 0)
    for level = 1, 3 do                                   -- sixteenths, thirty-seconds, sixty-fourths
      local short = 8<<level
      local n = 1
      while n <= #set do
        if set[n].value >= short then
          local e = n
          while set[e+1] and set[e+1].value >= short do e = e+1 end
          if e > n then stroke(pts[n], pts[e], level)
          else                                            -- a lone sixteenth gets a short beam
            local other = pts[n > 1 and n-1 or n+1]
            local k = 1.1*sp/math.abs(other.x-pts[n].x)
            stroke(pts[n], {x=pts[n].x+(other.x-pts[n].x)*k, y=pts[n].y+(other.y-pts[n].y)*k}, level)
          end
          n = e
        end
        n = n+1
      end
    end
  end
end

-- Ties to the next note, or over a barline when left or right give its position.
function I.ties(bar, py, colorOf, left, right)
  local sp = I.sp
  for i, it in ipairs(bar.items) do
    if not it.rest then
      local out = not it.tied and it.ev.outgoing and (not bar.items[i+1] or bar.items[i+1].ev ~= it.ev)
      local into = it.first and it.ev.incoming and left
      for n, h in ipairs(it.heads) do
        local count, upward = #it.heads
        if count == 1 then upward = it.stem == "down" else upward = n > count/2 end
        local y, bulge = py(h.pos)+(upward and -0.45 or 0.45)*sp, (upward and -0.55 or 0.55)*sp
        local c = colorOf(it)
        if it.tied then I.curve(it.x+it.wide+0.1*sp, bar.items[i+1].x-0.1*sp, y, bulge, c)
        elseif out and right then I.curve(it.x+it.wide+0.1*sp, right, y, bulge, c) end
        if into then I.curve(left, it.x-0.1*sp, y, bulge, c) end
      end
    end
  end
end

return I
end

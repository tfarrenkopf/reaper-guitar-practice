-- The fretboard and the chord boxes under the sheet music.
return function(K, M)
local N = {}
local floor, max, min = math.floor, math.max, math.min
local INLAY = {[3]=1, [5]=1, [7]=1, [9]=1, [12]=2, [15]=1, [17]=1, [19]=1, [21]=1, [24]=2}

-- Every place the section uses, for the map of dim dots.
local function places(sec)
  if sec.places then return sec.places end
  local seen, list, top = {}, {}, 0
  for _, ev in ipairs(sec.events) do
    for _, n in ipairs(ev.notes) do
      local k = n[1]*100+n[2]
      if not seen[k] then seen[k] = true list[#list+1] = {n[1], n[2], n[3]%12} end
      top = max(top, n[2])
    end
  end
  sec.places = {list=list, frets=max(12, top+1)}
  return sec.places
end

local function same(a, b)
  if not a or not b or #a.notes ~= #b.notes then return false end
  for i, n in ipairs(a.notes) do if n[1] ~= b.notes[i][1] or n[2] ~= b.notes[i][2] then return false end end
  return true
end
N.same = same

-- o: sec, now, after (events), notes, accent. Songs also give tuning, names, openNames and root.
function N.board(o, x, y, w, h)
  local p = places(o.sec)
  local tuning, names, root = o.tuning or M.tuning, o.names or M.names, o.root or 0
  local strings = #tuning
  local plain = strings > 5 and 3 or 0                    -- the thin strings are drawn without winding
  local frets, row = p.frets, (h-12)/strings
  local left = x+20                                       -- the nut
  local step = (w-22)/frets
  local by = y+floor(row/2)-4
  K.rect(left-1, y-1, w-18, row*strings+2, {8,8,14})
  -- the board: dark wood with a little grain
  for i = 0, floor(row*strings)-1 do
    local g = math.sin(i*1.7)*0.5+math.sin(i*0.61+2)*0.5
    K.rect(left, y+i, w-20, 1, {46+g*6, 28+g*4, 26+g*3})
  end
  for f, n in pairs(INLAY) do
    if f <= frets then
      local fx = left+(f-0.5)*step
      if n == 1 then K.rect(fx-3, y+row*strings/2-3, 6, 6, {146,132,112}, 0.55)
      else K.rect(fx-3, y+row*strings/4-1, 6, 6, {146,132,112}, 0.55) K.rect(fx-3, y+row*strings*3/4-4, 6, 6, {146,132,112}, 0.55) end
      K.text(tostring(f), fx, y+row*strings+4, "quiet", nil, "center")
    end
  end
  for f = 1, frets do
    local fx = floor(left+f*step)
    K.rect(fx, y, 1, row*strings, {170,172,180}) K.rect(fx+1, y, 1, row*strings, {24,16,18})
  end
  K.rect(left-2, y, 3, row*strings, {226,216,190})
  for s = 1, strings do
    local sy = floor(y+(s-0.5)*row)
    K.rect(left, sy, w-20, 1, s > plain and {206,170,112} or {206,208,214})
    if s > plain then K.rect(left, sy+1, w-20, 1, {104,78,52}) end
    K.text((o.openNames or names)[tuning[s]%12], x+14, sy-5, "quiet", nil, "right")
  end
  local function spot(str, fret) return fret == 0 and left-5 or left+(fret-0.5)*step, floor(y+(str-0.5)*row) end
  if o.notes == "hidden" then return end
  for _, d in ipairs(p.list) do
    if o.notes == "all" or d[3] == root then
      local dx, dy = spot(d[1], d[2])
      local home = d[3] == root
      K.rect(dx-2, dy-3, 5, 7, {10,9,16}) K.rect(dx-3, dy-2, 7, 5, {10,9,16})
      K.rect(dx-2, dy-2, 5, 5, home and "gold" or {126,130,150})
    end
  end
  local function shown(ev) return ev and (o.notes == "all" or ev.home) end
  if shown(o.after) and not same(o.after, o.now) then
    for _, n in ipairs(o.after.notes) do
      local dx, dy = spot(n[1], n[2])
      dx = floor(dx)
      for _, e in ipairs({{-5,-5,11,1}, {-5,5,11,1}, {-5,-5,1,11}, {5,-5,1,11}}) do K.rect(dx+e[1], dy+e[2], e[3], e[4], "bone") end
    end
  end
  if shown(o.now) then
    for _, n in ipairs(o.now.notes) do
      local dx, dy = spot(n[1], n[2])
      local name = names[n[3]%12]
      local tw = max(9, K.measure(name)+3)
      dx = floor(dx-tw/2)
      K.rect(dx-1, dy-7, tw+2, 14, {10,9,16}) K.rect(dx-2, dy-6, tw+4, 12, {10,9,16})
      K.rect(dx, dy-6, tw, 12, o.accent) K.rect(dx-1, dy-5, tw+2, 10, o.accent)
      K.rect(dx, dy-6, tw, 1, {255,255,255}, 0.6)
      K.text(name, dx+tw/2+0.5, dy-5, "dark", nil, "center", true)
    end
  end
end

-- One chord box, 46 wide and about 74 high.
function N.box(ev, x, y, accent, tag, lit, strings)
  strings = strings or 6
  local low, high = 99, 0
  for _, n in ipairs(ev.notes) do if n[2] > 0 then low = min(low, n[2]) end high = max(high, n[2]) end
  local base = high <= 4 and 1 or low
  local cw, ch = 7, 10
  local rows = max(4, high-base+1)
  ch = floor(40/rows)
  K.text(tag, x, y, lit and "ember" or "quiet")
  local label = ev.short or ev.label or ""
  K.text(label, x, y+13, "bone")
  local gx, gy = x+12, y+34
  if base > 1 then K.text(tostring(base), gx-4, gy+ch/2-5, "quiet", nil, "right")
  else K.rect(gx, gy-2, cw*(strings-1)+1, 2, "bone") end
  for i = 0, rows do K.rect(gx, gy+i*ch, cw*(strings-1)+1, 1, {120,122,140}) end
  for i = 0, strings-1 do K.rect(gx+i*cw, gy, 1, rows*ch+1, {120,122,140}) end
  local used = {}
  for _, n in ipairs(ev.notes) do
    used[n[1]] = true
    local dx = gx+(strings-n[1])*cw
    if n[2] == 0 then
      K.rect(dx-1, gy-7, 3, 1, accent) K.rect(dx-1, gy-3, 3, 1, accent) K.rect(dx-2, gy-6, 1, 3, accent) K.rect(dx+2, gy-6, 1, 3, accent)
    else
      local dy = gy+(n[2]-base)*ch+floor(ch/2)
      K.rect(dx-1, dy-2, 4, 6, lit and accent or "bone") K.rect(dx-2, dy-1, 6, 4, lit and accent or "bone")
    end
  end
  for s = 1, strings do
    if not used[s] then
      local dx = gx+(strings-s)*cw
      for i = -1, 1 do K.rect(dx+i, gy-5+i, 1, 1, "dim") K.rect(dx+i, gy-5-i, 1, 1, "dim") end
    end
  end
end

return N
end

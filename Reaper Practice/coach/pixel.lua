-- The picture kit: pixel art, pixel type, panels and buttons.
-- Everything here is measured in art pixels. K.u is how many screen pixels one takes.
return function(here)
local dir = here.."art"..package.config:sub(1,1)
local A = dofile(dir.."art.lua")
local signs = dofile(here.."signs.lua")
local K = {u=1, w=640, h=420, t=0, buttons={}, rgb=A.rgb, focus=nil, keys=false, motion=true, lines=true}
local IMG = {bg0=12, bg1=13, bg2=14, bg3=15, actors=16, icons=17, big=18, body=19, bg4=21}
local FILE = {actors="actors.png", icons="icons.png", big="font_big.png", body="font_body.png"}
local loaded = {}
local floor, max, min = math.floor, math.max, math.min

local function image(name)
  if loaded[name] == nil then loaded[name] = gfx.loadimg(IMG[name], dir..(FILE[name] or name..".png")) >= 0 end
  return loaded[name] and IMG[name]
end
function K.load()
  local ok = true
  for _, n in ipairs({"actors", "icons", "big", "body"}) do ok = image(n) and ok end
  return ok
end

function K.begin(now, mx, my)
  K.u = max(1, floor(min(gfx.w/640, gfx.h/420)))
  K.w, K.h, K.t = floor(gfx.w/K.u), floor(gfx.h/K.u), now
  K.mx, K.my = mx/K.u, my/K.u
  K.buttons = {}
  gfx.mode = 4                                            -- hard pixel edges
end

local function put(img, sx, sy, sw, sh, x, y, k, alpha)
  local u = K.u*(k or 1)
  gfx.set(1, 1, 1, alpha or 1)
  gfx.blit(img, 1, 0, sx, sy, sw, sh, floor(x*K.u+0.5), floor(y*K.u+0.5), sw*u, sh*u)
end
local function set(c, a)
  if type(c) == "string" then c = A.rgb[c] end
  gfx.set(c[1]/255, c[2]/255, c[3]/255, a or 1)
end
function K.rect(x, y, w, h, c, a)
  set(c, a)
  local u = K.u
  local x0, y0 = floor(x*u+0.5), floor(y*u+0.5)
  gfx.rect(x0, y0, max(1, floor((x+w)*u+0.5)-x0), max(1, floor((y+h)*u+0.5)-y0), 1)
end

---------------------------------------------------------------- type

function K.measure(s, font)
  local g, w = A.fonts[font or "body"].g, 0
  for i = 1, #s do local c = g[s:byte(i)] or g[63] w = w+c[4] end
  return w
end
local function run(s, x, y, color, font)
  local f, img = A.fonts[font], image(font)
  if not img then return end
  local row = A.rows[color]*f.h
  for i = 1, #s do
    local b = s:byte(i)
    local c = f.g[b] or f.g[63]
    if b ~= 32 then put(img, c[1], row, c[2], f.h, x+c[3], y) end
    x = x+c[4]
  end
end
-- y is the top of the capital letters.
function K.text(s, x, y, color, font, align, flat)
  font = font or "body"
  local w = K.measure(s, font)
  if align == "center" then x = x-w/2 elseif align == "right" then x = x-w end
  x, y = floor(x+0.5), floor(y+0.5)-(font == "big" and 1 or 1)
  if not flat then run(s, x+1, y+1, "dark", font) end
  run(s, x, y, color or "bone", font)
  return w
end
function K.wrap(s, x, y, width, color, maxLines)
  local line, n = "", 1
  for word in s:gmatch("%S+") do
    local try = line == "" and word or line.." "..word
    if K.measure(try) > width and line ~= "" then
      if maxLines and n == maxLines then K.text(line.."...", x, y, color) return y+14 end
      K.text(line, x, y, color)
      y, line, n = y+14, word, n+1
    else line = try end
  end
  K.text(line, x, y, color)
  return y+14
end

---------------------------------------------------------------- pictures

function K.icon(name, x, y, k, alpha)
  local r = A.icons[name]
  if image("icons") then put(IMG.icons, r[1], r[2], r[3], r[4], x, y, k, alpha) end
end
function K.iconSize(name) local r = A.icons[name] return r[3], r[4] end
-- x is the middle and y the feet.
function K.actor(name, frame, x, y, alpha)
  local r = A.actors[name]
  if image("actors") then put(IMG.actors, r[1]+(frame%4)*r[3], r[2], r[3], r[4], x-r[3]/2, y-r[4], 1, alpha) end
end
function K.actorSize(name) local r = A.actors[name] return r[3], r[4] end

-- A scene: four layers that drift past each other. It fills x, y, w, h.
-- low: which part of the picture sits at the bottom edge (360 is its foot).
function K.scene(n, x, y, w, h, low, shade)
  local img = image("bg"..n)
  if not img then K.rect(x, y, w, h, {20,22,34}) return end
  local k = math.ceil(max(w*K.u/688, h*K.u/360))/K.u       -- whole screen pixels, as small as will cover
  local sw, sh = w/k, h/k
  local top = max(0, min(360-sh, (low or 360)-sh))
  local sway = K.motion and math.sin(K.t*0.11) or 0
  for layer = 0, 3 do
    local sx = floor((704-sw)/2+sway*layer*2.6)
    sx = max(0, min(704-sw, sx))
    gfx.set(1, 1, 1, 1)
    gfx.blit(img, 1, 0, sx, layer*360+top, sw, sh, floor(x*K.u), floor(y*K.u), math.ceil(w*K.u), math.ceil(h*K.u))
  end
  K.weather(n, x, y, w, h)
  if shade then K.rect(x, y, w, h, {6,6,14}, shade) end
  if K.lines then
    gfx.set(0, 0, 0, 0.13)
    for row = 0, floor(h)-1, 2 do gfx.rect(floor(x*K.u), floor((y+row)*K.u), floor(w*K.u), K.u, 1) end
  end
end

-- Sparks, drifting motes and rain. Each speck is worked out from the clock.
function K.weather(n, x, y, w, h)
  if not K.motion then return end
  local t = K.t
  local count = floor(w*h/5200)
  for i = 1, count do
    local a, b, c = (i*0.6180)%1, (i*0.7548)%1, (i*0.5698)%1
    if n == 1 then
      local life = (t*(0.10+b*0.13)+c)%1
      local px, py = (a*w+math.sin(t*1.3+i)*7+life*22)%w, h*(1-life)
      K.rect(x+px, y+py, b > 0.8 and 2 or 1, b > 0.8 and 2 or 1, life < 0.4 and "gold" or "ember", (1-life)*0.9)
    elseif n == 2 then
      local px, py = (a*w+math.sin(t*0.3+i*2)*14)%w, (b*h+math.sin(t*0.23+i)*9)%h
      K.rect(x+px, y+py, 1, 1, "teal", 0.25+0.5*(0.5+0.5*math.sin(t*(0.7+c)+i)))
    elseif n == 3 then
      local life = (t*(1.5+b*0.8)+c)%1
      local px, py = ((a*(w+60))-life*26)%w, h*life
      K.rect(x+px, y+py, 1, min(h-py, 5+b*4), "ice", 0.12+b*0.18)
    elseif i <= count/3 then
      local tw = math.sin(t*(0.8+c*1.5)+i*3)
      if tw > 0.55 then K.rect(x+a*w, y+b*h*0.42, 1, 1, "bone", (tw-0.55)*1.8) end
    end
  end
  if n == 3 then                                          -- far lightning: slow and dim, never a strobe
    local cycle = t%13
    if cycle < 1.2 then K.rect(x, y, w, h*0.6, "ice", 0.10*math.sin(cycle/1.2*math.pi)) end
  end
end

---------------------------------------------------------------- panels, meters, buttons

function K.panel(x, y, w, h, accent, alpha)
  K.rect(x+2, y+2, w, h, {0,0,0}, 0.35)
  K.rect(x+1, y, w-2, h, {10,9,18}, alpha or 0.93)
  K.rect(x, y+1, 1, h-2, {10,9,18}, alpha or 0.93) K.rect(x+w-1, y+1, 1, h-2, {10,9,18}, alpha or 0.93)
  local e = {74,74,100}
  K.rect(x+2, y+1, w-4, 1, e) K.rect(x+2, y+h-2, w-4, 1, {44,44,64})
  K.rect(x+1, y+2, 1, h-4, e) K.rect(x+w-2, y+2, 1, h-4, {44,44,64})
  if accent then
    for _, p in ipairs({{0,0,1,1}, {w-1,0,-1,1}, {0,h-1,1,-1}, {w-1,h-1,-1,-1}}) do
      local cx, cy = x+p[1], y+p[2]
      K.rect(p[3] > 0 and cx+1 or cx-6, cy+p[4], 6, 1, accent)
      K.rect(cx+p[3], p[4] > 0 and cy+1 or cy-6, 1, 6, accent)
    end
  end
end

function K.meter(x, y, w, h, part, color, notches)
  part = max(0, min(1, part))
  K.rect(x, y, w, h, {8,8,16})
  K.rect(x+1, y+1, w-2, h-2, {38,38,56})
  local fill = floor((w-2)*part+0.5)
  if fill > 0 then
    K.rect(x+1, y+1, fill, h-2, color)
    K.rect(x+1, y+1, fill, 1, {255,255,255}, 0.45)
    if h > 4 then K.rect(x+1, y+h-2, fill, 1, {0,0,0}, 0.3) end
  end
  for i = 1, (notches or 1)-1 do K.rect(x+floor(w*i/notches), y+1, 1, h-2, {8,8,16}) end
end

-- A sign from signs.lua, ten wide and ten high.
function K.sign(name, x, y, color, flat)
  x, y = floor(x+0.5), floor(y+0.5)
  if not flat then for _, q in ipairs(signs[name]) do K.rect(x+q[1]+1, y+q[2]+1, q[3], 1, "dark") end end
  for _, q in ipairs(signs[name]) do K.rect(x+q[1], y+q[2], q[3], 1, color) end
end

-- o: w, sign (its picture, before the words), on (lit), color, id, off (greyed out), big (tall), flat (text only)
function K.button(label, x, y, go, o)
  o = o or {}
  local h = o.h or 19
  local lead = o.sign and (label == "" and 10 or 14) or 0  -- what the sign takes
  local w = o.w or K.measure(label)+lead+14
  local id = o.id or label
  local over = K.mx >= x and K.mx < x+w and K.my >= y and K.my < y+h
  local lit = not o.off and (over or K.keys and K.focus == id)
  local c = o.color or "ember"
  local rgb = A.rgb[c]
  if not o.flat then
    K.rect(x+1, y, w-2, h, {8,8,16}) K.rect(x, y+1, w, h-2, {8,8,16})
    if o.on then
      K.rect(x+1, y+1, w-2, h-2, rgb)
      K.rect(x+1, y+1, w-2, 1, {255,255,255}, 0.55) K.rect(x+1, y+h-3, w-2, 2, {0,0,0}, 0.28)
    else
      local face = lit and {70,70,100} or {40,40,60}
      K.rect(x+1, y+1, w-2, h-2, face, o.off and 0.5 or 1)
      K.rect(x+1, y+1, w-2, 1, {255,255,255}, lit and 0.4 or 0.18) K.rect(x+1, y+h-3, w-2, 2, {0,0,0}, 0.3)
    end
    if lit then
      K.rect(x+1, y-1, w-2, 1, c) K.rect(x+1, y+h, w-2, 1, c) K.rect(x-1, y+1, 1, h-2, c) K.rect(x+w, y+1, 1, h-2, c)
    end
  end
  local tc = o.off and "dim" or o.on and "dark" or o.flat and (lit and "gold" or "bone") or "bone"
  if o.sign then K.sign(o.sign, x+(w-lead-K.measure(label))/2, y+floor((h-10)/2), tc, o.on) end
  K.text(label, o.flat and x or x+(w+lead)/2, y+floor((h-10)/2), tc, o.font, not o.flat and "center" or nil, o.on)
  if not o.off then K.buttons[#K.buttons+1] = {x=x, y=y, w=w, h=h, go=go, id=id, twice=o.twice} end
  return x+w+4, lit, w
end
-- A clickable area with no picture of its own.
function K.area(id, x, y, w, h, go, twice)
  local over = K.mx >= x and K.mx < x+w and K.my >= y and K.my < y+h
  K.buttons[#K.buttons+1] = {x=x, y=y, w=w, h=h, go=go, id=id, twice=twice}
  return over or K.keys and K.focus == id
end

function K.at(mx, my)
  for i = #K.buttons, 1, -1 do
    local b = K.buttons[i]
    if mx >= b.x and mx < b.x+b.w and my >= b.y and my < b.y+b.h then return b end
  end
end
function K.focused()
  for _, b in ipairs(K.buttons) do if b.id == K.focus then return b end end
end
-- Moves the keyboard focus to the nearest button in a direction.
function K.move(dx, dy)
  local from = K.focused()
  if not from then K.focus = K.buttons[1] and K.buttons[1].id return end
  local best, score
  local fx, fy = from.x+from.w/2, from.y+from.h/2
  for _, b in ipairs(K.buttons) do
    local bx, by = b.x+b.w/2-fx, b.y+b.h/2-fy
    local along, across = bx*dx+by*dy, math.abs(bx*dy)+math.abs(by*dx)
    if along > 3 and b ~= from then
      local s = along+across*2.5
      if not score or s < score then best, score = b, s end
    end
  end
  if best then K.focus = best.id end
end

return K
end

-- The player's tuning: where it is kept, and the screen that sets it. The levels stay written in
-- C standard. Songs and levels are moved in pitch until their frets fit the guitar.
return function(E)
local r = reaper
local K, ui, L = E.K, E.ui, E.songs.lib
local X = {}
local floor, max, min = math.floor, math.max, math.min
local from                                                -- the screen it was opened from

-- String 1, the highest, first.
local standard = {64, 59, 55, 50, 45, 40}
local presets = {}
for down = 0, 5 do
  local t = {}
  for s, p in ipairs(standard) do t[s] = p-down end
  presets[#presets+1] = t
end
for down = 0, 5 do
  local t = {}
  for s, p in ipairs(standard) do t[s] = p-down-(s == 6 and 2 or 0) end
  presets[#presets+1] = t
end

local function same(a, b)
  for s = 1, 6 do if a[s] ~= b[s] then return false end end
  return true
end
function X.name(t) return L.tuningName({tuning=t or L.guitar}) end

local function read(s)
  local t = {}
  for p in s:gmatch("[^,]+") do t[#t+1] = math.tointeger(tonumber(p) or -1) end
  if #t ~= 6 then return end
  for _, p in ipairs(t) do if p < 24 or p > 76 then return end end
  return t
end
L.guitar = read(r.GetExtState(E.EXT, "tuning")) or L.guitar

function X.set(t)
  L.guitar = {table.unpack(t)}
  r.SetExtState(E.EXT, "tuning", table.concat(t, ","), true)
end

function X.open()
  if E.cur().project and E.playing() then E.stop() end
  from = ui.screen
  ui.screen, K.focus = "tuning", "tuned"
end
function X.close()
  ui.screen, K.focus = from or "title", nil
  if from == "import" then E.songs.refit() else E.songs.matchLevel(true) end
end

function X.draw()
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  K.button("Back", 10, 10, X.close, {id="back", sign="back"})
  K.text("YOUR TUNING", K.w/2, 16, "gold", "big", "center")
  local pw = min(560, K.w-20)
  local x, y = floor((K.w-pw)/2), 44
  K.panel(x, y, pw, 312, "gold")
  K.text("How your guitar is tuned: "..X.name(), x+16, y+12, "gold")
  local each = floor((pw-32+6)/3)
  y = y+32
  for i, t in ipairs(presets) do
    K.button(X.name(t), x+16+(i-1)%3*each, y+(i-1)//3*25, function() X.set(t) end, {w=each-6, h=21, on=same(t, L.guitar), color="gold", id="preset"..i})
  end
  y = y+110
  K.text("Or string by string, lowest first", x+16, y, "gold")
  y = y+20
  local w = floor((pw-32)/6)
  for i = 1, 6 do
    local s = 7-i
    local mid = x+16+(i-1)*w+floor(w/2)
    local function by(n)
      local t = {table.unpack(L.guitar)}
      t[s] = max(24, min(76, t[s]+n))
      X.set(t)
    end
    K.button("+", mid-13, y, function() by(1) end, {w=26, id="up"..s})
    K.text(L.noteName(L.guitar[s])..(L.guitar[s]//12-1), mid, y+27, "bone", "big", "center")
    K.button("-", mid-13, y+44, function() by(-1) end, {w=26, id="down"..s})
  end
  y = y+76
  K.wrap("The band goes up or down to match this tuning, in songs you import and in the levels. The sheet music of the levels stays in C standard.",
    x+16, y, pw-32, "bone", 2)
  K.button("Done", x+pw/2-60, y+36, X.close, {w=120, h=24, on=true, color="gold", id="tuned", sign="check"})
  if not K.focus then K.focus = "tuned" end
end

return X
end

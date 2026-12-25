-- Scrolls the sheet music. By itself it stays with REAPER's playhead. The mouse wheel, Page up, Page down and
-- the bar at the side look elsewhere, until the playhead is moved or started, or Back to playhead is pressed.
return function(E)
local K, r = E.K, reaper
local V = {}
local floor, max, min, abs, exp = math.floor, math.max, math.min, math.abs, math.exp
local SHEET = 22                                          -- the picture the page is drawn on, so that half lines are cut off
local s = {total=0, slots=1}                              -- at: the line at the top, counted from 1, with a fraction while it moves
local box, held, dragging

local function limit(v) return max(1, min(s.total-s.slots+1, v)) end
local function long() return s.total > s.slots end
local function look(to)                                   -- away from the playhead
  if not long() then return end
  s.goal, s.free = limit(to), true
end
function V.follow() s.free = false end
function V.page(by) look((s.free and s.goal or floor(s.at+0.5))+by*s.slots) end

-- Called before the page is drawn. x, y, w, h: where it is, in art pixels. on: false while something covers it.
function V.input(x, y, w, h, on)
  box = {x=x, y=y, w=w, h=h}
  local wheel = gfx.mouse_wheel or 0
  gfx.mouse_wheel = 0
  local down = gfx.mouse_cap&1 ~= 0
  if not on or not long() then held, dragging = down, false return end
  if wheel ~= 0 then look((s.free and s.goal or s.at)-wheel/120) end
  local size = max(12, h*s.slots/s.total)
  local over = K.mx >= x+w-8 and K.mx < x+w+2 and K.my >= y and K.my < y+h
  if down and not held and over then dragging = true end
  if not down then dragging = false end
  held = down
  if dragging then look(1+(K.my-y-size/2)/max(1, h-size)*(s.total-s.slots)) end
  s.over = over or dragging
end

-- Says which line of music is at the top now, and gives a function for what to draw at each line from there.
-- o: id (changes with the music), now (the line with the playhead), first and final (the lines being practiced), total,
-- slots (how many fit), turn (they repeat), playing, pos (the playhead).
function V.place(o)
  local time = r.time_precise()
  local dt = min(0.1, time-(s.time or time))
  local n = o.final-o.first+1
  local id = table.concat({o.id, o.first, o.final, o.total, o.slots}, " ")
  local fresh = s.id ~= id
  s.total, s.slots, s.time = o.total, o.slots, time
  if fresh or o.playing and not s.playing or not o.playing and o.pos ~= s.pos then s.free = false end
  -- In a loop that doesn't fit, its first line comes after its last one.
  local round = o.turn and o.playing and n > o.slots and not s.free
  if fresh or not round then s.turned = false end
  if s.free then s.goal = limit(s.goal)
  else
    local goal = o.now-(o.slots > 2 and 1 or 0)
    if round then goal = max(o.first, goal) else goal = max(o.first, min(goal, o.final-o.slots+1)) end
    if round and s.round and s.now >= o.final-1 and o.now <= o.first+1 and o.now < s.now and not fresh then
      s.at, s.turned = s.at-n, true
    end
    s.goal = goal
  end
  if fresh or not K.motion or dragging then s.at = s.goal
  else
    s.at = s.goal+max(-2, min(2, s.at-s.goal))*exp(-dt*9)
    if abs(s.at-s.goal) < 0.004 then s.at = s.goal end
  end
  if s.at == s.goal then s.turned = false end
  if not round then s.at = limit(s.at) end
  s.id, s.now, s.pos, s.playing, s.round = id, o.now, o.pos, o.playing, round
  local turned = s.turned
  return s.at, function(v)
    if round and (v > o.final or turned and v < o.first) then return o.first+(v-o.first)%n end
    if v >= 1 and v <= o.total then return v end
  end
end

-- Everything between these two is drawn on a sheet of w by h, which is then put at x, y.
function V.open(w, h)
  w, h = floor(w), floor(h)
  if s.w ~= w or s.h ~= h then s.w, s.h = w, h gfx.setimgdim(SHEET, w, h) end
  gfx.dest = SHEET
end
function V.close(x, y)
  gfx.dest = -1
  local mode = gfx.mode
  gfx.mode = 2|4                                          -- as it is: no see-through, no smoothing
  gfx.set(1, 1, 1, 1)
  gfx.blit(SHEET, 1, 0, 0, 0, s.w, s.h, floor(x), floor(y), s.w, s.h)
  gfx.mode = mode
end

-- Called after the page is drawn: the bar at the side, and the way back.
function V.draw()
  if not long() then return end
  local x, size = box.x+box.w-4, max(12, box.h*s.slots/s.total)
  local part = max(0, min(1, (s.at-1)/(s.total-s.slots)))
  K.rect(x, box.y, 4, box.h, {206,202,192})
  K.rect(x, box.y+(box.h-size)*part, 4, size, s.over and "gold" or {120,120,160})
  K.rect(x, box.y+(box.h-2)*max(0, min(1, (s.now-0.5)/s.total)), 4, 2, "ember")
  if s.free then
    local w = K.measure("Back to playhead")+14
    K.button("Back to playhead", box.x+box.w-w-10, box.y+4, V.follow, {on=true, color="gold", id="follow"})
  end
end

return V
end

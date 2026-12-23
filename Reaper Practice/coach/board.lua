-- The practice board: levels and songs the player wants to practice, is practicing, or is done with.
-- It is kept in Projects/practice board.txt, with tabs between the fields: column, what (level or song), its
-- key (like rhythm_3, or the song's folder), its place, and an empty field that shows the line is whole. Changes are
-- added at the end, so the last line for a level or song counts. The column "-" is one that was taken off.
return function(E, here)
local r = reaper
local K, G, M, ui = E.K, E.G, E.M, E.ui
local W = dofile(here.."worlds.lua")
local sep = package.config:sub(1,1)
local DIR = here:gsub("coach[/\\]$", "").."Projects"
local FILE = DIR..sep.."practice board.txt"
local X = {}
local floor, max, min = math.floor, math.max, math.min

local COLUMNS = {{"want", "Want to practice", "teal"}, {"now", "Practicing", "ember"}, {"done", "Done", "gold"}}
local EMPTY = {want="Nothing here yet. Add a level or a song.", now="Drag a card here when you start on it.", done="Drag a card here when you have it down."}
local CARD, STEP = 44, 48                                 -- a card's height, and from one to the next

---------------------------------------------------------------- what is on the board

local cards                                               -- by what and key: {column, what, key, place}
local lists = {}                                          -- by column, in order
local pages = {want=1, now=1, done=1}

local function sort()
  for _, c in ipairs(COLUMNS) do lists[c[1]] = {} end
  for _, card in pairs(cards) do table.insert(lists[card.column], card) end
  for _, list in pairs(lists) do
    table.sort(list, function(a, b) if a.place ~= b.place then return a.place < b.place end return a.what..a.key < b.what..b.key end)
  end
end
local cut                                                 -- a crash left the last line without its end
local function load()
  if cards then return end
  cards = {}
  for _, c in ipairs(COLUMNS) do lists[c[1]] = {} end
  local f = io.open(FILE, "rb")
  if not f then return end
  local data = f:read("a") or ""
  f:close()
  cut = data ~= "" and data:sub(-1) ~= "\n"
  for line in data:gmatch("[^\r\n]+") do
    local column, what, key, place = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t$")
    place = tonumber(place)
    if place then cards[what.."\t"..key] = lists[column] and {column=column, what=what, key=key, place=place} or nil end
  end
  sort()
end
local function get(what, key) load() return cards[what.."\t"..key] end

-- Puts a level or song in a column, or takes it off with "-". at is its number there, the top if left out.
local function put(what, key, column, at)
  load()
  local place = 0
  if column ~= "-" then
    local others = {}
    for _, c in ipairs(lists[column]) do if c.what ~= what or c.key ~= key then others[#others+1] = c end end
    at = max(1, min(at or 1, #others+1))
    local above, below = others[at-1], others[at]
    place = above and below and (above.place+below.place)/2 or above and above.place+1 or below and below.place-1 or 0
  end
  r.RecursiveCreateDirectory(DIR, 0)
  local f = io.open(FILE, "ab")
  local ok = f and f:write(cut and "\n" or "", table.concat({column, what, key, string.format("%.17g", place), "\n"}, "\t"))
  if f then ok = f:close() and ok end
  if not ok then E.say("The board could not be saved. Check that the Projects folder can be written to.") return false end
  cut = false
  cards[what.."\t"..key] = column ~= "-" and {column=column, what=what, key=key, place=place} or nil
  sort()
  return true
end

local function levelOf(key)
  local world, n = key:match("^(%a+)_(%d+)$")
  for _, w in ipairs(M.workouts) do if w.key == world then return w.levels[tonumber(n)] end end
end

---------------------------------------------------------------- the question where something goes

local asking                                              -- {what, key, title}, over any screen
function X.asking() return asking ~= nil end
function X.shut()
  if asking then K.focus = asking.focus end
  asking = nil
end
local function ask(what, key, title)
  local card = get(what, key)
  asking = {what=what, key=key, title=title, focus=K.focus}
  K.focus = "board_"..(card and card.column or "want")
end
function X.askLevel(level) ask("level", level.key.."_"..level.level, level.title.." "..level.level..", "..level.name) end
function X.askSong(folder, title) ask("song", folder, title) end
function X.hasLevel(level) return get("level", level.key.."_"..level.level) ~= nil end
function X.hasSong(folder) return get("song", folder) ~= nil end
function X.button(on, x, y, go, h) return K.button("Board", x, y, go, {id="board", sign="board", on=on, color="gold", h=h}) end

function X.drawAsk()
  if not asking then return end
  local a, card = asking, get(asking.what, asking.key)
  K.buttons = {}
  K.rect(0, 0, K.w, K.h, {6,6,14}, 0.62)
  local w, h = 300, card and 182 or 156
  local x, y = floor((K.w-w)/2), floor((K.h-h)/2)
  K.panel(x, y, w, h, "gold", 1)
  K.text("PRACTICE BOARD", K.w/2, y+13, "gold", "big", "center")
  K.text(E.songs.fitText(a.title, w-28), K.w/2, y+31, "bone", nil, "center")
  local by = y+50
  for _, c in ipairs(COLUMNS) do
    local on = card and card.column == c[1]
    K.button(c[2], x+50, by, function()
      if on or put(a.what, a.key, c[1]) then X.shut() end
      if not on and get(a.what, a.key) then E.say("On your practice board, under "..c[2]..".") end
    end, {w=200, h=21, id="board_"..c[1], on=on, color=c[3], sign=on and "check" or nil})
    by = by+25
  end
  if card then
    K.button("Take off the board", x+50, by, function() if put(a.what, a.key, "-") then X.shut() end end, {w=200, h=21, id="board_off", sign="clear"})
    by = by+25
  end
  K.button("Cancel", x+110, by+4, X.shut, {w=80, id="board_cancel"})
end

---------------------------------------------------------------- the board

function X.open()
  load()
  for _, card in pairs(cards) do if card.what == "song" then E.songs.ready() break end end
  ui.screen, K.focus, ui.status = "board", nil, nil
end

-- What a card says: its name, the line under it, its color, and what opens it.
local function show(card)
  if card.what == "level" then
    local l = levelOf(card.key)
    if l then return l.name, l.title:gsub("Dyads and triads", "Dyads"):gsub("Theory and jazz", "Theory").." "..l.level, W[l.key].color, function() E.startLevel(l) end, l end
  else
    local song = E.songs.get(card.key)
    if song then return song.title, song.artist ~= "" and song.artist or "Song", "gold", function() E.songs.open(card.key) end end
  end
  return card.key, "Not found", "quiet", function() E.say("This song is no longer in the library. Press Move to take it off the board.") end
end

local held                                                -- the card under the mouse button: {card, x, y, dx, dy, moved}
local function face(card, x, y, w, lit)
  local name, under, color, _, level = show(card)
  K.panel(x, y, w, CARD, lit and "gold" or nil, 1)
  K.rect(x+4, y+5, 2, CARD-10, color == "quiet" and {120,120,140} or color)
  K.text(E.songs.fitText(name, w-20), x+12, y+8, "bone")
  local room = w-12-68
  if level then
    room = room-46
    for i = 1, 3 do K.icon(i <= G.stars(level) and "star" or "staroff", x+w-68-46+(i-1)*14, y+24) end
  end
  K.text(E.songs.fitText(under, room), x+12, y+27, "quiet")
end

function X.draw()
  load()
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  K.button("Back", 10, 10, function() ui.screen, K.focus = "title", nil end, {id="back", sign="back"})
  K.text("PRACTICE BOARD", K.w/2, 16, "gold", "big", "center")
  local bw = K.measure("Add a song")+28
  K.button("Add a song", K.w-10-bw, 10, function() E.songs.enterList() end, {w=bw, id="addsong", sign="songs"})
  local lw = K.measure("Add a level")+28
  K.button("Add a level", K.w-14-bw-lw, 10, function() ui.screen, K.focus = "map", nil end, {w=lw, id="addlevel", sign="levels"})

  local wide = min(K.w-20, 1100)
  local cw = floor((wide-12)/3)
  local left, top = floor((K.w-wide)/2), 38
  local tall = K.h-top-10
  local fits = max(1, (tall-32-24)//STEP)
  local down = gfx.mouse_cap&1 ~= 0
  if held and (math.abs(K.mx-held.x)+math.abs(K.my-held.y) > 4) then held.moved = true end
  local over, spot, line                                  -- where a held card would land
  local first

  for i, c in ipairs(COLUMNS) do
    local x = left+(i-1)*(cw+6)
    local list = lists[c[1]]
    K.panel(x, top, cw, tall, c[3])
    K.text(c[2]:upper(), x+12, top+12, c[3])
    K.text(tostring(#list), x+cw-12, top+12, "quiet", nil, "right")
    local count = max(1, math.ceil(#list/fits))
    local inside = K.mx >= x and K.mx < x+cw+6 and K.my >= top
    local wheel = gfx.mouse_wheel or 0
    if inside and wheel ~= 0 then pages[c[1]] = pages[c[1]]+(wheel < 0 and 1 or -1) gfx.mouse_wheel = 0 end
    local page = max(1, min(count, pages[c[1]]))
    pages[c[1]] = page
    local shown = 0
    for n = 1, fits do
      local at = (page-1)*fits+n
      local card = list[at]
      if card then
        shown = n
        local cy = top+30+(n-1)*STEP
        local id = c[1]..n
        if held and held.moved and held.card == card then K.rect(x+6, cy, cw-12, CARD, {8,8,16}, 0.6)
        else
          local _, _, _, go = show(card)
          -- With the mouse a card opens when the button comes up, because it may be dragged first.
          local lit = K.area(id, x+6, cy, cw-12-68, CARD, function()
            if gfx.mouse_cap&1 ~= 0 then held = {card=card, x=K.mx, y=K.my, dx=K.mx-x-6, dy=K.my-cy} else go() end
          end)
          face(card, x+6, cy, cw-12, lit)
          K.button("Move", x+cw-6-66, cy+21, function()
            local name = show(card)
            ask(card.what, card.key, name)
          end, {w=60, id="move_"..id, sign="board"})
          first = first or id
        end
      end
    end
    if #list == 0 then K.wrap(EMPTY[c[1]], x+12, top+36, cw-24, "quiet", 3) end
    if count > 1 then
      local by = top+tall-24
      K.button("", x+8, by, function() pages[c[1]] = page-1 end, {id="earlier_"..c[1], sign="previous", off=page == 1})
      K.text(page.." of "..count, x+cw/2, by+5, "quiet", nil, "center")
      K.button("", x+cw-32, by, function() pages[c[1]] = page+1 end, {id="later_"..c[1], sign="next", off=page == count})
    end
    if held and held.moved and inside then
      local n = max(0, min(shown, floor((K.my-top-30)/STEP+0.5)))
      over, spot = c[1], (page-1)*fits+n+1
      line = {x+6, top+30+n*STEP-3, cw-12}
    end
  end

  if held then
    if not down then
      local h = held
      held = nil
      if not h.moved then local _, _, _, go = show(h.card) go() return end
      if over then
        -- its own old place in the list does not count
        for n, card in ipairs(lists[over]) do if card == h.card and n < spot then spot = spot-1 break end end
        if lists[over][spot] ~= h.card then put(h.card.what, h.card.key, over, spot) end
      end
    elseif held.moved then
      if line then K.rect(line[1], line[2], line[3], 2, "gold") end
      face(held.card, K.mx-held.dx, K.my-held.dy, cw-12, true)
    end
  end
  if not K.focus then K.focus = first or "addlevel" end
end

return X
end

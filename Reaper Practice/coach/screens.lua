-- Every screen of the game: title, map, stage, trophies, options and help.
return function(E, here)
local r = reaper
local K, G, M, st, ui, page = E.K, E.G, E.M, E.st, E.ui, E.page
local W = dofile(here.."worlds.lua")
local N = dofile(here.."neck.lua")(K, M)
local X = {}
local floor, max, min, sin = math.floor, math.max, math.min, math.sin
local fmt = string.format

local pick = {world=1, level=1}                           -- what the map points at
local walk = {}                                           -- where the guitarist stands on the map
local fxs = {}                                            -- XP that floats up
local news, newsAt

local function save(k, v) r.SetExtState(E.EXT, k, v, true) end
local function go(screen) ui.screen, K.focus, ui.status = screen, nil, nil end
local function lastLevel()
  local cur = E.cur()
  if cur.workout then return cur.workout end
  local key, n = r.GetExtState(E.EXT, "last"):match("^(%a+)|(%d+)$")
  for _, w in ipairs(M.workouts) do if w.key == key then return w.levels[tonumber(n)] end end
end
local function pointAt(level)
  for i, w in ipairs(M.workouts) do if w.key == level.key then pick.world, pick.level = i, level.level end end
end
pointAt(lastLevel() or M.workouts[1].levels[1])

local function start(level)
  if E.cur().project and E.playing() then E.stop() end
  pointAt(level)
  E.openWorkout(level)
end
E.startLevel = start
local function resume()
  local l = lastLevel()
  if not l then go("map") return end
  start(l)
end

local function short(w) return (w.title:gsub("Dyads and triads", "Dyads"):gsub("Theory and jazz", "Theory")) end
local function stars(n, x, y, gap)
  for i = 1, 3 do K.icon(i <= n and "star" or "staroff", x+(i-1)*(gap or 15), y) end
end
local function clock(s) return s >= 3600 and fmt("%d h %02d min", s//3600, s%3600//60) or fmt("%d min", s//60) end

local function rankBar(x, y, w)
  local _, name, part, after = G.rank()
  K.text(name, x, y, "gold")
  local s = after and fmt("%d / %d XP", G.xp, after[1]) or fmt("%d XP", G.xp)
  K.text(s, x+w, y, "quiet", nil, "right")
  K.meter(x, y+14, w, 7, part, K.rgb.gold)
end

local function back(where)
  K.button("Back", 10, 10, function() go(where or "title") end, {id="back", sign="back"})
end

---------------------------------------------------------------- title

-- The Metal Drum Browser is a script of its own, with its own window. If it is open already, this closes it.
local sep = package.config:sub(1,1)
local drums = here:gsub("coach[/\\]$", "").."Metal Drum Browser"..sep.."Metal Drum Browser.lua"
local function openDrums()
  local id = r.AddRemoveReaScript(true, 0, drums, true)
  if id and id > 0 then r.Main_OnCommand(id, 0) else E.say("The drums did not open. You can also find them under Insert in REAPER's menu.") end
end

local function title()
  K.scene(0, 0, 0, K.w, K.h, 360)
  local cx = floor(K.w/2)
  local a, ah = K.iconSize("logo1")
  local b, c = K.iconSize("logo2"), K.iconSize("logo3")
  local bob = K.motion and floor(sin(K.t*1.4)*2+0.5) or 0
  local lx, ly = floor(cx-(a+b+c+8)/2), floor(K.h*0.10)+bob
  K.icon("logo1", lx, ly) K.icon("logo2", lx+a+4, ly) K.icon("logo3", lx+a+b+8, ly)

  local l = lastLevel()
  local x, y, w = cx-110, floor(K.h*0.10)+ah+22, 220
  local streak = G.streakNow()
  local items = {
    {l and "Continue: "..short(l).." "..l.level or "Start playing", resume, "continue", "play", true},
    {"Practice board", function() E.board.open() end, "board", "board"},
    {"Pick a level", function() if l then pointAt(l) end walk.x = nil go("map") end, "map", "levels"},
    {"Song library", function() E.songs.enterList() end, "songs", "songs"},
    {"Metal drums", openDrums, "drums", "drums"},
    {"Trophies", function() go("trophies") end, "trophies", "trophy"},
    {"Options", function() ui.from = "title" go("options") end, "options", "options"},
    {"How to play", function() go("help") end, "help", "help"},
  }
  K.panel(x-10, y-10, w+20, #items*25+17, "gold")
  if not K.focus then K.focus = "continue" end
  for i, it in ipairs(items) do
    local by = y+(i-1)*25
    local _, lit = K.button(it[1], x, by, it[2], {w=w, id=it[3], h=21, sign=it[4], on=it[5], color="gold"})
    if lit then K.icon("cursor", x-24+(K.motion and floor(sin(K.t*6)*1.5+0.5) or 0), by+2) end
  end
  local beat = K.motion and floor(K.t*2.4)%4 or 0
  K.actor("hero", beat, min(K.w-60, cx+160), K.h-24)

  K.panel(10, K.h-46, 210, 36)
  rankBar(20, K.h-38, 190)
  if streak > 0 then
    K.icon("flame", 230, K.h-36)
    K.text(streak == 1 and "1 day" or streak.." days in a row", 248, K.h-33, "bone")
  end
end

---------------------------------------------------------------- map

local function node(i, n, x0, w, top, tall)
  local px = x0+(i-1)*w/(n-1)
  local wave = ({0.62, 0.95, 0.52, 0.30, 0.66, 0.98, 0.60, 0.88})[i]
  return floor(px), floor(top+tall*wave)
end

local function map()
  local w = M.workouts[pick.world]
  local world, count = W[w.key], #w.levels
  K.scene(world.bg, 0, 0, K.w, K.h, 360, 0.18)
  back()
  local tab = floor(min(170, (K.w-90)/#M.workouts-6))
  local tx = floor(K.w-10-#M.workouts*(tab+6))
  for i, o in ipairs(M.workouts) do
    local wo = W[o.key]
    K.button(o.title, tx, 10, function()
      pick.world, pick.level = i, G.nextLevel(o).level walk.x = nil
    end, {w=tab, on=i == pick.world, color=wo.color, id="world"..i})
    local n = G.worldStars(o)
    K.meter(tx, 32, tab, 5, n/(3*#o.levels), K.rgb[wo.color])
    tx = tx+tab+6
  end
  K.text(world.name:upper(), 14, 46, world.color, "big")
  K.text(G.worldStars(w).." of "..3*count.." stars", 14, 60, "quiet")

  local ph = 112
  local top, tall = 150, K.h-ph-150-52
  local x0, wide = 52, K.w-52-84
  -- the boss waits at the end of the path
  local bx, by = node(count, count, x0, wide, top, tall)
  local beat = K.motion and floor(K.t*2.2)%4 or 0
  local done = G.clean(w.levels[count]) >= 2
  K.actor(world.boss, beat, bx+12, by-10, done and 0.35 or 1)
  for i = 1, count-1 do
    local ax, ay = node(i, count, x0, wide, top, tall)
    local cx, cy = node(i+1, count, x0, wide, top, tall)
    local steps = max(3, floor(math.sqrt((cx-ax)^2+(cy-ay)^2)/9))
    local lit = G.clean(w.levels[i]) >= 2
    for s = 2, steps-2 do
      local px, py = ax+(cx-ax)*s/steps, ay+(cy-ay)*s/steps+sin(s/steps*math.pi)*5
      K.rect(px-2, py-1, 5, 4, {8,8,16}) K.rect(px-1, py-1, 3, 2, lit and "gold" or {150,150,170})
    end
  end
  local suggested = G.nextLevel(w)
  for i, l in ipairs(w.levels) do
    local nx, ny = node(i, count, x0, wide, top, tall)
    local clean = G.clean(l) >= 2
    local boss = i == count
    local icon = boss and (clean and "boss_done" or "boss_on") or (clean and "node_done" or world.node)
    local iw = K.iconSize(icon)
    local lit = K.area("level"..i, nx-22, ny-18, 44, 52, function() pick.level = i end, function() start(l) end)
    if i == pick.level or lit then
      local c = i == pick.level and "bone" or {150,150,170}
      local z = floor(iw/2)+3
      for _, e in ipairs({{-z,-z,1,1}, {z,-z,-1,1}, {-z,z,1,-1}, {z,z,-1,-1}}) do
        K.rect(e[3] > 0 and nx+e[1] or nx+e[1]-6, ny+e[2], 7, 1, c) K.rect(nx+e[1], e[4] > 0 and ny+e[2] or ny+e[2]-6, 1, 7, c)
      end
    end
    K.icon(icon, nx-iw/2, ny-iw/2)
    if not boss then K.text(tostring(i), nx+1, ny-3, "bone", "big", "center") end
    stars(G.stars(l), nx-23, ny+(boss and 17 or 14))
    if l == suggested and not clean and i ~= pick.level then
      K.text(G.stars(l) == 0 and "Next" or "Go on", nx, ny-(boss and 30 or 26), "gold", nil, "center")
    end
  end
  -- the guitarist walks to the level you point at
  local gx, gy = node(pick.level, count, x0, wide, top, tall)
  gx, gy = gx-(pick.level == count and 62 or 0), gy-(pick.level == count and -14 or 16)
  if not walk.x or not K.motion then walk.x, walk.y = gx, gy end
  local moving = math.abs(gx-walk.x)+math.abs(gy-walk.y) > 2
  walk.x, walk.y = walk.x+(gx-walk.x)*0.18, walk.y+(gy-walk.y)*0.18
  K.actor("hero", beat, floor(walk.x+0.5), floor(walk.y-(moving and math.abs(sin(K.t*14))*6 or 0)+0.5))

  -- the card at the foot
  local l = w.levels[pick.level]
  local py = K.h-ph-8
  K.panel(10, py, K.w-20, ph, world.color)
  local right = 150
  K.text(w.title.." "..l.level, 24, py+12, world.color)
  K.text(l.name:upper(), 24, py+30, "bone", "big")
  K.wrap(world.about[l.level], 24, py+47, K.w-right-60, "bone", 2)
  local parts = {}
  for _, s in ipairs(l.sections) do parts[#parts+1] = s.title end
  K.text(fmt("%d to %d BPM", l.start, l.target), 24, py+ph-22, "gold")
  K.text(table.concat(parts, "  /  "), 24+100, py+ph-22, "quiet")
  local sx = K.w-20-right
  stars(G.stars(l), sx+38, py+12, 24)
  K.button(G.stars(l) > 0 and "Play again" or "Start", sx, py+36, function() start(l) end,
    {w=right-6, h=30, on=true, color=world.color, id="start", sign="play"})
  local c = G.clean(l)
  K.text(c >= 2 and "Cleared" or c == 1 and "One clean run to go" or G.stars(l) == 1 and "Two clean runs to go" or "Not played yet",
    sx+(right-6)/2, py+72, "quiet", nil, "center")
  K.button("Board", sx, py+87, function() E.board.askLevel(l) end, {w=right-6, id="board", sign="board", on=E.board.hasLevel(l), color="gold"})
  if not K.focus then K.focus = "start" end
end

---------------------------------------------------------------- stage

local function describe(ev)
  if not ev then return "" end
  if ev.mute then return "Palm mute, open low C" end
  if ev.single then
    local how = ({bend="bend up a whole step", vibrato="vibrato", slide="slide in", hammer="hammer-on", pull="pull-off"})[ev.tech]
    return ev.label..", string "..ev.notes[1][1].." fret "..ev.notes[1][2]..(how and ", "..how or "")
  end
  local frets = {}
  for _, n in ipairs(ev.notes) do frets[#frets+1] = n[2] end
  local low, high = ev.notes[1][1], ev.notes[#ev.notes][1]
  if low-high+1 > #ev.notes then                          -- a string in between stays quiet
    local on = {}
    for i, n in ipairs(ev.notes) do on[i] = n[1] end
    return ev.label..", frets "..table.concat(frets, "-").." on strings "..table.concat(on, ", ", 1, #on-1).." and "..high
  end
  return ev.label..", frets "..table.concat(frets, "-").." on strings "..low.." to "..high
end

local nextOf = {all="home", home="hidden", hidden="all", auto="on", on="off", off="auto", stage="sheet", sheet="stage"}
local notesName = {all="All", home="C only", hidden="Hidden"}
local guideName = {auto="Auto", on="On", off="Off"}
local notesHelp = {all="Every note is shown.", home="Only C notes and C chords are shown. Play the rest from memory.", hidden="No notes are shown. Play from memory."}
local guideHelp = {auto="The guide guitar plays along while you learn, then leaves you alone.", on="The guide guitar plays your part with you.", off="You play alone with the band."}

local function turnNotes() st.notes = nextOf[st.notes] E.selectView() E.say(notesHelp[st.notes]) end
local function turnGuide() st.guide = nextOf[st.guide] E.say(guideHelp[st.guide]) end

local function drawFx(x, y)
  local now = r.time_precise()
  for _, p in ipairs(G.pop) do fxs[#fxs+1] = p end
  G.pop = {}
  for i = #fxs, 1, -1 do
    local age = now-fxs[i].at
    if age > 1.8 then table.remove(fxs, i)
    else
      local behind = 0
      for j = i+1, #fxs do if fxs[j].at-fxs[i].at < 0.5 then behind = behind+1 end end
      K.text(fxs[i].text, x, y-age*14-behind*12, "gold", "big", "center")
    end
  end
end

local function stage(cur)
  local w, sec = cur.workout, E.section()
  local world = W[w.key]
  local playing = E.playing()
  local at = st.qn or st.at                               -- playing, or where REAPER's cursor was put
  local rel = at and M.straight(sec, at-sec.startQN)
  local bar = rel and M.barAt(sec, rel) or 1
  local piece = sec.key == "piece"
  local sheet = st.view == "sheet"

  K.rect(0, 0, K.w, K.h, {13,12,22})
  local strip = 106
  K.scene(world.bg, 0, 0, K.w, strip, 322, 0.30)

  -- guitarist and boss, on the beat
  local frame
  if playing and st.qn then frame = ({2, 3, 0, 1})[floor((st.qn%1)*4)+1] or 0
  else frame = K.motion and floor(K.t*1.6)%2 or 0 end
  if not K.motion then frame = 0 end
  local bw = K.actorSize(world.boss)
  K.actor("hero", frame, 46, strip)
  local part = piece and rel and max(0, min(1, rel/(sec.endQN-sec.startQN))) or 0
  local beaten = piece and st.result
  if beaten then part = 1 end
  K.actor(world.boss, frame, K.w-bw/2-2, strip+(beaten and 34 or 6), beaten and 0.4 or piece and 1 or 0.45)
  drawFx(46, 34)

  -- the middle column of controls
  local x, right = 96, K.w-bw-8
  local y = 6
  local bx = K.button("Levels", x, y, function() if playing then E.stop() end pointAt(w) go("map") end, {id="map", sign="levels"})
  bx = E.board.button(E.board.hasLevel(w), bx, y, function() E.board.askLevel(w) end)
  K.text(short(w).." "..w.level, bx+6, y+5, world.color)
  local nx = bx+14+K.measure(short(w).." "..w.level)
  nx = nx+K.text(E.songs.fitText(w.name, right-54-nx), nx, y+5, "bone")+10
  if E.songs.pitch() ~= 0 then                            -- the page stays written in C standard
    local text = "For "..E.songs.tuningNow()
    if nx+K.measure(text) < right-54 then K.text(text, nx, y+5, "quiet") end
  end
  stars(G.stars(w), right-48, y+2)

  y = y+24 bx = x
  for i, s in ipairs(w.sections) do
    local label = s.key == "piece" and "Piece" or s.title
    bx = K.button(label, bx, y, function() E.pickSection(i) end, {on=i == st.section, color=world.color, w=62, id="section"..i})
  end
  local bpm, tw = E.bpm(), right-bx-6
  if tw > 90 then
    K.text(piece and w.sections[#w.sections].title:gsub("^Piece: ", "") or st.passes > 0 and "Loop "..(st.passes+1) or "Loop",
      right, y, "bone", nil, "right")
    if piece then K.meter(bx+6, y+13, tw, 6, 1-part, K.rgb.red, 4)
    else
      local len = sec.endQN-sec.startQN
      K.meter(bx+6, y+13, tw, 6, rel and max(0, min(1, rel/len)) or 0, K.rgb[world.color], #sec.bars)
    end
  end

  y = y+24 bx = x
  bx = K.button(playing and "Stop" or "Play", bx, y, E.toggle, {w=62, on=true, color=playing and "red" or "gold", id="play", sign=playing and "stop" or "play"})
  bx = K.button(E.recording() and "Stop" or "Record", bx, y, E.rec.open, {on=E.recording(), color="red", id="rec", sign=E.recording() and "stop" or "record"})
  bx = K.button("-5", bx+4, y, function() E.setTempo(bpm-5) end, {id="slower"})
  local tempoW = 86
  K.text(fmt("%.0f BPM", bpm), bx+tempoW/2-2, y, bpm >= w.target-0.5 and "gold" or "bone", nil, "center")
  K.meter(bx, y+13, tempoW-4, 6, (bpm-w.start+5)/(w.target-w.start+5), K.rgb.gold)
  bx = K.button("+5", bx+tempoW, y, function() E.setTempo(bpm+5) end, {id="faster"})
  K.text("Goal "..w.target, bx+2, y+5, "quiet")
  bx = bx+K.measure("Goal "..w.target)+10
  K.button(fmt("Played it clean %d/2", cur.clean), bx, y, E.cleanPass, {on=cur.clean == 2, color="gold", id="clean", sign="check"})

  y = y+24 bx = x
  if ui.pitch then E.songs.pitchRow(x, y) else
  bx = K.button("Notes: "..notesName[st.notes], bx, y, turnNotes, {id="notes"})
  bx = K.button("Guide: "..guideName[st.guide], bx, y, turnGuide, {id="guide"})
  bx = K.button("Auto speed: "..(st.ramp and "On" or "Off"), bx, y, function()
    st.ramp = not st.ramp
    E.say(st.ramp and "Build gets 5 BPM faster after every loop." or "The speed stays where you set it.")
  end, {id="ramp"})
  bx = K.button("Neck: "..(sheet and "Off" or "On"), bx, y, function() st.view = nextOf[st.view] save("view", st.view) end, {id="view"})
  bx = E.songs.pitchButton(bx, y)
  bx = K.button("Options", bx, y, function() ui.from = "stage" go("options") end, {id="more", sign="options"})
  end

  -- the foot: neck, chord boxes, and why
  local now, after
  local ahead = {}
  for _, ev in ipairs(sec.events) do
    if rel and ev.qn <= rel+1e-6 and rel < ev.qn+ev.len then now = ev end
    if ev.qn > (rel or -1)+1e-6 and not ev.mute then
      after = after or ev
      if #ev.notes > 1 and #ahead < 4 and not N.same(ev, ahead[#ahead]) then ahead[#ahead+1] = ev end
    end
  end
  local whyH = 36
  local neckH = sheet and 0 or 118
  local foot = K.h-whyH-neckH-4
  local u = K.u
  local sx, sy, sw, sh = 6, strip+3, K.w-12, foot-strip-7
  K.rect(sx-2, sy-2, sw+4, sh+4, {8,8,16}) K.rect(sx-1, sy-1, sw+2, sh+2, {96,88,84})
  gfx.mode = 0
  E.scroll.input(sx, sy, sw, sh, not st.result and not E.board.asking())
  page.draw({sec=sec, bar=bar, rel=rel, bpm=bpm, notes=st.notes, lines=sheet and 4 or 2, scroll=E.scroll, playing=playing}, sx*u, sy*u, sw*u, sh*u)
  gfx.mode = 4
  if not st.result then E.scroll.draw() end

  if not sheet then
    local ny = foot
    local visible = st.notes ~= "hidden"
    local list = {}
    if visible then
      if now and #now.notes > 1 and (st.notes == "all" or now.home) then list[1] = {now, "Now", true} end
      for _, ev in ipairs(ahead) do
        if #list < 3 and (st.notes == "all" or ev.home) and not (list[1] and #list == 1 and N.same(ev, list[1][1])) then
          list[#list+1] = {ev, (#list == 0 or #list == 1 and list[1][3]) and "Next" or "Then"}
        end
      end
    end
    local chords = false
    for _, ev in ipairs(sec.events) do if #ev.notes > 1 then chords = true break end end
    local boxW = chords and 3*62+8 or 0
    local neckW = K.w-12-boxW-(chords and 6 or 0)
    K.panel(6, ny, neckW, neckH-3)
    if visible then
      local a = now and (st.notes == "all" or now.home) and describe(now)
      K.text("Now", 14, ny+5, "ember")
      K.text(a or (bar < 1 and "Get ready" or "-"), 46, ny+5, "bone")
      if after and (st.notes == "all" or after.home) then
        local s = "Next  "..describe(after)
        if K.measure(s)+K.measure(a or "")+70 < neckW then K.text(s, neckW-4, ny+5, "quiet", nil, "right") end
      end
    else K.text("Playing from memory. Set Notes to All if you need a look.", 14, ny+5, "quiet") end
    N.board({sec=sec, now=now, after=after, notes=st.notes, accent=world.color == "ember" and "ember" or world.color},
      12, ny+20, neckW-12, neckH-3-24)
    if chords then
      local cx = 6+neckW+6
      K.panel(cx, ny, boxW, neckH-3)
      for i, b in ipairs(list) do N.box(b[1], cx+8+(i-1)*62, ny+7, world.color, b[2], b[3]) end
      if #list == 0 then K.text("From memory", cx+boxW/2, ny+50, "dim", nil, "center") end
    end
  end

  local wy = K.h-whyH-2
  K.panel(6, wy, K.w-12, whyH, world.color)
  local fresh = ui.status and r.time_precise() < ui.untilTime
  K.icon(world.pick, 13, wy+10)
  local barText = bar >= 1 and "Bar "..min(bar, #sec.bars).." of "..#sec.bars or "Get ready"
  K.text(barText, K.w-16, wy+13, "quiet", nil, "right")
  local width = K.w-12-34-K.measure(barText)-24
  if fresh then K.wrap(ui.status, 36, K.measure(ui.status) > width and wy+6 or wy+13, width, "gold", 2)
  else
    local why = sec.why[max(1, min(bar, #sec.why))]
    K.wrap(why, 36, K.measure(why) > width and wy+6 or wy+13, width, "bone", 2)
  end
end

-- After the piece: an honest answer earns the clean pass.
local function result(cur)
  local w, res = cur.workout, st.result
  local world = W[w.key]
  K.buttons = {}
  K.rect(0, 0, K.w, K.h, {6,6,14}, 0.62)
  local pw, ph = 380, 176
  local x, y = floor((K.w-pw)/2), floor((K.h-ph)/2)
  K.panel(x, y, pw, ph, "gold", 1)
  local cx, by = x+pw/2, y+ph-34
  local function shut() st.result = nil K.focus = nil end
  local function row(list)
    local total = -6
    for _, b in ipairs(list) do b.w = K.measure(b[1])+22 total = total+b.w+6 end
    local bx = floor(cx-total/2)
    for i, b in ipairs(list) do
      K.button(b[1], bx, by, b[2], {w=b.w, h=22, on=i == 1, color="gold", id="result"..i})
      bx = bx+b.w+6
    end
    if not K.focus or not K.focus:find("^result") then K.focus = "result1" end
  end
  stars(G.stars(w), cx-39, y+38, 31)
  if res.clear then
    K.text("LEVEL CLEAR", cx, y+18, "gold", "big", "center")
    K.text(w.title.." "..w.level..", "..w.name, cx, y+64, "bone", nil, "center")
    local list = M.workouts
    local after
    for _, o in ipairs(list) do if o.key == w.key then after = o.levels[w.level+1] end end
    K.text(after and "Two clean runs. You are ready for level "..after.level.."." or "Two clean runs. You have finished "..world.name..".",
      cx, y+84, "quiet", nil, "center")
    if after then K.text(after.name, cx, y+104, world.color, nil, "center") end
    row(after and {{"Next level", function() shut() start(after) end}, {"Levels", function() shut() pointAt(after) go("map") end}, {"Stay here", shut}}
      or {{"Levels", function() shut() go("map") end}, {"Stay here", shut}})
    return
  end
  K.text("PIECE COMPLETE", cx, y+18, "gold", "big", "center")
  local again = {"Play again", function() shut() E.play() end}
  local tempo = fmt("%.0f", res.tempo)
  if cur.clean >= 2 then
    K.text("Played at "..tempo.." BPM. This level is already cleared.", cx, y+68, "bone", nil, "center")
    row({again, {"Done", shut}})
  elseif res.tempo >= w.target-0.5 then
    K.text("You played it at "..tempo.." BPM, the goal tempo.", cx, y+68, "bone", nil, "center")
    K.text("Did you play it clean? You are the judge.", cx, y+90, "quiet", nil, "center")
    row({{"Yes, clean", function() shut() E.cleanPass() end}, {"Not quite", shut}, again})
  else
    K.text("You played it at "..tempo.." BPM. The goal is "..w.target..".", cx, y+68, "bone", nil, "center")
    K.text("A clean run counts at the goal tempo.", cx, y+90, "quiet", nil, "center")
    row({{"Again, 5 faster", function() shut() E.setTempo(min(w.target, res.tempo+5)) E.play() end}, again, {"Done", shut}})
  end
end

---------------------------------------------------------------- trophies, options, help

local function trophies()
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  back()
  K.text("TROPHIES", K.w/2, 16, "gold", "big", "center")
  K.panel(10, 38, K.w-20, 74, "gold")
  K.icon("skull", 24, 50)
  rankBar(48, 52, floor(K.w/2)-80)
  local _, _, _, after = G.rank()
  K.text(after and "Next rank: "..after[2] or "Top rank", 48, 84, "quiet")
  local sx = floor(K.w/2)+10
  for i, s in ipairs({{"Time played", clock(G.seconds())}, {"Loops finished", tostring(floor(G.count("loops")))},
      {"Days in a row", fmt("%d now, %d at best", G.streakNow(), G.count("best"))}}) do
    K.text(s[1], sx, 48+(i-1)*18, "quiet") K.text(s[2], K.w-26, 48+(i-1)*18, "bone", nil, "right")
  end
  local colW = floor((K.w-26)/3)
  local rowH = floor((K.h-126-10)/4)
  for i, m in ipairs(G.medals) do
    local x, y = 10+((i-1)%3)*(colW+3), 122+((i-1)//3)*rowH
    local has = G.has(m)
    K.panel(x, y, colW, rowH-5, has and "gold" or nil)
    K.icon("b_"..m[1]..(has and "" or "_off"), x+9, y+floor((rowH-5-24)/2))
    K.text(m[2], x+42, y+8, has and "gold" or "quiet")
    K.wrap(m[3], x+42, y+23, colW-50, has and "bone" or "dim", 3)
  end
end

local function options()
  local cur = E.cur()
  K.scene(cur.workout and W[cur.workout.key].bg or 0, 0, 0, K.w, K.h, 360, 0.5)
  back(ui.from)
  K.text("OPTIONS", K.w/2, 16, "gold", "big", "center")
  local pw = min(560, K.w-40)
  local x, y = floor((K.w-pw)/2), 44
  local rows = {
    {"Your tuning", "The band goes up or down to match your guitar.", E.tuning.name(), E.tuning.open},
    {"Moving scenery", "Sparks, rain and the guitarist's nodding.", K.motion and "On" or "Off", function() K.motion = not K.motion save("motion", K.motion and "1" or "0") end},
    {"Scan lines", "Faint dark lines over the pictures. Never over the music.", K.lines and "On" or "Off", function() K.lines = not K.lines save("scanlines", K.lines and "1" or "0") end},
  }
  if (cur.workout or cur.song) and E.rec.track() then
    local mine, mineName = E.rec.track()
    if #mineName > 24 then mineName = mineName:sub(1, 22).."..." end
    local input = r.GetMediaTrackInfo_Value(mine, "I_RECINPUT")
    local mon = r.GetMediaTrackInfo_Value(mine, "I_RECMON") ~= 0
    rows[#rows+1] = {"Guitar input", "Where your guitar is plugged in, for "..mineName..".", "Input "..fmt("%d", input+1),
      function() r.SetMediaTrackInfo_Value(mine, "I_RECINPUT", input == 0 and 1 or 0) end}
    rows[#rows+1] = {"Hear guitar through REAPER", "Keep this off if you already hear your guitar.", mon and "On" or "Off",
      function() r.SetMediaTrackInfo_Value(mine, "I_RECMON", mon and 0 or 1) end}
    if cur.workout or E.songs.editable() then
      rows[#rows+1] = {"Note editor", "Opens Guitar Tab View, where you can change notes.", "Open", E.openEditor}
    end
    if cur.workout and cur.workout.key == "rhythm" and cur.workout.level == 8 then
      rows[#rows+1] = {"Your rhythm recording", "Use it as the backing in Lead level 8.", "Send to Lead 8", E.sendTake}
    end
    if cur.workout and cur.workout.takes then
      rows[#rows+1] = {"Your rhythm recording", "Play the solo over what you recorded in Rhythm level 8.", "Use it here", E.useTake}
    end
  end
  local h = 40
  K.panel(x, y, pw, #rows*h+14, "gold")
  for i, o in ipairs(rows) do
    local ry = y+8+(i-1)*h
    K.text(o[1], x+16, ry+5, "bone") K.text(o[2], x+16, ry+20, "quiet")
    local bw = max(98, K.measure(o[3])+14)
    K.button(o[3], x+pw-14-bw, ry+8, o[4], {w=bw, id="option"..i})
  end
  if not cur.workout and not cur.song then K.text("Open a level or a song first to see its guitar and note settings here.", K.w/2, y+#rows*h+26, "quiet", nil, "center") end
  if not K.focus then K.focus = "option1" end
end

local helpPage = 1
local function help()
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  back()
  K.text("HOW TO PLAY", K.w/2, 16, "gold", "big", "center")
  local pw = min(680, K.w-20)
  local x, y = floor((K.w-pw)/2), 38
  K.panel(x, y, pw, K.h-y-10, "gold")
  local lx, lw = x+16, pw-32
  local ty = y+12
  local list = {
    {"The levels", "Four worlds, and every level is open. Each level builds on the one before it."},
    {"Recall, Learn, Build, Piece", "The four sections of a level. Recall repeats the last level. Learn is slow, with a guide guitar. Build repeats and gets faster. The Piece puts it all together."},
    {"Stars", "One for playing the Piece to the end, and one for each of two clean runs at the goal tempo. You are the judge: press Played it clean. The game can't hear you."},
    {"XP", "Points for playing: loops, more speed, Pieces and clean runs. They raise your rank."},
    {"Practice board", "What you want to practice, what you are practicing, and what is done. Press Board on a level or song to add it. Drag cards to move them, click one to play it."},
    {"Song library", "Import Guitar Pro files and play along. Pick your part, loop a section, slow it down. Songs earn no XP."},
    {"The music", "Written an octave higher than it sounds, as usual for guitar, in C minor with three flats. It follows REAPER's playhead, and scrolls with the mouse wheel. Square bracket: down-stroke. V: up-stroke. P.M.: palm mute."},
    {"The neck", "Colored: play it now. White outline: next. Gold dots: every C. Gray dots: the other notes of this section."},
    {"Record", "The band plays and your guitar is recorded, once through. Pick the track first, or leave it on My guitar."},
    {"Pitch", "Moves the band up or down while it plays, for a guitar in another tuning. The frets stay the same. Set your tuning in Options."},
    {"Keys", "Space: play or stop. 1 to 4: section. - and +: speed. [ and ]: pitch. N: notes. G: guide. V: neck. F: back to the playhead. C: played it clean. Esc: back. Arrows and Enter work on every button."},
  }
  local first, last = 1, #list
  if K.h < 520 then                                       -- a small window shows it in two halves
    if helpPage == 1 then last = 6 else first = 7 end
    K.button("Page "..(3-helpPage), K.w-84, 10, function() helpPage = 3-helpPage end, {w=74, id="helppage", sign=helpPage == 1 and "next" or "previous"})
  end
  for i = first, last do
    local p = list[i]
    K.text(p[1], lx, ty, "gold")
    ty = K.wrap(p[2], lx, ty+14, lw, "bone")+6
  end
end

---------------------------------------------------------------- all together

local function banner()                                    -- a new medal or rank slides in
  if not news and G.news[1] then news, newsAt = table.remove(G.news, 1), K.t end
  if not news then return end
  local age = K.t-newsAt
  if age > 4.5 then news = nil return end
  local slide = min(1, age*4, (4.5-age)*4)
  local w, h = 236, 40
  local x, y = K.w-w-6, floor(-h+slide*(h+6))            -- top right, clear of the controls
  if ui.screen ~= "stage" then y = floor(K.h-slide*(h+6)) end
  K.panel(x, y, w, h, "gold", 1)
  if news.medal then
    K.icon("b_"..news.medal[1], x+10, y+8)
    K.text("New medal", x+44, y+7, "quiet") K.text(news.medal[2], x+44, y+21, "gold")
  else
    K.icon("skull", x+14, y+12)
    K.text("Rank up", x+44, y+7, "quiet") K.text(news.rank, x+44, y+21, "gold")
  end
end

local SONGS = {songs=true, import=true, song=true, songinfo=true, folders=true, imports=true, pick=true, change=true}   -- drawn by songs.lua
local shown
function X.draw()
  local cur = E.cur()
  if ui.screen == "stage" and not cur.workout then go("map") end
  if ui.screen ~= shown then shown = ui.screen end
  local s = ui.screen
  if s == "title" then title() elseif s == "map" then map() elseif s == "trophies" then trophies()
  elseif s == "options" then options() elseif s == "record" then E.rec.draw() elseif s == "tuning" then E.tuning.draw() elseif s == "help" then help()
  elseif s == "board" then E.board.draw() elseif SONGS[s] then E.songs.draw(s)
  else
    stage(cur)
    if st.result then result(cur) end
  end
  if s ~= "stage" then
    G.pop = {}
  end
  if s ~= "stage" and s ~= "song" then
    if ui.status and r.time_precise() < ui.untilTime then
      local w = K.measure(ui.status)+24
      if w <= K.w-20 then
        local y = s == "options" and K.h-34 or K.h-150    -- below the rows, or above the map's card
        K.panel((K.w-w)/2, y, w, 26, "gold", 1)
        K.text(ui.status, K.w/2, y+8, "gold", nil, "center")
      else
        w = K.w-60
        K.panel(30, K.h-158, w, 40, "gold", 1)
        K.wrap(ui.status, 42, K.h-150, w-24, "gold", 2)
      end
    end
  end
  E.board.drawAsk()
  banner()
end

function X.enter()
  if E.board.asking() then local b = K.focused() if b then b.go() end return end
  if E.songs.enter() then return end
  local b = K.focused()
  if ui.screen == "stage" and not st.result then E.toggle()
  elseif b then b.go() end
end

local PAGES = {[1885828464]=-1, [1885824110]=1}           -- Page up, Page down
function X.key(ch)
  if E.board.asking() then if ch == 27 then E.board.shut() end return end
  local s, cur = ui.screen, E.cur()
  if SONGS[s] then E.songs.key(ch) return end
  if ch == 27 then
    if st.result and s == "stage" then st.result = nil
    elseif s == "stage" then if E.playing() then E.stop() end pointAt(cur.workout) go("map")
    elseif s == "options" then go(ui.from or "title")
    elseif s == "record" then E.rec.close()
    elseif s == "tuning" then E.tuning.close()
    elseif s ~= "title" then go("title") end
    return
  end
  if s == "map" and ch >= 49 and ch < 49+#M.workouts[pick.world].levels then pick.level = ch-48 return end
  if s ~= "stage" or not cur.workout or st.result then return end
  local c = ch >= 32 and ch < 127 and string.char(ch):lower() or ""
  if c == " " then E.toggle()
  elseif c:match("[1-4]") and cur.workout.sections[tonumber(c)] then E.pickSection(tonumber(c))
  elseif c == "-" then E.setTempo(E.bpm()-5)
  elseif c == "+" or c == "=" then E.setTempo(E.bpm()+5)
  elseif c == "[" then E.songs.pitchBy(-1)
  elseif c == "]" then E.songs.pitchBy(1)
  elseif c == "n" then turnNotes()
  elseif c == "g" then turnGuide()
  elseif c == "v" then st.view = nextOf[st.view] save("view", st.view)
  elseif c == "f" then E.scroll.follow()
  elseif PAGES[ch] then E.scroll.page(PAGES[ch])
  elseif c == "c" then E.cleanPass() end
end

return X
end

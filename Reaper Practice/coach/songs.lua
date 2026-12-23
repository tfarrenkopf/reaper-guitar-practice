-- Imported songs: the list, the import screen, and the screen a song is practiced on.
-- Each song has a folder in Projects/Songs with its REAPER project and a copy of the
-- Guitar Pro file, which is where the sheet music comes from.
return function(E, here, T)
local r = reaper
local K, G, M, st, ui = E.K, E.G, E.M, E.st, E.ui
local sep = package.config:sub(1,1)
local L = dofile(here.."import"..sep.."song.lua")
local P = dofile(here.."import"..sep.."project.lua")(T, L)
local page = dofile(here.."songpage.lua")(here, E.S)
local N = dofile(here.."neck.lua")(K, M)
local U = {soundKinds=P.kinds, soundFile=P.soundFile, load=page.load}
local floor, max, min = math.floor, math.max, math.min
local fmt = string.format
local EXT = E.EXT
local ROOT = here:gsub("coach[/\\]$", "").."Projects"..sep.."Songs"

local sg = {}                                             -- how the open song is being practiced
local pending                                             -- the file on the import screen
local list, listPage = {}, 1

---------------------------------------------------------------- names

-- The pixel type and folder names only know plain letters.
local plainOf = {}
for plain, set in pairs({A="ÀÁÂÃÄÅĀĂĄ", C="ÇĆČ", D="ĎĐ", E="ÈÉÊËĒĖĘĚ", G="Ğ", I="ÌÍÎÏĪİ", L="Ł", N="ÑŃŇ", O="ÒÓÔÕÖØŌŐ",
    R="Ř", S="ŚŞŠ", T="ŢŤ", U="ÙÚÛÜŪŮŰ", Y="ÝŸ", Z="ŹŻŽ", a="àáâãäåāăą", c="çćč", d="ďđ", e="èéêëēėęě", g="ğ", i="ìíîïīı",
    l="ł", n="ñńň", o="òóôõöøōő", r="ř", s="śşš", t="ţť", u="ùúûüūůű", y="ýÿ", z="źżž", ["'"]="‘’´", ['"']="“”„", ["-"]="‐‑–—",
    [" "]="\u{A0}"}) do
  for _, code in utf8.codes(set) do plainOf[code] = plain end
end
plainOf[0xDF], plainOf[0xC6], plainOf[0xE6], plainOf[0x2026] = "ss", "Ae", "ae", "..."
plainOf[0x266F], plainOf[0x266D] = "#", "b"
local function plain(s)
  if not s:find("[\128-\255%c]") then return s end
  if not utf8.len(s) then return (s:gsub("[\128-\255%c]", "?")) end
  local out = {}
  for _, code in utf8.codes(s) do
    out[#out+1] = code < 32 and " " or code < 127 and string.char(code) or plainOf[code] or "?"
  end
  return table.concat(out)
end
local function fitText(s, width)
  s = plain(s)
  if K.measure(s) <= width then return s end
  while #s > 1 and K.measure(s.."...") > width do s = s:sub(1, -2) end
  return s:gsub(" +$", "").."..."
end
local function folderName(s)
  s = plain(s):gsub('[<>:"/\\|%?%*]', " "):gsub("%s+", " "):sub(1, 60):gsub("^[ %.]+", ""):gsub("[ %.]+$", "")
  local up = s:upper()
  if s == "" then return "Song" end
  if up:match("^CON$") or up:match("^PRN$") or up:match("^AUX$") or up:match("^NUL$") or up:match("^COM%d$") or up:match("^LPT%d$") then s = s.." song" end
  return s
end

local function contents(path)
  local f = io.open(path, "rb")
  if not f then return end
  local data = f:read("a") f:close()
  return data
end

---------------------------------------------------------------- the list of songs

local function isScore(name) return name:lower():match("%.(gpx?)$") or name:lower():match("%.(gp[345])$") end

local function readList()
  list = {}
  r.EnumerateSubdirectories(ROOT, -1)                     -- look again, not at what REAPER remembers
  local i = 0
  while true do
    local name = r.EnumerateSubdirectories(ROOT, i)
    if not name then break end
    if r.file_exists(ROOT..sep..name..sep..name..".rpp") then list[#list+1] = name end
    i = i+1
  end
  table.sort(list, function(a, b) return a:lower() < b:lower() end)
end

local function sourceOf(name)                             -- the Guitar Pro file in a song's folder
  local dir = ROOT..sep..name
  r.EnumerateFiles(dir, -1)
  local i = 0
  while true do
    local f = r.EnumerateFiles(dir, i)
    if not f then return end
    if isScore(f) then return f end
    i = i+1
  end
end

local function quiet() if r.GetPlayState() ~= 0 then r.OnStopButton() end end

function U.open(name)
  local path = ROOT..sep..name..sep..name..".rpp"
  local i = 0
  while true do                                           -- already open in a tab?
    local proj, file = r.EnumProjects(i, "")
    if not proj then break end
    if file:gsub("[/\\]", "/") == path:gsub("[/\\]", "/") then
      quiet()
      r.SelectProjectInstance(proj)
      ui.screen, K.focus = "song", nil
      return true
    end
    i = i+1
  end
  quiet()
  local ok, err = T.installSounds()
  if not ok then E.say(err) return end
  r.Main_OnCommand(41929, 0)                              -- new project tab, ignoring the default template
  r.Main_openProject("noprompt:"..path)
  ui.screen, K.focus = "song", nil
  return true
end

---------------------------------------------------------------- importing

local function prepare(shift)
  local p = pending
  p.shift = shift
  p.song = L.build(p.raw, {shift=shift})
end

-- Reads a file and shows what is in it.
function U.offer(path)
  if E.cur().project and E.playing() then E.stop() end
  local file = path:match("[^/\\]+$") or path
  if not isScore(file) then E.say("That is not a Guitar Pro file. It takes .gp, .gpx, .gp5, .gp4 and .gp3.") return end
  local data = contents(path)
  if not data then E.say("Could not open "..plain(file)..".") return end
  local raw, err = L.read(data)
  if not raw then E.say(err) return end
  pending = {file=file, data=data, raw=raw}
  local ok, trouble = pcall(prepare, 0)
  if ok and pending.song.part then
    pending.fit, pending.low = L.fit(pending.song.tracks[pending.song.part])
    if pending.fit and pending.fit ~= 0 then ok, trouble = pcall(prepare, pending.fit) end
  end
  if not ok then
    r.ShowConsoleMsg("Practice Coach could not read "..file..":\n"..tostring(trouble).."\n")
    pending = nil
    E.say("Something in this file could not be read. See the console window.")
    return
  end
  pending.part = pending.song.part
  ui.screen, K.focus, ui.status = "import", nil, nil
end

local function choose()
  local ok, path
  if r.APIExists("JS_Dialog_BrowseForOpenFiles") then
    ok, path = r.JS_Dialog_BrowseForOpenFiles("Import a Guitar Pro song", "", "",
      "Guitar Pro songs\0*.gp;*.gpx;*.gp5;*.gp4;*.gp3\0All files\0*.*\0", false)
    ok = ok == 1
  else ok, path = r.GetUserFileNameForRead("", "Import a Guitar Pro song (.gp, .gpx, .gp5, .gp4, .gp3)", "") end
  if ok and path ~= "" then U.offer(path) end
end

local function titleOf(song, file)
  return song.title or file:gsub("%.[^%.]*$", "")
end

local function build()
  local p = pending
  local base = folderName(titleOf(p.song, p.file)..((p.song.artist or "") ~= "" and " - "..p.song.artist or ""))
  if (p.fit or 0) ~= 0 and p.shift == 0 then base = base.." (original tuning)" end
  local name, n = base, 1
  while r.file_exists(ROOT..sep..name..sep..name..".rpp") do
    local old = sourceOf(name)
    if old and contents(ROOT..sep..name..sep..old) == p.data then
      if U.open(name) then E.say("You imported this song before, so your own copy is open.") end
      pending = nil
      return
    end
    n = n+1
    name = base.." ("..n..")"
  end
  quiet()
  local ok, err = T.installSounds()
  if not ok then E.say(err) return end
  local dir = ROOT..sep..name
  r.RecursiveCreateDirectory(dir, 0)
  local file = name.."."..p.file:match("([^%.]+)$"):lower()
  local out = io.open(dir..sep..file, "wb")
  if not out then E.say("Could not write to "..plain(dir)) return end
  out:write(p.data) out:close()
  r.Main_OnCommand(41929, 0)
  local proj = r.EnumProjects(-1, "")
  p.song.title = titleOf(p.song, p.file)
  r.PreventUIRefresh(1)
  local ran, whole = xpcall(P.build, debug.traceback, proj, p.song)
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.Main_OnCommand(40295, 0)                              -- View: Zoom out project, so the whole song shows
  r.UpdateArrange()
  if not ran then
    r.ShowConsoleMsg("Practice Coach could not build the song:\n"..tostring(whole).."\n")
    E.say("Something went wrong. See the console window.")
    return
  end
  r.SetProjExtState(proj, EXT, "song", name)
  r.SetProjExtState(proj, EXT, "songfile", file)
  r.SetProjExtState(proj, EXT, "songshift", tostring(p.shift))
  r.SetProjExtState(proj, EXT, "songpart", tostring(p.part or 0))
  r.SetProjExtState(proj, EXT, "version", T.version)
  r.Main_SaveProjectEx(proj, dir..sep..name..".rpp", 8)   -- 8: the tab becomes this file
  pending = nil
  ui.screen, K.focus = "song", nil
  if not whole then E.say("Some sounds did not load. Restart REAPER and open the song again.") end
end

---------------------------------------------------------------- the open song

-- What a project tab holds, if it is a song.
function U.identify(proj)
  local _, file = r.GetProjExtState(proj, EXT, "songfile")
  local _, name = r.GetProjExtState(proj, EXT, "song")
  return file, name
end

function U.attach(proj)
  local file, name = U.identify(proj)
  local cur = {project=proj, key="", level=1, songfile=file, name=name, tracks={}}
  local _, path = r.EnumProjects(-1, "")
  local dir = path:match("^(.*[/\\])")
  local data = dir and contents(dir..file) or contents(ROOT..sep..name..sep..file)
  local raw = data and L.read(data)
  if not raw then
    E.say("The Guitar Pro file "..plain(file).." is missing from the song's folder, so there is no sheet music.")
    return cur
  end
  local _, shift = r.GetProjExtState(proj, EXT, "songshift")
  local _, part = r.GetProjExtState(proj, EXT, "songpart")
  local ok, song = pcall(L.build, raw, {shift=tonumber(shift) or 0})
  if not ok then E.say("The Guitar Pro file in this song's folder could not be read.") return cur end
  song.title = titleOf(song, file)
  cur.song, cur.before = song, P.countIn(song)
  for i = 0, r.CountTracks(proj)-1 do
    local tr = r.GetTrack(proj, i)
    local _, role = r.GetSetMediaTrackInfo_String(tr, "P_EXT:"..EXT, "", false)
    local index = role:match("^song(%d+)$")
    if index then cur.tracks[tonumber(index)] = tr elseif role ~= "" then cur[role] = tr end
  end
  sg = {section=0, loop=false, ramp=true, notes="all", passes=0, parts={}}
  for i, t in ipairs(song.tracks) do if t.open and not t.drums and #t.notes > 0 then sg.parts[#sg.parts+1] = i end end
  sg.part = song.part
  for _, i in ipairs(sg.parts) do if i == tonumber(part) then sg.part = i end end
  return cur
end

local function song() return E.cur().song end
local function range()                                    -- the bars being practiced
  local s = song().sections[sg.section]
  if s then return s.first, s.last, s.qn, s.endQN end
  return 1, #song().bars, 0, song().length
end
local function toTime(qn) return r.TimeMap2_QNToTime(E.cur().project, qn+E.cur().before) end
local function leadIn()                                   -- the count-in, or the bar before the part
  local first = range()
  return first == 1 and -E.cur().before or song().bars[first-1].qn
end
local function rate() return r.Master_GetPlayRate(E.cur().project) end
local function setRate(v)
  v = max(0.25, min(1.5, floor(v*20+0.5)/20))
  r.CSurf_OnPlayRateChange(v)
end
local function arm()                                      -- loop points and repeat
  local proj = E.cur().project
  local _, _, a, b = range()
  r.GetSet_LoopTimeRange2(proj, true, true, toTime(a), toTime(b), false)
  r.GetSetRepeatEx(proj, sg.loop and 1 or 0)
end
local function rewind()
  arm()
  r.SetEditCurPos2(E.cur().project, toTime(leadIn()), true, false)
  sg.lastQN, sg.passes = nil, 0
end
local function play() rewind() r.OnPlayButtonEx(E.cur().project) end
local function toggle() if E.playing() then E.stop() else play() end end
local function record()
  if E.recording() then E.stop() return end
  if E.playing() then E.stop() end
  sg.loop = false
  rewind()
  r.Main_OnCommand(1013, 0)
end
local function pickSection(i)
  local was = E.playing()
  if was then E.stop() end
  local n = #song().sections
  sg.section = i%(n+1)
  sg.loop = sg.section > 0
  if was then play() else rewind() end
end
local function setLoop(on) sg.loop = on arm() end

local function partTrack() return E.cur().tracks[sg.part] end
local function muted() local tr = partTrack() return tr and r.GetMediaTrackInfo_Value(tr, "B_MUTE") ~= 0 end
local function setMuted(on)
  local tr = partTrack()
  if tr then r.SetMediaTrackInfo_Value(tr, "B_MUTE", on and 1 or 0) end
end
local function nextPart()
  if #sg.parts < 2 then return end
  local was = muted()
  if was then setMuted(false) end
  local at = 1
  for i, p in ipairs(sg.parts) do if p == sg.part then at = i end end
  sg.part = sg.parts[at%#sg.parts+1]
  if was then setMuted(true) end
  r.SetProjExtState(E.cur().project, EXT, "songpart", tostring(sg.part))
  r.MarkProjectDirty(E.cur().project)
end

-- Selects the practice part, for the note editor. It knows six strings.
function U.selectPart()
  local tr = partTrack()
  r.SelectAllMediaItems(E.cur().project, false)
  local item = tr and r.GetTrackMediaItem(tr, 0)
  if item then r.SetMediaItemSelected(item, true) end
  r.UpdateArrange()
end
function U.editable() local t = song().tracks[sg.part] return t and #t.open == 6 end

-- Runs on every frame while a song is open.
function U.follow()
  local cur = E.cur()
  sg.qn = nil
  if not E.playing() then return end
  local qn = r.TimeMap2_timeToQN(cur.project, r.GetPlayPositionEx(cur.project))-cur.before
  local _, _, from, to = range()
  if sg.loop and sg.lastQN and qn < sg.lastQN-(to-from)/2 then
    sg.passes = sg.passes+1
    if sg.ramp and rate() < 0.999 then
      setRate(min(1, rate()+0.05))
      E.say(fmt("Speed up to %.0f%%", rate()*100))
    end
  end
  sg.lastQN, sg.qn = qn, qn
  if not sg.loop and qn >= to then E.stop() end
end

---------------------------------------------------------------- what the neck shows

local function tonic(bar)
  local key = page.moveKey(bar.key, song().shift)
  return (7*key+(bar.minor and 9 or 0))%12, key
end
local openNames = {}
for pc = 0, 11 do openNames[pc] = L.noteName(pc) end
local marks = {[-2]="bb", [-1]="b", [0]="", "#", "##"}
local letters = {[0]="C","D","E","F","G","A","B"}
local function namesFor(bar)
  local _, key = tonic(bar)
  local names = {}
  local spell = page.speller(key, bar.minor)
  for pc = 0, 11 do names[pc] = letters[spell[pc][1]]..marks[spell[pc][2]] end
  return names
end

-- The chords and notes of the practice part, one event for each moment they are struck.
local function events()
  local t = song().tracks[sg.part]
  if not t then return {} end
  if t.events then return t.events end
  t.events = {}
  local at = {}
  for b, bar in ipairs(song().bars) do
    for _, placed in ipairs(t.bars[b]) do
      for _, p in ipairs(placed) do
        local qn = bar.qn+(p.on or p.at)
        local id = floor(qn*96+0.5)
        for _, n in ipairs(p.beat.notes) do
          if n.string and not n.dead then
            local ev = at[id]
            if not ev then ev = {qn=qn, bar=b, notes={}, stop=qn} at[id] = ev t.events[#t.events+1] = ev end
            ev.stop = max(ev.stop, bar.qn+(p.off or p.at+p.len))
            ev.notes[#ev.notes+1] = {n.string, n.fret, n.sound}
            ev.short = ev.short or p.beat.chordName and fitText(p.beat.chordName, 56)
          end
        end
      end
    end
  end
  table.sort(t.events, function(a, b) return a.qn < b.qn end)
  for _, ev in ipairs(t.events) do table.sort(ev.notes, function(a, b) return a[1] < b[1] end) end
  return t.events
end

local function sectionEvents()                            -- those of the part being practiced
  local id = sg.part.." "..sg.section
  if sg.secId ~= id then
    local first, last = range()
    sg.secId, sg.sec = id, {events={}}
    for _, ev in ipairs(events()) do if ev.bar >= first and ev.bar <= last then sg.sec.events[#sg.sec.events+1] = ev end end
  end
  return sg.sec
end

local function describe(ev, names)
  if not ev then return "" end
  local out = {}
  for i = #ev.notes, 1, -1 do out[#out+1] = names[ev.notes[i][3]%12] end
  local where = #ev.notes == 1 and ", string "..ev.notes[1][1].." fret "..ev.notes[1][2] or ""
  return (ev.short and ev.short.."  " or "")..table.concat(out, " ")..where
end

---------------------------------------------------------------- screens

local function back(where)
  K.button("< Back", 10, 10, function() ui.screen, K.focus = where, nil end, {id="back"})
end
local function save(k, v) r.SetExtState(EXT, k, v, true) end

function U.enterList() readList() listPage = 1 ui.screen, K.focus, ui.status = "songs", nil, nil end

local function songs()
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  back("title")
  K.text("SONGS", K.w/2, 16, "gold", "big", "center")
  local pw = min(620, K.w-20)
  local x, y = floor((K.w-pw)/2), 40
  K.panel(x, y, pw, 58, "gold")
  K.text("Import a Guitar Pro song", x+16, y+12, "gold")
  K.text("It takes .gp, .gpx, .gp5, .gp4 and .gp3. You can also drop a file here.", x+16, y+32, "bone")
  K.button("Import", x+pw-96, y+16, choose, {w=82, h=26, on=true, color="gold", id="import"})
  if not K.focus then K.focus = "import" end
  y = y+68
  local rows = max(1, (K.h-y-44)//25)
  local pages = max(1, math.ceil(#list/rows))
  listPage = max(1, min(pages, listPage))
  K.panel(x, y, pw, K.h-y-10, "gold")
  if #list == 0 then
    K.text("No songs yet. Each one you import gets its own REAPER project and stays in this list.", K.w/2, y+40, "quiet", nil, "center")
    return
  end
  for i = 1, rows do
    local name = list[(listPage-1)*rows+i]
    if name then
      local ry = y+8+(i-1)*25
      K.icon("pick_gold", x+12, ry+2)
      K.button(fitText(name, pw-70), x+34, ry, function() U.open(name) end, {w=pw-48, h=21, id="song"..i})
    end
  end
  if pages > 1 then
    local by = K.h-36
    K.text("Page "..listPage.." of "..pages, K.w/2, by+5, "quiet", nil, "center")
    K.button("<", K.w/2-70, by, function() listPage = listPage-1 end, {id="earlier", off=listPage == 1})
    K.button(">", K.w/2+50, by, function() listPage = listPage+1 end, {id="later", off=listPage == pages})
  end
end

local function import()
  local p = pending
  if not p then U.enterList() return end
  local s = p.song
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  back("songs")
  K.text("IMPORT", K.w/2, 16, "gold", "big", "center")
  local pw = K.w-20
  local x, y = 10, 38
  K.panel(x, y, pw, 48, "gold")
  local right = K.measure(p.raw.format or "")+30
  K.text(fitText(titleOf(s, p.file), pw-right-20), x+14, y+9, "gold")
  K.text(p.raw.format or "", x+pw-14, y+9, "quiet", nil, "right")
  local low, high = 999, 0
  for _, t in ipairs(s.tempos) do low, high = min(low, t.bpm), max(high, t.bpm) end
  local tempo = fmt("%.0f", low) == fmt("%.0f", high) and fmt("%.0f BPM", low) or fmt("%.0f to %.0f BPM", low, high)
  local bars = #s.bars == 1 and "1 bar" or #s.bars.." bars"
  local parts = #s.sections == 1 and "1 section" or #s.sections.." sections"
  local about = fmt("%s, %s, %s", tempo, bars, parts)
  K.text(((s.artist or "") ~= "" and fitText(s.artist, pw-K.measure(about)-60)..".  " or "")..about, x+14, y+27, "bone")

  y = y+56
  local foot = 86
  local rows = max(1, (K.h-y-foot-44)//19)
  local ph = K.h-y-foot-16
  K.panel(x, y, pw, ph, "gold")
  local c1, c2, c3, c4 = x+30, x+floor(pw*0.34), x+floor(pw*0.62), x+floor(pw*0.74)
  for _, c in ipairs({{c1, "Track"}, {c2, "Instrument"}, {c3, "Channel"}, {c4, "Tuning"}}) do K.text(c[2], c[1], y+8, "gold") end
  -- keep the chosen part in sight when there are more tracks than rows
  local total = #s.tracks
  local shown = total > rows and rows-1 or total
  local from = max(1, min(total-shown+1, (p.part or 1)-shown+1))
  for i = 0, shown-1 do
    local t = s.tracks[from+i]
    local ry = y+26+i*19
    local can = t.open and not t.drums and #t.notes > 0
    local chosen = t.index == p.part
    local lit = can and K.area("track"..t.index, x+8, ry-4, pw-16, 18, function() p.part = t.index end)
    if chosen or lit then K.rect(x+8, ry-4, pw-16, 18, chosen and "gold" or {150,150,170}, 0.18) end
    if chosen then K.icon("pick_gold", x+11, ry-3) end
    local tone = can and "bone" or "quiet"
    K.text(fitText(t.name, c2-c1-10), c1, ry, tone)
    K.text(fitText(P.instrument(t), c3-c2-10), c2, ry, tone)
    K.text(tostring(t.channel+1), c3, ry, tone)
    K.text(t.drums and "-" or fitText((L.tuningName(t) or "-")..((t.capo or 0) > 0 and ", capo "..t.capo or ""), x+pw-c4-10), c4, ry, tone)
  end
  if shown < total then K.text(fmt("%d tracks in all. Every one gets its own REAPER track.", total), c1, y+26+shown*19, "quiet") end

  y = K.h-foot-6
  K.panel(x, y, pw, foot-4, "gold")
  local bw = 118
  if p.fit and p.fit ~= 0 then
    local bx = K.button("My tuning: C standard", x+14, y+10, function() prepare(p.fit) end, {id="mine", on=p.shift ~= 0, color="gold"})
    K.button("Original pitch", bx, y+10, function() prepare(0) end, {id="original", on=p.shift == 0, color="gold"})
    local n = math.abs(p.fit)
    local text = p.shift ~= 0
      and fmt("The whole band moves %s %d half-step%s, so every fret number is right on your guitar.", p.fit < 0 and "down" or "up", n, n == 1 and "" or "s")
      or "The song stays where it was written, so you would have to retune your guitar to match the frets."
    K.wrap(text, x+14, y+36, pw-bw-44, "bone", 2)
    if p.shift ~= 0 and p.low then K.text("Tune your lowest string to "..L.noteName(p.low)..".", x+14, y+66, "gold") end
  elseif p.fit then
    K.text("The frets already fit your guitar in C standard.", x+14, y+14, "bone")
    if p.low then K.text("Tune your lowest string to "..L.noteName(p.low)..".", x+14, y+32, "gold") end
  else
    K.wrap(p.part and "This part uses a tuning that a six-string in C standard can't copy, so the song stays at its original pitch."
      or "No track here has frets, so there is no sheet music. The band still gets built.", x+14, y+14, pw-bw-44, "bone", 3)
  end
  K.button("Build it", x+pw-bw-12, y+20, build, {w=bw, h=34, on=true, color="gold", id="build"})
  if not K.focus then K.focus = "build" end
end

local function stage()
  local cur = E.cur()
  local s = cur.song
  if not s then
    if cur.songfile and cur.songfile ~= "" then
      K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
      back("songs")
      K.text("The sheet music for this song is not available.", K.w/2, K.h/2-20, "bone", nil, "center")
      K.text("The REAPER project still plays as usual.", K.w/2, K.h/2, "quiet", nil, "center")
    else U.enterList() end
    return
  end
  local t = s.tracks[sg.part]
  local playing = E.playing()
  local first, last, from, to = range()
  local qn = sg.qn
  local b = first
  if qn then
    for i, bar in ipairs(s.bars) do if qn >= bar.qn-1e-6 then b = i end end
    b = max(first, min(last, b))
  end
  local bar = s.bars[b]
  local sheet = st.view == "sheet"

  K.rect(0, 0, K.w, K.h, {13,12,22})
  local strip = 106
  K.scene(0, 0, 0, K.w, strip, 322, 0.30)
  local frame = 0
  if K.motion then frame = playing and qn and ({2, 3, 0, 1})[floor((qn%1)*4)+1] or not playing and floor(K.t*1.6)%2 or 0 end
  K.actor("hero", frame, 46, strip)

  local x, right = 96, K.w-10
  local y = 6
  local bx = K.button("Songs", x, y, function() if playing then E.stop() end U.enterList() end, {id="songs"})
  local tempo = s.tempos[1].bpm
  for _, m in ipairs(s.tempos) do if m.qn <= max(0, qn or from)+1e-6 then tempo = m.bpm end end
  local speed = rate()
  local meter = fmt("%.0f BPM, %d/%d", tempo*speed, bar.num, bar.den)
  K.text(meter, right, y+5, "gold", nil, "right")
  K.text(fitText(s.title..((s.artist or "") ~= "" and " - "..s.artist or ""), right-bx-K.measure(meter)-22), bx+6, y+5, "bone")

  y = y+24
  bx = K.button("<", x, y, function() pickSection(sg.section-1) end, {id="earlier"})
  local sectionW = min(210, floor((right-x)*0.4))
  local here = s.sections[sg.section]
  K.button(fitText(here and here.title or "Whole song", sectionW-14), bx, y, function() pickSection(0) end,
    {w=sectionW, on=true, color="gold", id="section"})
  bx = K.button(">", bx+sectionW+4, y, function() pickSection(sg.section+1) end, {id="later"})
  local tw = right-bx-6
  K.text(here and fmt("Section %d of %d", sg.section, #s.sections) or fmt("%d sections", #s.sections), bx+6, y, "quiet")
  K.text(sg.loop and "Loop "..(sg.passes+1) or "Once through", right, y, "bone", nil, "right")
  K.meter(bx+6, y+13, tw, 6, qn and (qn-from)/(to-from) or 0, K.rgb.gold, min(32, last-first+1))

  y = y+24
  bx = K.button(playing and "Stop" or "Play", x, y, toggle, {w=62, on=true, color=playing and "red" or "gold", id="play"})
  bx = K.button("Rec", bx, y, record, {on=E.recording(), color="red", id="rec"})
  bx = K.button("-5", bx+4, y, function() setRate(speed-0.05) end, {id="slower"})
  local speedW = 86
  K.text(fmt("%.0f%% speed", speed*100), bx+speedW/2-2, y, speed >= 0.999 and "gold" or "bone", nil, "center")
  K.meter(bx, y+13, speedW-4, 6, (speed-0.25)/0.75, K.rgb.gold)
  bx = K.button("+5", bx+speedW, y, function() setRate(speed+0.05) end, {id="faster"})
  bx = K.button("Loop: "..(sg.loop and "On" or "Off"), bx+4, y, function() setLoop(not sg.loop) end, {id="loop"})
  K.button("Speed up: "..(sg.ramp and "On" or "Off"), bx, y, function() sg.ramp = not sg.ramp end, {id="ramp"})

  y = y+24
  bx = x
  if t then
    bx = K.button("Part: "..fitText(t.name, max(60, right-x-370)), bx, y, nextPart, {id="part"})
    bx = K.button("Part's sound: "..(muted() and "Off" or "On"), bx, y, function() setMuted(not muted()) end, {id="mute"})
    bx = K.button("Notes: "..(sg.notes == "all" and "All" or "Hidden"), bx, y,
      function() sg.notes = sg.notes == "all" and "hidden" or "all" end, {id="notes"})
    bx = K.button("View: "..(sheet and "Sheet" or "Stage"), bx, y, function() st.view = sheet and "stage" or "sheet" save("view", st.view) end, {id="view"})
  end
  K.button("More", bx, y, function() ui.from, ui.screen, K.focus = "song", "options", nil end, {id="more"})

  local whyH = 36
  local neckH = (sheet or not t) and 0 or 118
  local foot = K.h-whyH-neckH-4
  local u = K.u
  local sx, sy, sw, sh = 6, strip+3, K.w-12, foot-strip-7
  if t then
    K.rect(sx-2, sy-2, sw+4, sh+4, {8,8,16}) K.rect(sx-1, sy-1, sw+2, sh+2, {96,88,84})
    gfx.mode = 0
    page.draw({song=s, track=t, bar=b, qn=qn, loop={first=first, last=last}, show=sg.notes == "all", lines=sheet and 4 or 2}, sx*u, sy*u, sw*u, sh*u)
    gfx.mode = 4
  else
    K.panel(sx, sy, sw, sh, "gold")
    K.text("No track in this song has frets, so there is no tab to show.", K.w/2, sy+sh/2-12, "bone", nil, "center")
    K.text("The band is in REAPER, with a track for each instrument.", K.w/2, sy+sh/2+6, "quiet", nil, "center")
  end

  if neckH > 0 then
    local visible = sg.notes == "all"
    local sec, names = sectionEvents(), namesFor(bar)
    local now, after
    local ahead = {}
    for _, ev in ipairs(sec.events) do
      if qn and ev.qn <= qn+1e-6 and qn < ev.stop then now = ev end
      if ev.qn > (qn or from-1)+1e-6 then
        after = after or ev
        if #ev.notes > 1 and #ahead < 4 and not N.same(ev, ahead[#ahead]) then ahead[#ahead+1] = ev end
        if #ahead == 4 or ev.qn > (qn or from)+32 then break end
      end
    end
    if sec.chords == nil then
      sec.chords = false
      for _, ev in ipairs(sec.events) do if #ev.notes > 1 then sec.chords = true break end end
    end
    local strings = #t.open
    local boxes = {}
    if now and #now.notes > 1 then boxes[1] = {now, "Now", true} end
    for _, ev in ipairs(ahead) do
      if #boxes < 3 and not (#boxes == 1 and boxes[1][3] and N.same(ev, boxes[1][1])) then
        boxes[#boxes+1] = {ev, (#boxes == 0 or #boxes == 1 and boxes[1][3]) and "Next" or "Then"}
      end
    end
    local each = 62+max(0, strings-6)*7
    local boxW = sec.chords and 3*each+8 or 0
    local neckW = K.w-12-boxW-(sec.chords and 6 or 0)
    K.panel(6, foot, neckW, neckH-3)
    if visible then
      K.text("Now", 14, foot+5, "ember")
      local a = now and fitText(describe(now, names), neckW-60) or qn and qn < from and "Get ready" or "-"
      K.text(a, 46, foot+5, "bone")
      local text = after and "Next  "..plain(describe(after, names))
      if text and K.measure(text)+K.measure(a)+70 < neckW then K.text(text, neckW-4, foot+5, "quiet", nil, "right") end
    else K.text("Playing from memory. Set Notes to All if you need a look.", 14, foot+5, "quiet") end
    N.board({sec=sec, now=now, after=after, notes=sg.notes, accent="ember", tuning=t.open, names=names, openNames=openNames, root=(tonic(bar))},
      12, foot+20, neckW-12, neckH-3-24)
    if sec.chords then
      local cx = 6+neckW+6
      K.panel(cx, foot, boxW, neckH-3)
      if visible then for i, o in ipairs(boxes) do N.box(o[1], cx+8+(i-1)*each, foot+7, "ember", o[2], o[3], strings) end
      else K.text("From memory", cx+boxW/2, foot+50, "dim", nil, "center") end
    end
  end

  local wy = K.h-whyH-2
  K.panel(6, wy, K.w-12, whyH, "gold")
  K.icon("pick_gold", 13, wy+10)
  local barText = qn and qn < from and "Get ready" or "Bar "..bar.number.." of "..s.bars[#s.bars].number
  K.text(barText, K.w-16, wy+13, "quiet", nil, "right")
  local width = K.w-12-34-K.measure(barText)-24
  if ui.status and r.time_precise() < ui.untilTime then K.text(fitText(ui.status, width), 36, wy+13, "gold")
  elseif t then
    local names = {}
    for i = #t.open, 1, -1 do names[#names+1] = L.noteName(t.open[i]) end
    local text = "Tuning, low to high: "..table.concat(names, " ")..".  "
    if s.shift ~= 0 then text = text..fmt("The song is moved %s %d half-steps to fit your guitar.", s.shift < 0 and "down" or "up", math.abs(s.shift)):gsub(" 1 half%-steps", " 1 half-step")
    else text = text..P.instrument(t)..", channel "..(t.channel+1).."." end
    K.text(fitText(text, width), 36, wy+13, "bone")
  end
end

function U.draw(screen)
  if screen == "songs" then songs() elseif screen == "import" then import() else stage() end
end

function U.enter()
  if ui.screen == "song" and song() then toggle() return true end
end

function U.key(ch)
  local s = ui.screen
  if ch == 27 then
    if s == "song" and song() and E.playing() then E.stop() end
    if s == "songs" then ui.screen, K.focus = "title", nil else U.enterList() end
    return
  end
  if s ~= "song" or not song() then return end
  local c = ch >= 32 and ch < 127 and string.char(ch):lower() or ""
  if c == " " then toggle()
  elseif c:match("%d") and (tonumber(c) == 0 or song().sections[tonumber(c)]) then pickSection(tonumber(c))
  elseif c == "," or c == "<" then pickSection(sg.section-1)
  elseif c == "." or c == ">" then pickSection(sg.section+1)
  elseif c == "-" then setRate(rate()-0.05)
  elseif c == "+" or c == "=" then setRate(rate()+0.05)
  elseif c == "l" then setLoop(not sg.loop)
  elseif c == "m" and sg.part then setMuted(not muted())
  elseif c == "p" then nextPart()
  elseif c == "n" then sg.notes = sg.notes == "all" and "hidden" or "all"
  elseif c == "v" then st.view = st.view == "stage" and "sheet" or "stage" save("view", st.view) end
end

return U
end

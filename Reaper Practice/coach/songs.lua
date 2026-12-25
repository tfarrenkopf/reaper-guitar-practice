-- Imported songs: the library, the import screen, and the screen a song is practiced on.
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
local U = {lib=L, soundKinds=P.kinds, soundFile=P.soundFile, fit=P.fit, levelTracks=P.levelTracks,
  addSynth=P.addSynth, missingForLevels=P.missingForLevels, load=page.load}
local floor, max, min = math.floor, math.max, math.min
local fmt = string.format
local EXT = E.EXT
local ROOT = here:gsub("coach[/\\]$", "").."Projects"..sep.."Songs"

local sg = {}                                             -- how the open song is being practiced
local pending                                             -- the file on the import screen
local B                                                   -- the library, library.lua
local listPage = 1
local listed                                              -- what Import status shows. Emptied when something changes.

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
U.fitText = fitText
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

---------------------------------------------------------------- a song's name and description

-- They are kept in the library's list. The folder itself keeps the name it got on import,
-- because REAPER may have the project open.
local function tidy(s)                                    -- one line of valid text
  if not utf8.len(s) then s = s:gsub("[\128-\255]", function(c) return utf8.char(c:byte()) end) end
  return (s:gsub("[%c%s]+", " "):gsub("^ ", ""):gsub(" $", ""))
end
B = dofile(here.."library.lua")(ROOT, L, {here=here, sep=sep, plain=plain, tidy=tidy, folderName=folderName,
  keep=function(folder) return E.board and E.board.hasSong(folder) end})
local function writeInfo(folder, info)
  if B.put(folder, {title=info.title, about=info.about}) then return true end
  E.say("The library could not be saved. Check that its folder can be written to.")
  return false
end
local function tellProject(proj, info)                    -- REAPER's own title and notes
  r.GetSetProjectInfo_String(proj, "PROJECT_TITLE", info.title, true)
  r.GetSetProjectNotes(proj, true, info.about)
end

-- Text fields. typing is the one with the caret: {info, key, at}, at counts letters before the caret.
local typing
local search, found = {text=""}, nil                      -- the library's search: text, genre, kind, order. And what it found
local function startTyping(info, key) typing = {info=info, key=key, at=utf8.len(info[key])} end
local function field(label, info, key, x, y, w, hint)
  K.text(label, x, y+5, "gold")
  local bx = x+86
  local bw = w-86
  local id = "field_"..key
  local mine = typing and typing.info == info and typing.key == key
  local over = K.area(id, bx, y, bw, 19, function() startTyping(info, key) end)
  K.rect(bx, y, bw, 19, mine and {230,170,70} or over and {120,120,160} or {74,74,100})
  K.rect(bx+1, y+1, bw-2, 17, {8,8,16})
  local text, caret = info[key], nil
  if mine then
    local cut = utf8.offset(text, typing.at+1)
    local before, after = plain(text:sub(1, cut-1)), plain(text:sub(cut))
    while K.measure(before) > bw-14 do before = before:sub(2) end
    while K.measure(before..after) > bw-10 do after = after:sub(1, -2) end
    caret, text = K.measure(before), before..after
  else text = fitText(text, bw-12) end
  if text == "" and not mine then K.text(hint, bx+6, y+5, "dim") else K.text(text, bx+6, y+5, "bone") end
  if mine and floor(K.t*2)%2 == 0 then K.rect(bx+6+caret, y+3, 1, 13, "gold") end
end
local function clickedAway()                              -- a click anywhere else ends the typing
  if typing and gfx.mouse_cap&1 ~= 0 then
    local b = K.at(K.mx, K.my)
    if not (b and b.id:match("^field_")) then typing = nil end
  end
end
local ENDS = {[8]="back", [9]="next", [13]="done", [27]="done", [22]="paste", [6579564]="delete",
  [1818584692]="left", [1919379572]="right", [1752132965]="home", [6647396]="end", [30064]="up", [1685026670]="down"}
local PAGES = {[1885828464]=-1, [1885824110]=1}           -- Page up, Page down
-- Takes a key when a text field has the caret. letter is REAPER's Unicode code for it, if it gives one.
function U.type(ch, letter)
  if ui.screen == "songs" and not typing then             -- typing in the library searches it
    if ch <= 32 or ch > 255 and ch>>24 ~= 117 then return false end
    startTyping(search, "text")
  end
  if not typing or ui.screen ~= "import" and ui.screen ~= "songinfo" and ui.screen ~= "songs" and ui.screen ~= "change" then typing = nil return false end
  if ui.screen == "songs" and PAGES[ch] then return false end
  local info, key, at = typing.info, typing.key, typing.at
  local text = info[key]
  local n = utf8.len(text)
  local function put(add)
    local cut = utf8.offset(text, at+1)
    info[key] = text:sub(1, cut-1)..add..text:sub(cut)
    typing.at = at+utf8.len(add)
  end
  local function drop(from)                               -- the letter after this many
    local a, b = utf8.offset(text, from+1), utf8.offset(text, from+2)
    info[key] = text:sub(1, a-1)..text:sub(b)
    typing.at = from
  end
  local act = ENDS[ch]
  if act == "back" then if at > 0 then drop(at-1) end
  elseif act == "delete" then if at < n then drop(at) end
  elseif act == "left" then typing.at = max(0, at-1)
  elseif act == "right" then typing.at = min(n, at+1)
  elseif act == "home" then typing.at = 0
  elseif act == "end" then typing.at = n
  elseif info == search and (act == "next" or act == "down" or act == "done") then
    if ch == 27 then search.text = "" end
    typing, K.keys, K.focus = nil, true, found and found[1] and "song1" or "import"
  elseif info == search and act == "up" then
  elseif act == "next" or act == "up" or act == "down" then
    local order = info.genre and (info.title and {"title", "about", "genre"} or {"genre"}) or {"title", "about"}
    local i = 1
    for k, name in ipairs(order) do if name == key then i = k end end
    startTyping(info, order[(i-1+(act == "up" and -1 or 1))%#order+1])
  elseif act == "done" then typing = nil
  elseif act == "paste" then
    local clip = r.APIExists("CF_GetClipboard") and r.CF_GetClipboard("") or ""
    if clip ~= "" then put((tidy(clip))) end
  else
    local code = letter and letter > 0 and letter or ch>>24 == 117 and ch&0xFFFFFF or ch
    if code >= 32 and code ~= 127 and code <= 0x10FFFF and n < 400 and (ch < 0x10000 or ch>>24 == 117) then put(utf8.char(code)) end
  end
  return true
end

---------------------------------------------------------------- the list of songs

local function quiet() if r.GetPlayState() ~= 0 then r.OnStopButton() end end

local firstTime
function U.open(name)
  if not B.built(name) then return firstTime(name) end
  local path = B.project(name)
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

-- Moves the open song or level to the synths, and saves it if nothing else was unsaved. Where a player
-- went back to a built-in sound after an earlier move (done is "1"), that track stays.
function U.switch(done)
  local cur = E.cur()
  local ok, err = T.installSounds()
  if not ok then E.say(err) return end
  local proj = cur.project
  local _, path = r.EnumProjects(-1, "")
  local clean = path ~= "" and r.IsProjectDirty(proj) == 0
  r.Undo_BeginBlock2(proj)
  local fits = P.canFit(cur)
  local moved, stayed = 0, 0
  if done ~= "1" then moved, stayed = P.switch(cur) end
  P.fit(cur)
  if stayed == 0 and #P.missingFor(cur) == 0 then r.SetProjExtState(proj, EXT, "synths", "2") end
  r.Undo_EndBlock2(proj, "Reaper Guitar Practice: play through Dexed and MT Power Drum Kit", -1)
  if moved == 0 and not fits then E.say("Dexed or MT Power Drum Kit did not load. Restart REAPER and try again.") return end
  r.MarkProjectDirty(proj)
  if clean then                                           -- with a copy of the file as it was
    local keep = path..(moved > 0 and "-before-synths" or "-before-one-effect")
    local data = not r.file_exists(keep) and contents(path)
    local f = data and io.open(keep, "wb")
    if f then f:write(data) f:close() end
    r.Main_SaveProject(proj, false)
  end
  E.say((moved > 0 and "This now plays through Dexed and MT Power Drum Kit." or "This project was updated: one effect on each track.")
    ..(clean and "" or " Save the project in REAPER to keep this."))
end

-- Runs on every frame. Projects made before the synths came move over once, when they are open
-- and stopped. The mark in the project keeps a player's own choice to go back.
local looked
function U.modernize()
  local cur = E.cur()
  if looked == cur or not (cur.workout or cur.song) or E.playing() then return end
  looked = cur
  P.lookAgain()
  local _, done = r.GetProjExtState(cur.project, EXT, "synths")
  if done == "" and P.canSwitch(cur) or done ~= "2" and P.canFit(cur) then U.switch(done) end
end

---------------------------------------------------------------- importing

local function titleOf(song, file)
  return song.title or (file:gsub("%.[^%.]*$", ""))
end

local function prepare(shift)
  local p = pending
  p.shift = shift
  p.song = L.build(p.raw, {shift=shift})
end

-- Moves the song on the import screen to the player's tuning, which may just have changed.
function U.refit()
  local p = pending
  if not p then return end
  p.fit, p.low = nil, nil
  if p.song.part then p.fit, p.low = L.fit(p.song.tracks[p.song.part]) end
  prepare(p.fit or 0)
end

-- Shows what is in a file. song is its place in the library, if it has one already.
local function present(file, data, song)
  local raw, err = L.read(data)
  if not raw then E.say(err) return end
  pending = {file=file, data=data, raw=raw, print=B.print(raw), folder=song and song.folder}
  local ok, trouble = pcall(function() prepare(0) pending.part = pending.song.part U.refit() end)
  if not ok then
    r.ShowConsoleMsg("Reaper Guitar Practice could not read "..file..":\n"..tostring(trouble).."\n")
    pending = nil
    E.say("This file could not be read. REAPER's console window has the details.")
    return
  end
  pending.info = song and {title=song.title, about=song.about}
    or {title=tidy(titleOf(pending.song, file)), about=tidy(pending.song.artist or "")}
  typing = nil
  ui.screen, K.focus, ui.status = "import", nil, nil
end
function U.offer(path)
  if E.cur().project and E.playing() then E.stop() end
  local file = path:match("[^/\\]+$") or path
  if not B.isScore(file) then E.say("That is not a Guitar Pro file. It takes .gp, .gpx, .gp5, .gp4 and .gp3.") return end
  local data = contents(path)
  if not data then E.say("Could not open "..plain(file)..".") return end
  present(file, data)
end
-- A song from an imported folder has no REAPER project until it is first opened.
firstTime = function(name)
  local song = B.get(name)
  local data = song and B.data(song)
  if not data then E.say("The Guitar Pro file is missing from this song's folder.") return end
  if E.cur().project and E.playing() then E.stop() end
  present(song.file, data, song)
end

---------------------------------------------------------------- whole folders

-- Files and folders dropped on the window.
function U.drop(paths)
  if #paths == 1 and not B.isFolder(paths[1]) then U.offer(paths[1]) return end
  for _, path in ipairs(paths) do
    if not B.isFolder(path) then E.say("Drop one song at a time, or a whole folder.") return end
  end
  if E.cur().project and E.playing() then E.stop() end
  U.enterList()
  for _, path in ipairs(paths) do B.queue(path) end
  B.start()
end
-- Runs on every frame. Importing a folder waits while something plays.
function U.work()
  if not B.job or E.playing() then return end
  local busy = typing or gfx.mouse_cap ~= 0 or gfx.mouse_x ~= U.mouseX or gfx.mouse_y ~= U.mouseY
  U.mouseX, U.mouseY = gfx.mouse_x, gfx.mouse_y
  local done = B.work(busy and 0.02 or 0.06)               -- more of the time while the player just watches
  if not done then return end
  found = nil
  local function n(count, one, many) return count == 1 and "1 "..one or count.." "..many end
  local text = done.only and "" or done.added == 0 and "No new songs." or n(done.added, "new song", "new songs").." in the library."
  if (done.doubles or 0) > 0 then
    text = text.." "..n(done.doubles, "duplicate was", "duplicates were").." taken out of the list. Import status shows which, and can put them back."
  elseif done.only and not done.broken then listed = nil return end
  if done.copies > 0 then text = text.." "..n(done.copies, "copy was", "copies were").." skipped." end
  if done.failed > 0 then text = text.." "..n(done.failed, "file", "files").." could not be imported. Import status says why." end
  if done.other > 0 then text = text.." "..n(done.other, "Power Tab file was", "Power Tab files were").." left out." end
  if #done.missing > 0 then text = text.." This folder is empty or can't be reached: "..plain(done.missing[1]) end
  if done.broken then text = "Can't save in "..plain(ROOT)..". The import stopped." end
  U.report, listed = text:gsub("^ ", ""), nil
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

local asked                                               -- the pitch chosen for a song that was imported before
local function build()
  local p = pending
  local info = {title=tidy(p.info.title), about=tidy(p.info.about)}
  if info.title == "" then info.title = tidy(titleOf(p.song, p.file)) end
  typing = nil
  local original = " (original tuning)"
  local stays = (p.fit or 0) ~= 0 and p.shift == 0        -- a copy at its own pitch stands beside one that was moved
  local name = p.folder
  if not name then
    B.refresh()
    B.prints()
    for folder in pairs(B.same(p.print)) do
      if B.built(folder) then
        if (folder:sub(-#original) == original) == stays then
          if writeInfo(folder, info) and U.open(folder) then
            tellProject(r.EnumProjects(-1, ""), info)
            asked = p.shift
            E.say("You already had this song, so your copy is open.")
          end
          pending = nil
          return
        end
      else name = folder end
    end
  end
  quiet()
  P.lookAgain()
  local ok, err = T.installSounds()
  if not ok then E.say(err) return end
  local file = name and B.get(name).file
  if not name then
    local base = folderName(info.title..((p.song.artist or "") ~= "" and " - "..p.song.artist or ""))..(stays and original or "")
    name, file = B.add(base, p.data, p.file:match("([^%.]+)$"):lower(), {print=p.print, title=info.title, about=info.about})
    if not name then E.say("Can't save in "..plain(ROOT)) return end
  end
  local dir = ROOT..sep..name
  r.Main_OnCommand(41929, 0)
  local proj = r.EnumProjects(-1, "")
  p.song.title = info.title
  r.PreventUIRefresh(1)
  local ran, whole = xpcall(P.build, debug.traceback, proj, p.song)
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.Main_OnCommand(40295, 0)                              -- View: Zoom out project, so the whole song shows
  r.UpdateArrange()
  if not ran then
    r.ShowConsoleMsg("Reaper Guitar Practice could not build the song:\n"..tostring(whole).."\n")
    E.say("This song could not be opened. REAPER's console window has the details.")
    return
  end
  B.put(name, {file=file, print=p.print, title=info.title, about=info.about})
  B.putBack(name)                                         -- opened from its file, so it is wanted
  tellProject(proj, info)
  r.SetProjExtState(proj, EXT, "song", name)
  if #P.missing(p.song) == 0 then r.SetProjExtState(proj, EXT, "synths", "2") end
  r.SetProjExtState(proj, EXT, "songfile", file)
  r.SetProjExtState(proj, EXT, "songshift", tostring(p.shift))
  r.SetProjExtState(proj, EXT, "songtuning", table.concat(L.guitar, ","))
  r.SetProjExtState(proj, EXT, "songpart", tostring(p.part or 0))
  r.SetProjExtState(proj, EXT, "version", T.version)
  r.Main_SaveProjectEx(proj, dir..sep..name..".rpp", 8)   -- 8: the tab becomes this file
  pending = nil
  ui.screen, K.focus = "song", nil
  local without = P.missing(p.song)
  if #without > 0 then
    E.say("REAPER doesn't have "..table.concat(without, " or ")..", so simpler built-in sounds are used.")
  end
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
  cur.raw, cur.shift = raw, tonumber(shift) or 0          -- the pitch it was built at, in half-steps from the file
  local ok, song = pcall(L.build, raw, {shift=cur.shift})
  if not ok then E.say("The Guitar Pro file in this song's folder could not be read.") return cur end
  if not B.get(name) then B.refresh() end
  local known = B.get(name)
  cur.info = known and {title=known.title, about=known.about} or {title=tidy(titleOf(song, file)), about=tidy(song.artist or "")}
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
  cur.moved = P.moved(cur)
  if cur.moved ~= 0 then cur.song = L.build(raw, {shift=cur.shift+cur.moved}) end
  local _, tuned = r.GetProjExtState(proj, EXT, "songtuning")
  local fit = sg.part and L.fit(cur.song.tracks[sg.part])
  if fit and cur.song.shift ~= 0 and fit ~= cur.song.shift and (tuned ~= "" and tuned or "60,55,51,46,41,36") ~= table.concat(L.guitar, ",") then
    E.say("This song is set for another tuning. Press Pitch, then My tuning, to match yours.")
  end
  return cur
end

---------------------------------------------------------------- pitch, for songs and levels

local function noteOff() if E.playing() then r.Main_OnCommand(40345, 0) end end   -- Send all notes off to all plug-ins
local function steps(n) return fmt("%d half-step%s", math.abs(n), math.abs(n) == 1 and "" or "s") end
local LEVEL = {60, 55, 51, 46, 41, 36}                    -- how the levels are written

-- Half-steps from how the song or level is written, and what fits the player's guitar, if anything does.
function U.pitch()
  local cur = E.cur()
  return (cur.shift or 0)+(cur.moved or 0)
end
function U.pitchFit()
  local cur = E.cur()
  if cur.song then return sg.part and L.fit(cur.song.tracks[sg.part]) end
  return L.fit({tuning=LEVEL})
end
-- The tuning that makes the frets on the page right.
function U.tuningNow()
  local cur = E.cur()
  local open = {}
  if cur.song then
    local t = cur.song.tracks[sg.part]
    if not (t and t.open) then return end
    open = t.open
  else for s, p in ipairs(LEVEL) do open[s] = p+(cur.moved or 0) end end
  return L.tuningName({tuning=open})
end
-- quiet: the coach does it by itself, so nothing is said and the project is saved if it was saved before.
function U.setPitch(to, quiet)
  local cur = E.cur()
  if not cur.workout and not cur.song or E.recording() then return end
  local fit = U.pitchFit() or 0
  to = max(min(-12, fit), min(max(12, fit), to))
  if to == U.pitch() then return end
  local proj, by = cur.project, to-(cur.shift or 0)
  local song
  if cur.song then
    local ok, made = pcall(L.build, cur.raw, {shift=to})
    if not ok then return end
    song = made
  end
  local _, path = r.EnumProjects(-1, "")
  local clean = quiet and path ~= "" and r.IsProjectDirty(proj) == 0
  r.Undo_BeginBlock2(proj)
  local ok = P.move(cur, by, song)
  r.Undo_EndBlock2(proj, "Reaper Guitar Practice: move the pitch", -1)
  if not ok then                                          -- building a song changes the file's notes, so go back
    if song then cur.song = L.build(cur.raw, {shift=U.pitch()}) sg.secId = nil end
    E.say("It can't go any further.")
    return
  end
  noteOff()
  cur.moved = by
  if song then
    cur.song, sg.secId = song, nil
    r.SetProjExtState(proj, EXT, "songtuning", table.concat(L.guitar, ","))
  end
  r.MarkProjectDirty(proj)
  if clean then r.Main_SaveProject(proj, false) end
  if quiet then return end
  if not song then r.SetProjExtState(proj, EXT, "pitch", to == U.pitchFit() and "" or "own") end
  local tuning = U.tuningNow()
  E.say((to == 0 and "Original pitch." or "The band sounds "..steps(to)..(to < 0 and " lower." or " higher."))
    ..(to == U.pitchFit() and " This matches your guitar." or tuning and " To match it, tune your guitar to "..tuning.."." or ""))
end
function U.pitchBy(n) U.setPitch(U.pitch()+n) end
function U.pitchMine()
  local fit = U.pitchFit()
  if not fit then E.say("These frets don't work in your tuning, at any pitch.") return end
  if fit == U.pitch() then
    if E.cur().workout then r.SetProjExtState(E.cur().project, EXT, "pitch", "") end
    E.say("This already matches your guitar.") return
  end
  U.setPitch(fit)
end
-- Levels follow the player's tuning, unless the player moved one. tell: also say what to tune.
function U.matchLevel(tell)
  local cur = E.cur()
  if not cur.workout then return end
  local _, own = r.GetProjExtState(cur.project, EXT, "pitch")
  local fit, low = L.fit({tuning=LEVEL})
  if own == "" then U.setPitch(fit or 0, true) end
  if not tell then return end
  if not fit then E.say("The levels don't work in your tuning. They stay in C standard.")
  elseif low then E.say("For the levels, tune your lowest string to "..L.noteName(low)..".") end
end

-- The row of controls that Pitch opens in place of the usual ones.
function U.pitchButton(x, y)
  local n = U.pitch()
  return K.button("Pitch: "..(n > 0 and "+" or "")..n, x, y, function() ui.pitch, K.focus = true, "pitchup" end, {id="pitch", sign="pitch"})
end
function U.pitchRow(x, y)
  local n, fit = U.pitch(), U.pitchFit()
  K.text("Pitch", x, y+5, "gold")
  local bx = K.button("Down", x+38, y, function() U.pitchBy(-1) end, {id="pitchdown", sign="down"})
  K.text((n > 0 and "+" or "")..n, bx+14, y+5, "bone", nil, "center")
  bx = K.button("Up", bx+32, y, function() U.pitchBy(1) end, {id="pitchup", sign="up"})
  bx = K.button("My tuning", bx+4, y, U.pitchMine, {id="pitchmine", on=fit == n, color="gold"})
  bx = K.button("Original pitch", bx, y, function() U.setPitch(0) end, {id="pitchzero", on=n == 0, color="gold"})
  K.button("Done", bx+4, y, function() ui.pitch, K.focus = nil, "pitch" end, {id="pitchdone", sign="check"})
end
-- Runs on every frame. Puts the page right after an undo in REAPER, and sets the pitch that was
-- chosen on the import screen for a song that was here already.
function U.pitchWatch()
  local cur = E.cur()
  if not cur.workout and not cur.song then return end
  if asked and cur.song then
    local to = asked
    asked = nil
    if to ~= U.pitch() then U.setPitch(to) end
  end
  local count = r.GetProjectStateChangeCount(cur.project)
  if cur.count == count then return end
  cur.count = count
  local moved = P.moved(cur)
  if cur.moved == nil then                                -- a level that was just opened
    cur.moved = moved
    U.matchLevel(true)
  elseif moved ~= cur.moved then
    cur.moved = moved
    if cur.song then cur.song = L.build(cur.raw, {shift=cur.shift+moved}) sg.secId = nil end
  end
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
  E.rec.arm()
  r.Main_OnCommand(1013, 0)
end
U.record = record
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
  sg.qn, sg.at = nil, nil
  if not E.playing() then                                 -- the page shows where REAPER's cursor is
    local at = E.cursor()-cur.before
    if math.abs(at-leadIn()) > 0.01 then sg.at = at end   -- waiting to start isn't a place in the music
    return
  end
  local qn = r.TimeMap2_timeToQN(cur.project, r.GetPlayPositionEx(cur.project))-cur.before
  local _, _, from, to = range()
  if sg.loop and sg.lastQN and qn < sg.lastQN-(to-from)/2 then
    sg.passes = sg.passes+1
    if sg.ramp and rate() < 0.999 then
      setRate(min(1, rate()+0.05))
      E.say(fmt("Faster: %.0f%% speed", rate()*100))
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
local function openFor(t)
  if (t.lift or 0) == 0 then return openNames end
  local names = {}
  for pc = 0, 11 do names[pc] = L.noteName(pc+t.lift) end
  return names
end
local marks = {[-2]="bb", [-1]="b", [0]="", "#", "##"}
local letters = {[0]="C","D","E","F","G","A","B"}
local function namesFor(bar)
  local _, key = tonic(bar)
  local names = {}
  local t = song().tracks[sg.part]
  local lift = t and t.lift or 0                          -- the names are those on the page
  local spell = page.speller(page.moveKey(key, lift), bar.minor)
  for pc = 0, 11 do
    local s = spell[(pc+lift)%12]
    names[pc] = letters[s[1]]..marks[s[2]]
  end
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
            local twice = false                           -- a note written in both voices is played once
            for _, m in ipairs(ev.notes) do twice = twice or m[1] == n.string and m[2] == n.fret end
            if not twice then ev.notes[#ev.notes+1] = {n.string, n.fret, n.sound} end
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
  K.button("Back", 10, 10, function() ui.screen, K.focus = where, nil end, {id="back", sign="back"})
end
local function save(k, v) r.SetExtState(EXT, k, v, true) end

local resumed
function U.enterList()
  if not B.job then B.refresh(true) end
  found, typing = nil, nil
  ui.screen, K.focus, ui.status = "songs", nil, nil
  if not resumed and B.waiting() then B.start() end       -- folders that were not finished last time
  resumed = true
  B.compare()                                             -- songs from before this was there, or after a crash
end

-- For the practice board: reads the library, and finds a song in it.
function U.ready()
  if not B.job then B.refresh(true) end
  B.settle()
end
function U.get(folder)
  local song = B.get(folder)
  if song and not song.artist then B.settle() end
  return song
end

-- The screen where a genre or a type is picked. go gets the name, "-" for songs without a genre, or nil for all.
local picking
local function pick(what, list, now, go, all, from)
  picking = {what=what, list=list, now=now, go=go, all=all, from=from, page=1}
  typing = nil
  ui.screen, K.focus = "pick", nil
end
local function label(name) return name == "-" and "No genre" or name end
local function picked(name) ui.screen, K.focus = picking.from, picking.what picking.go(name) end
local pager
local function pickList()
  if not picking then U.enterList() return end
  local p = picking
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  K.button("Back", 10, 10, function() ui.screen, K.focus = p.from, p.what end, {id="back", sign="back"})
  K.text(p.what == "genre" and "PICK A GENRE" or "PICK A TYPE", K.w/2, 16, "gold", "big", "center")
  local pw = min(720, K.w-20)
  local x, y = floor((K.w-pw)/2), 40
  K.panel(x, y, pw, K.h-y-10, "gold")
  local columns = pw >= 700 and 4 or 3
  local rows = max(1, (K.h-y-44)//25)
  local cells = {}
  if p.all then cells[1] = {nil, p.all, "All"} end
  for _, c in ipairs(p.list) do cells[#cells+1] = {c[1], c[2], label(c[1])} end
  p.page = pager(#cells, rows*columns, p.page, function(by) p.page = p.page+by end)
  local w = (pw-24)//columns
  for i = 1, rows*columns do
    local n = (p.page-1)*rows*columns+i
    local c = cells[n]
    if c then
      local cx, cy = x+12+(i-1)//rows*w, y+8+(i-1)%rows*25
      local on = c[1] == p.now
      K.button("", cx, cy, function() picked(c[1]) end, {w=w-6, h=21, on=on, color="gold", id="pick"..n, off=c[2] == 0 and not on})
      local many = c[2] and tostring(c[2]) or ""
      local tone = on and "dark" or c[2] == 0 and "dim" or "bone"
      K.text(fitText(c[3], w-30-K.measure(many)), cx+8, cy+6, tone, nil, nil, on)
      K.text(many, cx+w-14, cy+6, on and "dark" or "quiet", nil, "right", on)
    end
  end
  if not K.focus then K.focus = "pick1" end
end
-- Every genre there is to give a song: those in the library, and the usual ones.
local function allGenres()
  local list, seen = {}, {}
  for _, g in ipairs((B.choices("genre", {text=""}))) do seen[g[1]] = true if g[1] ~= "-" then list[#list+1] = {g[1]} end end
  for _, g in ipairs(B.genres) do if not seen[g] then list[#list+1] = {g} end end
  table.sort(list, function(a, b) return a[1] < b[1] end)
  list[#list+1] = {"-"}
  return list
end
-- The rows that set a genre and a type. leave: nothing has to be picked, because it changes many songs.
local function sortFields(info, x, y, w, leave)
  field("Genre", info, "genre", x, y, w-86, leave and "Type or pick one, or leave it as it is" or "None. Type or pick one.")
  K.button("Pick", x+w-78, y, function()
    local now = info.genre ~= "" and B.genreName(info.genre) or leave and "" or "-"
    pick("genre", allGenres(), now, function(g) info.genre = g == "-" and (leave and "No genre" or "") or g end, nil, ui.screen)
  end, {w=78, id="genre", sign="list"})
  K.text("Type", x, y+31, "gold")
  local bx = x+86
  for i, k in ipairs(B.kinds) do
    bx = K.button(k, bx, y+26, function() typing = nil info.kind = leave and info.kind == k and "" or k end, {id="kind"..i, on=info.kind == k, color="gold"})
  end
end

-- The screen that changes an imported song's name, description, genre and type.
local editing
local function editInfo(folder, info, from)
  P.lookAgain()
  B.settle()
  local song = B.get(folder)
  editing = {folder=folder, from=from, info={title=info.title, about=info.about, genre=song and song.genre or "", kind=song and song.kind}}
  editing.genre, editing.kind = editing.info.genre, editing.info.kind
  startTyping(editing.info, "title")
  ui.screen, K.focus = "songinfo", nil
end
local function leaveInfo()
  typing = nil
  if editing.from == "song" and song() then ui.screen, K.focus = "song", nil else U.enterList() end
end
local function saveInfo()
  local info = {title=tidy(editing.info.title), about=tidy(editing.info.about)}
  if info.title == "" then E.say("A song needs a name.") return end
  if not writeInfo(editing.folder, info) then return end
  local genre, kind = B.genreName(editing.info.genre), editing.info.kind
  local known = B.get(editing.folder)
  if genre ~= editing.genre or kind ~= editing.kind then
    local own = known.ownGenre
    if genre ~= editing.genre then own = genre == "" and "-" or genre end
    if not B.choose({{known, own, kind ~= editing.kind and kind or known.ownKind}}) then
      E.say("The library could not be saved. Check that its folder can be written to.") return
    end
  end
  local cur = E.cur()
  if cur.name == editing.folder and song() then
    cur.info = info
    tellProject(cur.project, info)
    r.MarkProjectDirty(cur.project)
  end
  leaveInfo()
end

-- The screen that gives a genre or a type to every song in the list.
local many
local function changeMany()
  many = {songs={}, info={genre="", kind=""}}
  for _, item in ipairs(found) do if item.folder then many.songs[#many.songs+1] = item end end
  typing = nil
  ui.screen, K.focus = "change", nil
end
local function countSongs(n) return n == 1 and "1 song" or n.." songs" end
local function saveMany()
  local genre, kind = B.genreName(many.info.genre), many.info.kind
  if genre == "" and kind == "" then E.say("Pick a genre or a type first.") return end
  if genre == "No genre" then genre = "-" end
  local list = {}
  for i, song in ipairs(many.songs) do
    list[i] = {song, genre ~= "" and genre or song.ownGenre, kind ~= "" and kind or song.ownKind}
  end
  local was = B.choose(list)
  if not was then E.say("The library could not be saved. Check that its folder can be written to.") return end
  U.report = "Changed "..countSongs(#list)..(genre ~= "" and ". Genre: "..label(genre) or "")..(kind ~= "" and ". Type: "..kind or "").."."
  U.undo = {was=was, report=U.report}
  -- the list goes on showing them
  if genre ~= "" and search.genre then search.genre = genre end
  if kind ~= "" and search.kind then search.kind = kind end
  U.enterList()
end
local function change()
  if not many then U.enterList() return end
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  K.button("Back", 10, 10, U.enterList, {id="back", sign="back"})
  K.text("CHANGE "..#many.songs..(#many.songs == 1 and " SONG" or " SONGS"), K.w/2, 16, "gold", "big", "center")
  local pw = min(620, K.w-20)
  local x, y = floor((K.w-pw)/2), 44
  K.panel(x, y, pw, 128, "gold")
  local first = many.songs[1].title
  if #many.songs > 1 then first = first..(#many.songs > 2 and ", "..many.songs[2].title.." and "..#many.songs-2 .." more" or " and "..many.songs[2].title) end
  K.text(fitText(first, pw-28), x+14, y+12, "bone")
  sortFields(many.info, x+14, y+32, pw-28, true)
  K.text("What you don't pick stays as it is.", x+14, y+99, "quiet")
  K.button("Change "..countSongs(#many.songs), x+pw-154, y+92, saveMany, {w=140, h=24, on=true, color="gold", id="save", sign="check"})
  if not K.focus then K.focus = "genre" end
  clickedAway()
end
local function switchSounds()
  if E.playing() then E.stop() end
  U.switch()
end
local function songInfo()
  if not editing then U.enterList() return end
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  K.button("Back", 10, 10, leaveInfo, {id="back", sign="back"})
  K.text("EDIT SONG", K.w/2, 16, "gold", "big", "center")
  local pw = min(620, K.w-20)
  local x, y = floor((K.w-pw)/2), 44
  K.panel(x, y, pw, 156, "gold")
  field("Name", editing.info, "title", x+14, y+12, pw-28, "The song's name")
  field("Description", editing.info, "about", x+14, y+38, pw-28, "Anything you want to remember")
  sortFields(editing.info, x+14, y+64, pw-28)
  K.button("Save", x+pw-96, y+120, saveInfo, {w=82, h=24, on=true, color="gold", id="save", sign="check"})
  local cur = E.cur()
  if song() and cur.name == editing.folder and P.canSwitch(cur) then
    y = y+166
    K.panel(x, y, pw, 62, "gold")
    K.wrap("This song uses the simple built-in sounds. You can change it to Dexed and MT Power Drum Kit. Notes and recordings stay.", x+14, y+12, pw-150, "bone", 3)
    K.button("Change sounds", x+pw-124, y+18, switchSounds, {w=110, h=24, id="switch"})
  end
  if not K.focus then K.focus = "save" end
  clickedAway()
end

local function setFavorite(song)
  B.put(song.folder, {favorite=not song.favorite})
  found = nil
end
-- What the search finds, favorites first, with a heading over each group.
local function find()
  if found and found.text == search.text and found.genre == search.genre and found.kind == search.kind and found.order == search.order then return end
  local same = found == nil and listPage or 1
  local favorites, others = B.search(search)
  local all = search.text == "" and not search.genre and not search.kind
  found = {text=search.text, genre=search.genre, kind=search.kind, order=search.order, all=all, songs=#favorites+#others}
  if #favorites > 0 then
    found[1] = {heading="FAVORITES", count=#favorites}
    table.move(favorites, 1, #favorites, 2, found)
  end
  if #others > 0 then
    found[#found+1] = {heading=not all and "FOUND" or #favorites > 0 and "ALL OTHER SONGS" or "ALL SONGS", count=#others}
    table.move(others, 1, #others, #found+1, found)
  end
  listPage = same
end
local ORDER = {name="Name", artist="Artist", new="Newest"}
local function nextOrder() search.order = not search.order and "artist" or search.order == "artist" and "new" or nil end
local function turn(by) listPage = listPage+by end
-- A bar at the side of a long list. It can be dragged, and then shows where in the list it is.
local dragging
local function bar(x, y, h, rows)
  local pages = math.ceil(#found/rows)
  if pages < 2 then return end
  local size = max(12, h//pages)
  local down = gfx.mouse_cap&1 ~= 0
  local over = K.mx >= x-2 and K.mx < x+10 and K.my >= y and K.my < y+h
  if down and over and not U.held then dragging = true end
  if not down then dragging = nil end
  U.held = down
  if dragging then listPage = max(1, min(pages, 1+floor((K.my-y-size/2)/(h-size)*(pages-1)+0.5))) end
  local at = y+floor((h-size)*(listPage-1)/(pages-1)+0.5)
  K.rect(x, y, 6, h, {8,8,16})
  K.rect(x, at, 6, size, (dragging or over) and "gold" or {120,120,160})
  if not dragging then return end
  local item = found[(listPage-1)*rows+1]
  if item and item.heading then item = found[(listPage-1)*rows+2] end
  if not item then return end
  return function()                                       -- drawn last, over the list
    local text = fitText(search.order == "artist" and item.artist ~= "" and item.artist or item.title, 200)
    local w = K.measure(text)+24
    local by = max(y, min(y+h-24, at+size//2-12))
    K.panel(x-w-6, by, w, 24, "gold")
    K.text(text, x-w+6, by+7, "gold")
  end
end
-- The page buttons under a list, and the mouse wheel. Returns the page to show.
pager = function(count, rows, at, go)
  local pages = max(1, math.ceil(count/rows))
  local wheel = gfx.mouse_wheel or 0
  if wheel ~= 0 then at = at+(wheel < 0 and 1 or -1) gfx.mouse_wheel = 0 end
  at = max(1, min(pages, at))
  if pages > 1 then
    local by = K.h-36
    K.text("Page "..at.." of "..pages, K.w/2, by+5, "quiet", nil, "center")
    K.button("-10", K.w/2-118, by, function() go(-10) end, {id="back10", off=at == 1})
    K.button("", K.w/2-84, by, function() go(-1) end, {id="earlier", sign="previous", off=at == 1})
    K.button("", K.w/2+60, by, function() go(1) end, {id="later", sign="next", off=at == pages})
    K.button("+10", K.w/2+88, by, function() go(10) end, {id="on10", off=at == pages})
  end
  return at
end

-- The screen that picks a folder to import. It walks through the folders of the computer.
local browse = {page=1}
local function parent(path)                               -- "" is the list of drives
  if path == "/" or path == "" then return end
  if path:match("^%a:[/\\]?$") then return "" end
  local up = path:gsub("[/\\]+$", ""):match("^(.*)[/\\]") or ""
  if up:match("^%a:$") then return up..sep end
  if up:match("^[/\\]*[^/\\]*$") and path:match("^\\\\") then return "" end
  return up == "" and sep or up
end
local function goTo(path)
  local dirs, scores = {}, 0
  if path == "" then
    for c in ("CDEFGHIJKLMNOPQRSTUVWXYZ"):gmatch(".") do
      if r.EnumerateSubdirectories(c..":"..sep, 0) or r.EnumerateFiles(c..":"..sep, 0) then dirs[#dirs+1] = c..":"..sep end
    end
  else
    dirs = B.dirs(path)
    for _, f in ipairs(B.files(path)) do if B.isScore(f) then scores = scores+1 end end
    table.sort(dirs, function(a, b) return a:lower() < b:lower() end)
  end
  browse = {path=path, dirs=dirs, scores=scores, page=1}
  K.focus = nil
end
local function chooseFolder()
  local last = r.GetExtState(EXT, "folder")
  if last == "" or not B.isFolder(last) then last = os.getenv("USERPROFILE") or os.getenv("HOME") or "" end
  goTo(last)
  ui.screen = "folders"
end
local function importFolder(path)
  save("folder", parent(path) or path)
  local busy = B.job
  U.report = nil
  B.start(path)
  U.enterList()
  if busy then E.say("This folder is next in line.") end
end
local function folders()
  if not browse.path then chooseFolder() end
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  K.button("Back", 10, 10, U.enterList, {id="back", sign="back"})
  K.text("PICK A FOLDER", K.w/2, 16, "gold", "big", "center")
  local pw = min(720, K.w-20)
  local x, y = floor((K.w-pw)/2), 40
  K.panel(x, y, pw, 58, "gold")
  local here = browse.path
  K.text(fitText(here == "" and "This computer" or here, pw-226), x+16, y+12, "gold")
  local text = #browse.dirs == 1 and "1 folder" or #browse.dirs.." folders"
  if browse.scores > 0 then text = text..", "..(browse.scores == 1 and "1 Guitar Pro file" or browse.scores.." Guitar Pro files").." here" end
  K.text(here == "" and "Pick a drive" or fitText(text..". The folders inside are searched too.", pw-226), x+16, y+32, "bone")
  local up = parent(here)
  K.button("Up", x+pw-206, y+16, function() goTo(up) end, {w=50, h=26, id="up", sign="up", off=not up})
  K.button("Import this folder", x+pw-152, y+16, function() importFolder(here) end, {w=138, h=26, on=here ~= "", off=here == "", color="gold", id="importfolder", sign="folder"})
  y = y+66
  K.panel(x, y, pw, K.h-y-10, "gold")
  local rows = max(1, (K.h-y-44)//25)
  browse.page = pager(#browse.dirs, rows, browse.page, function(by) browse.page = browse.page+by end)
  if #browse.dirs == 0 then K.text("No folders in here.", K.w/2, y+40, "quiet", nil, "center") end
  for i = 1, rows do
    local name = browse.dirs[(browse.page-1)*rows+i]
    if name then
      local ry = y+8+(i-1)*25
      local path = here == "" and name or here..(here:match("[/\\]$") and "" or sep)..name
      local w = here == "" and pw-24 or pw-88
      K.button("", x+12, ry, function() goTo(path) end, {w=w, h=21, id="folder"..i})
      K.sign("folder", x+19, ry+5, "gold")
      K.text(fitText(name, w-32), x+35, ry+6, "bone")
      if here ~= "" then K.button("Import", x+w+16, ry, function() importFolder(path) end, {w=58, h=21, id="take"..i}) end
    end
  end
  if not K.focus then K.focus = #browse.dirs > 0 and "folder1" or "up" end
end

-- The screen with the imports that are not finished, and the files that did not come in.
local importsPage = 1
local function openImports()
  importsPage, listed = 1, nil
  ui.screen, K.focus = "imports", nil
end
local function importList()
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  K.button("Back", 10, 10, U.enterList, {id="back", sign="back"})
  K.text("IMPORT STATUS", K.w/2, 16, "gold", "big", "center")
  local pw = min(720, K.w-20)
  local x, y = floor((K.w-pw)/2), 40
  K.panel(x, y, pw, K.h-y-10, "gold")
  local job = B.job
  if not listed or listed.job ~= job then
    listed = {job=job}
    local open, bad = B.unfinished(), B.problems()
    if #open > 0 then listed[1] = {heading="NOT FINISHED"} table.move(open, 1, #open, 2, listed) end
    if #bad > 0 then
      listed[#listed+1] = {heading="FILES THAT COULD NOT BE IMPORTED", count=#bad}
      table.move(bad, 1, #bad, #listed+1, listed)
    end
    local double = B.doubles()
    if #double > 0 then
      listed[#listed+1] = {heading="DUPLICATES TAKEN OUT", count=#double, doubles=true}
      table.move(double, 1, #double, #listed+1, listed)
    end
  end
  if #listed == 0 then K.text("All done. Every file was imported.", K.w/2, y+40, "quiet", nil, "center") end
  local rows = max(1, (K.h-y-44)//25)
  importsPage = pager(#listed, rows, importsPage, function(by) importsPage = importsPage+by end)
  for i = 1, rows do
    local n = (importsPage-1)*rows+i
    local item = listed[n]
    local ry = y+8+(i-1)*25
    if item and item.heading then
      K.text(item.heading..(item.count and "  "..item.count or ""), x+14, ry+7, "gold")
      if item.doubles then K.text("Nearly the same tab as another song", x+pw-14, ry+7, "quiet", nil, "right")
      elseif item.count then
        K.button("Try again", x+pw-164, ry, function() U.report = nil B.retry() end, {w=86, h=21, id="again", sign="retry", off=job ~= nil})
        K.button("Clear list", x+pw-74, ry, function() B.clearProblems() listed = nil end, {w=62, h=21, id="clearlist", off=job ~= nil})
      end
    elseif item and item.of then
      local tw = K.text(fitText(item.song.folder, floor(pw*0.42)), x+14, ry+6, "bone")
      K.text(fitText("same as "..item.of.folder, pw-tw-130), x+28+tw, ry+6, "quiet")
      K.button("Put back", x+pw-88, ry, function()
        if B.putBack(item.song.folder) then listed, found = nil, nil
        else E.say("The library could not be saved. Check that its folder can be written to.") end
      end, {w=76, h=21, id="putback"..n, off=job ~= nil})
    elseif item and item.why then
      local tw = K.text(fitText(item.name, floor(pw*0.45)), x+14, ry+6, "bone")
      K.text(fitText(item.why, pw-tw-42), x+28+tw, ry+6, "quiet")
    elseif item then
      local now = job and job.root == item.path
      local state = now and "importing now" or item.state == "" and "waiting" or item.state == "away" and "empty or can't be reached"
        or item.at > 0 and "paused, "..item.at..(item.at == 1 and " file done" or " files done") or "paused"
      local sw = K.measure(state)
      K.text(fitText(item.path, pw-sw-190), x+14, ry+6, "bone")
      K.text(state, x+pw-160-sw, ry+6, now and "gold" or "quiet")
      if now then K.button("Pause", x+pw-150, ry, function() B.pause() listed = nil end, {w=76, h=21, id="pause", sign="pause"})
      else
        K.button("Continue", x+pw-150, ry, function() U.report = nil B.start(item.path) listed = nil end, {w=76, h=21, on=true, color="gold", id="continue"..n, sign="play", off=job and item.state == ""})
        K.button("Remove", x+pw-70, ry, function() B.forget(item.path) listed = nil end, {w=58, h=21, id="remove"..n})
      end
    end
  end
  if not K.focus then K.focus = "back" end
end

local function songs()
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  back("title")
  K.text("SONG LIBRARY", K.w/2, 16, "gold", "big", "center")
  local pw = min(720, K.w-20)
  local x, y = floor((K.w-pw)/2), 40
  K.panel(x, y, pw, 58, "gold")
  local job = B.job
  if job and job.check then
    local total = #job.check.songs
    K.text("Looking for duplicates", x+16, y+12, "gold")
    K.text(E.playing() and "Waits while you play, then goes on." or fmt("Song %d of %d", min(job.check.at, total), total), x+16, y+28, "bone")
    K.meter(x+16, y+43, pw-250, 6, job.check.at/total, K.rgb.gold)
    K.button("Pause", x+pw-96, y+16, function() B.pause() found = nil end, {w=82, h=26, id="pause", sign="pause"})
  elseif job then
    local total = #job.files
    K.text(fmt(#job.dirs > 0 and "File %d of %d, still looking for more. New songs: %d" or "File %d of %d. New songs: %d", job.at, total, job.added), x+16, y+12, "gold")
    K.text(fitText(E.playing() and "Waits while you play, then goes on." or job.now or "Looking for Guitar Pro files", pw-250), x+16, y+28, "bone")
    K.meter(x+16, y+43, pw-250, 6, total > 0 and #job.dirs == 0 and job.at/total or 0, K.rgb.gold)
    K.button("Import status", x+pw-212, y+16, openImports, {w=112, h=26, id="imports", sign="list"})
    K.button("Pause", x+pw-96, y+16, function() B.pause() found = nil end, {w=82, h=26, id="pause", sign="pause"})
  elseif U.report then
    local undo = U.undo and U.undo.report == U.report and U.undo.was
    K.wrap(U.report, x+16, y+12, pw-(undo and 216 or 130), "bone", 3)
    if undo then
      K.button("Undo", x+pw-182, y+16, function()
        if B.choose(undo) then U.report, found = nil, nil E.say("Changed back.") else E.say("The library could not be saved. Check that its folder can be written to.") end
      end, {w=82, h=26, id="undo", sign="retry"})
    end
    K.button("OK", x+pw-96, y+16, function() U.report = nil end, {w=82, h=26, on=true, color="gold", id="ok", sign="check"})
  else
    local open = #B.unfinished()
    local more = open > 0 or #B.problems() > 0 or B.left > 0
    K.text("Import Guitar Pro songs", x+16, y+12, "gold")
    K.wrap(open == 1 and "1 import is not finished. See Import status." or open > 1 and open.." imports are not finished. See Import status."
      or "One song or a whole folder. You can also drop them here.", x+16, y+28, pw-(more and 364 or 248), "bone", 2)
    local bx = x+pw-(more and 334 or 218)
    bx = K.button("One song", bx, y+16, choose, {w=92, h=26, on=true, color="gold", id="import", sign="file"})
    bx = K.button("Whole folder", bx, y+16, chooseFolder, {w=108, h=26, id="folder", sign="folder"})
    if more then K.button("Import status", bx, y+16, openImports, {w=112, h=26, id="imports", sign="list"}) end
  end
  y = y+66
  if job and found and job.added >= (found.added or 0)+50 then found = nil end
  find()
  found.added = found.added or job and job.added
  field("Search", search, "text", x+4, y, pw-4, "A song, artist, genre, tuning or anything in the description")
  y = y+25
  local bx = K.button(fitText("Genre: "..(search.genre and label(search.genre) or "All"), 150), x, y, function()
    local list, total = B.choices("genre", search)
    pick("genre", list, search.genre, function(g) search.genre = g end, total, "songs")
  end, {id="genre", on=search.genre ~= nil, color="gold"})
  bx = K.button("Type: "..(search.kind or "All"), bx, y, function()
    local list, total = B.choices("kind", search)
    pick("kind", list, search.kind, function(k) search.kind = k end, total, "songs")
  end, {id="kind", on=search.kind ~= nil, color="gold"})
  bx = K.button("Sort: "..ORDER[search.order or "name"], bx, y, nextOrder, {id="order"})
  if not found.all then
    K.button("Clear", bx, y, function() search.text, search.genre, search.kind, typing = "", nil, nil, nil end, {id="clear", sign="clear"})
    if found.songs > 0 then
      local text = "Change "..countSongs(found.songs)
      local w = K.measure(text)+30
      K.button(text, x+pw-w, y, changeMany, {w=w, id="change", sign="edit"})
    end
  end
  y = y+25
  local rows = max(1, (K.h-y-44)//25)
  K.panel(x, y, pw, K.h-y-10, "gold")
  listPage = pager(#found, rows, listPage, turn)
  if #found == 0 then
    K.text(job and "New songs show here as they come in." or not found.all and "No songs found. Press Clear to see them all."
      or "No songs yet. Import one to get started.", K.w/2, y+40, "quiet", nil, "center")
    clickedAway()
    return
  end
  local shown = 0
  local tip = bar(x+pw-10, y+8, rows*25-4, rows)
  for i = 1, rows do
    local item = found[(listPage-1)*rows+i]
    local ry = y+8+(i-1)*25
    if item and item.heading then
      local tw = K.text(item.heading, x+14, ry+7, "gold")
      K.text(tostring(item.count), x+22+tw, ry+7, "quiet")
      K.rect(x+34+tw+K.measure(tostring(item.count)), ry+11, pw-48-tw-K.measure(tostring(item.count)), 1, {74,74,100})
    elseif item then
      shown = shown+1
      local w = pw-188
      K.area("star"..shown, x+9, ry, 26, 21, function() setFavorite(item) end)
      K.icon(item.favorite and "star" or "staroff", x+14, ry+floor((21-select(2, K.iconSize("star")))/2))
      K.button("", x+40, ry, function() U.open(item.folder) end, {w=w, h=21, id="song"..shown})
      local title = fitText(item.title, item.about == "" and w-16 or floor(w*0.45))
      local tw = K.text(title, x+48, ry+6, "bone")
      if item.about ~= "" then K.text(fitText(item.about, w-tw-32), x+62+tw, ry+6, "quiet") end
      K.button("Edit", x+w+44, ry, function() editInfo(item.folder, item, "songs") end, {w=58, h=21, id="edit"..shown, sign="edit"})
      K.button("Board", x+w+106, ry, function() E.board.askSong(item.folder, item.title) end,
        {w=64, h=21, id="board"..shown, sign="board", on=E.board.hasSong(item.folder), color="gold"})
    end
  end
  if tip then tip() end
  if not K.focus then K.focus = shown > 0 and "song1" or "import" end
  clickedAway()
end

local function import()
  local p = pending
  if not p then U.enterList() return end
  local s = p.song
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  back("songs")
  K.text("SET UP SONG", K.w/2, 16, "gold", "big", "center")
  local pw = K.w-20
  local x, y = 10, 38
  K.panel(x, y, pw, 78, "gold")
  field("Name", p.info, "title", x+14, y+8, pw-28, titleOf(s, p.file))
  field("Description", p.info, "about", x+14, y+31, pw-28, "Anything you want to remember")
  local low, high = 999, 0
  for _, t in ipairs(s.tempos) do low, high = min(low, t.bpm), max(high, t.bpm) end
  local tempo = fmt("%.0f", low) == fmt("%.0f", high) and fmt("%.0f BPM", low) or fmt("%.0f to %.0f BPM", low, high)
  local bars = #s.bars == 1 and "1 bar" or #s.bars.." bars"
  local parts = #s.sections == 1 and "1 section" or #s.sections.." sections"
  local about = fmt("%s, %s, %s", tempo, bars, parts)
  K.text(about, x+14, y+59, "bone")
  local format = p.raw.format or ""
  if K.measure(format)+K.measure(about)+50 < pw then K.text(format, x+pw-14, y+59, "quiet", nil, "right") end

  y = y+86
  local foot = 86
  local rows = max(1, (K.h-y-foot-44)//19)
  local ph = K.h-y-foot-16
  K.panel(x, y, pw, ph, "gold")
  local c1, c2, c3, c4 = x+30, x+floor(pw*0.34), x+floor(pw*0.62), x+floor(pw*0.74)
  for _, c in ipairs({{c1, "Pick your part"}, {c2, "Instrument"}, {c3, "Channel"}, {c4, "Tuning"}}) do K.text(c[2], c[1], y+8, "gold") end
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
  local mine = L.tuningName({tuning=L.guitar})
  local function change(bx, by) K.button("Change tuning", bx, by, function() typing = nil E.tuning.open() end, {id="tuning"}) end
  if p.fit and p.fit ~= 0 then
    local bx = K.button("My tuning: "..mine, x+14, y+10, function() prepare(p.fit) end, {id="mine", on=p.shift ~= 0, color="gold"})
    bx = K.button("Original pitch", bx, y+10, function() prepare(0) end, {id="original", on=p.shift == 0, color="gold"})
    change(bx, y+10)
    local n = math.abs(p.fit)
    local text = p.shift ~= 0
      and fmt("The band goes %s %d half-step%s to match your guitar.", p.fit < 0 and "down" or "up", n, n == 1 and "" or "s")
      or "The song keeps its own pitch. You would have to retune your guitar to play along."
    K.wrap(text, x+14, y+36, pw-bw-44, "bone", 2)
    if p.shift ~= 0 and p.low then K.text("Tune your lowest string to "..L.noteName(p.low)..".", x+14, y+66, "gold") end
  elseif p.fit then
    K.text("This song already matches your guitar in "..mine..".", x+14, y+14, "bone")
    if p.low then K.text("Tune your lowest string to "..L.noteName(p.low)..".", x+14, y+32, "gold") end
    change(x+14, y+52)
  else
    K.wrap(p.part and "This part doesn't work on a guitar in "..mine..", so the song keeps its own pitch."
      or "This song has no guitar tab, so there is no sheet music. The band still plays.", x+14, y+14, pw-bw-44, "bone", 3)
    if p.part then change(x+14, y+52) end
  end
  K.button(p.folder and "Open song" or "Add and open", x+pw-bw-12, y+20, build, {w=bw, h=34, on=true, color="gold", id="build", sign="play"})
  if not K.focus then K.focus = "build" end
  clickedAway()
end

local function turnGuide()
  setMuted(not muted())
  E.say(muted() and "Your part is silent, so you play it alone." or "You hear your part along with the band.")
end
local function stage()
  local cur = E.cur()
  local s = cur.song
  if not s then
    if cur.songfile and cur.songfile ~= "" then
      K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
      back("songs")
      K.text("The sheet music for this song is not available.", K.w/2, K.h/2-20, "bone", nil, "center")
      K.text("You can still play it in REAPER.", K.w/2, K.h/2, "quiet", nil, "center")
    else U.enterList() end
    return
  end
  local t = s.tracks[sg.part]
  local playing = E.playing()
  local first, last, from, to = range()
  local qn = sg.qn or sg.at
  local b = first
  if qn then
    b = 1
    for i, bar in ipairs(s.bars) do if qn >= bar.qn-1e-6 then b = i end end
    if playing then b = max(first, min(last, b)) end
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
  local bx = K.button("Library", x, y, function() if playing then E.stop() end U.enterList() end, {id="songs", sign="songs"})
  bx = K.button("Edit", bx, y, function() if playing then E.stop() end editInfo(cur.name, cur.info, "song") end, {id="edit", sign="edit"})
  bx = E.board.button(E.board.hasSong(cur.name), bx, y, function() E.board.askSong(cur.name, cur.info.title) end)
  local tempo = s.tempos[1].bpm
  for _, m in ipairs(s.tempos) do if m.qn <= max(0, qn or from)+1e-6 then tempo = m.bpm end end
  local speed = rate()
  local meter = fmt("%.0f BPM, %d/%d", tempo*speed, bar.num, bar.den)
  K.text(meter, right, y+5, "gold", nil, "right")
  local room = right-bx-K.measure(meter)-22
  local tw = K.text(fitText(cur.info.title, room), bx+6, y+5, "bone")
  if cur.info.about ~= "" and room-tw > 60 then K.text(fitText(cur.info.about, room-tw-14), bx+20+tw, y+5, "quiet") end

  y = y+24
  bx = K.button("", x, y, function() pickSection(sg.section-1) end, {id="earlier", sign="previous"})
  local sectionW = min(210, floor((right-x)*0.4))
  local here = s.sections[sg.section]
  K.button(fitText(here and here.title or "Whole song", sectionW-14), bx, y, function() pickSection(0) end,
    {w=sectionW, on=true, color="gold", id="section"})
  bx = K.button("", bx+sectionW+4, y, function() pickSection(sg.section+1) end, {id="later", sign="next"})
  local tw = right-bx-6
  K.text(here and fmt("Section %d of %d", sg.section, #s.sections) or fmt("%d sections", #s.sections), bx+6, y, "quiet")
  K.text(sg.loop and "Loop "..(sg.passes+1) or "Once through", right, y, "bone", nil, "right")
  K.meter(bx+6, y+13, tw, 6, qn and max(0, min(1, (qn-from)/(to-from))) or 0, K.rgb.gold, min(32, last-first+1))

  y = y+24
  bx = K.button(playing and "Stop" or "Play", x, y, toggle, {w=62, on=true, color=playing and "red" or "gold", id="play", sign=playing and "stop" or "play"})
  bx = K.button(E.recording() and "Stop" or "Record", bx, y, E.rec.open, {on=E.recording(), color="red", id="rec", sign=E.recording() and "stop" or "record"})
  bx = K.button("-5", bx+4, y, function() setRate(speed-0.05) end, {id="slower"})
  local speedW = 86
  K.text(fmt("%.0f%% speed", speed*100), bx+speedW/2-2, y, speed >= 0.999 and "gold" or "bone", nil, "center")
  K.meter(bx, y+13, speedW-4, 6, (speed-0.25)/0.75, K.rgb.gold)
  bx = K.button("+5", bx+speedW, y, function() setRate(speed+0.05) end, {id="faster"})
  bx = K.button("Loop: "..(sg.loop and "On" or "Off"), bx+4, y, function() setLoop(not sg.loop) end, {id="loop"})
  K.button("Auto speed: "..(sg.ramp and "On" or "Off"), bx, y, function()
    sg.ramp = not sg.ramp
    E.say(sg.ramp and "Loops get 5% faster each time, up to full speed." or "The speed stays where you set it.")
  end, {id="ramp"})

  y = y+24
  bx = x
  if ui.pitch then U.pitchRow(x, y)
  elseif t then
    local others = K.measure("Your part: Guide: OffNotes: HiddenNeck: OffPitch: -12Options")+6*14+2*14+5*4
    local room = right-x-others
    bx = K.button((room < 90 and "Part: " or "Your part: ")..fitText(t.name, max(30, room < 90 and room+K.measure("Your ") or room)), bx, y, nextPart, {id="part"})
    bx = K.button("Guide: "..(muted() and "Off" or "On"), bx, y, turnGuide, {id="mute"})
    bx = K.button("Notes: "..(sg.notes == "all" and "All" or "Hidden"), bx, y,
      function() sg.notes = sg.notes == "all" and "hidden" or "all" end, {id="notes"})
    bx = K.button("Neck: "..(sheet and "Off" or "On"), bx, y, function() st.view = sheet and "stage" or "sheet" save("view", st.view) end, {id="view"})
  end
  if not ui.pitch then bx = U.pitchButton(bx, y) end
  if not ui.pitch then K.button("Options", bx, y, function() ui.from, ui.screen, K.focus = "song", "options", nil end, {id="more", sign="options"}) end

  local whyH = 36
  local neckH = (sheet or not t) and 0 or 118
  local foot = K.h-whyH-neckH-4
  local u = K.u
  local sx, sy, sw, sh = 6, strip+3, K.w-12, foot-strip-7
  if t then
    K.rect(sx-2, sy-2, sw+4, sh+4, {8,8,16}) K.rect(sx-1, sy-1, sw+2, sh+2, {96,88,84})
    gfx.mode = 0
    E.scroll.input(sx, sy, sw, sh, not E.board.asking())
    page.draw({song=s, track=t, bar=b, qn=qn, loop={first=first, last=last}, turn=sg.loop, show=sg.notes == "all", lines=sheet and 4 or 2,
      scroll=E.scroll, playing=playing}, sx*u, sy*u, sw*u, sh*u)
    gfx.mode = 4
    E.scroll.draw()
  else
    K.panel(sx, sy, sw, sh, "gold")
    K.text("This song has no guitar tab.", K.w/2, sy+sh/2-12, "bone", nil, "center")
    K.text("The band still plays, with a REAPER track for each instrument.", K.w/2, sy+sh/2+6, "quiet", nil, "center")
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
      local a = now and fitText(describe(now, names), neckW-60) or playing and qn and qn < from and "Get ready" or "-"
      K.text(a, 46, foot+5, "bone")
      local text = after and "Next  "..plain(describe(after, names))
      if text and K.measure(text)+K.measure(a)+70 < neckW then K.text(text, neckW-4, foot+5, "quiet", nil, "right") end
    else K.text("Playing from memory. Set Notes to All if you need a look.", 14, foot+5, "quiet") end
    N.board({sec=sec, now=now, after=after, notes=sg.notes, accent="ember", tuning=t.open, names=names, openNames=openFor(t), root=(tonic(bar))},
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
  local barText = playing and qn and qn < from and "Get ready" or "Bar "..bar.number.." of "..s.bars[#s.bars].number
  K.text(barText, K.w-16, wy+13, "quiet", nil, "right")
  local width = K.w-12-34-K.measure(barText)-24
  if ui.status and r.time_precise() < ui.untilTime then K.wrap(plain(ui.status), 36, K.measure(plain(ui.status)) > width and wy+6 or wy+13, width, "gold", 2)
  elseif t then
    local names = {}
    for i = #t.open, 1, -1 do names[#names+1] = L.noteName(t.open[i]) end
    local text = "Tuning, low to high: "..table.concat(names, " ")..".  "
    if (t.lift or 0) ~= 0 then text = text..fmt("Written %s %s than it sounds.", steps(t.lift), t.lift > 0 and "higher" or "lower")
    elseif s.shift ~= 0 then text = text..fmt("The band sounds %s %s.", steps(s.shift), s.shift < 0 and "lower" or "higher")
    else text = text..P.instrument(t)..", channel "..(t.channel+1).."." end
    K.text(fitText(text, width), 36, wy+13, "bone")
  end
end

function U.draw(screen)
  if screen == "songs" then songs() elseif screen == "import" then import() elseif screen == "songinfo" then songInfo()
  elseif screen == "pick" then pickList() elseif screen == "change" then change()
  elseif screen == "folders" then folders() elseif screen == "imports" then importList() else stage() end
end

function U.enter()
  if ui.screen == "song" and song() then toggle() return true end
end

function U.key(ch)
  local s = ui.screen
  if ch == 27 then
    if s == "song" and song() and E.playing() then E.stop() end
    if s == "pick" and picking then ui.screen, K.focus = picking.from, picking.what
    elseif s == "songinfo" and editing then leaveInfo()
    elseif s == "songs" then ui.screen, K.focus = "title", nil else U.enterList() end
    return
  end
  if s == "songs" and PAGES[ch] then turn(PAGES[ch]) return end
  if s ~= "song" or not song() then return end
  local c = ch >= 32 and ch < 127 and string.char(ch):lower() or ""
  if c == " " then toggle()
  elseif c:match("%d") and (tonumber(c) == 0 or song().sections[tonumber(c)]) then pickSection(tonumber(c))
  elseif c == "," or c == "<" then pickSection(sg.section-1)
  elseif c == "." or c == ">" then pickSection(sg.section+1)
  elseif c == "-" then setRate(rate()-0.05)
  elseif c == "+" or c == "=" then setRate(rate()+0.05)
  elseif c == "[" then U.pitchBy(-1)
  elseif c == "]" then U.pitchBy(1)
  elseif c == "l" then setLoop(not sg.loop)
  elseif (c == "g" or c == "m") and sg.part then turnGuide()
  elseif c == "p" then nextPart()
  elseif c == "f" then E.scroll.follow()
  elseif PAGES[ch] then E.scroll.page(PAGES[ch])
  elseif c == "n" then sg.notes = sg.notes == "all" and "hidden" or "all"
  elseif c == "v" then st.view = st.view == "stage" and "sheet" or "stage" save("view", st.view) end
end

return U
end

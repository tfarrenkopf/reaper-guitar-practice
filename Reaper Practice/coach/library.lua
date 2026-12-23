-- The library of imported songs: what is in it, and bringing in whole folders of files.
-- Every song has a folder in ROOT with a copy of its Guitar Pro file. Its REAPER project joins it
-- when the song is first opened. The library's own files, all plain text with tabs between the fields:
--   library.txt            one line per song: folder, favorite, file, print, name, description.
--                          Changes are added at the end, so the last line for a folder counts.
--   imported files.txt     files that were looked at: path, the song it became, a remark. A file that did
--                          not come in has no song, but the reason. "-" is one the player took off that list.
--   folders to import.txt  one line per import: folder, state, files done, files found. No state is one that
--                          runs by itself, "paused" waits for the player, "away" could not be reached.
-- In the last two the last line for a path counts as well. A line without its end was cut off by a crash.
--
-- A song comes in like this, so that a crash at any point leaves no half song: its copy is written as
-- .part and read back, then it gets its line in library.txt, then the copy gets its real name.
return function(ROOT, L, tools)
local r = reaper
local D = dofile(tools.here.."import"..tools.sep.."describe.lua")(L, tools.plain)
local sep = tools.sep
local B = {songs={}, print=D.print}                       -- songs: sorted by name
local CATALOG, DONE, QUEUE = ROOT..sep.."library.txt", ROOT..sep.."imported files.txt", ROOT..sep.."folders to import.txt"
local byFolder, byPrint, taken = {}, {}, {}

local function contents(path)
  local f = io.open(path, "rb")
  if not f then return nil, "The file could not be opened." end
  local size = f:seek("end")
  f:seek("set")
  local data = f:read("a")
  f:close()
  if not data or #data ~= size then return nil, "Only a part of the file could be read." end
  return data
end
local function add(path, line)
  local f = io.open(path, "ab")
  if not f then return false end
  local ok = f:write(line, "\n")
  return f:close() and ok and true or false
end
-- A file's whole lines. A last line that a crash cut off is closed, so that the next one starts fresh.
local function lines(path)
  local data = contents(path) or ""
  if data ~= "" and data:sub(-1) ~= "\n" then add(path, "") end
  return data:gmatch("([^\r\n]*)\r?\n")
end
local function key(s) return tools.plain(s):lower() end

function B.isScore(name) name = name:lower() return name:match("%.gpx?$") or name:match("%.gp[345]$") or name:match("%.gtp$") end

---------------------------------------------------------------- the songs

local function dirs(path)
  local out, i = {}, 0
  r.EnumerateSubdirectories(path, -1)                     -- look again, not at what REAPER remembers
  while true do
    local name = r.EnumerateSubdirectories(path, i)
    if not name then return out end
    out[#out+1] = name
    i = i+1
  end
end
local function files(path)
  local out, i = {}, 0
  r.EnumerateFiles(path, -1)
  while true do
    local name = r.EnumerateFiles(path, i)
    if not name then return out end
    out[#out+1] = name
    i = i+1
  end
end
local function scoreIn(folder)
  for _, f in ipairs(files(ROOT..sep..folder)) do if B.isScore(f) then return f end end
end

function B.project(folder) return ROOT..sep..folder..sep..folder..".rpp" end
function B.built(folder) return r.file_exists(B.project(folder)) end
function B.get(folder) return byFolder[folder] end
function B.data(song)
  if not song.file then return end
  local path = ROOT..sep..song.folder..sep..song.file
  if not r.file_exists(path) then os.rename(path..".part", path) end
  return contents(path)
end

local function index(song)
  song.sort = key(song.title)
  song.find = song.sort.." "..key(song.about).." "..key(song.folder)
  if song.print then
    byPrint[song.print] = byPrint[song.print] or {}
    byPrint[song.print][song.folder] = song
  end
end
local function sorted() table.sort(B.songs, function(a, b)
  if a.sort ~= b.sort then return a.sort < b.sort end return a.folder < b.folder end) end

local function read()
  local seen = {}
  for line in lines(CATALOG) do
    local folder, fav, file, print, title, about = line:match("^([^\t]+)\t([01])\t([^\t]+)\t(%x*)\t([^\t]+)\t([^\t]*)$")
    if folder then seen[folder] = {folder=folder, favorite=fav == "1", file=file ~= "-" and file or nil, print=print ~= "" and print or nil, title=title, about=about} end
  end
  return seen
end
-- Reads the library once, and after that only looks for song folders that came or went.
local catalog
function B.refresh()
  catalog = catalog or read()
  local there, list = {}, {}
  taken = {}
  for _, folder in ipairs(dirs(ROOT)) do
    there[folder], taken[folder:lower()] = true, true
    local song = byFolder[folder] or catalog[folder]
    if not song and B.built(folder) then                  -- from before the library
      local text = contents(ROOT..sep..folder..sep.."name and description.txt") or ""
      local title, about = text:match("^Name: ([^\r\n]*)"), text:match("\nDescription: ([^\r\n]*)")
      song = {folder=folder, title=title and title ~= "" and tools.tidy(title) or folder, about=tools.tidy(about or ""), file=scoreIn(folder)}
    end
    if song then
      if not byFolder[folder] then byFolder[folder] = song index(song) end
      list[#list+1] = song
    end
  end
  for folder, song in pairs(byFolder) do
    if not there[folder] then
      byFolder[folder], catalog[folder] = nil, nil
      if song.print then byPrint[song.print][folder] = nil end
    end
  end
  B.songs = list
  sorted()
end

-- Saves a song's fields. It adds the song if the folder is new.
function B.put(folder, fields)
  local song = byFolder[folder]
  local new = not song
  song = song or {folder=folder, title=folder, about=""}
  for k, v in pairs(fields) do song[k] = v end
  if not add(CATALOG, table.concat({folder, song.favorite and "1" or "0", song.file or "-", song.print or "", song.title, song.about}, "\t")) then
    return false
  end
  if new then byFolder[folder], taken[folder:lower()], B.songs[#B.songs+1] = song, true, song end
  index(song)
  if not B.job then sorted() end
  return song
end

-- A folder with nothing but an unfinished copy is what a crash left behind. It can be used again.
local function leftover(name)
  if byFolder[name] or #dirs(ROOT..sep..name) > 0 then return false end
  for _, f in ipairs(files(ROOT..sep..name)) do if not f:match("%.part$") then return false end end
  return true
end
local function freeFolder(base)
  local name, n = base, 1
  while taken[name:lower()] and not leftover(name) do n = n+1 name = base.." ("..n..")" end
  return name
end

-- Songs from before the library get their print when something has to be compared with them.
function B.prints()
  for _, song in ipairs(B.songs) do
    if not song.print and song.file then
      local data = B.data(song)
      local raw = data and L.read(data)
      if raw then B.put(song.folder, {print=D.print(raw)}) end
    end
  end
end
-- The songs with the same music.
function B.same(print) return byPrint[print] or {} end

-- Favorites first, then the rest. Every word has to be in the name, the description or the folder.
function B.search(text)
  local words, favorites, others = {}, {}, {}
  for w in key(text):gmatch("%S+") do words[#words+1] = w end
  for _, song in ipairs(B.songs) do
    local fits = true
    for _, w in ipairs(words) do if not song.find:find(w, 1, true) then fits = false break end end
    if fits then local to = song.favorite and favorites or others to[#to+1] = song end
  end
  return favorites, others
end

-- Adds a song with a copy of its Guitar Pro file, in a new folder of its own. Returns the folder and the file.
function B.add(base, data, ending, fields)
  local folder = freeFolder(base)
  r.RecursiveCreateDirectory(ROOT..sep..folder, 0)
  local file = folder.."."..ending
  local path = ROOT..sep..folder..sep..file
  local f = io.open(path..".part", "wb")
  if not f then return end
  local ok = f:write(data)
  ok = f:close() and ok and contents(path..".part") == data
  fields.file = file
  if not ok or not B.put(folder, fields) then os.remove(path..".part") return end
  os.rename(path..".part", path)
  return folder, file
end

---------------------------------------------------------------- the list of imports

local imports, looked, tried                              -- by path: imports and files. tried: paths in order
local function readImports()
  if imports then return end
  imports, looked, tried = {}, {}, {}
  for line in lines(QUEUE) do
    local path, state, at, total = line:match("^([^\t]+)\t?([^\t]*)\t?(%d*)\t?(%d*)$")
    if path and path:match("%S") then
      if not imports[path] then imports[#imports+1] = path end
      imports[path] = {path=path, state=state, at=tonumber(at) or 0, total=tonumber(total) or 0}
    end
  end
  for line in lines(DONE) do
    local path, folder, why = line:match("^([^\t]+)\t([^\t]*)\t?([^\t]*)$")
    if path then
      if not looked[path] then tried[#tried+1] = path end
      looked[path] = {folder=folder, why=why}
    end
  end
end
local function mark(path, state, at, total)
  readImports()
  if not imports[path] then imports[#imports+1] = path end
  imports[path] = {path=path, state=state, at=at or 0, total=total or 0}
  r.RecursiveCreateDirectory(ROOT, 0)
  return add(QUEUE, table.concat({path, state, at or 0, total or 0}, "\t"))
end
local function note(path, folder, why)
  why = tools.tidy(why)
  local before = looked[path]
  if before and before.folder == folder and before.why == why then return true end
  if not before then tried[#tried+1] = path end
  looked[path] = {folder=folder, why=why}
  return add(DONE, path.."\t"..folder.."\t"..why)
end
-- The imports that are not finished.
function B.unfinished()
  readImports()
  local out = {}
  for _, path in ipairs(imports) do if imports[path].state ~= "done" then out[#out+1] = imports[path] end end
  return out
end
function B.waiting()
  for _, i in ipairs(B.unfinished()) do if i.state == "" then return i.path end end
end
-- The files that did not come in, each with the reason.
function B.problems()
  readImports()
  local out = {}
  for _, path in ipairs(tried) do
    if looked[path].folder == "" then out[#out+1] = {path=path, name=path:match("[^/\\]+$"), why=looked[path].why} end
  end
  return out
end
function B.clearProblems() for _, p in ipairs(B.problems()) do note(p.path, "-", p.why) end end
function B.forget(path) mark(path, "done") end            -- its songs stay

---------------------------------------------------------------- whole folders

local order = {gp=1, gpx=2, gp5=3, gp4=4, gp3=5, gtp=6}   -- the richest format of a song is read first

B.dirs, B.files = dirs, files
function B.isFolder(path) return not B.isScore(path) and (#dirs(path) > 0 or #files(path) > 0) end

function B.queue(folder)
  local short = folder:gsub("[/\\]+$", "")
  if short == "" or short:match("^%a:$") then short = short..sep end
  readImports()
  if not (B.job and B.job.root == short) then mark(short, "") end
  return short
end

local function newJob()
  B.refresh()
  B.prints()
  return {dirs={}, files={}, again={}, hollow={}, at=0, added=0, copies=0, before=0, failed=0, other=0, missing={}}
end
local function nextFolder(job, path)
  job.root, job.dirs, job.files, job.at, job.again, job.hollow = path, {{path=path, names={}}}, {}, 0, {}, {}
end
-- Starts or goes on with a folder, or with whatever waits. While something runs, the folder comes next.
function B.start(folder)
  folder = folder and B.queue(folder)
  if B.job then return end
  folder = folder or B.waiting()
  if not folder then return end
  B.job = newJob()
  nextFolder(B.job, folder)
end
-- Another try for the files that did not come in.
function B.retry()
  if B.job then return end
  local job = newJob()
  for _, p in ipairs(B.problems()) do
    local root = ""
    for _, i in ipairs(imports) do
      if #i > #root and p.path:sub(1, #i) == i and (i:match("[/\\]$") or p.path:sub(#i+1, #i+1):match("[/\\]")) then root = i end
    end
    local names = {}
    if root ~= "" then for name in p.path:sub(#root+1):gmatch("[^/\\]+") do names[#names+1] = name end names[#names] = nil end
    job.files[#job.files+1] = {path=p.path, name=p.name, names=names}
  end
  if #job.files > 0 then B.job = job end
end
local function leave()
  B.job = nil
  sorted()
end
function B.pause()
  local job = B.job
  if not job then return end
  if job.root then mark(job.root, "paused", job.at, #job.files) end
  leave()
end

local function look(job, dir)                             -- goes through one folder
  local subs, here = dirs(dir.path), files(dir.path)
  if #subs == 0 and #here == 0 then
    if not dir.second then dir.second = true job.hollow[#job.hollow+1] = dir
    elseif #dir.names == 0 then job.missing[#job.missing+1] = dir.path job.away = true end
    return
  end
  table.sort(subs, function(a, b) return a:lower() > b:lower() end)
  for _, name in ipairs(subs) do
    local names = table.move(dir.names, 1, #dir.names, 1, {})
    names[#names+1] = name
    local path = dir.path..(dir.path:match("[/\\]$") and "" or sep)..name
    if path:lower() ~= ROOT:lower() then job.dirs[#job.dirs+1] = {path=path, names=names} end
  end
  local found = {}
  for _, name in ipairs(here) do
    if B.isScore(name) then
      local stem, ending = name:lower():match("^(.*)%.(%w+)$")
      found[#found+1] = {path=dir.path..(dir.path:match("[/\\]$") and "" or sep)..name, name=name, names=dir.names, stem=stem, order=order[ending]}
    elseif name:lower():match("%.ptb$") then job.other = job.other+1 end
  end
  table.sort(found, function(a, b) if a.stem ~= b.stem then return a.stem < b.stem end return a.order < b.order end)
  table.move(found, 1, #found, #job.files+1, job.files)
end

local function hasNotes(raw)
  for _, t in ipairs(raw.tracks) do
    for _, bar in ipairs(t.bars) do
      for _, voice in ipairs(bar.voices or {}) do
        for _, beat in ipairs(voice) do if #beat.notes > 0 then return true end end
      end
    end
  end
end

local function bring(job, f)                              -- brings in one file
  job.now = f.name
  local seen = looked[f.path]
  if seen and byFolder[seen.folder] then job.before = job.before+1 return end
  local data, why = contents(f.path)
  local ok, print, title, about, artist = pcall(function()
    if not data then error(why, 0) end
    local raw, err = L.read(data)
    if not raw then error(err, 0) end
    if not hasNotes(raw) then error("There are no notes in this file.", 0) end
    return D.print(raw), D.describe(f.names, f.name, raw, L.build(raw, {shift=0}))
  end)
  if not ok then
    if not f.second then                                  -- another try at the end. It may still be downloading.
      f.second = true
      job.again[#job.again+1] = f
    else
      job.failed = job.failed+1
      if not note(f.path, "", tostring(print)) then job.broken = true end
    end
    return
  end
  local _, twin = next(B.same(print))
  title, about = tools.tidy(title), tools.tidy(about)
  if twin then
    job.copies = job.copies+1
    if twin.about == "" then B.put(twin.folder, {about=about}) end
    if not note(f.path, twin.folder, "a copy") then job.broken = true end
    return
  end
  local folder = B.add(tools.folderName(title..(artist and " - "..artist or "")), data, f.name:match("([^%.]+)$"):lower(),
    {print=print, title=title, about=about})
  if not folder then job.broken = true return end
  job.added = job.added+1
  if not note(f.path, folder, "") then job.broken = true end
end

-- Looks for files and brings them in by turns, so that songs come in from the start.
local function step(job)
  if #job.dirs > 0 and (job.looks or job.at >= #job.files) then
    job.looks = false
    look(job, table.remove(job.dirs))
  elseif job.at < #job.files then
    job.at, job.looks = job.at+1, true
    bring(job, job.files[job.at])
  elseif #job.hollow > 0 then look(job, table.remove(job.hollow))
  elseif #job.again > 0 then bring(job, table.remove(job.again, 1))
  else return true end
end

-- Works for a moment. Runs on every frame. Returns the finished or broken job.
function B.work()
  local job = B.job
  if not job then return end
  local stop = r.time_precise()+0.03
  repeat
    local done = step(job)
    if job.broken then B.pause() return job end
    if done then
      if job.root then mark(job.root, job.away and "away" or "done", job.at, #job.files) job.away = nil end
      local more = B.waiting()
      if not more then leave() return job end
      nextFolder(job, more)
    end
  until r.time_precise() >= stop
end

return B
end

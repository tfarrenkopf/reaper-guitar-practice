-- The library of imported songs: what is in it, and bringing in whole folders of files.
-- Every song has a folder in ROOT with a copy of its Guitar Pro file. Its REAPER project joins it
-- when the song is first opened. The library's own files, all plain text with tabs between the fields:
--   library.txt            one line per song: folder, favorite, file, print, name, description.
--                          Changes are added at the end, so the last line for a folder counts.
--   imported files.txt     files that were looked at: path, the song it became, or why it could not be read
--   folders to import.txt  folders still to be gone through, one on each line
return function(ROOT, L, tools)
local r = reaper
local D = dofile(tools.here.."import"..tools.sep.."describe.lua")(L, tools.plain)
local sep = tools.sep
local B = {songs={}, print=D.print}                       -- songs: sorted by name
local CATALOG, DONE, QUEUE = ROOT..sep.."library.txt", ROOT..sep.."imported files.txt", ROOT..sep.."folders to import.txt"
local byFolder, byPrint, taken = {}, {}, {}

local function contents(path)
  local f = io.open(path, "rb")
  if not f then return end
  local data = f:read("a") f:close()
  return data
end
local function add(path, line)
  local f = io.open(path, "ab")
  if not f then return false end
  f:write(line, "\n")
  f:close()
  return true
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
function B.data(song) return song.file and contents(ROOT..sep..song.folder..sep..song.file) end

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
  local seen, data = {}, contents(CATALOG)
  if data and data ~= "" and data:sub(-1) ~= "\n" then add(CATALOG, "") end
  for line in (data or ""):gmatch("[^\n]+") do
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

function B.freeFolder(base)
  local name, n = base, 1
  while taken[name:lower()] do n = n+1 name = base.." ("..n..")" end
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

-- A copy of a Guitar Pro file in a new folder of its own.
function B.store(base, data, ending)
  local folder = B.freeFolder(base)
  r.RecursiveCreateDirectory(ROOT..sep..folder, 0)
  local file = folder.."."..ending
  local f = io.open(ROOT..sep..folder..sep..file, "wb")
  if not f then return end
  local ok = f:write(data)
  ok = f:close() and ok
  if ok then return folder, file end
end

---------------------------------------------------------------- whole folders

local order = {gp=1, gpx=2, gp5=3, gp4=4, gp3=5, gtp=6}   -- the richest format of a song is read first
local function queue()
  local out = {}
  for line in (contents(QUEUE) or ""):gmatch("[^\r\n]+") do if line:match("%S") then out[#out+1] = line end end
  return out
end
function B.waiting() return queue()[1] end

function B.isFolder(path) return not path:match("%.%w%w%w?%w?$") and (#dirs(path) > 0 or #files(path) > 0) end

function B.queue(folder)
  folder = folder:gsub("[/\\]+$", "")
  for _, q in ipairs(queue()) do if q == folder then return end end
  r.RecursiveCreateDirectory(ROOT, 0)
  add(QUEUE, folder)
end

-- Starts on the waiting folders, after adding one.
function B.start(folder)
  if B.job then return end
  if folder then B.queue(folder) end
  local todo = queue()
  if #todo == 0 then return end
  B.refresh()
  B.prints()
  local job = {dirs={}, files={}, at=0, added=0, copies=0, before=0, failed=0, other=0, missing={}, done={}}
  for i = #todo, 1, -1 do job.dirs[#job.dirs+1] = {path=todo[i], names={}} end
  for line in (contents(DONE) or ""):gmatch("[^\n]+") do
    local path, folder = line:match("^([^\t]+)\t([^\t]*)")
    if path and (folder == "" or byFolder[folder]) then job.done[path] = true end
  end
  B.job = job
end
function B.stop()
  B.job = nil
  sorted()
end

local function look(job)                                  -- goes through one folder
  local dir = table.remove(job.dirs)
  local subs, here = dirs(dir.path), files(dir.path)
  if #dir.names == 0 and #subs == 0 and #here == 0 then job.missing[#job.missing+1] = dir.path end
  table.sort(subs, function(a, b) return a:lower() > b:lower() end)
  for _, name in ipairs(subs) do
    local names = table.move(dir.names, 1, #dir.names, 1, {})
    names[#names+1] = name
    job.dirs[#job.dirs+1] = {path=dir.path..sep..name, names=names}
  end
  local found = {}
  for _, name in ipairs(here) do
    if B.isScore(name) then
      local stem, ending = name:lower():match("^(.*)%.(%w+)$")
      found[#found+1] = {path=dir.path..sep..name, name=name, names=dir.names, stem=stem, order=order[ending]}
    elseif name:lower():match("%.ptb$") then job.other = job.other+1 end
  end
  table.sort(found, function(a, b) if a.stem ~= b.stem then return a.stem < b.stem end return a.order < b.order end)
  table.move(found, 1, #found, #job.files+1, job.files)
end

local function bring(job, f)                              -- brings in one file
  job.now = f.name
  if job.done[f.path] then job.before = job.before+1 return end
  local function finish(folder, why) add(DONE, f.path.."\t"..folder.."\t"..tools.tidy(why)) end
  local data = contents(f.path)
  if not data then job.failed = job.failed+1 return end   -- offline, say. It gets another try next time.
  local raw, err = L.read(data)
  local ok, print, song = pcall(function()
    if not raw then error(err, 0) end
    return D.print(raw), L.build(raw, {shift=0})
  end)
  if not ok then
    job.failed = job.failed+1
    finish("", tostring(print))
    return
  end
  local _, twin = next(B.same(print))
  local title, about, artist = D.describe(f.names, f.name, raw, song)
  title, about = tools.tidy(title), tools.tidy(about)
  if twin then
    job.copies = job.copies+1
    if twin.about == "" then B.put(twin.folder, {about=about}) end
    finish(twin.folder, "a copy")
    return
  end
  local folder, file = B.store(tools.folderName(title..(artist and " - "..artist or "")), data, f.name:match("([^%.]+)$"):lower())
  if not folder or not B.put(folder, {file=file, print=print, title=title, about=about}) then
    job.broken = true
    return
  end
  job.added = job.added+1
  finish(folder, "")
end

-- Works for a moment. Runs on every frame. Returns the finished or broken job.
function B.work()
  local job = B.job
  if not job then return end
  local stop = r.time_precise()+0.03
  repeat
    if #job.dirs > 0 then look(job)
    elseif job.at < #job.files then
      job.at = job.at+1
      bring(job, job.files[job.at])
      if job.broken then B.stop() return job end
    else
      B.stop()
      if #job.missing == 0 then os.remove(QUEUE) end
      return job
    end
  until r.time_precise() >= stop
end

return B
end

-- The library of imported songs: what is in it, and bringing in whole folders of files.
-- Every song has a folder in ROOT with a copy of its Guitar Pro file. Its REAPER project joins it
-- when the song is first opened. The library's own files, all plain text with tabs between the fields:
--   library.txt            one line per song: folder, favorite, file, print, name, description.
--                          Changes are added at the end, so the last line for a folder counts.
--   imported files.txt     files that were looked at: path, the song it became, a remark. A file that did
--                          not come in has no song, but the reason. "-" is one the player took off that list.
--   folders to import.txt  one line per import: folder, state, files done, files found. No state is one that
--                          runs by itself, "paused" waits for the player, "away" could not be reached.
--   duplicates.txt         songs that were compared with those like them: folder, the song it is a copy of, and an
--                          empty field. A copy is left out of the list, but its folder stays. Without a copy the
--                          field is empty, and "-" is a song the player put back, which stays.
--   genres and types.txt   what the player chose: folder, genre, type, and an empty field that shows the line is
--                          whole. An empty choice is one the library makes by itself, "-" is no genre.
-- In all of these the last line for a folder or path counts. A line without its end was cut off by a crash.
--
-- A song comes in like this, so that a crash at any point leaves no half song: its copy is written as
-- .part and read back, then it gets its line in library.txt, then the copy gets its real name.
return function(ROOT, L, tools)
local r = reaper
local max = math.max
local D = dofile(tools.here.."import"..tools.sep.."describe.lua")(L, tools.plain)
local sep = tools.sep
local B = {songs={}, left=0, print=D.print}                     -- songs: sorted by name
local CATALOG, DONE, QUEUE = ROOT..sep.."library.txt", ROOT..sep.."imported files.txt", ROOT..sep.."folders to import.txt"
local OWN, DOUBLES = ROOT..sep.."genres and types.txt", ROOT..sep.."duplicates.txt"
local byFolder, byPrint, taken = {}, {}, {}
local readImports, looked, origin                         -- origin: the file a song came from, by its folder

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

local stale = true                                        -- genres and types have to be worked out again
local count = 0
local function index(song)
  song.sort = key(song.title)
  song.find = nil
  stale = true
  if not song.age then count = count+1 song.age = count end
  if song.print then
    byPrint[song.print] = byPrint[song.print] or {}
    byPrint[song.print][song.folder] = song
  end
end
local function before(a, b) if a.sort ~= b.sort then return a.sort < b.sort end return a.folder < b.folder end
local function sorted() table.sort(B.songs, before) end
local function insert(song)                               -- at its place among the sorted songs
  local low, high = 1, #B.songs+1
  while low < high do
    local mid = (low+high)//2
    if before(B.songs[mid], song) then low = mid+1 else high = mid end
  end
  table.insert(B.songs, low, song)
end

local own = {}                                            -- the player's genre and type, by folder
local double = {}                                         -- what duplicates.txt says, by folder
local allCompared = false                                 -- until a song comes in
local function read()
  local seen, n = {}, 0
  for line in lines(CATALOG) do
    local folder, fav, file, print, title, about = line:match("^([^\t]+)\t([01])\t([^\t]+)\t(%x*)\t([^\t]+)\t([^\t]*)$")
    if folder then
      local was = seen[folder]
      local age = was and was.age
      local edited = was and (was.edited or was.title ~= title or was.about ~= "" and was.about ~= about)
      if not age then n = n+1 age = n end
      seen[folder] = {folder=folder, favorite=fav == "1", file=file ~= "-" and file or nil, print=print ~= "" and print or nil, title=title, about=about, age=age, edited=edited or nil}
    end
  end
  for line in lines(OWN) do
    local folder, genre, kind = line:match("^([^\t]+)\t([^\t]*)\t([^\t]*)\t$")
    if folder then own[folder] = {genre ~= "" and genre or nil, kind ~= "" and kind or nil} end
  end
  for line in lines(DOUBLES) do
    local folder, of = line:match("^([^\t]+)\t([^\t]*)\t$")
    if folder then double[folder] = of end
  end
  count = max(count, n)
  return seen
end
-- Reads the library once, and after that only looks for song folders that came or went.
-- soon: the folders were looked through a moment ago, so that can wait.
local catalog, fresh
function B.refresh(soon)
  local now = r.time_precise()
  if soon and fresh and now-fresh < 30 then return end
  fresh = now
  readImports()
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
      if not byFolder[folder] then
        byFolder[folder] = song
        if own[folder] then song.ownGenre, song.ownKind = own[folder][1], own[folder][2] end
        index(song)
      end
    end
  end
  for folder, song in pairs(byFolder) do
    if not there[folder] then
      byFolder[folder], catalog[folder] = nil, nil
      if song.print then byPrint[song.print][folder] = nil end
    end
  end
  for _, song in pairs(byFolder) do if not B.isDouble(song) then list[#list+1] = song end end
  B.songs, stale = list, true
  B.left = #B.doubles()                                   -- how many copies are not in the list
  sorted()
end

-- Saves a song's fields. It adds the song if the folder is new.
function B.put(folder, fields)
  local song = byFolder[folder]
  if song and (fields.title and fields.title ~= song.title or fields.about and song.about ~= "" and fields.about ~= song.about) then song.edited = true end
  local new = not song
  local name = song and song.title
  song = song or {folder=folder, title=folder, about=""}
  for k, v in pairs(fields) do song[k] = v end
  if not add(CATALOG, table.concat({folder, song.favorite and "1" or "0", song.file or "-", song.print or "", song.title, song.about}, "\t")) then
    return false
  end
  if new or fields.title or fields.about or fields.print then index(song) end
  if new then
    byFolder[folder], taken[folder:lower()], allCompared = song, true, false
    insert(song)
  elseif song.title ~= name then sorted() end
  return song
end

---------------------------------------------------------------- the same tab more than once

-- The print finds files with exactly the same music. This finds those that differ in a few bars: tabs that somebody
-- corrected a little, or saved again under another name. Only songs with the same name, or with the same tempo,
-- length and tuning, are compared. Other tabs of a song stay.

-- The song this one is a copy of, as long as that is there.
function B.isDouble(song)
  local of = double[song.folder]
  of = of and of ~= "" and of ~= "-" and byFolder[of]
  return of and of ~= song and of or nil
end
local function saveDoubles(list)                          -- {{folder, of}, ...}
  local text = {}
  for i, d in ipairs(list) do text[i] = d[1].."\t"..d[2].."\t" end
  if #text > 0 and not add(DOUBLES, table.concat(text, "\n")) then return false end
  for _, d in ipairs(list) do double[d[1]] = d[2] end
  return true
end
-- The songs that were left out: {{song=, of=}, ...}.
function B.doubles()
  local out = {}
  for _, song in pairs(byFolder) do
    local of = B.isDouble(song)
    if of then out[#out+1] = {song=song, of=of} end
  end
  table.sort(out, function(a, b) return before(a.song, b.song) end)
  return out
end
function B.putBack(folder)
  local song = byFolder[folder]
  local of = song and B.isDouble(song)
  if not of then return true end
  if not saveDoubles({{folder, "-"}, {of.folder, "-"}}) then return false end
  insert(song)
  stale, B.left = true, #B.doubles()
  return true
end
-- A song the player did something with is never left out.
local function mine(song)
  return song.favorite or song.ownGenre or song.ownKind or song.edited or double[song.folder] == "-" or B.built(song.folder)
    or tools.keep and tools.keep(song.folder)
end
-- Songs that may be the same: by name, and by tempo, length and tuning. Only groups with one that wasn't compared.
local function groups()
  local by, out = {}, {}
  local function put(k, song) by[k] = by[k] or {} table.insert(by[k], song) end
  for _, song in ipairs(B.songs) do
    if song.file then
      local name = key(song.title):gsub("%b()", ""):gsub("%f[%w]ver%.? ?%d+", ""):gsub("%f[%w]the%f[%W]", ""):gsub("[^%w]", "")
      if name ~= "" then put("name "..name, song) end
      local facts = song.about:match("%d+ BPM, %d+:%d%d, [^.]+")
      if facts then put("facts "..facts, song) end
    end
  end
  for _, group in pairs(by) do
    local new = false
    for _, song in ipairs(group) do new = new or double[song.folder] == nil end
    if new and #group > 1 then out[#out+1] = group end
  end
  return out
end
-- The next step of the comparison: reads one song, or decides once all are read.
local function compare(check)
  check.at = check.at+1
  local song = check.songs[check.at]
  if song then
    local data = B.data(song)
    local ok, set, n = pcall(function()
      local raw = data and L.read(data)
      if raw then return D.bars(raw) end
    end)
    if ok and set then check.bars[song] = {set, n} end
    return
  end
  local out, list = {}, {}
  for _, group in ipairs(check.groups) do
    local own = {}
    for _, s in ipairs(group) do own[s] = mine(s) and true or false end
    table.sort(group, function(a, b)                      -- which to keep: the player's own, then the fullest, then the oldest
      if own[a] ~= own[b] then return own[a] end
      local x, y = check.bars[a] and check.bars[a][2] or 0, check.bars[b] and check.bars[b][2] or 0
      if x ~= y then return x > y end
      return a.age < b.age
    end)
    local kept = {}
    for _, s in ipairs(group) do
      local x = check.bars[s]
      if x and not out[s] then
        for _, k in ipairs(own[s] and {} or kept) do
          local y = check.bars[k]
          if D.alike(x[1], x[2], y[1], y[2]) then out[s] = k break end
        end
        if not out[s] then kept[#kept+1] = s end
      end
    end
  end
  local function last(s) while out[s] do s = out[s] end return s end   -- a copy of a copy
  for _, s in ipairs(check.songs) do
    if out[s] then list[#list+1] = {s.folder, last(s).folder} check.found = check.found+1
    elseif double[s.folder] == nil then list[#list+1] = {s.folder, ""} end
  end
  if not saveDoubles(list) then return "broken" end
  local left = {}
  for _, s in ipairs(B.songs) do if not out[s] then left[#left+1] = s end end
  B.songs, stale, B.left = left, true, #B.doubles()
  return "done"
end
local function newCheck()
  local check = {groups=groups(), songs={}, bars={}, at=0, found=0}
  local seen = {}
  for _, group in ipairs(check.groups) do
    for _, s in ipairs(group) do if not seen[s] then seen[s] = true check.songs[#check.songs+1] = s end end
  end
  return check
end

---------------------------------------------------------------- genre, type and artist

B.kinds, B.genres = D.kinds, D.styles

local function artistOf(song)                             -- folders are named "Song - Artist", up to 60 letters
  local base = song.folder:gsub(" %(original tuning%)", ""):gsub(" %(%d+%)$", "")
  local artist = base:match("^.+ %- (.+)$") or ""
  if #base >= 59 or artist == "" then                     -- cut off, so the description has it
    local first = song.about:match("^(.-)[,.] ") or song.about:match("^(.-)%.?$")
    if first ~= "" and #first < 60 and tools.plain(first):sub(1, #artist) == artist and (artist ~= "" or not song.about:find("BPM")) then artist = first end
  end
  return artist
end
local styleOf = {}                                        -- by the path of a folder
local function settle()
  if not stale then return end
  stale = false
  local votes = {}
  for _, song in ipairs(B.songs) do
    if not song.find then
      local path = origin[song.folder] or ""
      local dir = path:match("^(.*)[/\\]") or ""
      local known = styleOf[dir]
      if not known then
        known = {names={}}
        for name in dir:gmatch("[^/\\]+") do known.names[#known.names+1] = name end
        known.style = D.style(known.names)
        styleOf[dir] = known
      end
      song.artist = artistOf(song)
      song.artistSort = key(song.artist)
      song.madeGenre = known.style or D.said(song.about)
      song.words = table.concat({song.sort, key(song.about), key(song.folder)}, " ")
      song.madeKind = D.kind(song.title, song.about, known.names)
    end
    song.genre = song.ownGenre or song.madeGenre
    song.kind = song.ownKind or song.madeKind
    if song.genre and song.genre ~= "-" and song.artist ~= "" then
      local v = votes[song.artistSort] or {}
      votes[song.artistSort] = v
      v[song.genre] = (v[song.genre] or 0)+1
    end
  end
  for artist, v in pairs(votes) do
    local best
    for genre, n in pairs(v) do if not best or n > v[best] or n == v[best] and genre < best then best = genre end end
    votes[artist] = best
  end
  for _, song in ipairs(B.songs) do
    song.guess = votes[song.artistSort]                   -- what the artist's other songs are
    song.genre = song.genre or song.guess
    if song.genre == "-" then song.genre = nil end
    song.find = song.words.." "..key(song.genre or "")..(song.kind ~= "Song" and " "..song.kind:lower() or "")
  end
end
B.settle = settle
-- Whether a genre is, or is a kind of, another: thrash metal is metal.
local wide = {Metalcore="Metal", Grunge="Rock", Punk="Rock", ["Hardcore punk"]="Rock", Fusion="Jazz"}
function B.within(genre, group)
  if not genre then return group == "-" end
  return genre == group or wide[genre] == group or genre:lower():sub(-#group-1) == " "..group:lower() or genre:lower() == "post-"..group:lower()
end
-- The same words for a genre that is typed, whatever its capitals.
function B.genreName(text)
  text = tools.tidy(text)
  local low = key(text)
  for _, g in ipairs(D.styles) do if g:lower() == low then return g end end
  for _, song in ipairs(B.songs) do if song.genre and key(song.genre) == low then return song.genre end end
  return (text:gsub("^%l", string.upper))
end
-- Saves the player's choice of genre and type for a list of songs: {{song, genre, type}, ...}. An empty genre is
-- "-", and nil goes back to what the library finds. Returns the choices as they were, in the same form.
function B.choose(list)
  local text, was = {}, {}
  for i, c in ipairs(list) do text[i] = table.concat({c[1].folder, c[2] or "", c[3] or "", "\n"}, "\t") end
  if #text == 0 then return was end
  text[#text] = text[#text]:sub(1, -2)
  if not add(OWN, table.concat(text)) then return end
  for i, c in ipairs(list) do
    was[i] = {c[1], c[1].ownGenre, c[1].ownKind}
    c[1].ownGenre, c[1].ownKind = c[2], c[3]
  end
  stale = true
  return was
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

-- Favorites first, then the rest. want: text, every word of which has to be in the name, the description, the
-- folder, the genre or the type; genre, "-" for songs without one; kind; order, "artist" or "new" or by name.
local function passes(song, words, genre, kind)
  if genre and not B.within(song.genre, genre) or kind and song.kind ~= kind then return false end
  for _, w in ipairs(words) do if not song.find:find(w, 1, true) then return false end end
  return true
end
local function split(text) local words = {} for w in key(text):gmatch("%S+") do words[#words+1] = w end return words end
function B.search(want)
  settle()
  local words, favorites, others = split(want.text), {}, {}
  for _, song in ipairs(B.songs) do
    if passes(song, words, want.genre, want.kind) then
      local to = song.favorite and favorites or others
      to[#to+1] = song
    end
  end
  if want.order then
    local function first(a, b)
      if want.order == "new" then return a.age > b.age end
      if a.artistSort ~= b.artistSort then return b.artistSort == "" or a.artistSort ~= "" and a.artistSort < b.artistSort end
      return before(a, b)
    end
    table.sort(favorites, first)
    table.sort(others, first)
  end
  return favorites, others
end
-- What can be picked for a genre or a type with the rest of the search as it is: {{name, songs}, ...}.
-- A wide genre counts the narrow ones too.
function B.choices(what, want)
  settle()
  local words, n, total, list = split(want.text), {}, 0, {}
  for _, song in ipairs(B.songs) do
    if passes(song, words, what == "kind" and want.genre or nil, what == "genre" and want.kind or nil) then
      local v = song[what] or "-"
      n[v], total = (n[v] or 0)+1, total+1
    end
  end
  if what == "kind" then for _, k in ipairs(D.kinds) do list[#list+1] = {k, n[k] or 0} end return list, total end
  for v in pairs(n) do if v ~= "-" then list[#list+1] = {v, 0} end end
  for _, wider in ipairs({"Metal", "Rock", "Jazz"}) do
    local inside = false
    for v in pairs(n) do inside = inside or B.within(v, wider) end
    if inside and not n[wider] then list[#list+1] = {wider, 0} end
  end
  for _, g in ipairs(list) do for v, k in pairs(n) do if v ~= "-" and B.within(v, g[1]) then g[2] = g[2]+k end end end
  table.sort(list, function(a, b) return a[1] < b[1] end)
  if n["-"] then list[#list+1] = {"-", n["-"]} end
  return list, total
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

local imports, tried                                      -- by path: imports, and looked for files. tried: paths in order
local function cameFrom(path, folder, why)                -- a copy only counts when nothing else is known
  if folder ~= "" and folder ~= "-" and (why == "" or not origin[folder]) then
    if origin[folder] ~= path and byFolder[folder] then byFolder[folder].find, stale = nil, true end
    origin[folder] = path
  end
end
readImports = function()
  if imports then return end
  imports, looked, tried, origin = {}, {}, {}, {}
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
      cameFrom(path, folder, why)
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
  cameFrom(path, folder, why)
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

-- A file with the very same bytes as one that came in just now is a copy, and need not be read as music.
local function sameFile(job, data)
  for _, song in ipairs(job.bytes[#data] or {}) do if byFolder[song.folder] and B.data(song) == data then return song end end
end
local function remember(job, data, folder)
  job.bytes[#data] = job.bytes[#data] or {}
  table.insert(job.bytes[#data], byFolder[folder])
end

local function newJob()
  B.refresh()
  B.prints()
  return {bytes={}, dirs={}, files={}, again={}, hollow={}, at=0, added=0, copies=0, before=0, failed=0, other=0, missing={}}
end
local function nextFolder(job, path)
  job.root, job.dirs, job.files, job.at, job.again, job.hollow = path, {{path=path, names={}}}, {}, 0, {}, {}
end
-- Starts or goes on with a folder, or with whatever waits. While something runs, the folder comes next.
function B.start(folder)
  folder = folder and B.queue(folder)
  if B.job and B.job.check then B.job = nil end           -- an import goes first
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
local checkLater                                          -- the player stopped a comparison. It goes on next time
local function leave() B.job = nil end
-- Compares the songs that were not compared yet, if there are any.
function B.compare()
  if B.job or checkLater or allCompared then return end
  for _, i in ipairs(B.unfinished()) do if i.state ~= "away" then return end end   -- it comes after the import
  local check = newCheck()
  allCompared = #check.songs == 0
  if allCompared then return end
  B.job = newJob()
  B.job.check, B.job.only = check, true
end
function B.pause()
  local job = B.job
  if not job then return end
  if job.check then checkLater = true end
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
  local twin = data and sameFile(job, data)
  local ok, print, title, about, artist = pcall(function()
    if twin and twin.about ~= "" then return end
    if not data then error(why, 0) end
    local raw, err = L.read(data)
    if not raw then error(err, 0) end
    if not hasNotes(raw) then error("There are no notes in this file.", 0) end
    local print = D.print(raw)
    local _, same = next(B.same(print))
    twin = same
    if twin and twin.about ~= "" then return print end
    return print, D.describe(f.names, f.name, raw, L.build(raw, {shift=0}))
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
  if twin then
    job.copies = job.copies+1
    if twin.about == "" then B.put(twin.folder, {about=tools.tidy(about)}) end
    if not note(f.path, twin.folder, "a copy") then job.broken = true end
    return
  end
  title, about = tools.tidy(title), tools.tidy(about)
  local folder = B.add(tools.folderName(title..(artist and " - "..artist or "")), data, f.name:match("([^%.]+)$"):lower(),
    {print=print, title=title, about=about})
  if not folder then job.broken = true return end
  job.added = job.added+1
  remember(job, data, folder)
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

-- Works for this many seconds. Runs on every frame. Returns the finished or broken job.
function B.work(seconds)
  local job = B.job
  if not job then return end
  local stop = r.time_precise()+(seconds or 0.03)
  repeat
    local done
    if job.check then
      local state = compare(job.check)
      if state == "broken" then job.broken = true end
      if state == "done" then job.doubles = job.check.found leave() return job end
    else done = step(job) end
    if job.broken then B.pause() return job end
    if done then
      if job.root then mark(job.root, job.away and "away" or "done", job.at, #job.files) job.away = nil end
      local more = B.waiting()
      if more then nextFolder(job, more)
      else                                                -- everything is in, so look for copies among the songs
        job.root, job.now = nil, nil
        if not checkLater then job.check = newCheck() end
        if not job.check or #job.check.songs == 0 then leave() return job end
      end
    end
  until r.time_precise() >= stop
end

return B
end

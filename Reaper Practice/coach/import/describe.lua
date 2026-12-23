-- Names a Guitar Pro file from where it was kept, and writes a line about what is in it.
-- It only says what the folders, the file's name and its music show.
return function(L, plain)
local D = {}
local floor, max = math.floor, math.max
local fmt = string.format

local function trim(s) return (s:gsub("%s+", " "):gsub("^[%s,]+", ""):gsub("[%s,]+$", "")) end

---------------------------------------------------------------- the folders

-- The style a folder's name gives away, the narrow ones first.
local styles = {"gypsy jazz", "stoner rock", "glam metal", "thrash metal", "death metal", "black metal", "doom metal", "math rock",
  "neoclassical metal", "heavy metal", "power metal", "pirate metal", "folk metal", "nu metal", "progressive metal", "metalcore", "hardcore punk",
  "post-rock", "progressive rock", "alternative rock", "hard rock", "classic rock", "blues rock", "reggae", "bossa nova", "ragtime", "punk", "grunge", "bluegrass", "fingerstyle", "flamenco", "classical", "country", "funk", "fusion", "jazz",
  "blues", "metal", "rock", "folk", "singer-songwriter", "traditional"}
local function has(s, word) return (" "..s:gsub("[%s%(%)&/]+", " ").." "):find("[ %-]"..word:gsub("%-", "%%-").."[ %-s]") end
local function styleOf(folder)
  local s = plain(folder):lower()
  for _, style in ipairs(styles) do if has(s, style) then return (style:gsub("^%l", string.upper)) end end
end
-- Folders that sort files and are nobody's name.
local sorting = {}
for name in ([[songs|song|tabs|guitarprotabs|guitar pro|guitar pro tabs|gp|music|virtuoso|virtuosos|legendary players|solo guitar artists|
  favourites|favorites|to sort|other|other to sort|unsorted|misc|miscellaneous|popular|current|classic|alternatives|alternate versions|
  alternative versions|live versions|top picks|top selections|solos|live|acoustic|electric|bass|new|old|new folder|downloads|grassroots|
  zmodern|modern|lessons|covers|singles|original tuning|ebgdae|traditional-other|rock and roll]]):gmatch("[^|]+") do sorting[trim(name)] = true end
local function sorts(folder)
  local s = trim(plain(folder):lower():gsub("^%-+", ""):gsub("%b()", ""))
  if s == "" or sorting[s] or s:find(" tuning$") or s:match("^%d0s$") then return true end
  for _, style in ipairs(styles) do if s == style or s == "acoustic "..style then return true end end
end
-- The style of a row of folders, the innermost that says one. A band's own folder, such as The Moody Blues,
-- doesn't change what the folders around it said.
local function bare(folder) return folder:gsub("^%s*[xzXZ]?%d*%.%s+", "") end
function D.style(folders)
  local style
  for _, folder in ipairs(folders) do
    local own = styleOf(folder)
    if own and (sorts(bare(folder)) or not style and not folder:lower():find("^the ")) then style = own end
  end
  return style
end
D.styles = {}                                             -- as they are shown
for _, s in ipairs(styles) do D.styles[#D.styles+1] = (s:gsub("^%l", string.upper)) end
local function numbered(folder) return folder:match("^[xzXZ]?%d*%.%s+(.+)$") end
local function year(folder) return folder:match("%((%d%d%d%d)%)%s*$") or folder:match("^(%d%d%d%d)%s*%-") end

-- Who and what a path says: artist, collection (an album or a set) and style.
function D.place(folders)
  local artist, album
  for _, folder in ipairs(folders) do
    local name = numbered(folder)
    local dated = folder:match("^%d%d%d%d%s*%-%s*(.+)$")
    if name or dated then
      if artist and not sorts(name or dated) then album = dated and dated.." ("..year(folder)..")" or name end
    elseif not sorts(folder) then
      if artist then album = folder
      else artist = trim(folder:gsub("^[Pp]atreon%s*%-%s*", ""):gsub("^[Yy]ou[Tt]ube%s*%-%s*", ""):gsub("%s*%b()%s*$", "")) end
    end
  end
  return artist, album, D.style(folders)
end

---------------------------------------------------------------- the file's name

local function words(s)
  local set, n = {}, 0
  for w in plain(s):lower():gsub("'", ""):gmatch("%w+") do
    if w ~= "the" and w ~= "and" and not set[w] then set[w] = true n = n+1 end
  end
  return set, n
end
local function sameName(a, b)                             -- "Reinhardt, Django" and "Django Reinhardt", "Albeniz" and "Isaac Albeniz"
  if not a or not b then return false end
  local x, nx = words(a)
  local y, ny = words(b)
  if nx == 0 or ny == 0 then return false end
  if nx > ny then x, y = y, x end
  for w in pairs(x) do if not y[w] then return false end end
  return true
end

-- Remarks about the tab, not about the music, move to the description.
local function remark(s)
  s = s:lower()
  return s:find("star") or s:find("rated") or s:find("rating") or s:find("accura") or s:find("complete") or s:find("needs")
    or s:find("score info") or s:find("^%d%.?%d?s$") or s:find("^%+") or s:find("^unrtd") or s:find("wrong") or s:find("should be")
end
local function noise(s)                                   -- copy numbers and file types
  s = trim(s:lower())
  return s:find("^%d$") or s == "guitar pro" or s:find("^gpx?%d?$") or s == "converted" or s == "edit"
end

-- The song's name and artist from a file's name, and remarks about the tab.
function D.name(file, artist, tagged)
  local s = file:gsub("%.[^%.]*$", ""):gsub("`", "'"):gsub("_'", "'")
  local lesson
  s = s:gsub("^Lessons %- %a+ %- ", function() lesson = true return "" end)
  local lower = s:find("_") and not s:find("%u")
  s = s:gsub("_", " "):gsub("%-%-+", " - ")
  if not s:gsub(" %- ", ""):find(" ") and select(2, s:gsub("%w%-%w", "")) > 1 then s = s:gsub("(%w)%-(%f[%w])", "%1 ") end
  local rest = s:match("^%a?%d+%.%s*(%D.*)$") or s:match("^%d+%.%s+(.+)$")
  if rest then s = rest end
  local notes = {}
  s = s:gsub("%s*%(([^%(%)]*)%)", function(inside)
    if noise(inside) then return "" end
    local keep = {}
    for part in (inside..","):gmatch("([^,]*),") do
      part = trim(part)
      if part ~= "" then if remark(part) then notes[#notes+1] = part else keep[#keep+1] = part end end
    end
    return #keep > 0 and " ("..table.concat(keep, ", ")..")" or ""
  end)
  s = trim(s):gsub(" %- Tabs?$", "")
  -- "Artist - Song", when the first half is the artist or nothing else names one
  local who, what = s:match("^(.-)%s*%-%s+(%S.*)$")
  if who and who ~= "" and not who:find("^#") and (sameName(who, artist) or sameName(who, tagged) or not artist and not s:find(" %-.+ %- ")) then
    if not artist or not sameName(who, artist) or #who > #artist and not who:find(",") then artist = trim(who) end
    s = what
  else
    local song, by = s:match("^(.-)%s*—%s*(.+)$")
    if song then
      if sameName(song, artist) or sameName(song, tagged) then song, by = by, song end
      s, artist = song, artist or by
    end
  end
  if lower then
    local start = artist and plain(artist):lower()
    if start and s:sub(1, #start+1) == start.." " then s = s:sub(#start+2) end
    s = s:gsub("(%f[%w]%l)", string.upper)
  end
  s = trim(s)
  if s == "" then s = trim((file:gsub("%.[^%.]*$", ""))) end
  return s, artist, notes, lesson
end

---------------------------------------------------------------- the music

local function kind(t)
  local p, name = t.program, t.name:lower()
  if t.family == "drums" or t.family == "bass" then return t.family end
  if name:find("vocal") or name:find("voice") or name:find("vox") or p >= 52 and p <= 54 or p == 85 then return "vocals" end
  if p == 105 then return "banjo" end
  if t.family == "guitar" then return "guitar" end
  return p <= 7 and "piano" or p >= 16 and p <= 20 and "organ" or p >= 40 and p <= 51 and "strings" or p >= 56 and p <= 71 and "horns"
    or p >= 72 and p <= 79 and "flute" or p >= 80 and p <= 103 and "synth" or "percussion"
end
local function band(song)
  local count, order = {}, {"guitar", "banjo", "bass", "drums", "vocals", "piano", "organ", "synth", "strings", "horns", "flute", "percussion"}
  for _, t in ipairs(song.tracks) do
    if #t.notes > 0 then local k = kind(t) count[k] = (count[k] or 0)+1 end
  end
  local out = {}
  for _, k in ipairs(order) do
    if count[k] then
      out[#out+1] = k == "guitar" and (count[k] == 1 and "1 guitar" or count[k].." guitars") or k
    end
  end
  if #out == 1 and count.guitar == 1 then return "Solo guitar" end
  return (table.concat(out, ", "):gsub("^%l", string.upper))
end

-- What the practiced part asks of the hands, the most used first.
local function hands(t)
  local names = {"bends", "slides", "hammer-ons", "palm mutes", "tapping", "harmonics", "tremolo picking", "whammy bar", "slap"}
  local n = {}
  local function add(k) n[k] = (n[k] or 0)+1 end
  for _, bar in ipairs(t.bars) do
    for _, voice in ipairs(bar.voices or {}) do
      for _, beat in ipairs(voice) do
        if beat.hit == "tap" then add("tapping") elseif beat.hit then add("slap") end
        if beat.tremolo then add("tremolo picking") end
        if beat.whammy then add("whammy bar") end
        for _, note in ipairs(beat.notes) do
          if note.bend then add("bends") end
          if note.slideOut then add("slides") end
          if note.hammer then add("hammer-ons") end
          if note.palm then add("palm mutes") end
          if note.harmonic then add("harmonics") end
        end
      end
    end
  end
  local out = {}
  for i, k in ipairs(names) do if (n[k] or 0) >= 2 then out[#out+1] = {k, n[k]-i/100} end end
  table.sort(out, function(a, b) return a[2] > b[2] end)
  for i, o in ipairs(out) do out[i] = o[1] end
  return (table.concat(out, ", ", 1, math.min(3, #out)):gsub("^%l", string.upper))
end

local function timing(song)                               -- the tempo it spends most time at, and how long it lasts
  local seconds, share, best = 0, {}, nil
  for i, t in ipairs(song.tempos) do
    local span = max(0, (song.tempos[i+1] and song.tempos[i+1].qn or song.length)-t.qn)*60/t.bpm
    local bpm = floor(t.bpm+0.5)
    seconds = seconds+span
    share[bpm] = (share[bpm] or 0)+span
    if not best or share[bpm] > share[best] then best = bpm end
  end
  return best, floor(seconds+0.5)
end

-- The song's name and description. folders are those between the chosen folder and the file.
function D.describe(folders, file, raw, song)
  local artist, album, style = D.place(folders)
  local tagged = raw.artist and trim(raw.artist) ~= "" and trim(raw.artist) or nil
  local title, by, notes, lesson = D.name(file, artist, tagged)
  by = by or tagged
  local out = {}
  local function say(s) if s and s ~= "" then out[#out+1] = s:gsub("%.$", "").."." end end
  say((by or "")..(by and album and ", " or "")..(album or ""))
  local bpm, seconds = timing(song)
  local facts = {}
  if lesson then facts[1] = "Lesson" end
  facts[#facts+1] = style
  facts[#facts+1] = bpm.." BPM"
  facts[#facts+1] = fmt("%d:%02d", seconds//60, seconds%60)
  local part = song.part and song.tracks[song.part]
  if part then facts[#facts+1] = L.tuningName(part)..((part.capo or 0) > 0 and " with capo "..part.capo or "") end
  say(table.concat(facts, ", "))
  say(band(song))
  if part then say(hands(raw.tracks[song.part])) end
  if #notes > 0 then say("About the tab: "..table.concat(notes, ", ")) end
  return title, table.concat(out, " "), by
end

-- What kind of piece it is, from its name, its description and the folders it came from.
D.kinds = {"Song", "Part of a song", "Riff", "Lesson", "Exercise"}
local function says(s, ...)                               -- one of these words, whole
  for _, w in ipairs({...}) do if s:find("%f[%w]"..w.."%f[%W]") then return true end end
end
function D.kind(title, about, folders)
  local t, a, f = plain(title):lower(), about:lower(), plain(table.concat(folders, "/")):lower()
  local m, sec = about:match("BPM, (%d+):(%d%d)")
  local seconds = m and m*60+sec
  if says(t, "exercises?", "scales?", "arpeggios?", "modes", "drills?", "warm%-?ups?") or says(f, "exercises", "practice routines") then return "Exercise" end
  if says(t, "lessons?", "tutorial", "how to") or a:find("%f[%w]lesson, ") or says(f, "lessons?", "patreon", "youtube") then return "Lesson" end
  if says(t, "riffs", "licks") or says(t, "riff", "lick") and (seconds or 0) <= 90 then return "Riff" end
  for inside in t:gmatch("%(([^%)]*)%)") do
    if says(inside, "solo", "intro", "chorus", "verse", "outro", "bridge", "ending", "excerpt") and not says(inside, "arr", "arrangement", "guitar", "acoustic", "acstc", "piano") then
      return "Part of a song"
    end
  end
  if t:find("%w%A+intro$") or t:find("%w%A+solo$") and not t:find("guitar solo$") then return "Part of a song" end
  if seconds and seconds < 30 then return "Part of a song" end
  return "Song"
end
-- The style in a description that was made here.
function D.said(about)
  local facts = about:match("^(.-), %d+ BPM, %d+:%d%d")
  local style = facts and facts:match("([%a%-][%a%- ]*)$")
  for _, s in ipairs(D.styles) do if s == style then return s end end
end

---------------------------------------------------------------- telling copies apart

-- A number for the notes of a song, the same for the same music saved in another format.
function D.print(raw)
  local h = #raw.bars
  local function add(v) h = (h*1000003+v)&0x7FFFFFFFFFFF end
  for _, t in ipairs(raw.tracks) do
    add(t.drums and 7 or 3)
    for _, p in ipairs(t.tuning or {}) do add(p) end
    for _, bar in ipairs(t.bars) do
      for _, voice in ipairs(bar.voices or {}) do
        for _, beat in ipairs(voice) do
          local sum = 0                                   -- of a chord's notes, in whatever order they are stored
          for _, n in ipairs(beat.notes) do
            if not n.tie then sum = sum+(n.string and not t.drums and n.string*100+(n.fret or 0)+1 or n.pitch or 1)*(n.dead and 3 or 1) end
          end
          if sum > 0 then add(sum) add(beat.value or 0) end
        end
      end
    end
  end
  return fmt("%x", h)
end

-- The different bars of a song, as a set of numbers, and how many there are. Which track a bar is on, repeats and
-- empty bars don't matter, the notes, their lengths and the tuning do.
function D.bars(raw)
  local set, n = {}, 0
  for _, t in ipairs(raw.tracks) do
    local start = t.drums and 7 or 3
    for _, p in ipairs(t.tuning or {}) do start = (start*1000003+p+(t.capo or 0))&0x7FFFFFFFFFFF end
    for _, bar in ipairs(t.bars) do
      for _, voice in ipairs(bar.voices or {}) do
        local h, notes = start, false
        for _, beat in ipairs(voice) do
          local sum = 0
          for _, note in ipairs(beat.notes) do
            if not note.tie then sum = sum+(note.string and not t.drums and note.string*100+(note.fret or 0)+1 or note.pitch or 1)*(note.dead and 3 or 1) end
          end
          if sum > 0 then h, notes = ((h*1000003+sum)*31+(beat.value or 0))&0x7FFFFFFFFFFF, true end
        end
        if notes and not set[h] then set[h] = true n = n+1 end
      end
    end
  end
  return set, n
end
-- Whether two songs are the same tab but for a few bars: nine in ten bars are the same, counted from both sides.
function D.alike(a, na, b, nb)
  if na == 0 or nb == 0 or 2*math.min(na, nb) < 0.9*(na+nb) then return false end
  local same = 0
  for h in pairs(a) do if b[h] then same = same+1 end end
  return 2*same >= 0.9*(na+nb)
end

return D
end

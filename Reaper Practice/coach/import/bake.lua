-- Fits the MIDI of a take to the synth that plays it, so that the synth is the only effect a track needs.
-- For Dexed:
-- - Program changes and bank or bend-range settings go. Dexed would swap its sound for one of its own.
-- - Dexed bends every note of a channel, and all channels together, unless each held note has a channel
--   of its own (MPE). So where a take has bends, its notes are dealt out to channels 2 to 16 and each
--   gets the bends that are meant for it, in Dexed's range of 24 half-steps.
-- - On guitars and basses, velocity 64 or lower means palm-muted and 40 or lower dead. Those become
--   short notes. The take remembers how long they are written, for Guitar Tab View.
-- For MT Power Drum Kit: drums it has on other notes than General MIDI, or not at all, move.
local F = {}
local MARK = "P_EXT:PRACTICE_FITTED_V1"                   -- "v1;tick:short end=written end;..."
local STRINGS = "P_EXT:GUITAR_TAB_STRINGS_V1"
local PALM, DEAD = 110, 35                                -- milliseconds
local CENTER = 8192
local floor, max, min = math.floor, math.max, math.min

local kit = {[44]=65, [59]=51, [34]=38}                   -- 65 is the hi-hat pedal; 44 is a half-open hi-hat there
for to, list in pairs({[42]={54,69,70,73,74,82}, [53]={56,67,68,80,81,83,84}, [37]={58,75,76,77,85},
  [48]={60,62,78}, [50]={65}, [45]={61,63,66,79}, [41]={64,86,87}}) do
  for _, from in ipairs(list) do kit[from] = to end
end
F.kit = kit

local function decode(data)
  local events, at, tick = {}, 1, 0
  while at <= #data do
    local offset, flag, msg, after = string.unpack("<i4Bs4", data, at)
    tick, at = tick+offset, after
    events[#events+1] = {tick=tick, flag=flag, msg=msg, n=#events}
  end
  return events
end
local function encode(events)
  local out, tick = {}, 0
  for i, e in ipairs(events) do
    out[i] = string.pack("<i4Bs4", e.tick-tick, e.flag, e.msg)
    tick = e.tick
  end
  return table.concat(out)
end

-- Changes a take's events, a string as MIDI_GetAllEvts gives it. ms(tick, time) is the tick that much later.
-- how: wheel (half-steps the pitch wheel spans), plucked (true: every note is a guitar's or bass's).
-- Returns the new events, the marks for Guitar Tab View, and the channel of each note that moved.
function F.dexed(data, how, ms)
  local events = decode(data)
  local finish = table.remove(events)                     -- REAPER's own last event, at the end of the item
  if not finish then return data, "v1", {} end
  local keep, notes, held, wheel, bends = {}, {}, {}, {}, false
  local plucked = how.plucked
  for _, e in ipairs(events) do
    local a, b, c = e.msg:byte(1, 3)
    local kind, chan = #e.msg > 0 and a&0xF0 or 0, #e.msg > 0 and a&15 or 0
    if e.flag&2 ~= 0 or #e.msg < 2 then keep[#keep+1] = e
    elseif kind == 0x90 and c > 0 then
      local id = chan*128+b
      if held[id] and held[id].a == e.tick then held[id].vel = max(held[id].vel, c)   -- one pitch on two strings
      else
        if held[id] then held[id].b = e.tick end          -- struck again before it ended
        local n = {a=e.tick, chan=chan, pitch=b, vel=c, flag=e.flag, n=e.n, plucked=plucked}
        held[id], notes[#notes+1] = n, n
      end
    elseif kind == 0x80 or kind == 0x90 then
      local id = chan*128+b
      if held[id] then held[id].b, held[id] = e.tick, nil end
    elseif kind == 0xE0 then
      local v = b+c*128
      wheel[chan] = wheel[chan] or {}
      table.insert(wheel[chan], {e.tick, v})
      if v ~= CENTER then bends = true end
    elseif kind == 0xC0 then plucked = b >= 24 and b <= 39 or b == 46 or b >= 104 and b <= 107
    elseif kind == 0xB0 then
      if not (b == 0 or b == 32 or b == 6 or b == 38 or b >= 98 and b <= 101) then keep[#keep+1] = e end
    elseif kind ~= 0xA0 and kind ~= 0xD0 then keep[#keep+1] = e end
  end
  local marks, marked = {"v1"}, {}
  for _, n in ipairs(notes) do
    n.b = max(n.a+1, n.b or finish.tick)
    if n.plucked then
      local time
      if n.vel <= 40 then time, n.vel = DEAD, 55
      elseif n.vel <= 64 then time, n.vel = PALM, 60+(n.vel-41)*60//23
      else n.vel = 40+(n.vel-65)*87//62 end
      local short = time and max(n.a+1, floor(ms(n.a, time)+0.5))
      if short and short < n.b then
        local mark = n.a..":"..short.."="..n.b
        if not marked[mark] then marked[mark], marks[#marks+1] = true, mark end
        n.b = short
      elseif time then                                    -- short as it is, but still a mute
        local mark = n.a..":"..n.b.."="..n.b
        if not marked[mark] then marked[mark], marks[#marks+1] = true, mark end
      end
    end
    n.vel = max(1, min(127, n.vel))
  end
  local moved, fresh = {}, {}
  local function put(tick, flag, order, ...) fresh[#fresh+1] = {tick=tick, flag=flag, order=order, n=#fresh, msg=string.char(...)} end
  if bends then
    local free = {}                                       -- per channel: the note that had it last
    for _, n in ipairs(notes) do
      local best, oldest
      for ch = 1, 15 do
        local last = free[ch]
        if not last then best = ch break end
        if last.b <= n.a and (not best or last.b < free[best].b) then best = ch end
        if not oldest or last.a < free[oldest].a then oldest = ch end
      end
      if not best then best = oldest free[best].b = max(free[best].a+1, min(free[best].b, n.a)) end
      free[best], n.to = n, best
    end
  end
  for _, n in ipairs(notes) do
    local to = n.to or n.chan
    if to ~= n.chan then moved[n.a..":"..n.pitch..":"..n.chan] = to end
    put(n.a, n.flag, 3, 0x90|to, n.pitch, n.vel)
    put(n.b, n.flag, 1, 0x80|to, n.pitch, 0)
    if bends then
      local now, start = CENTER, CENTER
      local function bend(tick, v)
        v = CENTER+floor((v-CENTER)*how.wheel/24+0.5)
        if v ~= now then now = v put(tick, 0, 4, 0xE0|to, v&127, v>>7) end
      end
      local list = wheel[n.chan] or {}
      local lo, hi = 1, #list+1                           -- the first one after the note starts
      while lo < hi do local mid = (lo+hi)//2 if list[mid][1] <= n.a then lo = mid+1 else hi = mid end end
      if list[lo-1] then start = list[lo-1][2] end
      if n.a+1 < n.b then bend(n.a+1, start) end          -- Dexed takes a bend only once the note sounds
      while list[lo] and list[lo][1] < n.b do bend(max(n.a+1, list[lo][1]), list[lo][2]) lo = lo+1 end
    end
  end
  for _, e in ipairs(keep) do e.order = 2 fresh[#fresh+1] = e end
  table.sort(fresh, function(x, y)
    if x.tick ~= y.tick then return x.tick < y.tick end
    if x.order ~= y.order then return x.order < y.order end
    return x.n < y.n
  end)
  finish.tick = max(finish.tick, #fresh > 0 and fresh[#fresh].tick or 0)
  fresh[#fresh+1] = finish
  return encode(fresh), table.concat(marks, ";"), moved
end

function F.drums(data)
  local out, held = {}, {}                                -- two drums can end up on one note of the kit
  local events = decode(data)
  local finish = table.remove(events)
  if not finish then return data, "v1", {} end
  for _, e in ipairs(events) do
    local a, b, c = e.msg:byte(1, 3)
    local kind = a and a&0xF0
    if e.flag&2 ~= 0 then out[#out+1] = e
    elseif kind == 0x80 or kind == 0x90 then
      local to = kit[b] or b
      local on = held[to]
      if kind == 0x90 and c > 0 then
        if on and on.tick == e.tick then                  -- struck together: the louder one
          if c > on.msg:byte(3) then on.msg = string.char(a, to, c) end
        else
          if on then out[#out+1] = {tick=e.tick, flag=on.flag, msg=string.char(0x80|a&15, to, 0)} end
          e.msg, e.from = string.char(a, to, c), b
          held[to], out[#out+1] = e, e
        end
      elseif on and on.from == b then
        e.msg = string.char(a, to, c)
        held[to], out[#out+1] = nil, e
      end
    elseif kind ~= 0xC0 then out[#out+1] = e end
  end
  for to, on in pairs(held) do out[#out+1] = {tick=finish.tick, flag=on.flag, msg=string.char(0x80|on.msg:byte(1)&15, to, 0)} end
  out[#out+1] = finish
  return encode(out), "v1", {}
end

function F.done(take)
  local _, mark = reaper.GetSetMediaItemTakeInfo_String(take, MARK, "", false)
  return mark ~= ""
end

local function finish(take, marks, moved)
  local r = reaper
  local _, strings = r.GetSetMediaItemTakeInfo_String(take, STRINGS, "", false)
  if strings ~= "" and next(moved) then
    strings = strings:gsub("(%d+:%d+):(%d+)=", function(note, chan)
      local to = moved[note..":"..chan]
      return to and note..":"..to.."="
    end)
    r.GetSetMediaItemTakeInfo_String(take, STRINGS, strings, true)
  end
  r.GetSetMediaItemTakeInfo_String(take, MARK, marks, true)
end

-- Fits every MIDI take of a track, once. how.kit: for the drum kit. how.bpm: the tempo that mutes are
-- timed for, where the player changes the project's tempo. Returns how many takes changed.
function F.track(tr, how)
  local r = reaper
  local count, pools = 0, {}
  for i = 0, r.CountTrackMediaItems(tr)-1 do
    local item = r.GetTrackMediaItem(tr, i)
    for t = 0, r.CountTakes(item)-1 do
      local take = r.GetTake(item, t)
      if take and r.TakeIsMIDI(take) and not F.done(take) then
        -- Copies that share their notes in REAPER are changed together, so only once.
        local _, chunk = r.GetItemStateChunk(item, "", false)
        local pool = r.CountTakes(item) == 1 and chunk:match("POOLEDEVTS (%b{})")
        if pool and pools[pool] then finish(take, table.unpack(pools[pool]))
        else
          local ok, data = r.MIDI_GetAllEvts(take, "")
          if ok then
            local new, marks, moved
            if how.kit then new, marks, moved = F.drums(data)
            else
              local each = r.MIDI_GetPPQPosFromProjQN(take, 1)-r.MIDI_GetPPQPosFromProjQN(take, 0)
              new, marks, moved = F.dexed(data, how, how.bpm and function(tick, time) return tick+time/60000*how.bpm*each end
                or function(tick, time) return r.MIDI_GetPPQPosFromProjTime(take, r.MIDI_GetProjTimeFromPPQPos(take, tick)+time/1000) end)
            end
            if r.MIDI_SetAllEvts(take, new) then
              r.MIDI_Sort(take)
              finish(take, marks, moved)
              if pool then pools[pool] = {marks, moved} end
              count = count+1
            end
          end
        end
      end
    end
  end
  return count
end

---------------------------------------------------------------- moving the pitch

local MOVED = "P_EXT:PRACTICE_MOVED_V1"                   -- how many half-steps a take's notes were moved since it was written
local TUNING, ROOTS = "P_EXT:GUITAR_TAB_TUNING_V1", "P_EXT:GUITAR_TAB_ROOTS_V1"
function F.moved(take)
  local _, mark = reaper.GetSetMediaItemTakeInfo_String(take, MOVED, "", false)
  return tonumber(mark) or 0
end
-- Moves every MIDI take on these tracks to be target half-steps from how it was written. The strings,
-- tuning and chord roots for Guitar Tab View move along. names(track, take) gives new chord names by tick.
-- Changes nothing and returns false if a note would leave the MIDI range.
function F.move(tracks, target, names)
  local r = reaper
  local jobs, pools = {}, {}
  for _, tr in ipairs(tracks) do
    for i = 0, r.CountTrackMediaItems(tr)-1 do
      local item = r.GetTrackMediaItem(tr, i)
      for t = 0, r.CountTakes(item)-1 do
        local take = r.GetTake(item, t)
        local by = take and r.TakeIsMIDI(take) and target-F.moved(take) or 0
        if by ~= 0 then
          local job = {take=take, by=by}
          jobs[#jobs+1] = job
          local _, chunk = r.GetItemStateChunk(item, "", false)
          local pool = r.CountTakes(item) == 1 and chunk:match("POOLEDEVTS (%b{})")
          if not (pool and pools[pool]) then              -- items that share their notes move once
            if pool then pools[pool] = true end
            local ok, data = r.MIDI_GetAllEvts(take, "")
            if not ok then return false end
            local events, chords = decode(data), names and names(tr, take) or {}
            for _, e in ipairs(events) do
              local a, b = e.msg:byte(1, 2)
              if a and (a&0xF0 == 0x80 or a&0xF0 == 0x90 or a&0xF0 == 0xA0) then
                if b+by < 0 or b+by > 127 then return false end
                e.msg = string.char(a, b+by)..e.msg:sub(3)
              elseif a == 0xFF and b == 1 and chords[e.tick] then e.msg = "\xFF\1"..chords[e.tick] end
            end
            job.data = encode(events)
          end
        end
      end
    end
  end
  for _, job in ipairs(jobs) do
    local take, by = job.take, job.by
    if job.data then r.MIDI_SetAllEvts(take, job.data) r.MIDI_Sort(take) end
    local function change(key, pattern, to)
      local _, s = r.GetSetMediaItemTakeInfo_String(take, key, "", false)
      if s ~= "" then r.GetSetMediaItemTakeInfo_String(take, key, (s:gsub(pattern, to)), true) end
    end
    change(STRINGS, "(%d+):(%d+):(%d+)=", function(tick, pitch, chan) return tick..":"..(math.tointeger(tonumber(pitch))+by)..":"..chan.."=" end)
    change(TUNING, "%d+", function(pitch) return tostring(math.tointeger(tonumber(pitch))+by) end)
    change(ROOTS, "=(%d+)", function(root) return "="..(math.tointeger(tonumber(root))+by)%12 end)
    r.GetSetMediaItemTakeInfo_String(take, MOVED, tostring(target), true)
  end
  return true
end

return F

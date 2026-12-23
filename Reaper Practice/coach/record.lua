-- Record and play: which track takes the player's guitar, and the screen that asks.
-- T.addTrack comes from Reaper Guitar Practice.lua.
return function(E, T)
local r = reaper
local K, ui = E.K, E.ui
local R = {}
local floor, max, min = math.floor, math.max, math.min
local from, page                                          -- the screen it was opened from
local rest = {}                                           -- the player's other armed tracks, while recording

local function role(tr) local _, s = r.GetSetMediaTrackInfo_String(tr, "P_EXT:"..E.EXT, "", false) return s end
local function guid(tr) local _, s = r.GetSetMediaTrackInfo_String(tr, "GUID", "", false) return s end

-- My guitar, and every track the player added. The band's own tracks hold the lesson's or song's notes.
function R.list()
  local proj, out = E.cur().project, {}
  for i = 0, r.CountTracks(proj)-1 do
    local tr = r.GetTrack(proj, i)
    if role(tr) == "" or role(tr) == "mine" then
      local _, name = r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
      out[#out+1] = {track=tr, name=name ~= "" and name or "Track "..(i+1), mine=role(tr) == "mine"}
    end
  end
  return out
end
-- The track to record on: the one the player picked for this project, or else My guitar.
function R.track()
  local _, wanted = r.GetProjExtState(E.cur().project, E.EXT, "rectrack")
  local mine
  for _, t in ipairs(R.list()) do
    if wanted ~= "" and guid(t.track) == wanted then return t.track, t.name end
    if t.mine and not mine then mine = t end
  end
  if mine then return mine.track, mine.name end
end
function R.choose(tr)
  local proj, before = E.cur().project, R.track()
  if before and before ~= tr then r.SetMediaTrackInfo_Value(before, "I_RECARM", 0) end
  r.SetProjExtState(proj, E.EXT, "rectrack", guid(tr))
  r.SetMediaTrackInfo_Value(tr, "I_RECARM", 1)
  r.MarkProjectDirty(proj)
end
function R.add()
  local proj = E.cur().project
  local before = R.track()
  local names, n = {}, 1
  for _, t in ipairs(R.list()) do names[t.name] = true end
  local name = "My guitar"
  while names[name] do n = n+1 name = "My guitar "..n end
  r.Undo_BeginBlock2(proj)
  local tr = T.addTrack(proj, name, {90,160,230}, before and "" or "mine")
  r.SetMediaTrackInfo_Value(tr, "I_RECINPUT", before and r.GetMediaTrackInfo_Value(before, "I_RECINPUT") or 0)
  r.SetMediaTrackInfo_Value(tr, "I_RECMON", before and r.GetMediaTrackInfo_Value(before, "I_RECMON") or 0)
  r.Undo_EndBlock2(proj, "Reaper Guitar Practice: add a guitar track", -1)
  r.TrackList_AdjustWindows(false)
  R.choose(tr)
  return tr
end

-- Arms the track, and only that one.
function R.arm()
  local proj = E.cur().project
  local tr = R.track() or R.add()
  local input = r.GetMediaTrackInfo_Value(tr, "I_RECINPUT")
  if input < 0 or input >= 4096 then                      -- no input, or MIDI
    r.SetMediaTrackInfo_Value(tr, "I_RECINPUT", 0)
  end
  r.SetMediaTrackInfo_Value(tr, "I_RECMODE", 0)           -- records the input
  for i = 0, r.CountTracks(proj)-1 do
    local other = r.GetTrack(proj, i)
    if other ~= tr and r.GetMediaTrackInfo_Value(other, "I_RECARM") ~= 0 then
      r.SetMediaTrackInfo_Value(other, "I_RECARM", 0)
      rest[#rest+1] = {proj, other}
    end
  end
  r.SetMediaTrackInfo_Value(tr, "I_RECARM", 1)
end
-- Runs on every frame: gives the other tracks their arming back once the recording is over.
function R.follow()
  if #rest == 0 or r.GetPlayStateEx(rest[1][1])&4 ~= 0 then return end
  for _, t in ipairs(rest) do
    if r.ValidatePtr2(t[1], t[2], "MediaTrack*") then r.SetMediaTrackInfo_Value(t[2], "I_RECARM", 1) end
  end
  rest = {}
end

function R.open()
  if E.recording() then E.stop() return end
  if E.playing() then E.stop() end
  from, page = ui.screen, 1
  ui.screen, K.focus = "record", "recordplay"
end
function R.close() ui.screen, K.focus = from or "title", nil end
function R.draw()
  local cur = E.cur()
  if not cur.workout and not cur.song then ui.screen, K.focus = "title", nil return end
  K.scene(0, 0, 0, K.w, K.h, 360, 0.55)
  K.button("Back", 10, 10, R.close, {id="back", sign="back"})
  K.text("RECORD YOURSELF", K.w/2, 16, "gold", "big", "center")
  local pw = min(560, K.w-20)
  local x, y = floor((K.w-pw)/2), 44
  local tr = R.track()
  local list = R.list()
  local rows = max(1, min(#list, (K.h-y-150)//25))
  local pages = max(1, math.ceil(#list/rows))
  page = max(1, min(pages, page or 1))
  K.panel(x, y, pw, rows*25+128, "gold")
  K.text("Pick the track to record on", x+16, y+12, "gold")
  if pages > 1 then
    K.button("", x+pw-104, y+8, function() page = page-1 end, {id="earlier", sign="previous", off=page == 1})
    K.text(page.."/"..pages, x+pw-62, y+13, "quiet", nil, "center")
    K.button("", x+pw-40, y+8, function() page = page+1 end, {id="later", sign="next", off=page == pages})
  end
  y = y+30
  for i = 1, rows do
    local t = list[(page-1)*rows+i]
    if t then
      local name = t.name
      while #name > 1 and K.measure(name) > pw-60 do name = name:sub(1, -2) end
      K.button(name, x+16, y, function() R.choose(t.track) end, {w=pw-32, h=21, on=t.track == tr, color="gold", id="track"..i})
    end
    y = y+25
  end
  K.button("New track", x+16, y, R.add, {w=104, h=21, id="newtrack", sign="add"})
  if tr then
    local input = r.GetMediaTrackInfo_Value(tr, "I_RECINPUT")
    K.button("Guitar input: "..(input >= 0 and input < 512 and string.format("%d", input+1) or input >= 1024 and input < 2048 and "stereo" or "none"),
      x+126, y, function() r.SetMediaTrackInfo_Value(tr, "I_RECINPUT", input == 0 and 1 or 0) end, {w=130, h=21, id="input"})
  end
  y = y+34
  K.text("The band counts you in, and it stops by itself at the end of this section.", x+16, y, "bone")
  y = y+20
  K.button("Start recording", x+pw/2-80, y, function() R.close(); (E.cur().song and E.songs.record or E.record)() end, {w=160, h=24, on=true, color="red", id="recordplay", sign="record"})
  if not K.focus then K.focus = "recordplay" end
end

return R
end

-- Shared rules for the Reaper Guitar Practice levels.
-- A bar is a string of tokens that split the bar evenly:
--   X:NAME  play a shape and let it ring      x  palm-muted chug on the open low C
--   6/3     string 6, fret 3                  .  keep ringing      -  silence
--   m6/3    the same note, palm-muted
-- Single notes can end in a technique: b bend up a whole step, v vibrato,
--   s slide in, h hammer-on, p pull-off. Example: 3/14b
-- A bar that starts with [7] lasts seven eighth notes instead of eight.
local M = {}
local here = debug.getinfo(1, "S").source:match("^@(.*[/\\])") or ""

-- C standard, string 1 (high) to string 6 (low), as MIDI pitches.
M.tuning = {60, 55, 51, 46, 41, 36}
M.names = {[0]="C","Db","D","Eb","E","F","Gb","G","Ab","A","Bb","B"}

M.shapes = {
  C5  = {root=0, notes={{6,0},{5,2},{4,2}}},
  Eb5 = {root=3, notes={{6,3},{5,5},{4,5}}},
  F5  = {root=5, notes={{6,5},{5,7},{4,7}}},
  G5  = {root=7, notes={{6,7},{5,9},{4,9}}},
  -- two-note fifths
  C  = {root=0, label="C fifth", short="C-G",  notes={{6,0},{5,2}}},
  Eb = {root=3, label="Eb fifth", short="Eb-Bb", notes={{6,3},{5,5}}},
  F  = {root=5, label="F fifth", short="F-C",  notes={{6,5},{5,7}}},
  G  = {root=7, label="G fifth", short="G-D",  notes={{6,7},{5,9}}},
  -- the same two notes flipped into fourths, one finger across two strings
  Cf  = {root=0, label="C flipped", short="G-C",  notes={{5,2},{4,2}}},
  Ebf = {root=3, label="Eb flipped", short="Bb-Eb", notes={{5,5},{4,5}}},
  Ff  = {root=5, label="F flipped", short="C-F",  notes={{5,7},{4,7}}},
  Gf  = {root=7, label="G flipped", short="D-G",  notes={{5,9},{4,9}}},
}

-- A chord shape, written low string first.
local function shape(name, label, root, list)
  local notes = {}
  for str, fret in list:gmatch("(%d)/(%d+)") do notes[#notes+1] = {tonumber(str), tonumber(fret)} end
  M.shapes[name] = {root=root, label=label, short=label:gsub(" diminished", "dim"):gsub("[ ,].*", ""), notes=notes}
end
M.shape = shape

function M.rep(list, times)
  local out = {}
  for _ = 1, times do for _, v in ipairs(list) do out[#out+1] = v end end
  return out
end
function M.join(...)
  local out = {}
  for _, list in ipairs({...}) do for _, v in ipairs(list) do out[#out+1] = v end end
  return out
end
-- One "why" line per phrase: each entry covers `span` bars.
function M.lines(span, list)
  local out = {}
  for _, v in ipairs(list) do for _ = 1, span do out[#out+1] = v end end
  return out
end

-- Short ways to write a section. `why` lines are spread evenly over the bars.
local function spread(why, n)
  local out = {}
  for b = 1, n do out[b] = why[math.floor((b-1)*#why/n)+1] end
  return out
end
local function section(base, opts)
  for k, v in pairs(opts or {}) do base[k] = v end
  return base
end
function M.learn(bars, why, opts)
  return section({key="learn", title="Learn", loop=true, drums="soft", bars=bars, why=spread(why, #bars)}, opts)
end
-- Build plays `bars` with the guide, then the same bars without it.
function M.build(bars, why, opts)
  local twice = M.rep(bars, 2)
  local s = section({key="build", title="Build", loop=true, ramp=true, drums="rock", guideBars=#bars,
    bars=twice, why=spread(why, #twice)}, opts)
  if opts and opts.backing then s.backing = M.rep(opts.backing, 2) end
  if opts and opts.harmony then s.harmony = M.rep(opts.harmony, 2) end
  return s
end
-- Piece: phrases of four bars, plus one last bar that rings out.
function M.piece(title, phrases, last, why, opts)
  local bars = M.join(table.unpack(phrases))
  local w = spread(why, #bars)
  bars[#bars+1], w[#w+1] = last, "Let it ring out."
  return section({key="piece", title="Piece: "..title, drums="piece", bars=bars, why=w}, opts)
end

function M.meter(bar) return bar:match("^%[7%]") and 3.5 or 4 end

-- Swing: the off-beat eighth lands two thirds of the way through the beat.
function M.swung(sec, qn)
  if not sec.swing then return qn end
  local beat = math.floor(qn+1e-6)
  local f = qn-beat
  return beat+(f <= 0.5 and f*4/3 or 2/3+(f-0.5)*2/3)
end
function M.straight(sec, qn)
  if not sec.swing then return qn end
  local beat = math.floor(qn)
  local f = qn-beat
  return beat+(f <= 2/3 and f*0.75 or 0.5+(f-2/3)*1.5)
end

local tech = {b="bend", v="vibrato", s="slide", h="hammer", p="pull"}
M.tech = tech

-- Turns bars into events: {bar, qn, len, notes={{string,fret,pitch}}, mute, label, root, pick, tech}
-- qn counts straight quarter notes from the start of the section.
function M.compile(bars, picks)
  local events, at = {}, 0
  for b, text in ipairs(bars) do
    local length, toks = M.meter(text), {}
    for tok in text:gsub("^%[7%]", ""):gmatch("%S+") do toks[#toks+1] = tok end
    local step = length/#toks
    for i, tok in ipairs(toks) do
      local qn = at+(i-1)*step
      local last = events[#events]
      if tok == "." then
        assert(last and not last.closed and math.abs(last.qn+last.len-qn) < 1e-6, "nothing to sustain: "..text)
        last.len = last.len+step
      elseif tok == "-" then
        if last then last.closed = true end
      else
        local ev = {bar=b, qn=qn, len=step}
        local name = tok:match("^X:(.+)$")
        if tok == "x" then
          ev.notes, ev.mute, ev.root, ev.label = {{6,0}}, true, 0, "mute"
        elseif name then
          local s = assert(M.shapes[name], "unknown shape "..name)
          ev.notes, ev.root, ev.label, ev.short = s.notes, s.root, s.label or name, s.short
        else
          local mute, str, fret, t = tok:match("^(m?)(%d)/(%d+)([bvshp]?)$")
          assert(str, "bad token "..tok)
          ev.notes = {{tonumber(str), tonumber(fret)}}
          ev.single, ev.mute, ev.tech = true, mute == "m", tech[t]
        end
        local full = {}
        for n, v in ipairs(ev.notes) do full[n] = {v[1], v[2], M.tuning[v[1]]+v[2]} end
        ev.notes = full
        if ev.single then ev.root = full[1][3]%12; ev.label = M.names[ev.root] end
        ev.home = ev.root == 0
        local beat = (i-1)*step
        local up = picks == "alternate" and math.abs(beat%1-0.5) < 1e-6
          or picks == "sixteenth" and math.floor(beat*4+0.5)%2 == 1
        ev.pick = up and "U" or "D"
        ev.slur = ev.tech == "hammer" or ev.tech == "pull"     -- sounded without the pick
        if ev.tech == "slide" then      -- the pitch it slides from, within the wheel's two half-steps
          local gap = last and last.single and math.abs(last.qn+last.len-qn) < 1e-6
            and last.notes[1][1] == full[1][1] and last.notes[1][3]-full[1][3] or -2
          ev.slideFrom = math.max(-2, math.min(2, gap))
        end
        events[#events+1] = ev
      end
    end
    at = at+length
  end
  return events
end

-- Lays the sections on one timeline. Each starts with a one-bar count-in.
function M.layout(level)
  local at = 0
  level.meters = {}
  local function meter(qn, length)
    local n = #level.meters
    if n == 0 or level.meters[n][2] ~= length then level.meters[n+1] = {qn, length} end
  end
  for _, sec in ipairs(level.sections) do
    sec.picks = sec.picks or level.picks
    if sec.swing == nil then sec.swing = level.swing end
    meter(at, 4)
    sec.countQN, sec.startQN = at, at+4
    sec.barAt, sec.barLen = {}, {}
    local q = 0
    for b, bar in ipairs(sec.bars) do
      sec.barAt[b], sec.barLen[b] = q, M.meter(bar)
      meter(sec.startQN+q, sec.barLen[b])
      q = q+sec.barLen[b]
    end
    sec.endQN = sec.startQN+q
    sec.guideQN = sec.guideBars and (sec.barAt[sec.guideBars+1] or q) or 0
    sec.events = M.compile(sec.bars, sec.picks)
    sec.backingEvents = sec.backing and M.compile(sec.backing, "down") or nil
    sec.harmonyEvents = sec.harmony and M.compile(sec.harmony, sec.picks) or nil
    at = sec.endQN
  end
  level.odd = #level.meters > 1
  level.totalQN = at
  return level
end

-- Which bar is playing. Bar 0 is the count-in.
function M.barAt(sec, rel)
  if rel < 0 then return 0 end
  for b = #sec.bars, 1, -1 do if rel >= sec.barAt[b]-1e-6 then return b end end
  return 1
end

function M.drums(sec)
  local out = {}
  local total = #sec.bars
  local at
  local function hit(beat, pitch, vel) out[#out+1] = {M.swung(sec, at+beat), pitch, vel} end
  for beat = 0, 3 do out[#out+1] = {beat-4, 37, beat == 0 and 120 or 95} end
  for b = 1, total do
    at = sec.barAt[b]
    local odd = sec.barLen[b] == 3.5
    local style = sec.drums
    if style == "piece" then
      style = b == total and "end" or (sec.styles and sec.styles[(b-1)//4+1]) or (b >= 9 and b <= 12) and "half" or "rock"
    end
    local fill = b%4 == 0
    if odd then
      hit(0,36,120) hit(1.5,38,115) hit(2.5,36,112) hit(3,38,105)
      for q = 0, 3, 0.5 do hit(q,42,(q == 0 or q == 1.5 or q == 2.5) and 108 or 80) end
    elseif style == "soft" then
      hit(0,36,100) hit(2,38,85)
      for q = 0, 3 do hit(q,42,80) end
    elseif style == "rock" then
      hit(0,36,120) hit(1.5,36,100) hit(2,36,115) hit(1,38,115) hit(3,38,118)
      for q = 0, 3.5, 0.5 do if not (fill and q >= 3) then hit(q,42,q%1 == 0 and 105 or 80) end end
      if fill then hit(3.5,38,110) hit(3.75,38,120) end
    elseif style == "half" then
      hit(0,36,122) hit(1.5,36,100) hit(2,38,122)
      for q = 0, 3 do hit(q,51,q == 0 and 115 or 95) end
      if fill then hit(3,38,105) hit(3.5,38,115) hit(3.75,38,122) end
    elseif style == "fast" then
      for q = 0, 3.5, 0.5 do hit(q,36,q%1 == 0 and 115 or 100) hit(q,51,90) end
      hit(1,38,118) hit(3,38,118)
      if fill then hit(3.25,38,105) hit(3.5,38,112) hit(3.75,38,120) end
    elseif style == "end" then
      hit(0,36,125)
    end
    if sec.drums == "piece" and (b%4 == 1 or b == total) or (sec.drums ~= "soft" and sec.drums ~= "piece" and b%4 == 1) then
      hit(0,49,115)
    end
  end
  table.sort(out, function(p,q) if p[1] == q[1] then return p[2] < q[2] end return p[1] < q[1] end)
  return out
end

M.workouts = {}
for i, first in ipairs(dofile(here.."level1.lua")(M)) do
  local more = dofile(here..first.key..".lua")(M)
  local w = {key=first.key, title=first.title, file=first.file, levels={first}}
  M.workouts[i] = w
  for n, level in ipairs(more) do
    level.level, level.key, level.title = n+1, w.key, w.title
    level.file = w.file.." - level "..(n+1)
    -- Recall: four bars from the last level's Build, to play from memory if you can.
    local prev = w.levels[n]
    for _, sec in ipairs(prev.sections) do
      if sec.key == "build" then
        local r = {key="recall", title="Recall", loop=true, drums=sec.drums, why={}, bars={},
                   picks=sec.picks or prev.picks, swing=sec.swing or prev.swing or false}
        for b = 1, 4 do r.bars[b] = sec.bars[b] r.why[b] = "Warm up with level "..n..", "..prev.name..". Set Notes to Hidden to test your memory." end
        if sec.backing then r.backing = {table.unpack(sec.backing, 1, 4)} end
        if sec.harmony then r.harmony = {table.unpack(sec.harmony, 1, 4)} end
        table.insert(level.sections, 1, r)
      end
    end
    w.levels[n+1] = level
  end
end

return M

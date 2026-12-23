-- Sounds for Dexed, the free DX7 synth, one for each kind of instrument in an imported song.
-- They are set through Dexed's own parameters, so they are saved with the project and can be
-- changed in Dexed's window.
local X = {}

-- An operator is {rates, levels, output, coarse, fine, detune, velocity, rate scaling}, in the
-- numbers a DX7 shows. gain is Dexed's output knob and cut its filter, both 0 to 1.
X.patches = {
  overdriven = {name="overdriven guitar", alg=5, fb=7, cut=0.80, gain=0.46,
    {{90,20,14,62}, {99,96,90,0}, 99, 1,0,0, 2,1}, {{95,24,16,60}, {99,94,88,0}, 86, 1,0,0, 2,0},
    {{88,20,14,62}, {99,96,90,0}, 95, 1,0,3, 2,1}, {{95,30,16,60}, {99,92,86,0}, 84, 2,0,-2, 3,0},
    {{88,22,14,62}, {99,94,88,0}, 90, 1,0,-3, 2,1}, {{95,28,16,60}, {99,95,90,0}, 86, 1,0,2, 2,0}},
  clean = {name="clean guitar", alg=5, fb=4, cut=1, gain=0.62,
    {{97,42,25,60}, {99,88,0,0}, 99, 1,0,0, 3,3}, {{98,48,26,55}, {99,72,0,0}, 80, 1,0,1, 4,2},
    {{98,48,28,60}, {99,80,0,0}, 88, 1,0,-2, 3,3}, {{99,60,34,55}, {99,60,0,0}, 76, 3,0,0, 5,2},
    {{99,58,34,60}, {99,70,0,0}, 78, 2,0,1, 4,3}, {{99,70,45,55}, {99,40,0,0}, 72, 5,0,0, 6,2}},
  acoustic = {name="acoustic guitar", alg=5, fb=5, cut=1, gain=0.62,
    {{97,45,27,58}, {99,86,0,0}, 99, 1,0,0, 3,3}, {{98,52,28,55}, {99,70,0,0}, 82, 3,0,0, 4,2},
    {{98,52,30,58}, {99,78,0,0}, 90, 1,0,2, 3,3}, {{99,58,32,55}, {99,64,0,0}, 80, 2,0,-1, 5,2},
    {{99,72,50,58}, {99,50,0,0}, 84, 2,0,0, 5,3}, {{99,75,55,55}, {99,40,0,0}, 82, 7,0,0, 6,2}},
  bass = {name="bass", alg=5, fb=5, cut=0.85, gain=0.95,
    {{96,32,22,62}, {99,92,0,0}, 99, 1,0,0, 2,2}, {{97,42,24,60}, {99,80,0,0}, 80, 1,0,0, 3,1},
    {{96,36,24,62}, {99,88,0,0}, 90, 1,0,1, 2,2}, {{98,50,28,60}, {99,66,0,0}, 78, 2,0,0, 4,1},
    {{99,75,50,62}, {99,40,0,0}, 78, 1,0,0, 4,2}, {{99,78,55,60}, {99,30,0,0}, 80, 5,0,0, 5,1}},
  keys = {name="keys", alg=5, fb=3, cut=1, gain=0.55,
    {{96,38,22,64}, {99,86,0,0}, 99, 1,0,0, 3,3}, {{97,48,26,60}, {99,70,0,0}, 76, 1,0,0, 5,2},
    {{96,42,24,64}, {99,82,0,0}, 92, 1,0,2, 3,3}, {{98,54,30,60}, {99,60,0,0}, 70, 2,0,-1, 5,2},
    {{97,55,34,64}, {99,70,0,0}, 80, 1,0,-2, 4,3}, {{99,68,45,60}, {99,45,0,0}, 64, 11,0,0, 6,2}},
  bells = {name="bells", alg=5, fb=2, cut=1, gain=0.75,
    {{98,40,28,36}, {99,80,0,0}, 97, 1,0,0, 3,2}, {{98,50,30,36}, {99,68,0,0}, 70, 3,50,0, 4,1},
    {{98,46,30,36}, {99,76,0,0}, 86, 1,0,2, 3,2}, {{99,56,34,36}, {99,55,0,0}, 66, 7,0,0, 5,1},
    {{99,60,38,36}, {99,60,0,0}, 78, 4,0,0, 4,2}, {{99,70,45,36}, {99,40,0,0}, 56, 9,0,0, 5,1}},
  organ = {name="organ", alg=32, fb=2, cut=1, gain=0.55,
    {{95,99,99,82}, {99,99,99,0}, 92, 0,0,0, 0,0}, {{95,99,99,82}, {99,99,99,0}, 95, 1,0,1, 0,0},
    {{95,99,99,82}, {99,99,99,0}, 86, 1,50,0, 0,0}, {{95,99,99,82}, {99,99,99,0}, 88, 2,0,-1, 0,0},
    {{95,99,99,82}, {99,99,99,0}, 80, 3,0,0, 0,0}, {{95,99,99,82}, {99,99,99,0}, 76, 4,0,1, 0,0}},
  strings = {name="strings", alg=5, fb=6, cut=0.85, gain=0.60, lfo={30, 20, 5, 0}, pms=2,
    {{55,50,40,46}, {99,96,94,0}, 96, 1,0,4, 2,1}, {{60,50,40,44}, {99,92,90,0}, 80, 1,0,0, 2,0},
    {{52,50,40,46}, {99,96,94,0}, 95, 1,0,-4, 2,1}, {{58,50,40,44}, {99,92,90,0}, 77, 1,0,2, 2,0},
    {{54,50,40,46}, {99,96,94,0}, 86, 2,0,2, 2,1}, {{58,50,40,44}, {99,92,90,0}, 75, 2,0,-3, 2,0}},
  brass = {name="brass", alg=5, fb=6, cut=0.85, gain=0.52, lfo={33, 45, 4, 0}, pms=2,
    {{70,45,35,62}, {99,94,92,0}, 98, 1,0,0, 2,1}, {{58,45,35,60}, {99,90,86,0}, 84, 1,0,0, 4,0},
    {{68,45,35,62}, {99,94,92,0}, 94, 1,0,3, 2,1}, {{55,45,35,60}, {99,90,86,0}, 82, 1,0,-2, 4,0},
    {{66,45,35,62}, {99,90,88,0}, 84, 1,0,-3, 2,1}, {{60,45,35,60}, {99,88,84,0}, 80, 2,0,0, 4,0}},
  reed = {name="reed", alg=5, fb=3, cut=0.90, gain=0.55, lfo={32, 45, 4, 0}, pms=2,
    {{72,50,35,62}, {99,95,93,0}, 98, 1,0,0, 2,1}, {{70,50,35,60}, {99,92,88,0}, 76, 2,0,0, 3,0},
    {{70,50,35,62}, {99,94,92,0}, 88, 1,0,2, 2,1}, {{68,50,35,60}, {99,90,86,0}, 74, 4,0,0, 3,0},
    {{85,60,40,62}, {99,70,60,0}, 70, 1,0,-2, 3,1}, {{85,60,40,60}, {99,75,65,0}, 68, 5,0,0, 3,0}},
  flute = {name="flute", alg=5, fb=7, cut=0.90, gain=0.80, lfo={32, 40, 5, 0}, pms=2,
    {{66,50,35,60}, {99,96,94,0}, 99, 1,0,0, 1,1}, {{66,50,35,60}, {99,90,86,0}, 48, 1,0,0, 3,0},
    {{68,50,35,60}, {99,92,90,0}, 78, 2,0,1, 2,1}, {{66,50,35,60}, {99,90,86,0}, 40, 2,0,0, 2,0},
    {{85,62,40,60}, {99,60,50,0}, 66, 1,0,0, 3,1}, {{90,60,40,60}, {99,80,70,0}, 84, 7,0,0, 2,0}},
  lead = {name="lead", alg=5, fb=7, cut=0.85, gain=0.50, lfo={34, 50, 5, 0}, pms=2,
    {{92,40,30,64}, {99,95,93,0}, 98, 1,0,2, 1,1}, {{92,40,30,60}, {99,94,92,0}, 84, 1,0,0, 2,0},
    {{92,40,30,64}, {99,95,93,0}, 96, 1,0,-2, 1,1}, {{92,40,30,60}, {99,94,92,0}, 83, 2,0,0, 2,0},
    {{92,40,30,64}, {99,95,93,0}, 86, 0,0,0, 1,1}, {{92,40,30,60}, {99,94,92,0}, 78, 1,0,1, 2,0}},
}

-- Which sound plays a General MIDI program, counted from 0.
function X.kindOf(p)
  if p <= 7 then return "keys" end
  if p <= 15 or p == 98 or p >= 112 and p <= 114 then return "bells" end
  if p <= 23 then return "organ" end
  if p <= 25 or p == 45 or p == 46 or p >= 104 and p <= 108 then return "acoustic" end
  if p <= 28 or p == 31 then return "clean" end
  if p <= 30 then return "overdriven" end
  if p <= 39 or p == 47 then return "bass" end
  if p <= 55 or p >= 88 and p <= 97 or p >= 99 and p <= 103 or p == 110 then return "strings" end
  if p <= 63 then return "brass" end
  if p <= 71 or p == 109 or p == 111 then return "reed" end
  if p <= 79 then return "flute" end
  if p <= 87 then return "lead" end
  return "bells"
end

local function plain(name) return (name:lower():gsub("[^%w]", "")) end

-- Every setting of a sound as {parameter name: 0 to 1}. The names are spelled as plain() leaves
-- them, and hold for Dexed 1.0 and 1.1, which name some of them differently.
function X.settings(kind, gain)
  local p = X.patches[kind]
  local out = {}
  local function set(value, steps, ...)
    for _, name in ipairs({...}) do out[name] = value/steps end
  end
  set(p.cut, 1, "cutoff") set(0, 1, "resonance") set(gain or p.gain, 1, "output")
  set(0, 1, "monomode") set(1, 2, "mastertuneadj")
  set(p.alg-1, 31, "algorithm") set(p.fb, 7, "feedback")
  set(1, 1, "osckeysync") set(24, 48, "transpose")
  local lfo = p.lfo or {35, 0, 0, 0}
  set(lfo[1], 99, "lfospeed", "lforate") set(lfo[2], 99, "lfodelay")
  set(lfo[3], 99, "lfopmdepth") set(lfo[4], 99, "lfoamdepth", "lfoampdepth")
  set(0, 1, "lfokeysync") set(4, 5, "lfowave", "lfowaveform")
  set(p.pms or 0, 7, "pmodesens", "pitchmodsens")
  for i = 1, 4 do set(99, 99, "pitchegrate"..i) set(50, 99, "pitcheglevel"..i) end
  for i, o in ipairs(p) do
    local op = "op"..i
    for k = 1, 4 do set(o[1][k], 99, op.."egrate"..k) set(o[2][k], 99, op.."eglevel"..k) end
    set(o[3], 99, op.."outputlevel")
    set(0, 1, op.."mode")
    set(o[4], 31, op.."fcoarse", op.."frequencycoarse") set(o[5], 99, op.."ffine", op.."frequencyfine")
    set(o[6]+7, 14, op.."oscdetune", op.."detune")
    set(39, 99, op.."breakpoint")
    set(0, 99, op.."lscaledepth", op.."rscaledepth") set(0, 3, op.."lkeyscale", op.."rkeyscale")
    set(o[8], 7, op.."ratescaling") set(0, 3, op.."amodsens", op.."ampmodesens")
    set(o[7], 7, op.."keyvelocity") set(1, 1, op.."switch")
  end
  return out
end

-- Gives a Dexed on a track one of the sounds, at its own loudness or another.
-- Returns how many settings it took.
function X.load(tr, fx, kind, gain)
  local r = reaper
  local settings, n = X.settings(kind, gain), 0
  for i = 0, r.TrackFX_GetNumParams(tr, fx)-1 do
    local _, name = r.TrackFX_GetParamName(tr, fx, i, "")
    local v = settings[plain(name)]
    if v then r.TrackFX_SetParamNormalized(tr, fx, i, v) n = n+1 end
  end
  return n
end

return X

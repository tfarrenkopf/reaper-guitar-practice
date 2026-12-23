-- Takes a picture of every screen. fake_reaper.lua checks the buttons on each one.
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local n = 0
local function shot(name) n = n+1 S(nil, TMP.."/sh_"..name..".txt") end
local function has(id) for _, b in ipairs(K.buttons) do if b.id == id then return true end end end
S() shot("title")
press("help") shot("help") if has("helppage") then press("helppage") shot("help2") end key(27)
press("trophies") shot("trophies") key(27)
press("options") shot("options_title") press("option1") shot("tuning") press("back") press("back")
press("map") for i = 1, 4 do press("world"..i) for _ = 1, 40 do S() end shot("map"..i) end
for i, w in ipairs(E and {} or {"rhythm", "dyads", "lead", "theory"}) do
  press("world"..i) press(i == 4 and "level5" or "level8") press("start") S() shot(w.."_level")
  if i == 1 then
    for k = 1, 2 do press("notes") shot("notes"..k) end press("notes")
    for k = 1, 3 do press("guide") shot("guide"..k) end
    press("ramp") shot("ramp") press("ramp")
    key(67) shot("clean_early")
    press("view") shot("no_neck") press("view")
    press("pitch") shot("pitch") press("pitchup") shot("pitch_up") press("pitchzero") press("pitchdone")
  end
  press("more") shot(w.."_options") if has("option7") then press("option7") shot(w.."_take") end press("back")
  press("rec") shot(w.."_record") press("back") press("map")
end
press("back") press("songs") shot("library_empty") press("folder") shot("folder") press("back") press("back")
for _, file in ipairs({os.getenv("PC_SONG")}) do if file ~= "" then
  DROP = file S() S() shot("import") press("tuning") press("preset1") press("tuned") shot("import_e") press("build") S() shot("song")
  press("mute") shot("song_guide") press("mute") press("ramp") shot("song_ramp") press("ramp")
  press("pitch") press("pitchdown") shot("song_pitch") press("pitchdone") press("view") shot("song_no_neck") press("view")
  press("play") run(4) shot("song_plays") press("play") press("more") shot("song_options") press("back")
  press("edit") shot("song_edit") press("back") press("songs") press("star1") shot("library")
  for c in ("zzz"):gmatch(".") do key(c:byte()) end shot("library_none")
end end
print("ALL OK", n, "pictures")

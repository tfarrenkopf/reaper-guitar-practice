-- Paths come from run.sh: PC_SRC is the "Reaper Practice" folder, PC_TMP a scratch folder.
SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local function shot(n) S(nil,TMP.."/sh_"..n..".txt") end
S() shot("title")
press("map") press("world1") press("level5") for i=1,40 do S() end shot("map1")
press("world2") press("level3") for i=1,40 do S() end shot("map2") press("world3") for i=1,40 do S() end shot("map3")
press("world1") press("level5") press("start") S() press("section2") press("play") run(9.5) shot("learn")
press("view") run(4) shot("sheet") press("view") press("section4") run(4+3.5*5+.4) shot("piece")
run(80) S() shot("result") press("result3") S()
for i=1,9 do key(61) end press("play") run(80) S() shot("result2") press("result1") press("clean") S() shot("clear") press("result3")
key(27) S() press("back") press("trophies") shot("trophies") key(27) press("options") shot("options") key(27) press("help") shot("help") key(27)
press("map") press("world2") press("level4") press("start") S() press("section2") press("play") run(7) shot("dyads")
key(27) press("world3") press("level3") press("start") S() press("section3") press("play") run(9.2) shot("lead")
press("more") shot("options2")
print("shots ok",G.xp)

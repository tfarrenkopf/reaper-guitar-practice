-- Paths come from run.sh: PC_SRC is the "Reaper Practice" folder, PC_TMP a scratch folder.
SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
dofile(HERE.."fake_reaper.lua")
local M=dofile(SRC.."/coach/levels.lua")
for _,W in ipairs(M.workouts) do for _,w in ipairs(W.levels) do M.layout(w) end end
local n=0
S() press("map")
for wi,W in ipairs(M.workouts) do for L,w in ipairs(W.levels) do
 local id=W.key..L
 press("world"..wi) press("level"..L) press("start") S() n=n+1
 local p=CURP() assert(p.name:find(w.file,1,true),p.name)
 local by={} for _,t in ipairs(p.tracks) do by[t.s["P_EXT:PracticeCoach"]]=t end
 assert(by.guide.items[1].sel,"notes shown")
 for role,t in pairs(by) do if role~="mine" and role~="home" then
  local want=role=="drums" and "PowerDrumKit" or "Dexed" assert(#t.fx==1 and t.fx[1].n:find(want),id.." "..role.." sound") end end
 local xp=G.xp
 for si,s in ipairs(w.sections) do
  if p.play then press("play") end press("section"..si) press("play") assert(p.play and math.abs(p.loop[1]-s.startQN)<1e-6)
  if si==2 then press("view") end
  local shot=(s.endQN-s.startQN)
  run(6) S(.1,string.format(TMP.."/al_%s_%s.txt",id,s.key))
  local dur=(s.key=="build" and 11 or 1)*(s.endQN-s.startQN)+6 run(dur-6,.23)
  if si==2 then press("view") end
  if s.key=="build" then assert(p.bpm==w.target,id.." ramp "..p.bpm) end
  if s.key=="recall" then assert(by.guide.v.B_MUTE==1) end
  if s.key=="piece" then assert(not p.play,id.." stop") S() end
 end
 assert(G.stars(w)==1) assert(G.xp>xp+60) press("result1") assert(p.ext.clean=="1") key(string.byte("c")) assert(p.ext.clean=="2" and G.stars(w)==3)
 press(L==#W.levels and "result1" or "result2")
 if id=="rhythm8" then press("world1") press("level8") press("start") press("section4") press("rec") press("recordplay") assert(CALLS[#CALLS]==1013 and p.rec and by.mine.v.I_RECARM==1) press("play") local s=w.sections[#w.sections] press("more") os.execute("touch '"..TMP.."/take.wav'")
  local it={v={D_POSITION=(s.startQN-2)*.5,D_LENGTH=(s.endQN-s.startQN+4)*.5},take={v={D_PLAYRATE=1,D_STARTOFFS=0},src=TMP.."/take.wav"}} table.insert(p.tracks[1].items,it) press("option7") assert(ES.take) press("back") press("map") end
 if id=="lead8" then press("world3") press("level8") press("start") press("more") press("option7") assert(#p.tracks[#p.tracks].items==1) press("back") press("section4") press("play") S() S() assert(by.backing.v.B_MUTE==1) press("play") key(27) end
end end
key(27) press("trophies") S(nil,TMP.."/al_trophies.txt")
local m=0 for _,x in ipairs(G.medals) do if G.has(x) then m=m+1 end end
EXIT() print("ALL OK",n,"xp",G.xp,G.rank(),"medals",m,ES.window,ES.last)

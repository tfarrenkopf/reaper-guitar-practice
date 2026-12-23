-- Paths come from run.sh: PC_SRC is the "Reaper Practice" folder, PC_TMP a scratch folder.
SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
-- Opens the guide of every level in the bundled Guitar Tab View and checks that our staff draws every row.
dofile(HERE.."fake_reaper.lua")
local api,g,step=reaper,gfx,S
local W0,H0=g.w,g.h
local M=dofile(SRC.."/coach/levels.lua")
for _,W in ipairs(M.workouts) do for _,w in ipairs(W.levels) do M.layout(w) end end
SHOTS={rhythm5={43},rhythm3={30},rhythm4={30,12},lead5={30},rhythm7={24},lead8={90}}
local realdofile=dofile
local stats={rows=0,bad=0}
local curbars
function dofile(f) local v=realdofile(f) if f:find("staff.lua",1,true) then return function(h) local t=v(h) local d=t.draw
  t.draw=function(o) local ok=d(o) stats.rows=stats.rows+1 if not ok then stats.bad=stats.bad+1 print("FALLBACK",curid,o.bars[1].a,#o.bars,o.bars[1].num,o.bars[1].den) end return ok end return t end end return v end
local tab={}
tab.MIDI_GetProjQNFromPPQPos=function(t,p) return p/960 end
tab.GetSelectedMediaItem=function(p) for _,t in ipairs(p.tracks) do for _,i in ipairs(t.items) do if i.sel then return i end end end end
tab.GetProjectStateChangeCount=function() return 1 end
tab.TakeIsMIDI=function() return true end
tab.GetTakeName=function() return "take" end
tab.GetMediaItemInfo_Value=function(i,k) if k=="D_POSITION" then return 0 elseif k=="D_LENGTH" then return i.b*60/CURP().bpm end return 0 end
tab.MIDI_CountEvts=function(t) return true,#t.notes end
tab.MIDI_GetNote=function(t,i) local n=t.notes[i+1] return true,false,false,n[1],n[2],n[5] or 0,n[3],n[4] end
tab.MIDI_GetAllEvts=function() return true,"" end
tab.MIDI_GetScale=function() return false end
tab.GetMediaItemTake_Track=function(t) for _,k in ipairs(CURP().tracks) do if k.items[1] and k.items[1].take==t then return k end end end
tab.CountProjectMarkers=function() return 0 end
tab.GetThemeColor=function() return -1 end
tab.GetSetProjectGrid=function() return 0,0.25,0,0 end
tab.GetPlayPosition2Ex=function(p) return p.pos*60/p.bpm end
tab.format_timestr_pos=function(t) return tostring(math.floor(t)).."." end
tab.TimeMap_QNToMeasures=function(p,q) for i,b in ipairs(p.bars) do if q<b[2] then return i,b[1],b[2] end end local b=p.bars[#p.bars] local k=(q-b[2])//4 return #p.bars+k+1,b[2]+4*k,b[2]+4*k+4 end
tab.TimeMap_GetMeasureInfo=function(p,i) local b=p.bars[i+1] if not b then return 0,0,0,4,4,p.bpm end if b[2]-b[1]==3.5 then return 0,0,0,7,8,p.bpm end return 0,0,0,4,4,p.bpm end
local own={} for k in pairs(tab) do own[k]=rawget(api,k) or false end
g.dest=-1 g.mouse_wheel=0 g.mouse_hwheel=0
g.getimgdim=function() return 0,0 end g.setimgdim=function() end
g.circle=function(x,y,r) g.rect(x-r,y-r,2*r,2*r,1) end
local blit=g.blit g.blit=function(i,...) if i==11 then blit(i,...) end end
g.w,g.h=1120,760
step(nil)
local tool=SRC.."/Guitar Tab View/Guitar Tab View.lua"
local coachframe=FRAME()
for _,W in ipairs(M.workouts) do for L,lv in ipairs(W.levels) do
  curid=W.key..L
  FRAME(coachframe) for k,v in pairs(own) do api[k]=v or nil end g.w,g.h=W0,H0
  step() press("map") press("world".._) press("level"..L) press("start") step()
  local p=CURP() p.bars={}
  for _,s in ipairs(lv.sections) do p.bars[#p.bars+1]={s.countQN,s.startQN} for b=1,#s.bars do p.bars[#p.bars+1]={s.startQN+s.barAt[b],s.startQN+s.barAt[b]+s.barLen[b]} end end
  for _,t in ipairs(p.tracks) do for _,i in ipairs(t.items) do i.sel=false end end
  for _,t in ipairs(p.tracks) do if t.s["P_EXT:PracticeCoach"]=="guide" then t.items[1].sel=true end end
  for k,v in pairs(tab) do api[k]=v end
  g.w,g.h=1120,760
  assert(loadfile(tool))()
  p.play=true
  for q=1,lv.totalQN,3 do p.pos=q local f for _,want in ipairs(SHOTS[curid] or {}) do if math.abs(q-want)<1.6 then f=TMP.."/g_"..curid.."_"..want..".txt" end end step(nil,f) end
  p.play=false
end end
print("rows drawn",stats.rows,"fallbacks",stats.bad)

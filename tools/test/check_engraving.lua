-- Paths come from run.sh: PC_SRC is the "Reaper Practice" folder, PC_TMP a scratch folder.
SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
local H=SRC.."/coach/"
local M=dofile(H.."levels.lua") local S=dofile(H.."score.lua")
local bad,nb=0,0 local function chk(c,...) if not c then bad=bad+1 if bad<30 then print("BAD",...) end end end
for _,W in ipairs(M.workouts) do for L,w in ipairs(W.levels) do M.layout(w) for _,sec in ipairs(w.sections) do for _,mode in ipairs{"all","home","hidden"} do
 local sc=S.section(sec,function(e) return mode=="all" or mode=="home" and e.home end)
 for b,bar in ipairs(sc.bars) do nb=nb+1 local id=W.key..L..sec.key.." bar "..b.." "..sec.bars[b]
  local at=0 local alt={}
  for i,it in ipairs(bar.items) do
   chk(it.a==at,id,"gap") at=it.b
   if not it.whole then chk((it.b-it.a)*it.value==(it.dots==1 and 24 or 16),id,"value",it.a,it.b,it.value) end
   if bar.length==16 and it.a>0 and it.a<8 and it.b>8 then chk(it.a==4 and it.b==12,id,"hides beat 3") end
   if it.rest then chk(it.whole or it.a%(it.b-it.a)==0 or bar.length==14,id,"rest off beat")
   else
    if it.tied then local n=bar.items[i+1] chk(n and n.ev==it.ev,id,"tie") end
    for _,h in ipairs(it.heads) do if h.alter then local flat=(h.letter==2 or h.letter==5 or h.letter==6)
      local cur=alt[h.pos] if cur==nil then cur=flat and -1 or 0 end
      if it.first then chk((h.accidental~=nil)==(cur~=h.alter),id,"accidental") end alt[h.pos]=h.alter end end
    if it.value>1 then local far=it.stem=="up" and it.heads[#it.heads].pos or it.heads[1].pos chk(math.abs(it.tip-far)>=6.99 ,id,"short stem",it.tip,far) end
    if it.beam then chk(it.beam[1].stem==it.stem,id,"stem mix")
     local x,y=it.beam[1],it.beam[#it.beam] if bar.length==16 then chk(x.a//8==(y.a)//8,id,"beam over middle")
      local all8=true for _,v in ipairs(it.beam) do if v.value~=8 then all8=false end end if not all8 then chk(x.a//4==y.a//4,id,"beam over beat") end end end
   end end
  chk(at==bar.length,id,"length",at) end end end end end
print("bars",nb,"bad",bad)

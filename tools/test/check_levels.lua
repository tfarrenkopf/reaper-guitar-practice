-- Paths come from run.sh: PC_SRC is the "Reaper Practice" folder, PC_TMP a scratch folder.
SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
local M=dofile(SRC.."/coach/levels.lua")
local okp={[0]=1,[2]=1,[3]=1,[5]=1,[7]=1,[8]=1,[10]=1}
local bad=0 local function chk(c,...) if not c then bad=bad+1 print("BAD",...) end end
local n=0
for _,W in ipairs(M.workouts) do assert(#W.levels==(W.key=="theory" and 5 or 8),W.key.." "..#W.levels) for _,w in ipairs(W.levels) do M.layout(w) n=n+1
 for _,s in ipairs(w.sections) do local id=W.key..w.level.." "..s.key
  chk(#s.bars==#s.why,id,"why",#s.bars,#s.why)
  for _,f in ipairs{"backing","harmony"} do if s[f] then chk(#s[f]==#s.bars,id,f,#s[f],#s.bars) end end
  if s.styles then chk(#s.styles*4==#s.bars-1,id,"styles") end
  if W.key=="lead" or W.key=="theory" and (w.level==1 or w.level==5 and s.key~="recall") then chk(s.backing,id,"no backing") end
  M.drums(s)
  for i,t in ipairs(s.bars) do local c=0 for _ in t:gsub("%[7%]",""):gmatch("%S+") do c=c+1 end chk(c==8 or c==16 or c==4 or (c==7 and t:find"%[7%]"),id,t) end
  for _,e in ipairs(s.events) do
   local lo,hi for _,x in ipairs(e.notes) do local pc=x[3]%12
     local extra=(W.key=="rhythm" and (pc==6 or pc==1)) or (W.key=="dyads" and pc==6) or (W.key=="lead" and ((w.level>=5 and pc==6) or (w.level==8 and pc==1)))
     chk(okp[pc] or extra,id,"bar",e.bar,"pitch",M.names[pc] or pc,s.bars[e.bar])
     if x[2]>0 then lo=math.min(lo or 99,x[2]) hi=math.max(hi or 0,x[2]) end end
   if lo then chk(hi-lo<=(lo>=7 and 5 or 4),id,"stretch",e.label,lo,hi) end
   chk(#e.label>0,id) end
  -- lead long notes vs chord
  if s.backingEvents then for _,e in ipairs(s.events) do if e.len>=1.5 then for _,b in ipairs(s.backingEvents) do if b.qn<=e.qn and b.qn+b.len>e.qn then
     local iv=(e.notes[1][3]+(e.tech=="bend" and 2 or 0)-b.root)%12 if not b.mute and (iv==1 or iv==6 or iv==8 or iv==11 ) then print("clash?",id,"bar",e.bar,e.label,e.tech or "","over",b.label,iv) end end end end end end
  -- jumps for single-note lines
  local p for _,e in ipairs(s.events) do if e.single then local f=e.notes[1][2] if p and f>0 and p.notes[1][2]>0 and p.qn+p.len>=e.qn-0.01 and p.len<=.5 and math.abs(f-p.notes[1][2])>4 then print("jump?",id,"bar",e.bar,p.notes[1][2],f) end p=e end end
 end end end
for k,s in pairs(M.shapes) do local t={} for _,x in ipairs(s.notes) do t[#t+1]=M.names[(M.tuning[x[1]]+x[2])%12] or "?" end print(k,table.concat(t," "),s.label,s.short) end
print(n,"levels, bad",bad)

-- Paths come from run.sh: PC_SRC is the "Reaper Practice" folder, PC_TMP a scratch folder.
SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
-- minimal REAPER stand-in; unknown API names raise
local P={}; local projs={}; local curp
local function newproj(name) local p={name=name or "",ext={},tracks={},bpm=120,loop={0,0},rep=0,cursor=0,play=false,pos=0,regions={}} projs[#projs+1]=p return p end
curp=newproj()
CALLS={}
local clock=0
local api={}
local function q2t(p,q) return q*60/p.bpm end
api.time_precise=function() return clock end
api.GetResourcePath=function() return TMP.."/res" end
api.RecursiveCreateDirectory=function(d) os.execute('mkdir -p "'..d..'"') return 1 end
api.CountTracks=function(p) return #(p or curp).tracks end
api.InsertTrackAtIndex=function(i) table.insert(curp.tracks,i+1,{v={},s={},items={},fx={}}) end
api.GetTrack=function(p,i) return p.tracks[i+1] end
api.GetSetMediaTrackInfo_String=function(t,k,v,set) if set then t.s[k]=v end return true,t.s[k] or "" end
api.SetMediaTrackInfo_Value=function(t,k,v) assert(type(v)=="number") t.v[k]=v end
api.GetMediaTrackInfo_Value=function(t,k) return t.v[k] or 0 end
api.ColorToNative=function(a,b,c) return a+b*256+c*65536 end
api.TrackFX_AddByName=function(t,n) local f=n:gsub("^JS: ","") local h=io.open(TMP.."/res/Effects/"..f) assert(h,n) h:close() t.fx[#t.fx+1]={n=f} return #t.fx-1 end
api.TrackFX_Show=function() end
api.TrackFX_SetParam=function(t,f,i,v) t.fx[f+1][i]=v end
api.TimeMap2_QNToTime=function(p,q) return q2t(p,q) end
api.TimeMap2_timeToQN=function(p,t) return t*p.bpm/60 end
api.CreateNewMIDIItemInProj=function(t,a,b) local it={v={},sel=false,a=a*curp.bpm/60,b=b*curp.bpm/60,take={s={},notes={}}} t.items[#t.items+1]=it return it end
api.SetMediaItemInfo_Value=function(i,k,v) i.v[k]=v end
api.GetActiveTake=function(i) return i.take end
api.GetSetMediaItemTakeInfo_String=function(t,k,v,set) if set then t.s[k]=v end return true,t.s[k] or "" end
api.MIDI_GetPPQPosFromProjQN=function(t,q) return q*960 end
api.MIDI_InsertNote=function(t,s,m,a,b,c,p,v) assert(math.type(a)=="integer" and b>a and math.type(p)=="integer") t.notes[#t.notes+1]={a,b,p,v} end
api.MIDI_Sort=function() end
api.SetCurrentBPM=function(p,b) local q=p.pos p.bpm=b end
api.Master_GetTempo=function() return curp.bpm end
api.AddProjectMarker2=function(p,_,a,b,n) p.regions[#p.regions+1]={a,b,n} end
api.SetProjExtState=function(p,_,k,v) p.ext[k]=v end
api.GetProjExtState=function(p,_,k) return p.ext[k] and 1 or 0,p.ext[k] or "" end
api.SetEditCurPos2=function(p,t) p.cursor=t*p.bpm/60 end
api.EnumProjects=function(i) if i==-1 then return curp,curp.name end return projs[i+1],projs[i+1] and projs[i+1].name end
api.SelectProjectInstance=function(p) curp=p end
api.GetPlayState=function() return curp.play and 1 or 0 end
api.GetPlayStateEx=function(p) return p.play and 1 or 0 end
api.OnStopButton=function() curp.play=false end
api.OnStopButtonEx=function(p) p.play=false end
api.OnPlayButtonEx=function(p) p.play=true p.pos=p.cursor end
api.GetPlayPositionEx=function(p) return q2t(p,p.pos) end
api.file_exists=function(f) local h=io.open(f) if h then h:close() return true end return false end
api.Main_OnCommand=function(c) CALLS[#CALLS+1]=c if c==41929 then curp=newproj() end end
api.Main_openProject=function(f) CALLS[#CALLS+1]=f end
api.Main_SaveProjectEx=function(p,f) p.name=f end
api.PreventUIRefresh=function() end api.TrackList_AdjustWindows=function() end api.UpdateArrange=function() end
api.ShowConsoleMsg=function(m) print("CONSOLE",m) end
api.ValidatePtr2=function(p,x) return x~=nil end
api.SelectAllMediaItems=function(p,s) for _,t in ipairs(p.tracks) do for _,i in ipairs(t.items) do i.sel=s end end end
api.GetTrackMediaItem=function(t,i) return t.items[i+1] end
api.SetMediaItemSelected=function(i,s) i.sel=s end
api.GetSet_LoopTimeRange2=function(p,set,_,a,b) if set then p.loop={a*p.bpm/60,b*p.bpm/60} end end
api.GetSetRepeatEx=function(p,v) p.rep=v end
api.MarkProjectDirty=function() end
api.AddRemoveReaScript=function(a,s,f) assert(api.file_exists(f)) return 777 end
api.GetExtState=function() return "" end api.SetExtState=function() end
local fr; api.defer=function(f) fr=f end local ex; api.atexit=function(f) ex=f end api.set_action_options=function() end
reaper=setmetatable(api,{__index=function(_,k) error("no API "..k) end})
-- gfx recorder
local out
local g={w=tonumber(os.getenv('WW') or '') or 1600,h=tonumber(os.getenv('HH') or '') or 1000,mouse_x=0,mouse_y=0,mouse_cap=0,x=0,y=0}
local color,fs,fb="255 255 255 1",15,0
function g.init() end function g.quit() end function g.update() end function g.dock() return 0,10,10,g.w,g.h end
ch=0 function g.getchar() local c=ch ch=0 return c end
function g.set(r,gg,b,a) color=string.format("%.0f %.0f %.0f %.3f",r*255,gg*255,b*255,a or 1) end
local FT={} function g.setfont(k,_,s,f) if s then FT[k]={s,f} end if FT[k] then fs,fb=FT[k][1],FT[k][2] end end
function g.measurestr(s) return math.floor(#s*fs*0.5),fs end
local function w(...) if out then out:write(table.concat({...},"\t"),"\n") end end
function g.rect(x,y,a,b,f) w("R",color,x,y,a,b,f or 1) end
function g.triangle(...) w("T",color,...) end
function g.loadimg(i,f) local h=assert(io.open(f)) h:close() return i end
function g.line(x1,y1,x2,y2) w("L",color,x1,y1,x2,y2) end
function g.blit(i,sc,ro,sx,sy,sw,sh,dx,dy,dw,dh) assert(dw>0 and dh>0 and sw>0 and sh>0,'blit') assert(sx>=0 and sy>=0,'src') w("B",i,g.mode or 0,color,sx,sy,sw,sh,dx,dy,dw,dh) end
-- Setting gfx.dest sends the drawing to a picture, -1 back to the window.
function g.setimgdim(i,a,b) SIZES=SIZES or {} SIZES[i]={a,b} return i end
setmetatable(g,{__index=function(_,k) if k=="dest" then return -1 end end,__newindex=function(t,k,v) if k=="dest" then if v>=0 then local z=SIZES and SIZES[v] or {0,0} w("D",v,z[1],z[2]) else w("D",v,0,0) end else rawset(t,k,v) end end})
function g.drawstr(s) w("S",color,g.x,g.y,fs,fb,s) end
gfx=g
api.MIDI_InsertCC=function(t,_,_,a,m,c,l,h) assert(math.type(a)=="integer" and m==0xE0 and l<128 and h<128 and l>=0 and h>=0) t.bends=(t.bends or 0)+1 end
api.SetTempoTimeSigMarker=function(p,i,t,m,b,bpm,n,d) p.mk=p.mk or {} if i==-1 then p.mk[#p.mk+1]={t=t,m=#p.mk,b=0,n=n,d=d} else assert(t==-1 and p.mk[i+1]) end p.bpm=bpm return true end
api.CountTempoTimeSigMarkers=function(p) return #(p.mk or {}) end
api.GetTempoTimeSigMarker=function(p,i) local m=p.mk[i+1] return true,m.t,m.m,m.b,p.bpm,m.n,m.d,false end
api.UpdateTimeline=function() end
api.GetCursorPositionEx=function(p) return p.cursor*60/p.bpm end
ES={} api.GetExtState=function(_,k) return ES[k] or "" end api.SetExtState=function(_,k,v) ES[k]=v end
api.CountTrackMediaItems=function(t) return #t.items end
api.GetMediaItemInfo_Value=function(i,k) return i.v[k] end
api.TakeIsMIDI=function(t) return not t.src end
api.GetMediaItemTake_Source=function(t) return t.src end
api.GetMediaSourceFileName=function(s) return s end
api.GetMediaItemTakeInfo_Value=function(t,k) return t.v[k] end
api.SetMediaItemTakeInfo_Value=function(t,k,v) t.v[k]=v end
api.DeleteTrackMediaItem=function(t,i) table.remove(t.items,1) end
api.AddMediaItemToTrack=function(t) local i={v={}} t.items[#t.items+1]=i return i end
api.AddTakeToMediaItem=function(i) i.take={v={},s={}} return i.take end
api.SetMediaItemTake_Source=function(t,s) t.src=s end
api.PCM_Source_CreateFromFile=function(f) return f end

api.my_getViewport=function() return 0,0,3440,1400 end
local realdo=dofile
dofile=function(p) local v=realdo(p) if p:match("pixel.lua$") then return function(h) K=v(h) return K end elseif p:match("progress.lua$") then return function(a,b) G=v(a,b) return G end
 elseif p:match("scroll.lua$") then return function(e) local V=v(e) local place=V.place V.place=function(o) SCROLL=o local at,show=place(o) o.at,o.show=at,show return at,show end return V end end return v end

-- song additions
local function tl(p,q) local t=0 local mk=p.map if not mk or #mk==0 then return q*60/p.bpm end
  local i=1 while mk[i+1] and mk[i+1].q<=q+1e-9 do i=i+1 end return mk[i].t+(q-mk[i].q)*60/mk[i].bpm end
api.TimeMap2_QNToTime=tl
api.TimeMap2_timeToQN=function(p,t) local mk=p.map if not mk or #mk==0 then return t*p.bpm/60 end
  local i=1 while mk[i+1] and mk[i+1].t<=t+1e-9 do i=i+1 end return mk[i].q+(t-mk[i].t)*mk[i].bpm/60 end
local oldm=api.SetTempoTimeSigMarker
api.SetTempoTimeSigMarker=function(p,i,t,m,b,bpm,n,d,l) assert(bpm>0 and n==math.floor(n)) if i==-1 then p.map=p.map or {} assert(#p.map==0 or t>p.map[#p.map].t,"marker order") local q=api.TimeMap2_timeToQN(p,t) p.map[#p.map+1]={t=t,q=q,bpm=bpm,n=n,d=d} end return oldm(p,i,t,m,b,bpm,n,d) end
api.CreateNewMIDIItemInProj=function(t,a,b) local it={v={},sel=false,a=api.TimeMap2_timeToQN(curp,a),b=api.TimeMap2_timeToQN(curp,b),take={s={},notes={},cc={},txt={}}} t.items[#t.items+1]=it return it end
api.MIDI_InsertNote=function(t,s,m,a,b,c,p,v) assert(math.type(a)=="integer" and math.type(b)=="integer" and b>a and math.type(p)=="integer" and p>=0 and p<128 and c>=0 and c<16 and v>0 and v<128) t.notes[#t.notes+1]={a,b,p,v,c} end
api.MIDI_InsertCC=function(t,_,_,a,m,c,l,h) assert(math.type(a)=="integer" and c>=0 and c<16 and l<128 and h<128 and l>=0 and h>=0 and math.type(l)=="integer") t.cc=t.cc or {} t.cc[#t.cc+1]={a,m,c,l,h} end
api.MIDI_InsertTextSysexEvt=function(t,_,_,a,k,x) assert(math.type(a)=="integer") t.txt[#t.txt+1]={a,k,x} return true end
api.GetSetProjectInfo_String=function(p,k,v,set) p.info=p.info or {} if set then p.info[k]=v end return true,p.info[k] end
api.SetTrackMIDINoteNameEx=function() return true end
api.Master_GetPlayRate=function(p) return p.rate or 1 end
api.CSurf_OnPlayRateChange=function(v) curp.rate=v end
api.APIExists=function() return false end
api.GetUserFileNameForRead=function() return PICK~=nil,PICK or "" end
api.SetEditCurPos2=function(p,t) p.cursor=api.TimeMap2_timeToQN(p,t) end
api.GetPlayPositionEx=function(p) return tl(p,p.pos) end
api.GetCursorPositionEx=function(p) return tl(p,p.cursor) end
api.AddProjectMarker2=function(p,_,a,b,n) p.regions[#p.regions+1]={api.TimeMap2_timeToQN(p,a),api.TimeMap2_timeToQN(p,b),n} end
api.GetSet_LoopTimeRange2=function(p,set,_,a,b) if set then p.loop={api.TimeMap2_timeToQN(p,a),api.TimeMap2_timeToQN(p,b)} end end
local function ls(d,ty) local o={} local h=io.popen('find "'..d..'" -mindepth 1 -maxdepth 1 -type '..ty..' -printf "%f\\n" 2>/dev/null | sort') for l in h:lines() do o[#o+1]=l end h:close() return o end
local listed={}                                           -- REAPER remembers a folder until it is asked for item -1
local function item(d,ty,i) if i<0 then listed[ty..d]=nil return end listed[ty..d]=listed[ty..d] or ls(d,ty) return listed[ty..d][i+1] end
api.EnumerateSubdirectories=function(d,i) return item(d,"d",i) end
api.EnumerateFiles=function(d,i) return item(d,"f",i) end
api.Main_SaveProjectEx=function(p,f) p.name=f local h=assert(io.open(f,"w")) h:write("x") h:close() end
api.Main_openProject=function(f) curp.name=f:gsub("^noprompt:","") for _,q in ipairs(SAVED or {}) do if q.name==curp.name then for k,v in pairs(q) do curp[k]=v end end end end
api.GetMediaItemInfo_Value=function(i,k) return i.v[k] end
DROP=nil function g.getdropfile(i) if i==-1 then DROP=nil return 0 end if DROP and i==0 then return 1,DROP end return 0 end
-- Dexed and MT Power Drum Kit, with the parameter names of Dexed 1.0. NOSYNTHS takes them away.
NOSYNTHS=os.getenv("NOSYNTHS")=="1"
local synths={"VSTi: Dexed (Digital Suburban)","VST3i: Dexed (Digital Suburban)","VST3i: MT-PowerDrumKit (MANDA AUDIO) (16 out)"}
api.APIExists=function(n) return n=="EnumInstalledFX" end
api.EnumInstalledFX=function(i) if NOSYNTHS or not synths[i+1] then return false end return true,synths[i+1],"" end
local dx={"Cutoff","Resonance","Output","MonoMode","MASTER TUNE ADJ","ALGORITHM","FEEDBACK","OSC KEY SYNC","LFO SPEED","LFO DELAY","LFO PM DEPTH","LFO AM DEPTH","LFO KEY SYNC","LFO WAVE","TRANSPOSE","P MODE SENS."}
for _,k in ipairs({"RATE","LEVEL"}) do for i=1,4 do dx[#dx+1]="PITCH EG "..k.." "..i end end
for o=1,6 do for _,k in ipairs({"RATE","LEVEL"}) do for i=1,4 do dx[#dx+1]="OP"..o.." EG "..k.." "..i end end
 for _,n in ipairs({"OUTPUT LEVEL","MODE","F COARSE","F FINE","OSC DETUNE","BREAK POINT","L SCALE DEPTH","R SCALE DEPTH","L KEY SCALE","R KEY SCALE","RATE SCALING","A MOD SENS.","KEY VELOCITY","SWITCH"}) do dx[#dx+1]="OP"..o.." "..n end end
local addJS=api.TrackFX_AddByName
api.TrackFX_AddByName=function(t,n) if n:match("^VST") then for _,s in ipairs(synths) do if s==n then t.fx[#t.fx+1]={n=n,set={}} return #t.fx-1 end end return -1 end return addJS(t,n) end
api.TrackFX_GetCount=function(t) return #t.fx end
api.TrackFX_GetFXName=function(t,i) return true,t.fx[i+1].n end
api.TrackFX_Delete=function(t,i) assert(table.remove(t.fx,i+1)) return true end
api.TrackFX_CopyToTrack=function(t,a,u,b,move) assert(t==u and move) table.insert(t.fx,b+1,table.remove(t.fx,a+1)) end
api.IsProjectDirty=function(p) return p.dirty and 1 or 0 end
api.Main_SaveProject=function(p) assert(p.name~="") SAVES=(SAVES or 0)+1 end
api.TrackFX_GetNumParams=function(t,i) return t.fx[i+1].n:match("Dexed") and #dx or 0 end
api.TrackFX_GetParamName=function(t,f,i) return true,dx[i+1] end
api.TrackFX_SetParamNormalized=function(t,f,i,v) assert(v>=0 and v<=1,dx[i+1]) t.fx[f+1].set[dx[i+1]]=v return true end
api.GetSetProjectNotes=function(p,set,v) if set then p.notes=v end return p.notes or "" end
api.Undo_BeginBlock2=function() end api.Undo_EndBlock2=function() end
PROJS=projs
local changes=0 api.GetProjectStateChangeCount=function() changes=changes+1 return changes end
-- MIDI as REAPER packs it: ticks since the last event, a flag, the message. The last event marks the end of the item.
api.CountTakes=function(i) return i.take and 1 or 0 end api.GetTake=function(i) return i.take end
api.GetItemStateChunk=function() return true,"" end
api.MIDI_GetProjTimeFromPPQPos=function(t,p) return api.TimeMap2_QNToTime(curp,p/960) end
api.MIDI_GetPPQPosFromProjTime=function(t,x) return api.TimeMap2_timeToQN(curp,x)*960 end
api.MIDI_GetAllEvts=function(t)
  local e={} local function add(a,o,...) e[#e+1]={a,o,#e,string.char(...)} end
  for _,c in ipairs(t.cc or {}) do if c[2]==0xC0 then add(c[1],2,c[2]|c[3],c[4]) else add(c[1],2,c[2]|c[3],c[4],c[5]) end end
  for _,x in ipairs(t.txt or {}) do e[#e+1]={x[1],2,#e,"\xFF"..string.char(x[2])..x[3]} end
  local last=0 for _,n in ipairs(t.notes) do add(n[1],3,0x90|(n[5] or 0),n[3],n[4]) add(n[2],1,0x80|(n[5] or 0),n[3],0) last=math.max(last,n[2]) end
  table.sort(e,function(x,y) if x[1]~=y[1] then return x[1]<y[1] end if x[2]~=y[2] then return x[2]<y[2] end return x[3]<y[3] end)
  local out,at={},0 for i,x in ipairs(e) do out[i]=string.pack("<i4Bs4",x[1]-at,0,x[4]) at=x[1] end
  out[#out+1]=string.pack("<i4Bs4",math.max(0,last-at),0,"\xB0\x7B\0") return true,table.concat(out) end
api.MIDI_SetAllEvts=function(t,d)
  local at,tick,on=1,0,{} t.notes,t.cc,t.txt={},{},{}
  while at<=#d do local o,f,m,n=string.unpack("<i4Bs4",d,at) assert(o>=0,"events out of order") tick,at=tick+o,n
    local a,b,c=m:byte(1,3) local k,ch=a&0xF0,a&15
    if at>#d then assert(m=="\xB0\x7B\0","the end mark moved")
    elseif k==0x90 then assert(not on[ch*128+b],"a note starts twice") local x={tick,nil,b,c,ch} on[ch*128+b]=x t.notes[#t.notes+1]=x
    elseif k==0x80 then local x=assert(on[ch*128+b],"a note ends twice") assert(tick>x[1]) x[2]=tick on[ch*128+b]=nil
    elseif a==0xFF then t.txt[#t.txt+1]={tick,b,m:sub(3)} else t.cc[#t.cc+1]={tick,k,ch,b,c or 0} end end
  assert(not next(on),"a note never ends") return true end
-- Recording is command 1013 here, and adds nothing to the tracks.
local command=api.Main_OnCommand
api.Main_OnCommand=function(c) command(c) if c==1013 then curp.play,curp.rec,curp.pos=true,true,curp.cursor end end
api.GetPlayStateEx=function(p) if not p.play then p.rec=nil end return p.play and (p.rec and 5 or 1) or 0 end
local info=api.GetSetMediaTrackInfo_String
api.GetSetMediaTrackInfo_String=function(t,k,v,set) if k=="GUID" then return true,(tostring(t):gsub("table: ","")) end return info(t,k,v,set) end
realdo(SRC.."/"..(OLD and "Practice Coach.lua" or "Reaper Guitar Practice.lua"))
EXIT=function() ex() end

-- On every picture: all buttons lie inside the window, none covers another, and their words fit.
local labels={}
function layout(file)
 local n=file:match("sh_(.*)%.txt") or file
 for i,b in ipairs(K.buttons) do
  assert(b.x>=-0.5 and b.y>=-0.5 and b.x+b.w<=K.w+.5 and b.y+b.h<=K.h+.5,n..": off screen "..b.id.." "..b.x.."+"..b.w.." of "..K.w)
  for j=i+1,#K.buttons do local c=K.buttons[j] assert(b.x+b.w<=c.x or c.x+c.w<=b.x or b.y+b.h<=c.y or c.y+c.h<=b.y,n..": "..b.id.." covers "..c.id) end end
end
local button=K.button
K.button=function(l,x,y,go,o) if LAYOUT and o and o.w then local need=K.measure(l)+(o.sign and (l=="" and 10 or 14) or 0) assert(need+4<=o.w,"words too long for "..(o.id or l)..": "..l.." "..need.." in "..o.w) end return button(l,x,y,go,o) end
local function step(dtq,file) clock=clock+0.03 if curp.play and dtq then curp.pos=curp.pos+dtq if curp.rep==1 and curp.pos>=curp.loop[2] and curp.pos-dtq<curp.loop[2] then curp.pos=curp.loop[1]+curp.pos-curp.loop[2] end end
 if file then out=io.open(file,"w") LAYOUT=file end fr() if out then out:close() out=nil LAYOUT=nil layout(file) end end
local U=function() return K.u end
function press(id) step()
 for _,b in ipairs(K.buttons) do if b.id==id then
  local mx,my=(b.x+3)*U(),(b.y+3)*U() assert(K.at(b.x+3,b.y+3)==b,"covered "..id)
  assert(b.x>=-0.5 and b.y>=-0.5 and b.x+b.w<=K.w+.5 and b.y+b.h<=K.h+.5,"off screen "..id.." "..b.x.." "..b.w.." "..K.w)
  g.mouse_x,g.mouse_y=mx,my g.mouse_cap=1 step() g.mouse_cap=0 step() g.mouse_x=0 return end end
 local l={} for _,b in ipairs(K.buttons) do l[#l+1]=b.id end error("no button "..id.." in "..table.concat(l,",")) end
function key(c) ch=c step() end
S=step
function run(q,d) d=d or .11 local a=0 while a<q do step(d) a=a+d end end
CURP=function() return curp end
FRAME=function(f) local old=fr if f then fr=f end return old end

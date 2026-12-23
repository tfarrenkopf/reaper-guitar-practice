-- Opens the app by its old name, with a toolbar button from before.
OLD = true
SRC, TMP = os.getenv("PC_SRC"), os.getenv("PC_TMP")
os.execute('mkdir -p "'..TMP..'/res"')
local menu = TMP.."/res/reaper-menu.ini"
local function read(p) local f = assert(io.open(p, "rb")) local d = f:read("a") f:close() return d end
local before = "[Main toolbar]\r\nicon_0=new.png\r\nitem_0=40023 &New project\r\nitem_1=_RSold1 Practice Coach\r\nitem_2=_RSother Practice Coach\r\ntitle=Main\r\n"
local f = io.open(menu, "wb") f:write(before) f:close()
local realdo = dofile
local HERE = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
-- The stand-in opens the app as its last step, so what it lacks is added when it asks.
local names = {[5]="RSold1", [777]="RSnew1"}
setmetatable(_G, {__newindex=function(t, k, v)
  if k == "reaper" then v.get_action_context = function() return false, "", 0, 5 end
    v.ReverseNamedCommandLookup = function(id) return names[id] end end
  rawset(t, k, v)
end})
realdo(HERE.."fake_reaper.lua")
S() assert(#K.buttons > 0, "the window did not open")
assert(read(menu) == before:gsub("_RSold1 Practice Coach", "_RSnew1 Reaper Guitar Practice"), read(menu))
assert(read(menu.."-before-rename") == before, "no copy of the toolbar file")
print("ALL OK")

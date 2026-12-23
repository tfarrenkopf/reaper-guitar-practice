-- The app was called Practice Coach. When it is opened with its old name, this puts the new action in
-- REAPER's list and changes the toolbar button that opens it, in reaper-menu.ini. REAPER reads that file
-- when it starts, so the button changes then. A copy of the file stays next to it.
-- OLD_NAME is set by the file with the old name.
return function(here, sep, title)
  local r, old = reaper, OLD_NAME
  OLD_NAME = nil
  if not old then return end
  local id = r.AddRemoveReaScript(true, 0, here..title..".lua", true)
  local _, _, _, mine = r.get_action_context()
  local was, now = mine and r.ReverseNamedCommandLookup(mine), id and id > 0 and r.ReverseNamedCommandLookup(id)
  if not was or not now then return end
  local path = r.GetResourcePath()..sep.."reaper-menu.ini"
  local f = io.open(path, "rb")
  if not f then return end
  local data = f:read("a")
  f:close()
  local changed = 0
  -- item_12=_RS0123abcd Practice Coach
  local new = ("\n"..data):gsub("(\n[%w_]+=)_?(%w+)([ \t]+)([^\r\n]*)", function(key, command, gap, label)
    if command ~= was or label ~= old.title and not label:find("Practice Coach.lua", 1, true) then return end
    changed = changed+1
    return key.."_"..now..gap..title
  end):sub(2)
  if changed == 0 then return end
  local copy = io.open(path.."-before-rename", "wb")
  if not copy then return end
  local ok = copy:write(data)
  if not (copy:close() and ok) then return end
  f = io.open(path, "wb")
  if f then f:write(new) f:close() end
end

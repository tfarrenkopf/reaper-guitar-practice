-- @noindex
-- Reaper Guitar Practice was called Practice Coach. This opens it under the old name, so toolbar
-- buttons and shortcuts from before keep working. It also puts the new name on such a button.
local here = debug.getinfo(1, "S").source:match("^@(.*[/\\])") or ""
OLD_NAME = {title="Practice Coach", file=here.."Practice Coach.lua"}
dofile(here.."Reaper Guitar Practice.lua")

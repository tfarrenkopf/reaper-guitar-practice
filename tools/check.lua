-- Checks every level without REAPER: all code parses, all bars compile, every bar
-- can be engraved, and each bar's written notes and rests add up to its length.
-- Run from the top of the repo:  lua5.4 tools/check.lua
local app = "Reaper Practice/"
local problems = 0
local function problem(...) problems = problems+1 print("PROBLEM: "..string.format(...)) end

for _, name in ipairs({"Practice Coach", "Guitar Tab View/Guitar Tab View", "coach/dyads", "coach/glyphs", "coach/ink",
  "coach/lead", "coach/level1", "coach/levels", "coach/neck", "coach/page", "coach/pixel", "coach/progress",
  "coach/rhythm", "coach/score", "coach/screens", "coach/staff", "coach/worlds", "coach/art/art"}) do
  local ok, err = loadfile(app..name..".lua")
  if not ok then problem("%s", err) end
end

local M = dofile(app.."coach/levels.lua")
local S = dofile(app.."coach/score.lua")
local W = dofile(app.."coach/worlds.lua")
local levels, bars = 0, 0
for _, w in ipairs(M.workouts) do
  if not W[w.key] or #W[w.key].about ~= #w.levels then problem("worlds.lua does not match the levels of %s", w.key) end
  for _, level in ipairs(w.levels) do
    levels = levels+1
    local where = w.title.." "..level.level
    local ok, err = pcall(M.layout, level)
    if not ok then problem("%s: %s", where, err) else
      for _, sec in ipairs(level.sections) do
        for b = 1, #sec.bars do
          bars = bars+1
          local at = string.format("%s, %s, bar %d", where, sec.title, b)
          if not sec.why[b] then problem("%s: no why line", at) end
          local good, bar = pcall(S.bar, sec, b)
          if not good then problem("%s: %s", at, bar) else
            local pos = 0
            for _, it in ipairs(bar.items) do
              if it.a ~= pos then problem("%s: gap or overlap at sixteenth %d", at, pos) end
              pos = it.b
            end
            if pos ~= bar.length then problem("%s: the bar does not add up", at) end
          end
        end
        for _, field in ipairs({"backing", "harmony"}) do
          if sec[field] and #sec[field] ~= #sec.bars then problem("%s, %s: %s has %d bars, not %d", where, sec.title, field, #sec[field], #sec.bars) end
        end
      end
    end
  end
end
print(string.format("%d levels, %d bars, %d problems", levels, bars, problems))
os.exit(problems == 0)

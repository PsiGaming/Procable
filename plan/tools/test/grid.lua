-- The alignment grid on different screens: every line must be exactly one screen pixel thick with both edges on
-- whole pixels (a line whose edges fall on half pixels is drawn 0 or 2 pixels thick, so lines vanished on a
-- 1798 x 1012 screen). UI scale off: the UI is 768 units tall. Any class.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")

local function check(width, height)
  PHYSICAL = { width, height }
  local unitsW, unitsH = 768 * width / height, 768
  rawset(UIParent, "GetSize", function() return unitsW, unitsH end)
  local px = unitsH / height
  P:SetGlobal("grid.show", true)
  P:SetUnlocked(false); P:SetUnlocked(true)
  local lines, bad, vertical, horizontal = 0, 0, 0, 0
  for _, f in ipairs(FRAMES) do
    local points = rawget(f, "points")
    local parent = rawget(f, "parent")
    if f.kind == "CreateTexture" and f.shown and points and parent and rawget(parent, "lines") then
      local a, b = points.TOPLEFT or points.BOTTOMLEFT, points.BOTTOMRIGHT or points.TOPRIGHT
      local isVertical = points.TOPLEFT ~= nil
      local from = (isVertical and a[4] or a[5]) / px
      local to = (isVertical and b[4] or b[5]) / px
      local whole = math.abs(from - math.floor(from + 0.5)) < 1e-6 and math.abs(to - from - 1) < 1e-6
      lines = lines + 1
      if isVertical then vertical = vertical + 1 else horizontal = horizontal + 1 end
      if not whole then bad = bad + 1 end
    end
  end
  print(("  %d x %d: %d lines (%d vertical, %d horizontal), not on whole pixels: %d"):format(width, height, lines,
    vertical, horizontal, bad))
end
check(1798, 1012)
check(2560, 1440)
check(1920, 1080)
P:SetUnlocked(false)

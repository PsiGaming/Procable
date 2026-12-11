-- The Situational row (Reminders.lua, 2026-11-28): starts at the area's right edge and grows left in priority
-- order, closing up like the Target row. The stubs don't lay frames out, so this scenario resolves the anchors
-- itself, with the widths the game would give: a "missing" container is 1 wide while its buff is missing and
-- size + 1 + 2 x margin while it's up; a row icon's container (Divine Shield) 1 / size + gap + 1. A countdown's place
-- is Procable's own frame, one slot wide in the buff's last seconds (from its end time). Then it prints which icons
-- show and where (their right edges, 0 = the area's right edge): they should sit at 0, -44, -88, ... in priority
-- order, whatever is missing in between.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local area = P.areas.situational
local size, spacing = P:Get("iconSize"), P:Get("rowSpacing")
local M = P:ClassModule()

local up = {}        -- which buffs are up: "seal", "divineShield", or a reminder key
local counting = {}  -- which reminders' countdowns are counting (their buff is up, in its warning window)
local widthOf = {}   -- frame -> function giving its width
local function Points(f) return rawget(f, "points") or {} end
local X
-- A frame of no width has no position in the game, nor has anything hung from it (test.12/13: no missing icons);
-- every frame the row resolves through is counted when it has no width.
local zeroWidth = 0
local function Width(f)
  local w
  if widthOf[f] then w = widthOf[f]() else w = rawget(f, "w") or 0 end
  if w == 0 and f ~= area then zeroWidth = zeroWidth + 1 end
  return w
end
local function Right(f)
  local p = Points(f)
  local a = p.TOPRIGHT or p.BOTTOMRIGHT or p.RIGHT
  if a then return X(a[2], a[3]) + (a[4] or 0) end
  return X(p.TOPLEFT[2], p.TOPLEFT[3]) + (p.TOPLEFT[4] or 0) + Width(f)
end
local function Left(f)
  local p = Points(f)
  if p.TOPLEFT then return X(p.TOPLEFT[2], p.TOPLEFT[3]) + (p.TOPLEFT[4] or 0) end
  return Right(f) - Width(f)
end
X = function(region, point)
  if region == area then return point:find("LEFT") and -Width(area) or 0 end
  return point:find("LEFT") and Left(region) or Right(region)
end

-- What shows, right to left.
local icons = {}
local function Show()
  wipe(icons)
  if M.holder and rawget(M.sealShown, "alpha") > 0 and M.sealContainer then
    icons[#icons + 1] = { "seal", Right(M.holder) }
  end
  for _, s in ipairs(P.Reminders.DebugSlots()) do
    local key = s.reminder.key
    if rawget(s.shown, "alpha") > 0 then
      -- "While up" items (Divine Shield, Frenzied Regeneration): the game's row icon while up.
      if s.upContainer and up[key] then icons[#icons + 1] = { key, Right(s.upContainer) } end
      -- Missing items: the missing icon, or the countdown in its place.
      if s.container then
        if up[key] and s.open then icons[#icons + 1] = { key .. " (countdown)", Right(s.spot) }
        elseif not up[key] then icons[#icons + 1] = { key, Right(s.frame) } end
      end
    end
  end
  table.sort(icons, function(a, b) return a[2] > b[2] end)
  local out = {}
  for _, i in ipairs(icons) do out[#out + 1] = i[1] .. "@" .. i[2] end
  return table.concat(out, "  ")
end

-- Widths the game would give.
local function Setup()
  for _, s in ipairs(P.Reminders.DebugSlots()) do
    local key, margin = s.reminder.key, spacing / 2
    if s.container then widthOf[s.container] = function() return up[key] and size + 1 + 2 * margin or 1 end end
    if s.upContainer then widthOf[s.upContainer] = function() return up[key] and size + spacing + 1 or 1 end end
  end
end
Setup()

-- The missing-buff items (the "while up" ones are tested by name below).
local order = {}
for _, s in ipairs(P.Reminders.DebugSlots()) do if s.container then order[#order + 1] = s.reminder.key end end
print(CLASS, "row order after the class's own items:", table.concat(order, ", "))
print("slot = " .. (size + spacing) .. "; out of combat, nothing up:", Show())
for _, key in ipairs(order) do up[key] = true end
print("out of combat, every buff up:", Show())
INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
print("in combat, every buff up:", Show())
if CLASS == "PALADIN" then
  up.divineShield = true; print("Divine Shield up:", Show())
  up.blessing = nil; print("  and the blessing gone:", Show())
  up.divineShield = nil; print("Divine Shield over (the blessing slides right):", Show())
  up.aura = nil; print("no aura either:", Show())
  -- The blessing back, ending in 100 s (its warning is 180 s): its countdown's place is open (the end time as read
  -- out of combat; set directly here).
  local blessing
  for _, s in ipairs(P.Reminders.DebugSlots()) do if s.reminder.key == "blessing" then blessing = s end end
  up.blessing = true; blessing.expires = NOW + 100; P.Reminders.Update()
  print("blessing back, in its last 3 minutes (countdown in its place):", Show())
  up.aura = true; P.Reminders.Update(); print("aura back:", Show())
  up.aura = nil; P.Reminders.Update(); print("aura gone again (after the countdown):", Show())
  P.Reminders.Renewed(blessing); print("someone renews the blessing (its place closes):", Show())
  up.aura = true
  blessing.expires = NOW + 600; P.Reminders.ScheduleWindows(); P.Reminders.Update(); print("blessing with 10 minutes left (no place):", Show())
  ADVANCE(NOW + 421); print("7 minutes later, its last 3 minutes start (on its timer):", Show())
end
if CLASS == "PRIEST" then
  up.fortitude = nil; print("no Fortitude:", Show())
  up.innerFire = nil; print("no Fortitude, no Inner Fire:", Show())
  up.fortitude = true; print("Fortitude back (Inner Fire slides right):", Show())
end
INCOMBAT = false; fire("PLAYER_REGEN_ENABLED"); ADVANCE(NOW + 20)
for key in pairs(up) do up[key] = nil end
print("fight over, nothing up:", Show())
print("frames of no width the row hung from (must be 0):", zeroWidth)

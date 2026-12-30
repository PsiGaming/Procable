-- Icons of different sizes in the Situational row: laid out in both directions as the game would (row.lua's resolver,
-- with tops), for every combination of buffs up and missing, in and out of combat: each shown icon has its own size,
-- the gaps between them are the row's spacing, their middles line up with the area's, and the first one's right edge
-- is the area's. Then the preview while unlocked, the area's width, and back to normal. Any class.
local P = NS
local M, R = P:ClassModule(), P.Reminders
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local area = P.areas.situational
local base, spacing = P:Get("iconSize"), P:Get("rowSpacing")
local function rebuild() P:BuildClass(); ADVANCE(NOW + 1) end

local up, widthOf = {}, {}
local function Points(f) return rawget(f, "points") or {} end
local X, Y
local function Width(f) if widthOf[f] then return widthOf[f]() end return rawget(f, "w") or 0 end
local function Right(f)
  local p = Points(f)
  local a = p.TOPRIGHT or p.BOTTOMRIGHT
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
-- A frame's top, above the area's top (every anchor in the row is a top corner).
local function Top(f)
  if f == area then return 0 end
  local p = Points(f)
  local a = p.TOPRIGHT or p.TOPLEFT
  return Top(a[2]) + (a[5] or 0)
end

local function Setup()
  for _, s in ipairs(R.DebugSlots()) do
    local key = s.reminder.key
    if s.container then widthOf[s.container] = function() return up[key] and s.size + 1 + spacing or 1 end end
    if s.upContainer then widthOf[s.upContainer] = function() return up[key] and s.size + spacing + 1 or 1 end end
  end
end
local function Shown()
  local icons = {}
  if M.holder and M.sealContainer and rawget(M.sealShown, "alpha") > 0 then
    icons[#icons + 1] = { key = "seal", right = Right(M.holder), top = Top(M.holder), size = rawget(M.holder, "w") }
  end
  for _, s in ipairs(R.DebugSlots()) do
    if rawget(s.shown, "alpha") > 0 then
      local key, f = s.reminder.key, nil
      if s.upContainer and up[key] then f = s.upContainer
      elseif s.container and up[key] and s.open then f = s.spot
      elseif s.container and not up[key] then f = s.frame end
      if f then icons[#icons + 1] = { key = key, right = Right(f), top = Top(f), size = s.size } end
    end
  end
  table.sort(icons, function(a, b) return a.right > b.right end)
  return icons
end

local function Near(a, b) return math.abs(a - b) < 0.01 end
local checked = 0
local function Check(what)
  local edge = 0
  for _, i in ipairs(Shown()) do
    local where = what .. ", " .. i.key
    assert(Near(i.right, edge), where .. ": right edge " .. i.right .. ", expected " .. edge)
    assert(Near(i.top - i.size / 2, -base / 2), where .. ": middle " .. (i.top - i.size / 2))
    assert(i.size == R.IconSize(CLASS, R.Entry(i.key)), where .. ": size " .. i.size)
    edge = i.right - i.size - spacing
    checked = checked + 1
  end
end
-- Every combination of the built items' buffs being up.
local function CheckAll(what)
  Setup()
  local keys = {}
  for _, s in ipairs(R.DebugSlots()) do keys[#keys + 1] = s.reminder.key end
  for bits = 0, 2 ^ #keys - 1 do
    for n, key in ipairs(keys) do up[key] = math.floor(bits / 2 ^ (n - 1)) % 2 == 1 end
    Check(what .. " " .. bits)
  end
  -- Every rebuff countdown running (its buff up, in its last seconds: its place is open).
  for _, s in ipairs(R.DebugSlots()) do
    up[s.reminder.key] = s.warn > 0
    if s.warn > 0 then s.expires = GetTime() + 5 end
  end
  R.Update(); Check(what .. " countdowns")
  for _, s in ipairs(R.DebugSlots()) do s.expires = nil end
  R.Update()
end
local function Everywhere(what)
  CheckAll(what .. " out of combat")
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED"); CheckAll(what .. " in combat")
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED"); CheckAll(what .. " after combat"); ADVANCE(NOW + 60)
end

local function SetScales(scales)
  for n, key in ipairs(R.Order()) do
    P:Set(R.ItemPath(CLASS, R.Entry(key)) .. "scale", scales and scales[(n - 1) % #scales + 1] or nil)
  end
  rebuild()
end
local function AreaWidth()
  local width = -spacing
  for _, s in ipairs(R.DebugSlots()) do width = width + s.size + spacing end
  if M.sealContainer then width = width + rawget(M.holder, "w") + spacing end
  return math.max(width, 3 * base + 2 * spacing)
end

Everywhere("normal")
for _, scales in ipairs({ { 0.5, 2, 1 }, { 2, 0.5 }, { 1, 0.75, 1.35, 0.5 }, { 2 } }) do
  SetScales(scales)
  Everywhere("scales " .. table.concat(scales, "/"))
  assert(Near(rawget(area, "w"), AreaWidth()), "the area's width " .. rawget(area, "w") .. ", its icons " .. AreaWidth())
end
print("icons checked:", checked > 0 and "all where they should be" or "none")

-- One item in every "show" mode, at half size between others.
local modes = 0
for _, key in ipairs(R.Order()) do
  local entry = R.Entry(key)
  if not entry.own and not entry.choices then
    for _, mode in ipairs({ "up", "missing", "both" }) do
      P:Set(R.ItemPath(CLASS, entry) .. "show", mode)
      SetScales({ 0.5, 1.5 })
      Everywhere(key .. " " .. mode)
      modes = modes + 1
    end
    P:Set(R.ItemPath(CLASS, entry) .. "show", nil)
  end
end
print("items in each show mode:", modes)

P:SetUnlocked(true)
print("preview while unlocked: no errors"); P:SetUnlocked(false)
R.ResetAll(); ADVANCE(NOW + 1)
for _, s in ipairs(R.DebugSlots()) do assert(s.size == base, "reset: " .. s.reminder.key .. " " .. s.size) end
Everywhere("after a reset")
for _, key in ipairs(R.Order()) do P.Editor.OpenPanel(key); ADVANCE(NOW + 1) end
local errors = 0
for _, l in ipairs(OUT) do if l:find("error|r in") or l:find("disallowed") then errors = errors + 1; print("ERR", l) end end
print("errors", errors)
assert(errors == 0)

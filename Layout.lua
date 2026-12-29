-- Procable: the layout. One centre anchor, starting at dead centre and locked; every area is an offset from it.
-- Unlocked (/pro unlock or the options), the anchor and the areas show a coloured box and can
-- be dragged; with the grid on they snap to it. Positions can also be typed in or set with sliders in the options,
-- and every area has "reset position". Nothing moves in combat: unlocking waits, and a fight locks the layout.
--
-- Offsets are stored in screen units (UIParent's coordinates) from the anchor's centre to the area's centre. WoW
-- measures a frame's anchor offsets in its own scale, so they are divided by the area's scale when applied.

local _, P = ...

-- No Alerts area: its one use, Divine Shield, belongs in Situational.
local AREA_KEYS = { "target", "situational", "cc", "slows" }
P.AREA_KEYS = AREA_KEYS
P.AREA_LABELS = { target = "Target", situational = "Situational", cc = "Major CC", slows = "Minor CC" }
local MOVER_COLOR = { 1, 0.72, 0.2 }  -- Procable's accent
local ANCHOR_SIZE = 28

P.areas = {}

---------------------------------------------------------------------------
-- Anchor and areas
---------------------------------------------------------------------------

-- The Situational area holds every slot the class uses (reminders and their rebuff countdowns all belong in it;
-- a fixed three-slot box would leave a fourth slot outside it, at the middle of the screen). It's as wide as its slots (at least three) and grows LEFT from its right edge,
-- so the edge next to your character stays put. Its stored position is still the centre of the three-slot box.
-- Slots fill it right to left: the slot nearest your character is the class's most
-- important one (the Paladin's seal, always there; then Divine Shield; the Druid's Frenzied Regeneration), then
-- the reminders, leftwards.
P.situationalSlots = 3  -- set by the reminders' build (P.Reminders.Build)
local BASE_SLOTS = 3

local function Slots(key)
  if key == "target" then return 4 end
  if key == "situational" then return math.max(BASE_SLOTS, P.situationalSlots or BASE_SLOTS) end
  return BASE_SLOTS
end

function P:AreaSize(key)
  local size = self:Get("iconSize")
  local spacing = self:Get("rowSpacing")
  local n = Slots(key)
  return size * n + spacing * (n - 1), size
end

-- How much wider than its three-slot box the Situational area is (its own units): it grows left by this much.
local function Growth(key)
  if key ~= "situational" then return 0 end
  return (Slots(key) - BASE_SLOTS) * (P:Get("iconSize") + P:Get("rowSpacing"))
end

function P:ApplyLayout()
  local a = self:Get("anchor")
  self.anchor:ClearAllPoints()
  self.anchor:SetPoint("CENTER", UIParent, "CENTER", a.x, a.y)
  for _, key in ipairs(AREA_KEYS) do
    local area = self.areas[key]
    local scale = self:Get("areas." .. key .. ".scale")
    area:SetScale(scale)
    -- The Situational area's opacity is its items' default: each item has its own (Reminders.lua), so the area
    -- itself stays at full opacity and its countdowns at theirs (or at none while it's hidden, see below).
    if key == "situational" then
      area:SetAlpha(self:SituationalHidden() and 0 or 1)
    else
      area:SetAlpha(self:Get("areas." .. key .. ".alpha"))
    end
    area:SetSize(self:AreaSize(key))
    area:ClearAllPoints()
    area:SetPoint("CENTER", self.anchor, "CENTER", self:Get("areas." .. key .. ".x") / scale - Growth(key) / 2,
      self:Get("areas." .. key .. ".y") / scale)
  end
  if self.Reminders and self.Reminders.ApplyAlpha then self.Reminders.ApplyAlpha() end
end

-- The Situational area's slot count changed (out of combat, from the reminders' build).
function P:SetSituationalSlots(n)
  if n == self.situationalSlots then return end
  self.situationalSlots = n
  if self.anchor and not self.InCombat() then self:ApplyLayout() end
end

local function Snap(value)
  if not P:GetGlobal("grid.snap") then return math.floor(value + 0.5) end
  local size = P:GetGlobal("grid.size")
  return math.floor(value / size + 0.5) * size
end

-- A frame's centre in UIParent's coordinates.
local function ScreenCenter(frame)
  local x, y = frame:GetCenter()
  local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
  return x * ratio, y * ratio
end

local function NewMover(frame, label, onDragged)
  local mover = CreateFrame("Frame", nil, frame)
  mover:SetAllPoints()
  mover:SetFrameStrata("DIALOG")
  local bg = mover:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(MOVER_COLOR[1], MOVER_COLOR[2], MOVER_COLOR[3], 0.25)
  local text = mover:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  text:SetPoint("CENTER")
  text:SetText(label)
  mover:EnableMouse(true)
  mover:RegisterForDrag("LeftButton")
  mover:SetScript("OnDragStart", function()
    if P.InCombat() then return end
    frame:StartMoving()
  end)
  mover:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    onDragged()
  end)
  mover:Hide()
  return mover
end

function P:BuildLayout()
  if self.anchor then return end
  local anchor = CreateFrame("Frame", "ProcableAnchor", UIParent)
  anchor:SetSize(ANCHOR_SIZE, ANCHOR_SIZE)
  anchor:SetMovable(true)
  anchor:SetClampedToScreen(true)
  self.anchor = anchor
  anchor.mover = NewMover(anchor, "+", function()
    local x, y = ScreenCenter(anchor)
    local cx, cy = ScreenCenter(UIParent)
    P:Set("anchor.x", Snap(x - cx))
    P:Set("anchor.y", Snap(y - cy))
    P:ApplyLayout()
    if P.SyncOptions then P:SyncOptions() end
  end)
  for _, key in ipairs(AREA_KEYS) do
    local area = CreateFrame("Frame", "ProcableArea_" .. key, UIParent)
    area:SetMovable(true)
    area:SetClampedToScreen(true)
    area.key = key
    area.mover = NewMover(area, P.AREA_LABELS[key], function()
      local x, y = ScreenCenter(area)
      local ax, ay = ScreenCenter(anchor)
      -- Back to the three-slot box's centre (see Growth), in screen units.
      x = x + Growth(key) / 2 * area:GetEffectiveScale() / UIParent:GetEffectiveScale()
      P:Set("areas." .. key .. ".x", Snap(x - ax))
      P:Set("areas." .. key .. ".y", Snap(y - ay))
      P:ApplyLayout()
      if P.SyncOptions then P:SyncOptions() end
    end)
    self.areas[key] = area
  end
  self:ApplyLayout()
  if not self:GetGlobal("locked") then self:SetUnlocked(true) end
end

function P:SetAreaPosition(key, x, y)
  if x then self:Set("areas." .. key .. ".x", x) end
  if y then self:Set("areas." .. key .. ".y", y) end
  self:OutOfCombat("layout", function() P:ApplyLayout() end)
end

function P:ResetAreaPosition(key)
  self:Reset("areas." .. key .. ".x")
  self:Reset("areas." .. key .. ".y")
  self:OutOfCombat("layout", function() P:ApplyLayout() end)
end

function P:ResetAnchor()
  self:Reset("anchor")
  self:OutOfCombat("layout", function() P:ApplyLayout() end)
end

function P:ResetPositions()
  self:Reset("anchor")
  for _, key in ipairs(AREA_KEYS) do self:ResetAreaPosition(key) end
  self:Print("positions reset to the defaults.")
end

---------------------------------------------------------------------------
-- Unlocking and the grid
---------------------------------------------------------------------------

local grid

local function BuildGrid()
  if not grid then
    grid = CreateFrame("Frame", nil, UIParent)
    grid:SetAllPoints()
    grid:SetFrameStrata("BACKGROUND")
    grid.lines = {}
  end
  for _, line in ipairs(grid.lines) do line:Hide() end
  local size = P:GetGlobal("grid.size")
  local w, h = UIParent:GetSize()
  -- Each line is one screen pixel thick, placed by both its edges on whole pixels counted from the screen's left or
  -- bottom edge. A line placed by its centre on a whole pixel has its edges on half pixels, and the game's snapping
  -- to the pixel grid then draws it 0 or 2 pixels thick depending on rounding: on a screen where a UI unit isn't a
  -- whole number of pixels (1798 x 1012) many lines vanished.
  local physicalWidth, physicalHeight = GetPhysicalScreenSize()
  local px = h / physicalHeight  -- one screen pixel in UI units (the grid covers the whole screen)
  local centreX, centreY = math.floor(physicalWidth / 2), math.floor(physicalHeight / 2)
  local used = 0
  local function Line(vertical, offset, center)
    used = used + 1
    local line = grid.lines[used]
    if not line then
      line = grid:CreateTexture(nil, "BACKGROUND")
      grid.lines[used] = line
    end
    line:ClearAllPoints()
    if center then line:SetColorTexture(1, 0.72, 0.2, 0.6) else line:SetColorTexture(1, 1, 1, 0.12) end
    if vertical then
      local x = (centreX + math.floor(offset / px + 0.5)) * px
      line:SetPoint("TOPLEFT", grid, "TOPLEFT", x, 0)
      line:SetPoint("BOTTOMRIGHT", grid, "BOTTOMLEFT", x + px, 0)
    else
      local y = (centreY + math.floor(offset / px + 0.5)) * px
      line:SetPoint("BOTTOMLEFT", grid, "BOTTOMLEFT", 0, y)
      line:SetPoint("TOPRIGHT", grid, "BOTTOMRIGHT", 0, y + px)
    end
    line:Show()
  end
  Line(true, 0, true)
  Line(false, 0, true)
  for i = 1, math.floor((w / 2) / size) do
    Line(true, i * size)
    Line(true, -i * size)
  end
  for i = 1, math.floor((h / 2) / size) do
    Line(false, i * size)
    Line(false, -i * size)
  end
end

function P:RefreshGrid()
  local show = self.unlocked and self:GetGlobal("grid.show")
  if show then
    BuildGrid()
    grid:Show()
  elseif grid then
    grid:Hide()
  end
end

function P:SetUnlocked(on)
  if on and self.bypassedBy then
    self:Print("nothing to move: Procable is off on this character while " .. self.bypassedBy .. " is active.")
    return
  end
  if on and P.InCombat() then
    self:Print("can't unlock in combat.")
    return
  end
  self.unlocked = on and true or false
  self:SetGlobal("locked", not self.unlocked)
  self.anchor.mover:SetShown(self.unlocked)
  for _, key in ipairs(AREA_KEYS) do self.areas[key].mover:SetShown(self.unlocked) end
  self:RefreshGrid()
  -- Edit mode: the Situational row shows previews of its items instead (Reminders.lua).
  if self.Reminders then self.Reminders.Update() end
  local module = self.ClassModule and self:ClassModule()
  if module and module.UpdateOverlap then module:UpdateOverlap() end
  if self.SyncOptions then self:SyncOptions() end
end

-- The grid's pixels depend on the UI scale and the resolution: redraw it when either changes.
P:On("UI_SCALE_CHANGED", function() P:RefreshGrid() end)
P:On("DISPLAY_SIZE_CHANGED", function() P:RefreshGrid() end)

P:On("PLAYER_REGEN_DISABLED", function()
  if P.unlocked then
    P:SetUnlocked(false)
    P:Print("layout locked for the fight.")
  end
end)

-- On a flight path and while dead (or a ghost) the Situational area hides: nothing in it can be acted on then (buffs,
-- seals). Each state is read on the events around its start and end, once more a second later in case the flag
-- follows the event, and on entering the world. The area hides by its opacity, not Hide(): you die and get
-- resurrected in fights, and the area holds the game's aura displays.
-- Flights: the game takes control of your character and gives it back. Boats and zeppelins can't be told apart from
-- standing on the ground (the game has no function for them).
-- Death: PLAYER_ALIVE comes when you're resurrected and when you release your spirit (still a ghost then),
-- PLAYER_UNGHOST when a ghost is back alive. Feign Death fires none of these, so it's never read as dead.
local hiddenBy = {}  -- debug kind ("taxi", "dead") -> true while it hides the area

function P:SituationalHidden()
  return next(hiddenBy) ~= nil
end

local function HideWhile(kind, unitFunction, events)
  local function Check()
    local ok, on = pcall(unitFunction, "player")
    if not ok or P.IsSecret(on) then return end
    on = on == true
    if on == (hiddenBy[kind] == true) then return end
    hiddenBy[kind] = on or nil
    local area = P.areas.situational
    if area then area:SetAlpha(P:SituationalHidden() and 0 or 1) end
    P:Debug(kind, { on = on })
  end
  local function CheckSoon()
    Check()
    C_Timer.After(1, Check)
  end
  for _, event in ipairs(events) do P:On(event, CheckSoon) end
end
HideWhile("taxi", UnitOnTaxi, { "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_ENTERING_WORLD" })
HideWhile("dead", UnitIsDeadOrGhost, { "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_ENTERING_WORLD" })

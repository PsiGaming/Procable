-- Procable: the minimap button. Left-click opens the options; drag it around the minimap's edge. It can be
-- switched off in the options (General > Minimap button). Procable's own small button, no library.

local _, P = ...

local RADIUS = 104
local ICON = "Interface\\Icons\\Spell_Holy_SealOfMight"

local button

local function Place()
  local angle = math.rad(P:GetGlobal("minimap.angle"))
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * RADIUS, math.sin(angle) * RADIUS)
end

local function DragUpdate()
  local mx, my = Minimap:GetCenter()
  local cx, cy = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale()
  P:SetGlobal("minimap.angle", math.deg(math.atan2(cy / scale - my, cx / scale - mx)))
  Place()
end

function P:CreateMinimapButton()
  if button or not Minimap then return end
  button = CreateFrame("Button", "ProcableMinimapButton", Minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = button:CreateTexture(nil, "BACKGROUND")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 7, -5)
  icon:SetTexture(ICON)
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  button:SetScript("OnClick", function() P:ToggleOptions() end)
  button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", DragUpdate) end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Procable", 1, 0.72, 0.2)
    GameTooltip:AddLine("Click: options. Drag: move this button.", 1, 1, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Place()
  self:UpdateMinimapButton()
end

function P:UpdateMinimapButton()
  if button then button:SetShown(not self:GetGlobal("minimap.hide")) end
end

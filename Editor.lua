-- Procable: the Situational editor, on the class page: the Situational area's items as a bar of small icons in
-- the row's order (the rightmost is the highest priority, nearest your character, as in the real row). Drag an
-- icon left or right to move it; right-click it for its settings (Procable's own panel); "+" adds an item from the
-- class's list (Procable's own list). Special items (logic beyond "this buff": the seal, a learned choice, Inner
-- Fire's dungeon rules) have a gold underline, and their panel says where their other settings are. "Reset this bar
-- to its defaults" asks first in a dialog.
-- No Blizzard menus here: Procable's own frames only (Blizzard's menu system is the suspect for the raid-marker
-- popup, so the editor doesn't add to it).

local _, P = ...

local E = {}
P.Editor = E

local ICON, GAP = 20, 4
local BAR_HEIGHT = 30
local PANEL_WIDTH = 460
local GOLD = { 0.85, 0.65, 0.13 }  -- special items' underline and text: gold rather than yellow
local COLOR_BG = { 0.05, 0.05, 0.05, 0.96 }
local COLOR_EDGE = { 1, 0.72, 0.2, 0.6 }

local bars = {}       -- every bar made (the options window and Blizzard's Options each have one)
local panel, addList  -- the shared settings panel and Add list
local confirm         -- the reset's confirmation dialog
local panelContent, panelKey  -- the panel's current contents and the item they're for
local panelRefresh = {}

local function R() return P.Reminders end

---------------------------------------------------------------------------
-- Popups (Procable's own frames)
---------------------------------------------------------------------------

local function NewPopup(name, width)
  local f = CreateFrame("Frame", name, UIParent)
  f:SetSize(width, 100)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(COLOR_BG[1], COLOR_BG[2], COLOR_BG[3], COLOR_BG[4])
  local edge = f:CreateTexture(nil, "BORDER")
  edge:SetPoint("TOPLEFT", -1, 1)
  edge:SetPoint("BOTTOMRIGHT", 1, -1)
  edge:SetColorTexture(COLOR_EDGE[1], COLOR_EDGE[2], COLOR_EDGE[3], COLOR_EDGE[4])
  edge:SetDrawLayer("BACKGROUND", -1)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.title:SetPoint("TOPLEFT", 12, -10)
  f.title:SetPoint("RIGHT", f, "RIGHT", -32, 0)
  f.title:SetJustifyH("LEFT")
  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)
  f:Hide()
  return f
end

-- Puts a popup next to the bar icon it belongs to.
local function PlaceBy(f, anchor)
  f:ClearAllPoints()
  if anchor then
    f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
  else
    f:SetPoint("CENTER", UIParent, "CENTER")
  end
end

function E.ClosePopups()
  if panel then panel:Hide() end
  if addList then addList:Hide() end
  if confirm then confirm:Hide() end
end

---------------------------------------------------------------------------
-- An item's settings panel
---------------------------------------------------------------------------

-- A setting that follows the Situational area ("default") or has its own number: a "Default" checkbox and a
-- slider. get(): a number or "default"; set(value): a number or "default".
local function DefaultPair(L, label, minValue, maxValue, step, get, set, areaValue)
  L:Check(label .. ": Default", "Ticked: follows the Situational area's setting (Layout page). Unticked, or the "
    .. "slider moved: this item's own.",
    function() return type(get()) ~= "number" end,
    function(on) set(on and "default" or areaValue()) end)
  L:Slider(label, minValue, maxValue, step, function()
    local value = get()
    if type(value) ~= "number" then value = areaValue() end
    return value
  end, function(v) set(v) end)
end

local WHEN_CHOICES = {
  { key = "combat", label = "In combat only" },
  { key = "delay", label = "In combat, then a delay" },
  { key = "outside", label = "Outside rest areas" },
  { key = "out", label = "Out of combat only" },
  { key = "field", label = "Out of combat, not in rest areas" },
  { key = "always", label = "Always" },
}
local WHEN_LABEL = {}
for _, c in ipairs(WHEN_CHOICES) do WHEN_LABEL[c.key] = c.label end

local SHOW_CHOICES = {
  { key = "up", label = "While it's up" },
  { key = "missing", label = "When it's missing" },
  { key = "both", label = "Both (while up, and when missing)" },
}

local Rebuild  -- the panel's contents again (a setting that changes which controls apply)

local function BuildPanel(key)
  local entry = R().Entry(key)
  if not entry then return end
  local class = R().Class()
  local path = R().ItemPath(class, entry)
  if panelContent then panelContent:Hide() end
  local content = CreateFrame("Frame", nil, panel)
  content:SetPoint("TOPLEFT", 0, -30)
  content:SetSize(PANEL_WIDTH, 10)
  panelContent = content
  wipe(panelRefresh)
  local L = P.NewOptionsLayout(content, panelRefresh, 12, -4, PANEL_WIDTH - 24)
  local label = R().Label(entry)
  panel.title:SetText("|T" .. tostring(R().Icon(entry)) .. ":16|t  " .. label
    .. (entry.special and ("  |cffffd100(special)|r") or ""))
  local after = function() P:BuildClass(); C_Timer.After(0, Rebuild) end

  if entry.settingsHint then L:Text(entry.settingsHint, "GameFontDisableSmall") end
  L:Check("On", "Off keeps it in the list without showing it.",
    function() return R().Enabled(class, entry) end,
    function(on) R().SetEnabled(class, entry, on); after() end)

  local mode = R().ShowMode(class, entry)
  if not entry.own and not entry.choices then
    L:Heading("Shows")
    for _, choice in ipairs(SHOW_CHOICES) do
      L:Check(choice.label, nil, function() return R().ShowMode(class, entry) == choice.key end,
        function() P:Set(path .. "show", choice.key); after() end)
    end
  end
  if not entry.own and mode == "missing" then
    L:Slider("Rebuff warning (seconds)", 0, 600, 15, function() return R().Warn(class, entry) end,
      function(v) P:Set(path .. "warn", v); P:BuildClass() end)
    L:Text("Its icon with a countdown from this many seconds before the buff ends (0 = off).", "GameFontDisableSmall")
  end

  if not entry.own and not entry.when then
    L:Heading("When it shows")
    local function Current()
      local value = P:Get(path .. "when")
      if value == nil then value = entry.defaultWhen or "default" end
      return value
    end
    L:Check("Default (the Situational area's: " .. (WHEN_LABEL[R().AreaWhen()] or R().AreaWhen()) .. ")", nil,
      function() return Current() == "default" end,
      function() P:Set(path .. "when", "default"); R().Update(); P:SyncOptions() end)
    for _, choice in ipairs(WHEN_CHOICES) do
      L:Check(choice.label, nil, function() return Current() == choice.key end,
        function() P:Set(path .. "when", choice.key); R().Update(); P:SyncOptions() end)
    end
    DefaultPair(L, "Delay after combat (seconds)", 5, 300, 5, function()
      local value = P:Get(path .. "delay")
      if value == nil then value = entry.defaultDelay or "default" end
      return value
    end, function(v) P:Set(path .. "delay", v); R().Update(); P:SyncOptions() end, R().AreaDelay)
    L:Text("The delay applies to \"In combat, then a delay\": it stays this long after a fight.",
      "GameFontDisableSmall")
    if entry.instanceOnly then
      L:Check("Only in dungeons and raids", "Ticked: never shows outside a dungeon or raid. Unticked: everywhere the "
        .. "choice above allows.", function() return R().InstanceOnly(class, entry) end,
        function(on) P:Set(path .. "instanceOnly", on); R().Update(); P:SyncOptions() end)
    end
  end

  local forms = R().Forms(class)
  if not entry.own and #forms > 0 then
    L:Heading("Forms")
    L:Text("Shows only in the ticked forms (in Travel or Aquatic Form: as in the form you came from).",
      "GameFontDisableSmall")
    for _, form in ipairs(forms) do
      L:Check(form.label, nil, function() return R().FormOn(class, entry, form.key) end,
        function(on) P:Set(path .. "forms." .. form.key, on); R().Update(); P:SyncOptions() end)
    end
  end

  L:Heading("Size")
  L:Slider("Size (1 = normal)", 0.5, 2, 0.05, function() return R().Scale(class, entry) end,
    function(v) P:Set(path .. "scale", v); P:BuildClass() end)
  L:Text("Its icon's own size, on top of the Situational area's scale (Layout page). The row closes up around it.",
    "GameFontDisableSmall")

  if not entry.own then
    L:Heading("Opacity")
    if mode == "up" or mode == "both" then
      DefaultPair(L, "While up", 0.1, 1, 0.05, function() return P:Get(path .. "alphaUp") or "default" end,
        function(v) P:Set(path .. "alphaUp", v); P:BuildClass(); R().UpdatePreview(); P:SyncOptions() end,
        R().AreaAlpha)
    end
    if mode == "missing" or mode == "both" then
      DefaultPair(L, "When missing", 0.1, 1, 0.05, function() return P:Get(path .. "alphaMissing") or "default" end,
        function(v) P:Set(path .. "alphaMissing", v); R().ApplyAlpha(); P:SyncOptions() end, R().AreaAlpha)
    end
    if mode == "missing" then
      L:Text("Its rebuff countdown is always at full opacity.", "GameFontDisableSmall")
    end
  end

  L:Gap(6)
  L:Button("Remove from the list", "It can be added again with \"+\".", function()
    R().Remove(key)
    E.ClosePopups()
  end, 180)
  L:EndRow()
  for _, fn in ipairs(panelRefresh) do P:Call("editor panel", fn) end
  panel:SetHeight(30 - L.y + 16)
  content:SetHeight(-L.y + 8)
  panelKey = key
end

Rebuild = function()
  if panel and panel:IsShown() and panelKey then BuildPanel(panelKey) end
end

function E.OpenPanel(key, anchor)
  if addList then addList:Hide() end
  if not panel then panel = NewPopup("ProcableItemPanel", PANEL_WIDTH) end
  PlaceBy(panel, anchor)
  panel:Show()
  BuildPanel(key)
end

-- Right-clicking the icon whose panel is open closes it; any other icon opens its own.
function E.TogglePanel(key, anchor)
  if panel and panel:IsShown() and panelKey == key then
    panel:Hide()
  else
    E.OpenPanel(key, anchor)
  end
end

function E.PanelOpenFor()
  return panel and panel:IsShown() and panelKey or nil
end

---------------------------------------------------------------------------
-- The Add list
---------------------------------------------------------------------------

-- What can be added: the class's items not in the list yet that your character knows, in the class's order, and
-- buffs another player can put on you (Innervate, Power Infusion), known or not.
function E.Addable()
  local inList = {}
  for _, key in ipairs(R().Order()) do inList[key] = true end
  local out = {}
  for _, entry in ipairs(R().Catalogue()) do
    if not inList[entry.key] and (entry.upAnyone or R().Knows(entry)) then out[#out + 1] = entry end
  end
  return out
end

function E.OpenAdd(anchor)
  if panel then panel:Hide() end
  if not addList then
    addList = NewPopup("ProcableAddList", 300)
    addList.title:SetText("Add to the Situational area")
    addList.rows = {}
    addList.empty = addList:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    addList.empty:SetPoint("TOPLEFT", 12, -36)
    addList.empty:SetWidth(276)
    addList.empty:SetJustifyH("LEFT")
  end
  for _, row in ipairs(addList.rows) do row:Hide() end
  local items = E.Addable()
  for i, entry in ipairs(items) do
    local row = addList.rows[i]
    if not row then
      row = CreateFrame("Button", nil, addList)
      row:SetSize(276, 22)
      row.icon = row:CreateTexture(nil, "ARTWORK")
      row.icon:SetSize(18, 18)
      row.icon:SetPoint("LEFT", 0, 0)
      row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
      local hl = row:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetColorTexture(1, 1, 1, 0.08)
      addList.rows[i] = row
    end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 12, -34 - (i - 1) * 24)
    row.icon:SetTexture(R().Icon(entry))
    local look = R().ShowMode(R().Class(), entry) == "missing" and "when missing" or "while up"
    row.text:SetText(R().Label(entry) .. (entry.special and "  |cffffd100(special)|r" or "")
      .. "  |cff808080" .. look .. "|r")
    row:SetScript("OnClick", function()
      R().Add(entry.key)
      addList:Hide()
      E.Sync()
    end)
    row:Show()
  end
  addList.empty:SetText(#items == 0 and "Everything your character knows is already in the list." or "")
  addList:SetHeight(44 + math.max(1, #items) * 24)
  PlaceBy(addList, anchor)
  addList:Show()
end

-- "+" again closes the list.
function E.ToggleAdd(anchor)
  if addList and addList:IsShown() then addList:Hide() else E.OpenAdd(anchor) end
end

---------------------------------------------------------------------------
-- The bar
---------------------------------------------------------------------------

local function Tooltip(button)
  local entry = R().Entry(button.key)
  if not entry then return end
  GameTooltip:SetOwner(button, "ANCHOR_TOP")
  GameTooltip:AddLine(R().Label(entry), 1, 1, 1)
  if entry.special then GameTooltip:AddLine("Special: " .. (entry.settingsHint or "more settings on this page."),
    GOLD[1], GOLD[2], GOLD[3], true) end
  if not R().Enabled(R().Class(), entry) then GameTooltip:AddLine("Off", 0.6, 0.6, 0.6) end
  GameTooltip:AddLine("Right-click: its settings. Drag: move it.", 0.7, 0.7, 0.7)
  GameTooltip:Show()
end

-- The list position under the cursor (1 = the rightmost icon).
local function DropIndex(bar)
  local x = GetCursorPosition() / bar:GetEffectiveScale()
  return math.floor((bar:GetRight() - x) / (ICON + GAP)) + 1
end

local function RefreshBar(bar)
  local order = R().Order()
  local class = R().Class()
  for _, b in ipairs(bar.buttons) do b:Hide() end
  for i, key in ipairs(order) do
    local entry = R().Entry(key)
    local b = bar.buttons[i]
    if not b then
      b = CreateFrame("Button", nil, bar)
      b:SetSize(ICON, ICON)
      -- A special item: a gold line under its icon.
      b.glow = b:CreateTexture(nil, "OVERLAY")
      b.glow:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1)
      b.glow:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -1)
      b.glow:SetHeight(2)
      b.glow:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
      b.icon = b:CreateTexture(nil, "ARTWORK")
      b.icon:SetAllPoints()
      b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      b:RegisterForDrag("LeftButton")
      b:SetScript("OnClick", function(self, mouseButton)
        if mouseButton == "RightButton" then E.TogglePanel(self.key, self) end
      end)
      b:SetScript("OnEnter", Tooltip)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
      b:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetFrameLevel(bar:GetFrameLevel() + 10)
        self:SetScript("OnUpdate", function(me)
          local x = GetCursorPosition() / bar:GetEffectiveScale()
          me:ClearAllPoints()
          me:SetPoint("CENTER", bar, "LEFT", x - bar:GetLeft(), 0)
        end)
      end)
      b:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:SetFrameLevel(bar:GetFrameLevel() + 1)
        R().Move(self.key, DropIndex(bar))
        E.Sync()
      end)
      bar.buttons[i] = b
    end
    b.key = key
    b:ClearAllPoints()
    b:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -(i - 1) * (ICON + GAP), -4)
    b.icon:SetTexture(R().Icon(entry))
    local on = R().Enabled(class, entry)
    b.icon:SetDesaturated(not on)
    b.icon:SetAlpha(on and 1 or 0.4)
    b.glow:SetShown(entry.special and true or false)
    b:Show()
  end
end

-- The class page's part: the bar, its hint and "reset". Called from the class module's OptionsPage.
function E.Options(L)
  L:Heading("Situational")
  L:Text("Your Situational area's items in priority order: the rightmost is nearest your character. Drag an icon "
    .. "left or right to move it, right-click it for its settings (again to close), \"+\" adds one. A gold line "
    .. "under an icon marks a special item (it has more settings on this page). Its opacity, when it shows and its "
    .. "delay follow the area's (Layout page) unless an item has its own.", "GameFontDisableSmall")
  L:Custom(BAR_HEIGHT, function(frame, x, y, width)
    local bar = CreateFrame("Frame", nil, frame)
    bar:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
    bar:SetSize(width, BAR_HEIGHT)
    bar.buttons = {}
    local add = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    add:SetSize(26, 22)
    add:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, -3)
    add:SetText("+")
    add:SetScript("OnClick", function(self) E.ToggleAdd(self) end)
    bar:SetScript("OnHide", E.ClosePopups)
    bars[#bars + 1] = bar
    return function() RefreshBar(bar) end
  end)
  L:Button("Reset this bar to its defaults", "Your class's own list in its order, and every item's settings back "
    .. "to their defaults (on / off, show, rebuff warning, when, forms, opacity; Inner Fire's and the aura's rules "
    .. "too). Asks first.", function() E.ConfirmReset() end, 240)
end

-- A full reset asks first, in a dialog of Procable's own: Reset or Cancel.
function E.ConfirmReset()
  E.ClosePopups()
  if not confirm then
    confirm = NewPopup("ProcableResetConfirm", 380)
    confirm.title:SetText("Reset the Situational area to its defaults?")
    confirm.text = confirm:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    confirm.text:SetPoint("TOPLEFT", 12, -36)
    confirm.text:SetPoint("RIGHT", confirm, "RIGHT", -12, 0)
    confirm.text:SetJustifyH("LEFT")
    local yes = CreateFrame("Button", nil, confirm, "UIPanelButtonTemplate")
    yes:SetSize(120, 22)
    yes:SetPoint("BOTTOMRIGHT", confirm, "BOTTOM", -6, 12)
    yes:SetText("Reset")
    yes:SetScript("OnClick", function()
      confirm:Hide()
      R().ResetAll()
      E.Sync()
    end)
    local no = CreateFrame("Button", nil, confirm, "UIPanelButtonTemplate")
    no:SetSize(120, 22)
    no:SetPoint("BOTTOMLEFT", confirm, "BOTTOM", 6, 12)
    no:SetText("Cancel")
    no:SetScript("OnClick", function() confirm:Hide() end)
    confirm.yes, confirm.no = yes, no
  end
  confirm.text:SetText("Your " .. (UnitClass("player") or "class") .. "'s Situational items go back to the default "
    .. "list and order, and every custom setting you made for them is lost: on / off, show, rebuff warning, when, "
    .. "forms, opacity. This can't be undone.")
  confirm:SetHeight(36 + confirm.text:GetStringHeight() + 50)
  PlaceBy(confirm)
  confirm:Show()
end

-- After any change: every bar, and the open panel's controls.
function E.Sync()
  if not R() or not R().Class() then return end
  for _, bar in ipairs(bars) do RefreshBar(bar) end
  if panel and panel:IsShown() then
    for _, fn in ipairs(panelRefresh) do P:Call("editor panel", fn) end
  end
end

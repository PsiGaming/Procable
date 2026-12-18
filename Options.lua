-- Procable: options, in the shared options design of these addons:
--   * A floating window (/pro, /pro settings, /pro options, the minimap button) in a look inspired by Leatrix Plus:
--     a flat dark panel, categories on the left, the selected category's page on the right, a footer with the
--     version and a Reload button. Standard Blizzard controls; sliders are Blizzard's with − and + buttons, and the
--     mouse wheel only works on them when "Mouse wheel on sliders" is on (off by default).
--   * The same pages in Blizzard's Options > AddOns > Procable: General is Procable's own entry, the others are its
--     subcategories in Blizzard's list on the left.
-- Every page is built once per place by the same function and re-reads the settings when shown and after any
-- change (P:SyncOptions), so the two places never disagree.

local _, P = ...

local WIDTH, HEIGHT = 680, 520  -- the window's default (and smallest) width, default height
local MIN_HEIGHT, MAX_WIDTH, MAX_HEIGHT = 300, 1400, 1100
local NAV_WIDTH = 150
local HEADER, FOOTER, PAD = 46, 38, 16
local PAGE_WIDTH = WIDTH - NAV_WIDTH - 2 * PAD
local COLOR_BG = { 0.05, 0.05, 0.05, 0.92 }
local COLOR_NAV = { 0.09, 0.09, 0.09, 0.95 }
local COLOR_LINE = { 1, 1, 1, 0.08 }
local COLOR_ACCENT = { 1, 0.72, 0.2 }
local CHECK_SIZE, CHECK_STEP = 24, 20
local LABEL_WIDTH, SLIDER_WIDTH, SLIDER_STEP = 150, 200, 30  -- slider lines: label | slider | number box
local NUDGE = 100  -- the most a position slider moves in one push, either way

local pages = {}
local instances = {}
local window

---------------------------------------------------------------------------
-- Controls
---------------------------------------------------------------------------

local function Tooltip(frame, title, text)
  if not text then return end
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title, 1, 1, 1)
    GameTooltip:AddLine(text, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Round(value, step)
  return math.floor(value / step + 0.5) * step
end

local function NewLayout(frame, refresh, x, y, width)
  local L = { frame = frame, x = x, y = y, width = width }

  function L:Gap(height) self:EndRow(); self.y = self.y - height end

  function L:Heading(text)
    self:EndRow()
    self.y = self.y - 6
    -- Leatrix Plus' headings: GameFontNormal in its own gold, normal case.
    local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", self.x, self.y)
    fs:SetText(text)
    local line = frame:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(unpack(COLOR_LINE))
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -4)
    line:SetSize(self.width, 1)
    self.y = self.y - 24
  end

  function L:Text(text, font, getText)
    self:EndRow()
    local fs = frame:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", self.x, self.y)
    fs:SetWidth(self.width)
    fs:SetJustifyH("LEFT")
    fs:SetText(text or "")
    if getText then
      refresh[#refresh + 1] = function() fs:SetText(getText()) end
      fs:SetText(getText())
    end
    self.y = self.y - fs:GetStringHeight() - 8
    return fs
  end

  -- A checkbox the size Leatrix Plus uses (24, label 20 from the box's left edge, rows 20 apart; Blizzard's
  -- default for this template is 32). The label is part of the clickable area. `column`: put it on the previous
  -- checkbox's line, that far to the right (e.g. "From others" beside each spell); with `newRow`, on a new line of
  -- its own at that column (a second column longer than the first).
  function L:Check(label, tooltip, get, set, column, newRow)
    self:EndRow()
    local box = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    box:SetSize(CHECK_SIZE, CHECK_SIZE)
    if column then
      if newRow then
        self.checkY = self.y + 2
        self.y = self.y - CHECK_STEP
      end
      box:SetPoint("TOPLEFT", self.x + column, self.checkY)
    else
      self.checkY = self.y + 2
      box:SetPoint("TOPLEFT", self.x - 2, self.checkY)
      self.y = self.y - CHECK_STEP
    end
    box.Text:ClearAllPoints()
    box.Text:SetPoint("LEFT", box, "LEFT", 20, 0)
    box.Text:SetFontObject("GameFontHighlight")
    box.Text:SetText(label)
    local width = box.Text:GetStringWidth()
    -- The label runs from 20 to 20 + width; the box is 24 wide, so reach `width` past it (4 to spare).
    if type(width) == "number" then box:SetHitRectInsets(0, -width, 0, 0) end
    box:SetScript("OnClick", function(b) set(b:GetChecked() and true or false); P:SyncOptions() end)
    Tooltip(box, label, tooltip)
    refresh[#refresh + 1] = function() box:SetChecked(get() and true or false) end
    return box
  end

  -- Column headers over a list of checkboxes: `left` over the first column, `right` at `column` (its tooltip
  -- explains the whole column, so the boxes below need no label of their own).
  function L:ColumnHeads(left, right, rightTooltip, column)
    self:EndRow()
    local a = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    a:SetPoint("TOPLEFT", self.x, self.y)
    a:SetText(left)
    local head = CreateFrame("Frame", nil, frame)
    head:SetPoint("TOPLEFT", self.x + column, self.y + 2)
    local b = head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b:SetPoint("TOPLEFT", 0, -2)
    b:SetText(right .. " |cff888888(?)|r")
    local width = b:GetStringWidth()
    head:SetSize((type(width) == "number" and width or 100) + 4, 16)
    head:EnableMouse(true)
    Tooltip(head, right, rightTooltip)
    self.y = self.y - 18
  end

  -- One line for a slider (compact, by request): its label on the left, Blizzard's slider with − and + buttons
  -- (MinimalSliderWithSteppersTemplate) at the same place as the dropdowns, and a number box (type a value,
  -- Enter). A label too long for its column wraps downwards and the next line moves down with it (it never runs
  -- into the line above). Returns the slider and the box.
  -- Holding a slider's − / + repeats it: after half a second, 8 steps a second until it's let go. Blizzard's
  -- steppers only react to clicks (MinimalSlider.lua). afterStep (optional) runs after each repeated step. The
  -- release after a repeat isn't counted as one more click.
  local REPEAT_DELAY, REPEAT_EVERY = 0.5, 0.125
  local function RepeatSteppers(holder, afterStep)
    for _, button in ipairs({ holder.Back, holder.Forward }) do
      local delay, ticker, repeated
      local function Stop()
        if delay then delay:Cancel(); delay = nil end
        if ticker then ticker:Cancel(); ticker = nil end
      end
      button:HookScript("OnMouseDown", function(b, mouseButton)
        if mouseButton ~= "LeftButton" then return end
        Stop()
        repeated = false
        delay = C_Timer.NewTimer(REPEAT_DELAY, function()
          delay = nil
          ticker = C_Timer.NewTicker(REPEAT_EVERY, function()
            if not b:IsEnabled() then Stop(); return end  -- the end of the range
            repeated = true
            b:Click()
            if afterStep then afterStep() end
          end)
        end)
      end)
      button:HookScript("OnMouseUp", function(b)
        Stop()
        if repeated then
          -- Swallow the click that follows the release (the steppers' state is set again right after).
          b:Disable()
          C_Timer.After(0, function() holder:UpdateStepperStates() end)
        end
      end)
      button:HookScript("OnHide", Stop)
    end
  end

  local function SliderLine(self, label)
    self:EndRow()
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOPLEFT", self.x, self.y - 4)
    title:SetWidth(LABEL_WIDTH - 6)
    title:SetJustifyH("LEFT")
    title:SetText(label)
    local height = title:GetStringHeight()
    local extra = type(height) == "number" and math.max(0, height + 10 - SLIDER_STEP) or 0
    local holder = CreateFrame("Frame", nil, frame, "MinimalSliderWithSteppersTemplate")
    holder:SetSize(SLIDER_WIDTH, 20)
    holder:SetPoint("TOPLEFT", self.x + LABEL_WIDTH, self.y)
    local box = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    box:SetSize(56, 20)
    box:SetPoint("LEFT", holder, "RIGHT", 14, 0)
    box:SetAutoFocus(false)
    box:SetJustifyH("CENTER")
    self.y = self.y - SLIDER_STEP - extra
    return holder, box
  end
  -- A slider over the setting's whole range; the mouse wheel only when the global setting is on.
  function L:Slider(label, minValue, maxValue, step, get, set)
    local holder, box = SliderLine(self, label)
    RepeatSteppers(holder)
    local updating = false
    local steps = math.max(1, math.floor((maxValue - minValue) / step + 0.5))
    local function Show(value)
      value = Round(value, step)
      box:SetText(step < 1 and string.format("%.2f", value) or string.format("%d", value))
    end
    local function Apply(value)
      value = math.max(minValue, math.min(maxValue, Round(value, step)))
      -- A rebuild the setting asks for waits until the slider rests (P:BuildClass), not one per step.
      P.buildSoon = true
      local ok, err = pcall(set, value)
      P.buildSoon = false
      if not ok then error(err, 0) end
      Show(value)
      P:SyncOptions()
    end
    holder:Init(get(), minValue, maxValue, steps, {})
    holder:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
      if not updating then Apply(value) end
    end, holder)
    holder.Slider:SetScript("OnMouseWheel", function(_, delta)
      if not P:GetGlobal("sliderMouseWheel") then return end
      holder:SetValue(get() + delta * step)
    end)
    box:SetScript("OnEnterPressed", function(b)
      local value = tonumber(b:GetText())
      if value then
        updating = true
        holder:SetValue(math.max(minValue, math.min(maxValue, value)))
        updating = false
        Apply(value)
      else
        Show(get())
      end
      b:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(b) Show(get()); b:ClearFocus() end)
    refresh[#refresh + 1] = function()
      updating = true
      holder:SetValue(get())
      updating = false
      Show(get())
      holder.Slider:EnableMouseWheel(P:GetGlobal("sliderMouseWheel") and true or false)
    end
    return holder
  end

  -- A position slider that moves by up to NUDGE in one push (feedback: the full-range sliders moved far too much
  -- per tick): it rests in the middle; dragging moves the setting from where it was, by -NUDGE to +NUDGE, live;
  -- on release the setting stays and the slider springs back to the middle, ready for the next push. − / +
  -- move it by `step` (and the slider stays in the middle). The number box shows and takes the real value;
  -- minValue/maxValue only clamp it. Still Blizzard's slider; only its value is re-centred by us.
  function L:Nudge(label, minValue, maxValue, step, get, set)
    local holder, box = SliderLine(self, label)
    local base, updating, pressed = get(), false, false
    local function Show(value) box:SetText(string.format("%d", Round(value, step))) end
    local function Clamp(value) return math.max(minValue, math.min(maxValue, Round(value, step))) end
    local function Held()  -- a drag in progress (the track may move before our OnMouseDown runs)
      return pressed or (IsMouseButtonDown and IsMouseButtonDown("LeftButton") and true or false)
    end
    local function Recentre()
      updating = true
      holder:SetValue(0)
      updating = false
    end
    -- Holding − / +: each repeated step keeps the new position and re-centres, so a long hold isn't stopped at
    -- ±NUDGE.
    RepeatSteppers(holder, function()
      base = get()
      Recentre()
    end)
    local function Apply(value)
      set(value)
      Show(value)
      P:SyncOptions()
    end
    holder:Init(0, -NUDGE, NUDGE, math.floor(2 * NUDGE / step + 0.5), {})
    holder:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, offset)
      if updating then return end
      Apply(Clamp(base + offset))
      if not Held() then  -- − / + or the mouse wheel: keep the new value, back to the middle
        base = get()
        Recentre()
      end
    end, holder)
    holder.Slider:HookScript("OnMouseDown", function() pressed = true end)
    holder.Slider:HookScript("OnMouseUp", function()
      pressed = false
      base = get()
      Recentre()
    end)
    holder.Slider:SetScript("OnMouseWheel", function(_, delta)
      if not P:GetGlobal("sliderMouseWheel") then return end
      Apply(Clamp(get() + delta * step))
      base = get()
    end)
    box:SetScript("OnEnterPressed", function(b)
      local value = tonumber(b:GetText())
      if value then
        Apply(Clamp(value))
        base = get()
      else
        Show(get())
      end
      b:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(b) Show(get()); b:ClearFocus() end)
    refresh[#refresh + 1] = function()
      if not Held() then base = get() end
      Show(get())
      holder.Slider:EnableMouseWheel(P:GetGlobal("sliderMouseWheel") and true or false)
    end
    return holder
  end

  -- A dropdown: choices = { { key = ..., label = ... }, ... } (or a function returning them).
  function L:Choice(label, choices, get, set, extraWidth)
    self:EndRow()
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOPLEFT", self.x, self.y - 4)
    title:SetText(label)
    local dropdown = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
    dropdown:SetWidth(220)
    dropdown:SetPoint("TOPLEFT", self.x + 150, self.y)
    local function List() return type(choices) == "function" and choices() or choices end
    dropdown:SetupMenu(function(_, root)
      -- A long list scrolls (Blizzard_Menu's SetScrollMode) instead of running off a short screen.
      if #List() > 20 and root.SetScrollMode then root:SetScrollMode(400) end
      for _, choice in ipairs(List()) do
        root:CreateRadio(choice.label, function() return get() == choice.key end, function()
          set(choice.key)
          P:SyncOptions()
        end, choice.key)
      end
    end)
    refresh[#refresh + 1] = function() if dropdown.GenerateMenu then dropdown:GenerateMenu() end end
    self.y = self.y - 30
    return dropdown
  end

  -- A sound dropdown ("Default" first) with a button to hear it.
  function L:SoundChoice(label, kind, get, set)
    -- A saved sound no longer on offer plays the default, so it shows as Default.
    local function current()
      local key = get()
      return P:KnownSound(key) and key or "default"
    end
    local dropdown = self:Choice(label, function()
      local list = { { key = "default", label = "Default (" .. (P:ResolveSound("default", kind) or {}).label .. ")" } }
      for _, sound in ipairs(P:SoundList()) do list[#list + 1] = { key = sound.key, label = sound.label } end
      return list
    end, current, set)
    local test = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    test:SetSize(60, 22)
    test:SetPoint("LEFT", dropdown, "RIGHT", 8, 0)
    test:SetText("Test")
    test:SetScript("OnClick", function() P:PlaySound(current(), kind) end)
    return dropdown
  end

  -- Buttons sit side by side until the next control.
  function L:Button(text, tooltip, onClick, width)
    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    width = width or 160
    button:SetSize(width, 24)
    self.rowX = self.rowX or self.x
    button:SetPoint("TOPLEFT", self.rowX, self.y)
    self.rowX = self.rowX + width + 8
    button:SetText(text)
    button:SetScript("OnClick", function() onClick(); P:SyncOptions() end)
    Tooltip(button, text, tooltip)
    return button
  end

  -- Runs `fn` whenever the page re-reads the settings (e.g. to enable or dim controls).
  -- A setting that can follow the Situational area's ("default") or have its own number: a "Default" checkbox
  -- (ticked: follow; unticked: its own, starting at the area's value) and a slider (moving it sets its own).
  -- areaValue(): the area's value; onChange(): after any change.
  function L:DefaultSlider(label, minValue, maxValue, step, path, areaValue, onChange)
    self:Check(label .. ": Default", "Ticked: follows the Situational area's setting (Layout page). Unticked, or "
      .. "the slider moved: this one's own.",
      function() return type(P:Get(path)) ~= "number" end,
      function(on)
        P:Set(path, on and "default" or areaValue())
        if onChange then onChange() end
      end)
    return self:Slider(label, minValue, maxValue, step,
      function()
        local value = P:Get(path)
        if type(value) ~= "number" then value = areaValue() end
        return value
      end,
      function(v)
        P:Set(path, v)
        if onChange then onChange() end
      end)
  end

  -- A control of its own: build(frame, x, y, width) makes it at the current place and returns its refresh
  -- function (or nil); it takes `height`.
  function L:Custom(height, build)
    self:EndRow()
    local fn = build(frame, self.x, self.y, self.width)
    if fn then
      refresh[#refresh + 1] = fn
      fn()
    end
    self.y = self.y - height
  end

  function L:OnRefresh(fn)
    refresh[#refresh + 1] = fn
  end

  -- A colour: its label, and a swatch that opens Blizzard's colour picker. get() returns { r, g, b }; set(color)
  -- gets a new table (live while picking; Cancel puts the old colour back).
  function L:Color(label, get, set)
    self:EndRow()
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOPLEFT", self.x, self.y - 4)
    title:SetText(label)
    local swatch = CreateFrame("Button", nil, frame)
    swatch:SetSize(36, 18)
    swatch:SetPoint("TOPLEFT", self.x + LABEL_WIDTH, self.y - 1)
    local border = swatch:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetColorTexture(1, 1, 1, 0.5)
    local fill = swatch:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    local function Apply(r, g, b)
      set({ r, g, b })
      P:SyncOptions()
    end
    swatch:SetScript("OnClick", function()
      local c = get()
      ColorPickerFrame:SetupColorPickerAndShow({
        r = c[1], g = c[2], b = c[3], hasOpacity = false,
        swatchFunc = function() Apply(ColorPickerFrame:GetColorRGB()) end,
        cancelFunc = function() local r, g, b = ColorPickerFrame:GetPreviousValues(); Apply(r, g, b) end,
      })
    end)
    Tooltip(swatch, label, "Click to pick a colour.")
    refresh[#refresh + 1] = function() local c = get(); fill:SetColorTexture(c[1], c[2], c[3], 1) end
    self.y = self.y - 26
    return swatch
  end

  -- An arc's colour and opacity, stored at <path>.color and <path>.alpha (per arc).
  function L:ArcLook(path)
    self:Color("Colour", function() return P:Get(path .. ".color") end,
      function(color) P:Set(path .. ".color", color); P:BuildClass() end)
    self:Slider("Opacity", 0.1, 1, 0.05, function() return P:Get(path .. ".alpha") end,
      function(v) P:Set(path .. ".alpha", v); P:BuildClass() end)
    self:Slider("Depleted opacity", 0, 1, 0.05, function() return P:Get(path .. ".trackAlpha") end,
      function(v) P:Set(path .. ".trackAlpha", v); P:BuildClass() end)
  end

  function L:EndRow()
    if self.rowX then
      self.rowX = nil
      self.y = self.y - 32
    end
  end

  return L
end
-- For the Situational editor's settings panel (Editor.lua): the same controls in a frame of its own.
P.NewOptionsLayout = NewLayout

local function RefreshInstance(instance)
  for _, fn in ipairs(instance.refresh) do P:Call("options refresh", fn) end
end

-- The class page's place: its index in `pages`, and its category in Blizzard's Options once registered.
local function ClassPageIndex()
  for i, page in ipairs(pages) do
    if page.classPage then return i end
  end
end
local classCategory

-- Builds a page inside a scroll frame (pages can be taller than the window). openClassPage: shows the class page
-- (in the same window), for the note on pages greyed while Procable is off.
local function BuildInstance(page, parent, x, y, openClassPage)
  local scroll = CreateFrame("ScrollFrame", nil, parent, "ScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", x, y)
  scroll:SetPoint("BOTTOMRIGHT", -24, 4)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(PAGE_WIDTH - 24, 10)
  scroll:SetScrollChild(content)
  local instance = { frame = parent, refresh = {} }
  local L = NewLayout(content, instance.refresh, 0, -4, PAGE_WIDTH - 40)
  page.build(L)
  L:EndRow()
  content:SetHeight(-L.y + 20)
  -- Procable off on this character (a companion addon, Core.lua): every page but the class page is greyed and
  -- takes no clicks, with a note saying where to turn Procable on.
  if P.bypassedBy and not page.classPage then
    content:SetAlpha(0.35)
    local blocker = CreateFrame("Frame", nil, parent)
    blocker:SetAllPoints(scroll)
    blocker:SetFrameLevel(scroll:GetFrameLevel() + 10)
    blocker:EnableMouse(true)
    local note = blocker:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    note:SetPoint("TOP", blocker, "TOP", 0, -12)
    note:SetWidth(PAGE_WIDTH - 80)
    local module = P:ClassModule()
    local title = (module and module.title) or "class"
    note:SetText("Procable is off on this character while " .. P.bypassedBy .. " is active. To turn it on, go to "
      .. "the " .. title .. " page.")
    local go = CreateFrame("Button", nil, blocker, "UIPanelButtonTemplate")
    go:SetSize(220, 24)
    go:SetPoint("TOP", note, "BOTTOM", 0, -10)
    go:SetText("Go to the " .. title .. " page")
    go:SetScript("OnClick", function() if openClassPage then openClassPage() end end)
    local back = blocker:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0, 0, 0, 0.85)
    back:SetPoint("TOPLEFT", note, "TOPLEFT", -10, 8)
    back:SetPoint("BOTTOMRIGHT", note, "BOTTOMRIGHT", 10, -(10 + 24 + 8))  -- the button below the note, and a margin
  end
  parent:HookScript("OnShow", function() RefreshInstance(instance) end)
  instances[#instances + 1] = instance
  return instance
end

function P:SyncOptions()
  for _, instance in ipairs(instances) do
    if instance.frame:IsVisible() then RefreshInstance(instance) end
  end
  if P.Editor and P.Editor.Sync then P:Call("editor refresh", P.Editor.Sync) end
end

-- A game setting changed elsewhere (e.g. enemy nameplates with the V key): the open pages follow it.
P:On("CVAR_UPDATE", function() P:SyncOptions() end)

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------

local function Relayout()
  P:OutOfCombat("layout", function() P:ApplyLayout() end)
end

local function Rebuild()
  P:OutOfCombat("layout", function() P:ApplyLayout() end)
  P:BuildClass()
end

pages[#pages + 1] = { title = "General", build = function(L)
  L:Heading("Layout")
  L:Check("Unlock to move", "Shows a box on the centre anchor and on every area: drag them anywhere. Locks itself "
    .. "when a fight starts. Also /pro unlock and /pro lock.", function() return P.unlocked end,
    function(on) P:SetUnlocked(on) end)
  L:Check("Show the grid while unlocked", nil, function() return P:GetGlobal("grid.show") end,
    function(on) P:SetGlobal("grid.show", on); P:RefreshGrid() end)
  L:Check("Snap to the grid", "Dragged positions are rounded to the grid's size.",
    function() return P:GetGlobal("grid.snap") end, function(on) P:SetGlobal("grid.snap", on) end)
  L:Slider("Grid size", 4, 64, 2, function() return P:GetGlobal("grid.size") end,
    function(v) P:SetGlobal("grid.size", v); P:RefreshGrid() end)
  L:Heading("Icons")
  L:Slider("Icon size", 24, 72, 1, function() return P:Get("iconSize") end,
    function(v) P:Set("iconSize", v); Rebuild() end)
  L:Check("Rows close up", "When one aura in a row ends, the others move together so there are no gaps. Off: "
    .. "every spell keeps its own fixed slot.", function() return P:Get("closingUp") end,
    function(on) P:Set("closingUp", on); Rebuild() end)
  L:Check("Clock swipe on icons", "The dark sweep that turns around an icon as its time runs out. The seconds left "
    .. "show either way.", function() return P:Get("swipe") end,
    function(on) P:Set("swipe", on); Rebuild() end)
  -- Enemy nameplates: crowd control on enemies you don't target can only be followed through
  -- their nameplates, and the game has none while they're off (PsiLab). The game's own setting
  -- (nameplateShowEnemies, a checkbox in Blizzard's Options too; there's no standard toggle switch), changed only
  -- when the player clicks: never silently (design guideline 4). In combat the change waits for the fight's end.
  L:Heading("Enemy nameplates")
  L:Text("Crowd control on enemies you're not targeting can only be followed through their nameplates, so enemy "
    .. "nameplates must be on for that. Your target and focus work either way.", "GameFontDisableSmall")
  L:Check("Show enemy nameplates", "The game's own setting (the same as in Options > Nameplates, and the V key).",
    function() return GetCVarBool and GetCVarBool("nameplateShowEnemies") end,
    function(on)
      if P.InCombat() then P:Print("enemy nameplates will switch " .. (on and "on" or "off") .. " after the fight.") end
      P:OutOfCombat("nameplates", function()
        SetCVar("nameplateShowEnemies", on and "1" or "0")
        P:SyncOptions()
      end)
    end)
  -- How far away enemies still get a nameplate (nameplateMaxDistance; Forever's default 45, up to 100 as in Threat
  -- Plates). It doesn't help with enemies off screen: the game has no nameplate for those at any distance (tested
  -- in game). Changed only when the player moves it; in combat after the fight.
  L:Slider("Nameplate distance (yards)", 20, 100, 1,
    function() return tonumber(GetCVar and GetCVar("nameplateMaxDistance")) or 45 end,
    function(value)
      P:OutOfCombat("nameplate distance", function()
        SetCVar("nameplateMaxDistance", tostring(value))
        P:SyncOptions()
      end)
    end)
  L:Text("Only enemies in view have nameplates; one behind the camera has none at any distance, so its crowd "
    .. "control can't be followed until you look at it again.", "GameFontDisableSmall")
  L:Heading("Other")
  L:Check("Minimap button", nil, function() return not P:GetGlobal("minimap.hide") end,
    function(on) P:SetGlobal("minimap.hide", not on); if P.UpdateMinimapButton then P:UpdateMinimapButton() end end)
  L:Check("Mouse wheel on sliders", "Off by default, so scrolling over a slider never changes a setting by accident.",
    function() return P:GetGlobal("sliderMouseWheel") end, function(on) P:SetGlobal("sliderMouseWheel", on) end)
end }

pages[#pages + 1] = { title = "Layout", build = function(L)
  L:Text("Every area is an offset from the centre anchor (screen units). Drag them while unlocked, or set them here.",
    "GameFontDisableSmall")
  L:Heading("Centre anchor")
  L:Nudge("Horizontal", -800, 800, 1, function() return P:Get("anchor.x") end,
    function(v) P:Set("anchor.x", v); Relayout() end)
  L:Nudge("Vertical", -500, 500, 1, function() return P:Get("anchor.y") end,
    function(v) P:Set("anchor.y", v); Relayout() end)
  L:Button("Reset to centre", "Moves the anchor (and everything with it) back to the middle of the screen.",
    function() P:ResetAnchor() end)
  for _, key in ipairs(P.AREA_KEYS) do
    L:Heading(P.AREA_LABELS[key])
    L:Nudge("Horizontal", -800, 800, 1, function() return P:Get("areas." .. key .. ".x") end,
      function(v) P:SetAreaPosition(key, v, nil) end)
    L:Nudge("Vertical", -500, 500, 1, function() return P:Get("areas." .. key .. ".y") end,
      function(v) P:SetAreaPosition(key, nil, v) end)
    L:Slider("Scale", 0.5, 2, 0.05, function() return P:Get("areas." .. key .. ".scale") end,
      function(v) P:Set("areas." .. key .. ".scale", v); Relayout() end)
    L:Slider("Opacity", 0.1, 1, 0.05, function() return P:Get("areas." .. key .. ".alpha") end,
      function(v) P:Set("areas." .. key .. ".alpha", v); Relayout() end)
    if key == "situational" then
      -- The defaults for its items set to "Default" (each item's own: the Situational bar on the class page).
      L:Choice("Its items show", {
        { key = "combat", label = "In combat only" },
        { key = "delay", label = "In combat, then a delay" },
        { key = "outside", label = "Outside rest areas" },
        { key = "out", label = "Out of combat only" },
        { key = "always", label = "Always" },
      }, function() return P.Reminders.AreaWhen() end, function(choice)
        P:Set("areas.situational.when", choice)
        P:Reset("reminders.hideResting")
        P.Reminders.Update()
      end)
      L:Slider("Delay after combat (seconds)", 5, 300, 5, function() return P.Reminders.AreaDelay() end,
        function(v) P:Set("areas.situational.delay", v); P.Reminders.Update() end)
      L:Text("The opacity, \"when it shows\" and delay of every Situational item set to \"Default\" (each item's own: "
        .. "right-click it in the Situational bar on your class page). Outside rest areas: also out of combat, but "
        .. "not in cities, inns or at a campfire; always in combat.", "GameFontDisableSmall")
    end
    L:Button("Reset position", nil, function() P:ResetAreaPosition(key) end)
  end
  L:Heading("Reticles")
  L:Text("The arcs beside your character (each class's page says which arcs it has, with each arc's colour and "
    .. "opacity).", "GameFontDisableSmall")
  L:Slider("Distance from your character", 40, 400, 1, function() return P:Get("reticle.gap") end,
    function(v) P:Set("reticle.gap", v); P:BuildClass() end)
  L:Slider("Height", 60, 400, 1, function() return P:Get("reticle.height") end,
    function(v) P:Set("reticle.height", v); P:BuildClass() end)
  L:Slider("Width", 10, 120, 1, function() return P:Get("reticle.width") end,
    function(v) P:Set("reticle.width", v); P:BuildClass() end)
end }

-- The class page's top when the class's companion addon (MageProcs, Huntard) is loaded: whether Procable is off
-- because of it, and the switch to run Procable alongside it (applies after a reload).
local function CompanionSection(L, module)
  local name = P:Companion()
  if not name then return end
  L:Heading(name)
  if P.bypassedBy then
    L:Text("Procable has detected " .. name .. " and is disabled on this character.", "GameFontHighlight")
  else
    L:Text(name .. " is active; Procable runs alongside it (your choice below).", "GameFontHighlight")
  end
  local path = "classes." .. module.classFile .. ".withCompanion"
  L:Check("Enable Procable while " .. name .. " is active", "Takes effect after a reload.",
    function() return P:Get(path) == true end, function(on) P:Set(path, on) end)
  L:Button("Reload now", "Reloads the interface so the change takes effect.", function() ReloadUI() end)
  L:EndRow()
end

pages[#pages + 1] = { classPage = true, title = function()
  local module = P:ClassModule()
  return module and module.title or "Your class"
end, build = function(L)
  local module = P:ClassModule()
  if module then CompanionSection(L, module) end
  if P.bypassedBy then
    L:Text("Its other settings are available once Procable is on for this character.", "GameFontDisableSmall")
  elseif module and module.OptionsPage then
    module:OptionsPage(L)
    if P.CrowdControl then P.CrowdControl.Options(L, P.classFile) end
  else
    L:Text("No ready-made setup for your class yet. Procable has Paladin, Warlock, Druid, Priest, Hunter and an "
      .. "incomplete Mage so far.", "GameFontHighlight")
  end
end }

-- Shared: what every class can have, in one place (Power Word: Shield on you, Shield.lua).
pages[#pages + 1] = { title = "Shared", build = function(L)
  -- Buff reminders: the rebuff countdown of long class buffs pulses in its last seconds.
  L:Heading("Buff reminders")
  L:Check("Pulse long buff reminders (over 4 minutes)", "In its last seconds, the rebuff countdown of a class buff "
    .. "that lasts over 4 minutes (Fortitude, Mark of the Wild, a blessing, Demon Armor, ...) fades in and out. "
    .. "Never for short buffs like Ice Barrier, nor for Paladin seals.",
    function() return P:Get("reminderPulse.enabled") end,
    function(on) P:Set("reminderPulse.enabled", on); P:BuildClass() end)
  L:Slider("Pulse for the last (seconds)", 5, 60, 1, function() return P:Get("reminderPulse.seconds") end,
    function(v) P:Set("reminderPulse.seconds", v); P:BuildClass() end)
  P.Shield.Options(L, P.classFile)
end }

pages[#pages + 1] = { title = "Profiles", build = function(L)
  L:Heading("Profile")
  L:Text(nil, "GameFontHighlight", function() return "This character uses: " .. P:ProfileName() end)
  L:Text("Universal puts everything in the same place for every class. For a different layout on one character, "
    .. "copy Universal for it and change the copy.", "GameFontDisableSmall")
  L:Choice("Use profile", function()
    local list = {}
    for _, name in ipairs(P:ProfileNames()) do list[#list + 1] = { key = name, label = name } end
    return list
  end, function() return P:ProfileName() end, function(name) P:UseProfile(name); Rebuild() end)
  L:Button("Copy Universal for this character", nil, function()
    P:Print("this character now uses its own profile: " .. P:CopyUniversalForCharacter() .. ".")
    Rebuild()
  end, 240)
end }

pages[#pages + 1] = { title = "Reset", build = function(L)
  L:Heading("Reset")
  L:Button("Reset positions", "The anchor and every area back to their default places (this profile).",
    function() P:ResetPositions(); Relayout() end)
  L:EndRow()
  L:Button("Reset this profile", "Every setting in this profile back to its default.", function()
    P:ResetProfile()
    Rebuild()
    P:Print("profile " .. P:ProfileName() .. " reset to the defaults.")
  end)
  L:EndRow()
  L:Text("Coming with the Cooldown Manager setup: undoing it here.", "GameFontDisableSmall")
end }

-- Debug data (its own page, last and set apart): the companion addon
-- Procable_Debug (same zip) collects data that helps improve Procable into its own saved file; loaded only while on.
pages[#pages + 1] = { title = "Debug", separated = true, build = function(L)
  L:Heading("Debug data")
  L:Text("Collects what helps improve Procable (errors, your casts, what the crowd control displays did, what's "
    .. "really on you and your target out of combat, where the reminders' icons are, Procable's cost per fight) into "
    .. "its own file, Procable_Debug.lua in your SavedVariables, written on /reload or logout. Off: nothing is loaded "
    .. "or collected.", "GameFontDisableSmall")
  L:Check("Collect debug data", nil, function() return P:GetGlobal("debug.collect") end, function(on)
    P:SetGlobal("debug.collect", on)
    if on then P:LoadDebug() end
  end)
  L:Button("Clear debug data", "Empties the debug file (takes effect at the next /reload or logout).", function()
    if P.DebugClear then P.DebugClear() end
  end)
  L:EndRow()
end }

local function PageTitle(page)
  return type(page.title) == "function" and page.title() or page.title
end

---------------------------------------------------------------------------
-- The floating window
---------------------------------------------------------------------------

local function Solid(parent, layer, color)
  local t = parent:CreateTexture(nil, layer)
  t:SetColorTexture(unpack(color))
  return t
end

local function Border(frame)
  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
      { "TOPLEFT", "BOTTOMLEFT", 1, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 1, nil } }) do
    local t = Solid(frame, "BORDER", COLOR_LINE)
    t:SetPoint(side[1])
    t:SetPoint(side[2])
    if side[3] then t:SetWidth(side[3]) else t:SetHeight(side[4]) end
  end
end

local function SelectPage(index)
  for i, entry in ipairs(window.entries) do
    local selected = i == index
    entry.page:SetShown(selected)
    entry.marker:SetShown(selected)
    if selected then entry.label:SetTextColor(1, 1, 1) else entry.label:SetTextColor(0.7, 0.7, 0.7) end
  end
end

local function CreateWindow()
  window = CreateFrame("Frame", "ProcableOptions", UIParent)
  window:SetSize(P:GetGlobal("optionsWindow.width") or WIDTH, P:GetGlobal("optionsWindow.height") or HEIGHT)
  window:SetPoint("CENTER")
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:SetClampedToScreen(true)
  window:SetMovable(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", window.StopMovingOrSizing)
  table.insert(UISpecialFrames, "ProcableOptions")  -- Escape closes it
  window:Hide()
  Solid(window, "BACKGROUND", COLOR_BG):SetAllPoints()
  Border(window)

  local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", PAD, -12)
  title:SetText("Procable")
  title:SetTextColor(unpack(COLOR_ACCENT))
  local subtitle = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  subtitle:SetPoint("LEFT", title, "RIGHT", 10, -1)
  subtitle:SetText("Your class's buffs, debuffs, procs and alerts")
  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -4, -4)

  local nav = CreateFrame("Frame", nil, window)
  nav:SetPoint("TOPLEFT", 1, -HEADER)
  nav:SetPoint("BOTTOMLEFT", 1, FOOTER)
  nav:SetWidth(NAV_WIDTH)
  Solid(nav, "BACKGROUND", COLOR_NAV):SetAllPoints()
  for _, y in ipairs({ -HEADER, FOOTER }) do
    local line = Solid(window, "BORDER", COLOR_LINE)
    line:SetHeight(1)
    if y < 0 then
      line:SetPoint("TOPLEFT", 1, y)
      line:SetPoint("TOPRIGHT", -1, y)
    else
      line:SetPoint("BOTTOMLEFT", 1, y)
      line:SetPoint("BOTTOMRIGHT", -1, y)
    end
  end

  window.entries = {}
  local navY = -8
  for i, page in ipairs(pages) do
    -- A page set apart (Debug): a gap and a line above it.
    if page.separated then
      navY = navY - 12
      local line = Solid(nav, "ARTWORK", COLOR_LINE)
      line:SetHeight(1)
      line:SetPoint("TOPLEFT", 10, navY + 6)
      line:SetPoint("TOPRIGHT", -10, navY + 6)
    end
    local button = CreateFrame("Button", nil, nav)
    button:SetSize(NAV_WIDTH, 28)
    button:SetPoint("TOPLEFT", 0, navY)
    navY = navY - 30
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.06)
    local marker = Solid(button, "ARTWORK", { COLOR_ACCENT[1], COLOR_ACCENT[2], COLOR_ACCENT[3], 1 })
    marker:SetPoint("TOPLEFT")
    marker:SetPoint("BOTTOMLEFT")
    marker:SetWidth(3)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", 14, 0)
    label:SetText(PageTitle(page))
    button:SetScript("OnClick", function() SelectPage(i) end)
    local frame = CreateFrame("Frame", nil, window)
    frame:SetPoint("TOPLEFT", nav, "TOPRIGHT", PAD, -8)
    frame:SetPoint("BOTTOMRIGHT", -PAD, FOOTER + 4)
    frame:Hide()
    BuildInstance(page, frame, 0, 0, function() SelectPage(ClassPageIndex()) end)
    window.entries[i] = { page = frame, marker = marker, label = label }
  end

  local version = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  version:SetPoint("BOTTOMLEFT", PAD, 13)
  version:SetText("Procable " .. P.version)
  local reload = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
  reload:SetSize(110, 22)
  reload:SetPoint("BOTTOMRIGHT", -PAD, 8)
  reload:SetText("Reload UI")
  reload:SetScript("OnClick", ReloadUI)

  -- Resizable from the bottom right corner (by request); the size is remembered (account-wide). Never smaller than
  -- the pages' width, so nothing gets cut off; taller shows more of a page (they scroll).
  window:SetResizable(true)
  if window.SetResizeBounds then window:SetResizeBounds(WIDTH, MIN_HEIGHT, MAX_WIDTH, MAX_HEIGHT) end
  local grip = CreateFrame("Button", nil, window)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function() window:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    window:StopMovingOrSizing()
    local width, height = window:GetSize()
    P:SetGlobal("optionsWindow.width", math.floor(width + 0.5))
    P:SetGlobal("optionsWindow.height", math.floor(height + 0.5))
  end)
  reload:ClearAllPoints()
  reload:SetPoint("BOTTOMRIGHT", -PAD - 12, 8)  -- clear of the grip
  SelectPage(1)
end

function P:ToggleOptions()
  if not window then CreateWindow() end
  window:SetShown(not window:IsShown())
end

function P:ShowOptions()
  if not window then CreateWindow() end
  window:Show()
end

---------------------------------------------------------------------------
-- Blizzard's Options > AddOns
---------------------------------------------------------------------------

local function Canvas(page)
  local canvas = CreateFrame("Frame", nil, UIParent)
  canvas:Hide()
  local title = canvas:CreateFontString(nil, "OVERLAY", "GameFontHighlightHuge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("Procable: " .. PageTitle(page))
  BuildInstance(page, canvas, 16, -52, function()
    if classCategory and Settings.OpenToCategory then pcall(Settings.OpenToCategory, classCategory:GetID()) end
  end)
  return canvas
end

function P:RegisterBlizzardOptions()
  if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  local main = Settings.RegisterCanvasLayoutCategory(Canvas(pages[1]), "Procable")
  Settings.RegisterAddOnCategory(main)
  if not Settings.RegisterCanvasLayoutSubcategory then return end
  for i = 2, #pages do
    local category = Settings.RegisterCanvasLayoutSubcategory(main, Canvas(pages[i]), PageTitle(pages[i]))
    if pages[i].classPage then classCategory = category end
  end
end

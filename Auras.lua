-- Procable: Blizzard's aura display ("aura container", Blizzard_AuraContainer/Blizzard_CustomAuraContainer.lua).
-- In combat Forever hides aura data from addons; only Blizzard's own container can still show auras then. Procable
-- creates containers, says which auras each slot or row may show (filter string plus spell IDs), and gives the game
-- its own icon, swipe and text to fill in. Procable never reads the auras in combat: the game does the drawing.
--
-- Rules from Blizzard's code: spell ID matching is only allowed for buffs on friendly units and debuffs on enemies;
-- containers can't be changed in combat, so everything here runs out of combat (P:OutOfCombat).
--
-- Kinds of display:
--   countdown slot  shows nothing until the aura's last N seconds, then its icon with the seconds left below it,
--                   coloured (the game's own number formatter prints nothing outside that window). The seal.
--   icon slot       the aura's icon with the game's swipe, seconds left and stacks, while the aura is up.
--   icon row        a row of icon slots for several spells; it closes up when one ends (Blizzard lays it out).
--   missing icon    our own icon that shows only while the aura is NOT up (reminders), also in combat.

local _, P = ...

local A = {}
P.Auras = A

local FONT = STANDARD_TEXT_FONT

---------------------------------------------------------------------------
-- Spell IDs by name
---------------------------------------------------------------------------

function P.SpellName(spellID)
  if not (C_Spell and C_Spell.GetSpellName) then return nil end
  local ok, name = pcall(C_Spell.GetSpellName, spellID)
  if ok and type(name) == "string" and not P.IsSecret(name) then return name end
end

function P.SpellIcon(spellID)
  if not (C_Spell and C_Spell.GetSpellTexture) then return nil end
  local ok, icon = pcall(C_Spell.GetSpellTexture, spellID)
  if ok and not P.IsSecret(icon) then return icon end
end

function P.IdSet(ids)
  local set = {}
  for _, id in ipairs(ids) do set[id] = true end
  return set
end

---------------------------------------------------------------------------
-- The game's formatters (they decide what shows; Procable never compares the hidden time)
---------------------------------------------------------------------------

local function RuleFormatter(breakpoints)
  if not (C_StringUtil and C_StringUtil.CreateNumericRuleFormatter) then return nil end
  local ok, formatter = pcall(C_StringUtil.CreateNumericRuleFormatter)
  if not ok or not formatter then return nil end
  if not pcall(formatter.SetBreakpoints, formatter, breakpoints) then return nil end
  return formatter
end

local function RoundUp()
  return Enum and Enum.NumericRuleFormatRounding and Enum.NumericRuleFormatRounding.Up or 1
end

-- Seconds left, rounded up; nothing above `limit` (nil: no limit).
local formatterCache = {}
function A.SecondsFormatter(limit)
  local key = "s" .. tostring(limit)
  if formatterCache[key] == nil then
    local points = { { threshold = 0, format = "" }, { threshold = 0.05, step = 1, rounding = RoundUp(), format = "%.0f" } }
    if limit then points[#points + 1] = { threshold = limit, format = "" } end
    formatterCache[key] = RuleFormatter(points) or false
  end
  return formatterCache[key] or nil
end

-- An icon inside a text (texture markup), cropped like Procable's other icons (0.08 to 0.92 of a 64-pixel icon:
-- without it the icon's own border shows). `size` is the markup's stated size, see FittedSize.
local function IconMarkup(icon, size)
  return "|T" .. tostring(icon) .. ":" .. size .. ":" .. size .. ":0:0:64:64:5:59:5:59|t"
end

-- An icon in a text doesn't render at its stated size: the game scales it with the font (seen in game: the seal's
-- countdown icon came out about 1.5 times the size of the "missing" icon beside it; ForeverAuras found the same in
-- game and measures, SecretAuraSingle.lua's FitMarkup: the idea only, no code taken). So once per font size,
-- out of combat, a plain hidden text of ours measures it: the stated size whose rendered width is closest to `size`.
local fitted = {}
local probe
function A.FittedSize(icon, fontSize, size)
  local key = fontSize .. ":" .. size
  if fitted[key] then return fitted[key] end
  if not probe then
    probe = UIParent:CreateFontString(nil, "ARTWORK")
    probe:SetAlpha(0)
    probe:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
  end
  probe:SetFont(FONT, fontSize, "OUTLINE")
  local function Width(n)
    probe:SetText(IconMarkup(icon, n))
    local ok, w = pcall(probe.GetStringWidth, probe)
    if ok and type(w) == "number" and not P.IsSecret(w) and w > 0 then return w end
  end
  local best = size
  local first = Width(size)
  if first then
    local guess = math.max(1, math.floor(size * size / first + 0.5))
    local bestError = math.huge
    for n = math.max(1, guess - 2), guess + 2 do
      local w = Width(n)
      if w and math.abs(w - size) < bestError then best, bestError = n, math.abs(w - size) end
    end
  end
  probe:SetText("")
  fitted[key] = best
  return best
end

-- The icon (as inline texture markup, stated size `markupSize`) with the time left below it, only below `window`
-- seconds: seconds under a minute, whole minutes (rounded up: "3m") above, with the game dividing by 60 itself (a
-- "components" rule, NumericRuleFormatterSharedDocumentation.lua).
-- `from` (optional): nothing below it either (the last seconds belong to a pulsing countdown, see Reminders.lua).
function A.CountdownFormatter(icon, markupSize, window, from)
  from = from or 0
  local key = "c" .. tostring(icon) .. ":" .. markupSize .. ":" .. window .. ":" .. from
  if formatterCache[key] == nil then
    local markup = IconMarkup(icon, markupSize) .. "\n"
    local seconds = { step = 1, rounding = RoundUp(), format = markup .. "%.0f" }
    local minutes = { format = markup .. "%.0fm", components = { { div = 60, step = 1, rounding = RoundUp() } } }
    local start = from > 0 and from or 0.05
    local points = { { threshold = 0, format = "" } }
    if start < 60 then
      seconds.threshold = start
      points[#points + 1] = seconds
      if window > 60 then
        minutes.threshold = 60
        points[#points + 1] = minutes
      end
    else
      minutes.threshold = start
      points[#points + 1] = minutes
    end
    points[#points + 1] = { threshold = window, format = "" }
    formatterCache[key] = RuleFormatter(points) or false
  end
  return formatterCache[key] or nil
end

-- A colour curve with one colour everywhere (Step curve), for the game to colour its text with.
local curveCache = {}
function A.SolidColor(r, g, b)
  local key = r .. ":" .. g .. ":" .. b
  if curveCache[key] == nil then
    curveCache[key] = false
    if C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor then
      local ok, curve = pcall(C_CurveUtil.CreateColorCurve)
      if ok and curve then
        if Enum and Enum.LuaCurveType then pcall(curve.SetType, curve, Enum.LuaCurveType.Step) end
        if pcall(curve.AddPoint, curve, 0, CreateColor(r, g, b, 1)) then curveCache[key] = curve end
      end
    end
  end
  return curveCache[key] or nil
end

local function RemainingProperty()
  return Enum and Enum.DurationTextBindingProperty and Enum.DurationTextBindingProperty.RemainingDuration or 0
end

---------------------------------------------------------------------------
-- Containers
---------------------------------------------------------------------------

-- A container for `unit`, filling `parent` (rows are laid out inside it). Returns nil if the client has none.
function A.NewContainer(unit, parent)
  local ok, container = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
  if not ok or not container or not container.AddAuraSlot then
    P:Print("Blizzard's aura display isn't available on this client; auras can't be shown.")
    return nil
  end
  container:SetAllPoints(parent)
  pcall(container.SetUnit, container, unit)
  pcall(container.SetEnabled, container, true)
  return container
end

-- Hides the template's own icon (Procable draws its own, or none).
local function HideDefaultIcon(button)
  if type(button.GetIcon) == "function" then
    local ok, icon = pcall(button.GetIcon, button)
    if ok and icon and icon.Hide then pcall(icon.Hide, icon) end
  end
end

-- Icon, swipe, seconds and stacks: the game fills them (StyleIcon is called once per button the game creates).
-- The swipe (the dark clock sweep) only when the "swipe" setting is on (off by default); without it no cooldown
-- frame is made at all. Modules put P:Get("swipe") in their signatures so a change rebuilds the displays.
-- `width` (optional): a button wider than its icon (the Situational row: the gap to the next icon is part of the
-- button); the icon sits in its right `size` x `size`. `alpha` (optional): the icon's own opacity (set here, while
-- the button may still be changed; the seconds and stacks stay at full opacity).
local function StyleIcon(button, size, width, alpha)
  pcall(button.EnableMouse, button, false)
  if size then pcall(button.SetSize, button, width or size, size) end
  HideDefaultIcon(button)
  local icon = button:CreateTexture(nil, "ARTWORK")
  if width then
    icon:SetSize(size, size)
    icon:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
  else
    icon:SetAllPoints()
  end
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  if alpha then icon:SetAlpha(alpha) end
  pcall(button.SetIcon, button, icon)
  if P:Get("swipe") then
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    pcall(cooldown.SetDrawEdge, cooldown, false)
    pcall(cooldown.SetHideCountdownNumbers, cooldown, true)
    pcall(button.SetDurationCooldown, button, cooldown)
  end
  local text = button:CreateFontString(nil, "OVERLAY")
  text:SetFont(FONT, math.max(10, (size or 40) * 0.42), "OUTLINE")
  text:SetPoint("CENTER", icon, "CENTER", 0, 0)
  local formatter = A.SecondsFormatter(60)
  if formatter then pcall(button.SetDurationText, button, text, { textFormatter = formatter }) end
  local count = button:CreateFontString(nil, "OVERLAY")
  count:SetFont(FONT, math.max(9, (size or 40) * 0.3), "OUTLINE")
  count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -2, 2)
  pcall(button.SetApplicationCount, button, count)
end

-- An icon slot: one aura (the preferred one if several match) in `holder`'s place.
function A.AddIconSlot(container, key, filter, idSet, holder, size)
  local ok, button = pcall(container.AddAuraSlot, container, key, filter, {
    initializeFrame = function(b)
      P:Call("icon slot " .. key, StyleIcon, b, size)
      pcall(b.ClearAllPoints, b)
      pcall(b.SetAllPoints, b, holder)
    end,
    candidateFilters = { includeSpellIDs = idSet },
  })
  if not ok then
    P:Print("the game refused the display for " .. key .. ": " .. tostring(button))
    return nil
  end
  return button
end

-- A countdown slot: nothing until the last `window` seconds, then `icon` with the seconds left in r, g, b.
-- opts (optional): from = nothing below these seconds either; pulse = true: the text fades in and out on a loop
-- (an animation set up out of combat keeps playing in combat; MageProcs' Polymorph "Zzz" do the same on Forever).
-- A.countdownParts[key] = { button, text }: for the debug companion (where the game really draws them).
A.countdownParts = {}
-- The pulse's lowest opacity and half a pulse, in seconds (1 s; 0.5 s was too fast).
local PULSE_LOW, PULSE_TIME = 0.25, 1

local function Pulse(region)
  if not region.CreateAnimationGroup then return end
  local ok, group = pcall(region.CreateAnimationGroup, region)
  if not ok or not group then return end
  group:SetLooping("BOUNCE")
  local fade = group:CreateAnimation("Alpha")
  fade:SetFromAlpha(1)
  fade:SetToAlpha(PULSE_LOW)
  fade:SetDuration(PULSE_TIME)
  fade:SetSmoothing("IN_OUT")
  group:Play()
end
A.Pulse = Pulse  -- also for the Paladin's overlapping-aura warning

-- opts.anchorTo = { region, point } (the Situational row, Reminders.lua): the game's button (one icon square, its
-- text inside it) hangs by its top right corner from region's point (one of Procable's own frames) instead of
-- covering the holder. Nothing of Procable's may hang from the button or its text: the game locks its display's
-- parts (a frame hung from the text becomes "forbidden" in combat).
-- opts.onAssigned (function): called when the game gives the display a new buff (yours or someone else's, also in
-- combat): it plays an invisible animation of ours then (AddAuraAssignedAnimation).
function A.AddCountdownSlot(container, key, filter, idSet, holder, size, window, icon, r, g, b, opts)
  opts = opts or {}
  local fontSize = math.max(12, size * 0.5)
  local markupSize = A.FittedSize(icon, fontSize, size)
  local ok, button = pcall(container.AddAuraSlot, container, key, filter, {
    initializeFrame = function(btn)
      P:Call("countdown slot " .. key, function()
        pcall(btn.EnableMouse, btn, false)
        HideDefaultIcon(btn)
        pcall(btn.ClearAllPoints, btn)
        if opts.iconAlpha and opts.iconAlpha > 0 then
          -- The aura's own icon the whole time it's up, at its own opacity and size (set here, while the button may
          -- still be changed; smaller than the slot: centred in it); the countdown, drawn over it in its last
          -- seconds, covers it at full opacity and size.
          local icon = btn:CreateTexture(nil, "ARTWORK")
          if opts.iconScale and opts.iconScale < 1 then
            icon:SetSize(size * opts.iconScale, size * opts.iconScale)
            icon:SetPoint("CENTER", btn, "CENTER", 0, 0)
          else
            icon:SetAllPoints(btn)
          end
          icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
          icon:SetAlpha(opts.iconAlpha)
          pcall(btn.SetIcon, btn, icon)
        end
        if opts.anchorTo then
          -- The game's button itself sits on the place (one icon square at its right edge); its text stays inside
          -- it, so it shows and hides with the button (test.12: the text hung outside it and stayed on screen).
          pcall(btn.SetSize, btn, size, size)
          pcall(btn.SetPoint, btn, "TOPRIGHT", opts.anchorTo[1], opts.anchorTo[2], 0, 0)
        else
          pcall(btn.SetAllPoints, btn, holder)
        end
        local text = btn:CreateFontString(nil, "OVERLAY")
        text:SetFont(FONT, fontSize, "OUTLINE")
        text:SetPoint("TOP", btn, "TOP", 0, 0)
        text:SetJustifyH("CENTER")
        A.countdownParts[key] = { button = btn, text = text, markupSize = markupSize }
        if opts.pulse then pcall(Pulse, text) end  -- never at the cost of the countdown itself
        if opts.onAssigned then
          -- The game plays this when it gives the button a new buff: an invisible marker's animation, never the
          -- text's (nothing of ours touches the countdown text but its formatter).
          local marker = btn:CreateTexture(nil, "BACKGROUND")
          marker:SetSize(1, 1)
          marker:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
          marker:SetColorTexture(0, 0, 0, 0)
          local okGroup, group = pcall(marker.CreateAnimationGroup, marker)
          if okGroup and group then
            local still = group:CreateAnimation("Alpha")
            still:SetFromAlpha(1)
            still:SetToAlpha(1)
            still:SetDuration(0.01)
            group:SetScript("OnPlay", function() P:Call("countdown renewed", opts.onAssigned) end)
            pcall(btn.AddAuraAssignedAnimation, btn, group)
          end
        end
        local options = { textFormatter = A.CountdownFormatter(icon, markupSize, window, opts.from) }
        local curve = A.SolidColor(r, g, b)
        if curve then options.textColor = { curve = curve, property = RemainingProperty() } end
        if options.textFormatter then pcall(btn.SetDurationText, btn, text, options) end
      end)
    end,
    candidateFilters = { includeSpellIDs = idSet },
  })
  if not ok then
    P:Print("the game refused the display for " .. key .. ": " .. tostring(button))
    return nil
  end
  return button
end

-- A stack bar: a status bar the game fills with the aura's stack count (Blizzard's "application bar": it sets the
-- bar from minApplications to maxApplications and its value to the stacks, also in combat). makeBar(button)
-- creates the StatusBar (as a descendant of the game's button, anywhere on screen) and returns it. Used for Inner
-- Fire's charges as reticle bars.
function A.AddStackBarSlot(container, key, filter, idSet, holder, maxStacks, makeBar)
  local ok, button = pcall(container.AddAuraSlot, container, key, filter, {
    initializeFrame = function(b)
      P:Call("stack bar " .. key, function()
        pcall(b.EnableMouse, b, false)
        HideDefaultIcon(b)
        pcall(b.ClearAllPoints, b)
        pcall(b.SetAllPoints, b, holder)
        local bar = makeBar(b)
        pcall(b.SetApplicationBar, b, bar, { minApplications = 0, maxApplications = maxStacks })
      end)
    end,
    candidateFilters = { includeSpellIDs = idSet },
  })
  if not ok then
    P:Print("the game refused the display for " .. key .. ": " .. tostring(button))
    return nil
  end
  return button
end

-- One spell's place in a closing-up row: a group of its own in the row's container. Blizzard lays the groups out
-- in `order` (layoutIndex), and a group with no aura takes no space at all (Blizzard_SharedXMLBase/AnchorUtil.lua,
-- FlowLayoutMixin:Apply: the gap before a group is only added when it has frames). So the row keeps a set order
-- and still closes up, all in Blizzard's own layout, also in combat.
function A.AddIconGroup(container, key, filter, idSet, size, spacing, order, maxCount)
  local ok, err = pcall(container.AddAuraGroup, container, key, filter, {
    maxFrameCount = maxCount or 1,
    initializeFrame = function(b) P:Call("icon group " .. key, StyleIcon, b, size) end,
    candidateFilters = { includeSpellIDs = idSet },
    layout = { elementWidth = size, elementHeight = size, elementSpacing = spacing, groupSpacing = spacing,
      layoutIndex = order },
  })
  if not ok then P:Print("the game refused the row for " .. key .. ": " .. tostring(err)) end
  return ok
end

-- An icon in the Situational row (Reminders.lua) while the aura is up, taking no room while it isn't: a container
-- hanging from `anchor`'s top right corner by that corner only, so Blizzard sizes it from its one group and it grows
-- left. Up: `size` + `spacing` + 1 wide (the icon in its right part, the gap to the next icon on its left); down: an
-- empty layout, 1 x 1. The row's next item hangs from the container's top left corner, 1 to the right, so it sits
-- exactly one slot further left while the aura is up and in this item's place while it isn't. `alpha` (optional):
-- the icon's own opacity. Returns the container.
function A.AddRowIcon(unit, anchor, key, filter, idSet, size, spacing, alpha)
  local ok, container = pcall(CreateFrame, "AuraContainer", nil, anchor, "CustomAuraContainerTemplate")
  if not ok or not container or not container.AddAuraGroup then
    P:Print("Blizzard's aura display isn't available on this client; auras can't be shown.")
    return nil
  end
  container:SetPoint("TOPRIGHT", anchor, "TOPRIGHT")
  pcall(container.SetUnit, container, unit)
  pcall(container.SetFlowLayoutAnchorPoint, container, "TOPRIGHT")
  local left = AnchorUtil and AnchorUtil.FlowDirection and AnchorUtil.FlowDirection.Left or -1
  local down = AnchorUtil and AnchorUtil.FlowDirection and AnchorUtil.FlowDirection.Down or -1
  pcall(container.SetFlowLayoutGrowthDirection, container, left, down)
  local width = size + spacing + 1
  local added, err = pcall(container.AddAuraGroup, container, key, filter, {
    maxFrameCount = 1,
    initializeFrame = function(b) P:Call("row icon " .. key, StyleIcon, b, size, width, alpha) end,
    candidateFilters = { includeSpellIDs = idSet },
    layout = { elementWidth = width, elementHeight = size },
  })
  if not added then
    pcall(container.Hide, container)
    P:Print("the game refused the display for " .. key .. ": " .. tostring(err))
    return nil
  end
  pcall(container.SetEnabled, container, true)
  return container
end

-- A missing icon: what draw(clip) creates inside a clipping frame shows only while no aura matching `filter` and
-- `idSet` is on `unit`. Nothing reads the aura; Blizzard's layout does it, also in combat:
--   * an invisible aura group (its buttons draw nothing) in a container pinned to `holder` by its top left corner
--     only, so Blizzard sizes the container from the group: next to nothing with the aura absent, `size` + 1 + 2 x
--     `margin` wide with it present;
--   * a clip from the container's right edge to `holder`'s right edge (plus `margin` around, for borders). Absent:
--     the clip spans the holder and its content shows. Present: the container's right edge reaches the holder's,
--     the clip has no width and its content is hidden.
-- Idea from ForeverAuras' "Aura(s) Missing" (SecretAuraSingle.lua: GPLv2, so the idea only, no code taken).
-- Frames anchored to a container with an aura group must opt out of untrusted layout scripts
-- (DisableUntrustedLayoutScriptsTemplate, Blizzard_SharedXMLBase/ForbiddenAspectTemplates.xml), so the clip uses
-- that template, and draw() creates its content in the clip (never re-parented into it). Returns container, clip.
-- A container pinned to `holder` by its top left corner (plus `x`, `y`) holding one invisible aura group:
-- Blizzard sizes it `width` x `height` while an aura matching `filter` and `idSet` is on `unit`, next to nothing
-- without one. Returns the container, or nil.
local function SizingContainer(unit, holder, key, filter, idSet, width, height, x, y)
  local ok, container = pcall(CreateFrame, "AuraContainer", nil, holder, "CustomAuraContainerTemplate")
  if not ok or not container or not container.AddAuraGroup then
    P:Print("Blizzard's aura display isn't available on this client; auras can't be shown.")
    return nil
  end
  container:SetPoint("TOPLEFT", holder, "TOPLEFT", x or 0, y or 0)
  pcall(container.SetUnit, container, unit)
  local added, err = pcall(container.AddAuraGroup, container, key, filter, {
    maxFrameCount = 1,
    candidateFilters = { includeSpellIDs = idSet },
    layout = { elementWidth = width, elementHeight = height },
    initializeFrame = function(b)
      pcall(b.EnableMouse, b, false)
      pcall(b.SetSize, b, width, height)
      HideDefaultIcon(b)
    end,
  })
  if not added then
    pcall(container.Hide, container)
    P:Print("the game refused the display for " .. key .. ": " .. tostring(err))
    return nil
  end
  pcall(container.SetEnabled, container, true)
  return container
end

function A.AddMissingIcon(unit, holder, key, filter, idSet, size, margin, draw)
  local container = SizingContainer(unit, holder, key, filter, idSet, size + 1 + 2 * margin, size)
  if not container then return nil end
  local clip = CreateFrame("Frame", nil, holder, "DisableUntrustedLayoutScriptsTemplate")
  clip:SetClipsChildren(true)
  clip:EnableMouse(false)
  clip:SetPoint("TOPLEFT", container, "TOPRIGHT", -1 - margin, margin)
  clip:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", margin, -margin)
  clip:SetFrameLevel(holder:GetFrameLevel() + 1)
  draw(clip)
  return container, clip
end

-- The reverse of a missing icon: what draw(clip) creates inside a clipping frame shows only while an aura matching
-- `filter` and `idSet` is on `unit`, within `holder`'s rectangle (`width` x `height`). The sizing container starts
-- one pixel left of and above `holder` and is one pixel bigger than it while the aura is present; the clip covers the
-- container less that pixel, so it is exactly `holder` with the aura present and has no size without it. Same rules
-- as AddMissingIcon: the clip uses DisableUntrustedLayoutScriptsTemplate, and draw() creates its content in it.
-- Returns container, clip.
function A.AddPresentClip(unit, holder, key, filter, idSet, width, height, draw)
  local container = SizingContainer(unit, holder, key, filter, idSet, width + 1, height + 1, -1, 1)
  if not container then return nil end
  local clip = CreateFrame("Frame", nil, holder, "DisableUntrustedLayoutScriptsTemplate")
  clip:SetClipsChildren(true)
  clip:EnableMouse(false)
  clip:SetPoint("TOPLEFT", container, "TOPLEFT", 1, -1)
  clip:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT")
  clip:SetFrameLevel(holder:GetFrameLevel() + 1)
  draw(clip)
  return container, clip
end

-- Switches a container's slots and rows off (before rebuilding with new settings).
function A.Clear(container)
  if not container then return end
  pcall(container.SetEnabled, container, false)
  pcall(container.Hide, container)
end

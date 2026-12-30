-- Procable: reticles. Arcs left and right of your character (the centre anchor) that drain as a buff runs down
-- (the "arc" look). The arc textures are Procable's own (Media/ReticleArc*.tga, drawn by
-- plan/tools/make_arcs.py); each arc is a vertical status bar using that texture, so the game reveals it from the
-- bottom up: full at the top, draining downwards.
--
-- Three kinds:
--   stack arc   the buff's stack count (Inner Fire's charges). Blizzard's "application bar": the game sets the bar
--               from 0 to the maximum and to the current stacks itself, also in combat. Shown while the buff is up.
--   segment arc a buff of up to four stacks you build and spend (Eclipse): the stack arc in four pieces, over faint
--               empty pieces of Procable's own that stay while the buff is gone (the module decides when the whole
--               arc shows). With it, both optional and filled by the game too: a thin arc on its outer edge that
--               drains with the buff's time left (Blizzard's "duration bar") and the seconds left as a number below.
--   absorb arc  a shield's remaining absorb (Power Word: Shield, a Voidwalker's Sacrifice): full when the shield
--               lands, draining as it absorbs. Its 100% is your total absorb at the moment a shield lands (a sign of
--               the shield and a change of the total in the same moment; see "Signs of a landing" below), its value
--               your total absorb now; both are hidden values, handed to the bar unread (addon code can't do
--               arithmetic on them; the bar does the division). Before any landing is seen, the 100% is your maximum
--               health, as Shadowed Unit Frames scales its absorb bar. Read the way SUF reads it: the game's heal
--               prediction calculator, on the absorb and health events, plus every half second during fights (SUF's
--               "safety ticker": the events don't always come). The bar is Procable's own frame, never inside one
--               of the game's aura buttons: the game denies addon code access to an aura button and what's in it
--               while auras are hidden (DenyTaintedAccessWhenAurasAreSecret, applied after initializeFrame:
--               Blizzard_AuraContainerFrameProviders.lua), so a bar there can't be set in combat. It shows only
--               while the arc's own shield is on you: it sits in a clip that Blizzard's aura display sizes from that
--               shield (P.Auras.AddPresentClip). Limit: the game gives one total for all absorbs on you.
-- Settings: the profile's `reticle` (distance, height, width); each arc has its own on/off, colour and opacity
-- (Power Word: Shield for every class: Shield.lua).

local _, P = ...

local R = {}
P.Reticle = R

local TEXTURE = "Interface\\AddOns\\Procable\\Media\\ReticleArc"
local absorbArcs = {}  -- every absorb arc: { state, holder, container, bar }

-- An arc on `parent`, placed beside the centre anchor. side: -1 left, 1 right. color { r, g, b } and alpha: each
-- arc's own settings (colour and opacity per arc); trackAlpha: the opacity of the dark arc
-- behind it, which shows where the arc has drained (its own setting, 0.35 by default). template: for a bar inside a
-- clip.
function R.MakeArc(parent, side, color, alpha, trackAlpha, template)
  local gap, height, width = P:Get("reticle.gap"), P:Get("reticle.height"), P:Get("reticle.width")
  local file = TEXTURE .. (side < 0 and "Left" or "Right")
  local bar = CreateFrame("StatusBar", nil, parent, template)
  bar:SetOrientation("VERTICAL")
  bar:SetStatusBarTexture(file)
  bar:SetStatusBarColor(color[1], color[2], color[3], alpha or 1)
  bar:SetSize(width, height)
  bar:ClearAllPoints()
  bar:SetPoint("CENTER", P.anchor, "CENTER", side * gap, 0)
  local track = bar:CreateTexture(nil, "BACKGROUND")
  track:SetAllPoints()
  track:SetTexture(file)
  track:SetVertexColor(0, 0, 0, trackAlpha or 0.35)
  return bar
end

-- A module's frame for its arcs (state.reticleHolder; the module shows or hides its arcs with its opacity).
local function Holder(state)
  state.reticleHolder = state.reticleHolder or CreateFrame("Frame", nil, P.anchor)
  state.reticleHolder:SetSize(1, 1)
  state.reticleHolder:ClearAllPoints()
  state.reticleHolder:SetPoint("CENTER", P.anchor, "CENTER", 0, 0)
  return state.reticleHolder
end

-- A container on you for a module's stack arcs (the module keeps it in state.reticleContainer).
local function Container(state)
  Holder(state)
  if not state.reticleContainer then
    state.reticleContainer = P.Auras.NewContainer("player", state.reticleHolder)
  end
  return state.reticleContainer
end

-- Clears a module's arcs before it rebuilds them.
function R.Clear(state)
  P.Auras.Clear(state.reticleContainer)
  state.reticleContainer = nil
  if state.reticleTrack then state.reticleTrack:Hide() end
  for i = #absorbArcs, 1, -1 do
    local arc = absorbArcs[i]
    if arc.state == state then
      P.Auras.Clear(arc.container)
      arc.holder:Hide()
      table.remove(absorbArcs, i)
    end
  end
end

function R.StackArc(state, key, side, ids, filter, maxStacks, color, alpha, trackAlpha)
  local container = Container(state)
  if not container then return end
  P.Auras.AddStackBarSlot(container, key, filter, ids, state.reticleHolder, maxStacks,
    function(button) return R.MakeArc(button, side, color, alpha, trackAlpha) end)
end

-- The textures' measures (plan/tools/make_arcs.py): their width, how far out the timer arc's bar moves, and how far
-- from the texture's middle the arc's lower end is (towards your character).
local TEXTURE_WIDTH, TIMER_SHIFT, FOOT = 64, 9, 22
local NUMBER_SIZE = 18

-- opts: color, alpha, trackAlpha (the empty pieces); timerColor: the thin timer arc's colour (nil: no timer arc);
-- numberColor: the countdown number's (nil: no number), numberSeconds: from how many seconds left (nil: always).
function R.SegmentArc(state, key, side, ids, filter, opts)
  local container = Container(state)
  if not container then return end
  local gap, height, width = P:Get("reticle.gap"), P:Get("reticle.height"), P:Get("reticle.width")
  local suffix = side < 0 and "Left" or "Right"
  local holder = state.reticleHolder
  -- The empty pieces: on the holder itself, so below the game's button and the bars in it.
  local track = state.reticleTrack or holder:CreateTexture(nil, "BACKGROUND")
  state.reticleTrack = track
  track:SetTexture(TEXTURE .. "4" .. suffix)
  track:SetVertexColor(0, 0, 0, opts.trackAlpha)
  track:SetSize(width, height)
  track:ClearAllPoints()
  track:SetPoint("CENTER", P.anchor, "CENTER", side * gap, 0)
  track:Show()
  local function Bar(button, texture, color, x)
    local bar = CreateFrame("StatusBar", nil, button)
    bar:SetOrientation("VERTICAL")
    bar:SetStatusBarTexture(TEXTURE .. texture .. suffix)
    bar:SetStatusBarColor(color[1], color[2], color[3], opts.alpha)
    bar:SetSize(width, height)
    bar:SetPoint("CENTER", P.anchor, "CENTER", side * x, 0)
    return bar
  end
  P.Auras.AddStackBarSlot(container, key, filter, ids, holder, 4, function(button)
    -- The button covers the arcs and the number, so everything it shows is inside it.
    local shift = TIMER_SHIFT * width / TEXTURE_WIDTH
    button:ClearAllPoints()
    button:SetSize(width + 2 * shift, height + NUMBER_SIZE + 8)
    button:SetPoint("TOP", P.anchor, "CENTER", side * gap, height / 2)
    if opts.timerColor then
      local timer = Bar(button, "Timer", opts.timerColor, gap + shift)
      pcall(button.SetDurationBar, button, timer, { direction = Enum.StatusBarTimerDirection.RemainingTime })
    end
    if opts.numberColor then
      local number = button:CreateFontString(nil, "OVERLAY")
      number:SetFont(STANDARD_TEXT_FONT, NUMBER_SIZE, "OUTLINE")
      number:SetTextColor(opts.numberColor[1], opts.numberColor[2], opts.numberColor[3], opts.alpha)
      number:SetPoint("TOP", P.anchor, "CENTER", side * (gap - FOOT * width / TEXTURE_WIDTH), -height / 2 - 2)
      local formatter = P.Auras.SecondsFormatter(opts.numberSeconds)
      if formatter then pcall(button.SetDurationText, button, number, { textFormatter = formatter }) end
    end
    return Bar(button, "4", opts.color, gap)
  end)
end

---------------------------------------------------------------------------
-- Absorb arcs (events, and a half-second refresh during fights)
---------------------------------------------------------------------------

-- Your total damage absorb and maximum health (both maybe hidden), as SUF reads them: the game's heal prediction
-- calculator, filled for you in one call (modules/incabsorb.lua, incheal.lua PopulateCalculator).
local calculator
local function Read()
  if calculator == nil then
    local ok, made = pcall(function() return CreateUnitHealPredictionCalculator() end)
    calculator = ok and made or false
  end
  if not calculator or not pcall(UnitGetDetailedHealPrediction, "player", "player", calculator) then return end
  local okAbsorbs, absorbs = pcall(calculator.GetTotalDamageAbsorbs, calculator)
  local okHealth, maxHealth = pcall(calculator.GetMaximumHealth, calculator)
  if okAbsorbs and okHealth and absorbs ~= nil and maxHealth ~= nil then return absorbs, maxHealth end
end

-- For the debug companion: bar writes the game refused since it last asked, and the first refusal's message.
local refused = { count = 0 }
function R.DebugRefused()
  local r = refused
  refused = { count = 0 }
  return r.count, r.message
end

-- The arc's 100%: your total absorb when the latest shield landed (maybe hidden; the bar does the division, addon
-- code can't do arithmetic on hidden values). Until a landing is seen, your maximum health (SUF's scale).
local absorb = {}  -- top; changedAt / markedAt, markHow / landedAt: the latest absorb change, sign, landing

local function Update()
  if #absorbArcs == 0 then return end
  local absorbs, maxHealth = Read()
  if absorbs == nil then return end
  local top = absorb.top
  if top == nil then top = maxHealth end
  for _, arc in ipairs(absorbArcs) do
    local okRange, rangeErr = pcall(arc.bar.SetMinMaxValues, arc.bar, 0, top)
    local okValue, valueErr = pcall(arc.bar.SetValue, arc.bar, absorbs)
    if not (okRange and okValue) then
      refused.count = refused.count + 1
      refused.message = refused.message or tostring(okRange and valueErr or rangeErr)
    end
  end
end

-- A shield landed (both signs are in, so the total includes it): the total now is the arc's 100%.
local function Landed(how)
  absorb.landedAt = GetTime()
  local absorbs = Read()
  if absorbs ~= nil then absorb.top = absorbs end
  Update()
  P:Debug("absorbTop", { how = how })
end

-- A shield lands when a sign of it and a change of your total absorb come in the same moment, in either order.
local SAME_MOMENT = 0.2  -- seconds
local function Sign(how)
  local now = GetTime()
  if absorb.landedAt and now - absorb.landedAt <= SAME_MOMENT then return end  -- the same shield's other sign
  if absorb.changedAt and now - absorb.changedAt <= SAME_MOMENT then
    absorb.changedAt = nil
    Landed(how)
  else
    absorb.markedAt, absorb.markHow = now, how
  end
end
local function Changed()
  local now = GetTime()
  if absorb.markedAt and now - absorb.markedAt <= SAME_MOMENT then
    absorb.markedAt = nil
    Landed(absorb.markHow)
  else
    absorb.changedAt = now
    Update()
  end
end

-- Whether `spellID` is one of the absorb arcs' shields.
local function IsShield(spellID)
  if spellID == nil or P.IsSecret(spellID) then return false end
  for _, arc in ipairs(absorbArcs) do
    if arc.ids[spellID] then return true end
  end
  return false
end

-- Signs of a landing:
--   * your (or your pet's) cast of a shield spell: readable in combat; the total changing right after means the
--     shield is on you (a shield cast on someone else doesn't change it);
--   * a buff added to you: out of combat the event names it, so only a shield counts; in combat its details are
--     hidden, so any added aura counts (type() reads through hidden values; a hidden detail is never tested).
local function OnCast(_, _, _, spellID)
  if #absorbArcs > 0 and IsShield(spellID) then Sign("cast") end
end
local function OnAura(_, _, info)
  if #absorbArcs == 0 or type(info) ~= "table" then return end
  local added = info.addedAuras
  if type(added) == "nil" then return end
  if P.IsSecret(added) then
    Sign("buff added in combat")
    return
  end
  if type(added) ~= "table" then return end
  for _, aura in ipairs(added) do
    if type(aura) == "table" and IsShield(aura.spellId) then
      Sign("shield added")
      return
    end
  end
end

-- An arc for the absorb shield `ids` (on you, matching `filter`), beside the centre anchor on `side`.
function R.AbsorbArc(state, key, side, ids, filter, color, alpha, trackAlpha)
  local gap, height, width = P:Get("reticle.gap"), P:Get("reticle.height"), P:Get("reticle.width")
  local holder = CreateFrame("Frame", nil, Holder(state))
  holder:SetSize(width, height)
  holder:SetPoint("CENTER", P.anchor, "CENTER", side * gap, 0)
  local arc = { state = state, holder = holder, ids = ids }
  arc.container = P.Auras.AddPresentClip("player", holder, key, filter, ids, width, height, function(clip)
    arc.bar = R.MakeArc(clip, side, color, alpha, trackAlpha, "DisableUntrustedLayoutScriptsTemplate")
    arc.bar:SetMinMaxValues(0, 1)
    arc.bar:SetValue(0)
  end)
  if not arc.container then
    holder:Hide()
    return
  end
  absorbArcs[#absorbArcs + 1] = arc
  Update()
  P:Debug("absorbSetup", { key = key, calculator = calculator and true or false })
end

-- SUF's safety ticker: during fights, a refresh every half second while an absorb arc exists.
local REFRESH = 0.5
local ticker
local function StartRefresh()
  if ticker or #absorbArcs == 0 then return end
  ticker = C_Timer.NewTicker(REFRESH, Update)
end
local function StopRefresh()
  if ticker then
    ticker:Cancel()
    ticker = nil
  end
  Update()
end

P:OnUnit("UNIT_ABSORB_AMOUNT_CHANGED", "player", Changed)
P:OnUnit("UNIT_AURA", "player", OnAura)
P:OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", OnCast)
P:OnUnit("UNIT_SPELLCAST_SUCCEEDED", "pet", OnCast)
P:OnUnit("UNIT_HEALTH", "player", Update)
P:OnUnit("UNIT_MAXHEALTH", "player", Update)
P:On("PLAYER_REGEN_DISABLED", StartRefresh)
P:On("PLAYER_REGEN_ENABLED", StopRefresh)

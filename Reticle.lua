-- Procable: reticles. Arcs left and right of your character (the centre anchor) that drain as a buff runs down
-- (decided 2026-11-26: the "arc" look). The arc textures are Procable's own (Media/ReticleArc*.tga, drawn by
-- plan/tools/make_arcs.py); each arc is a vertical status bar using that texture, so the game reveals it from the
-- bottom up: full at the top, draining downwards.
--
-- Two kinds:
--   stack arc   the buff's stack count (Inner Fire's charges). Blizzard's "application bar": the game sets the bar
--               from 0 to the maximum and to the current stacks itself, also in combat. Shown while the buff is up.
--   absorb arc  a shield's remaining absorb (Power Word: Shield, a Voidwalker's Sacrifice). Visibility: the arc
--               sits on Blizzard's aura button for the shield, so it only shows while the shield is up. Fill: the
--               game's total absorb on you (UnitGetTotalAbsorbs), hidden in combat, handed to the bar unread on
--               every "absorb changed" event (UNIT_ABSORB_AMOUNT_CHANGED; no polling). The arc's top is the amount
--               when a shield lands, from anyone (2026-11-28: it was only set by your own cast, so another Priest's
--               shield left the arc full): out of combat, when the readable total rises; in combat, the total in
--               the same moment a buff is added to you (the hidden total can't be compared). Limit: the game gives
--               one total for all absorb shields on you.
-- Settings: the profile's `reticle` (distance, height, width); each arc has its own on/off, colour and opacity
-- (Power Word: Shield for every class: Shield.lua).

local _, P = ...

local R = {}
P.Reticle = R

local TEXTURE = "Interface\\AddOns\\Procable\\Media\\ReticleArc"
local absorbArcs = {}  -- every absorb arc: { state, bar }
local absorb = {}  -- the shield's top and the latest total (both maybe hidden), shared by every absorb arc

-- An arc on `parent` (one of the game's aura buttons), placed beside the centre anchor. side: -1 left, 1 right.
-- color { r, g, b } and alpha: each arc's own settings (2026-11-27, the author: colour and opacity per arc).
function R.MakeArc(parent, side, color, alpha)
  local gap, height, width = P:Get("reticle.gap"), P:Get("reticle.height"), P:Get("reticle.width")
  local file = TEXTURE .. (side < 0 and "Left" or "Right")
  local bar = CreateFrame("StatusBar", nil, parent)
  bar:SetOrientation("VERTICAL")
  bar:SetStatusBarTexture(file)
  bar:SetStatusBarColor(color[1], color[2], color[3], alpha or 1)
  bar:SetSize(width, height)
  bar:ClearAllPoints()
  bar:SetPoint("CENTER", P.anchor, "CENTER", side * gap, 0)
  local track = bar:CreateTexture(nil, "BACKGROUND")
  track:SetAllPoints()
  track:SetTexture(file)
  track:SetVertexColor(0, 0, 0, 0.35)
  return bar
end

-- A container on you for a module's arcs (the module keeps it in state.reticleContainer).
local function Container(state)
  state.reticleHolder = state.reticleHolder or CreateFrame("Frame", nil, P.anchor)
  state.reticleHolder:SetSize(1, 1)
  state.reticleHolder:ClearAllPoints()
  state.reticleHolder:SetPoint("CENTER", P.anchor, "CENTER", 0, 0)
  if not state.reticleContainer then
    state.reticleContainer = P.Auras.NewContainer("player", state.reticleHolder)
  end
  return state.reticleContainer
end

-- Clears a module's arcs before it rebuilds them.
function R.Clear(state)
  P.Auras.Clear(state.reticleContainer)
  state.reticleContainer = nil
  for i = #absorbArcs, 1, -1 do
    if absorbArcs[i].state == state then table.remove(absorbArcs, i) end
  end
end

function R.StackArc(state, key, side, ids, filter, maxStacks, color, alpha)
  local container = Container(state)
  if not container then return end
  P.Auras.AddStackBarSlot(container, key, filter, ids, state.reticleHolder, maxStacks,
    function(button) return R.MakeArc(button, side, color, alpha) end)
end

local function Fill(bar)
  if absorb.top ~= nil then pcall(bar.SetMinMaxValues, bar, 0, absorb.top) end
  if absorb.value ~= nil then pcall(bar.SetValue, bar, absorb.value) end
end

function R.AbsorbArc(state, key, side, ids, filter, color, alpha)
  local container = Container(state)
  if not container then return end
  local arc = { state = state }
  local ok, err = pcall(container.AddAuraSlot, container, key, filter, {
    initializeFrame = function(button)
      P:Call("absorb arc " .. key, function()
        pcall(button.EnableMouse, button, false)
        if type(button.GetIcon) == "function" then
          local okIcon, icon = pcall(button.GetIcon, button)
          if okIcon and icon and icon.Hide then pcall(icon.Hide, icon) end
        end
        pcall(button.ClearAllPoints, button)
        pcall(button.SetAllPoints, button, state.reticleHolder)
        arc.bar = R.MakeArc(button, side, color, alpha)
        arc.bar:SetMinMaxValues(0, 1)
        arc.bar:SetValue(0)
        Fill(arc.bar)
      end)
    end,
    candidateFilters = { includeSpellIDs = ids },
  })
  if not ok then
    P:Print("the game refused the display for " .. key .. ": " .. tostring(err))
    return
  end
  absorbArcs[#absorbArcs + 1] = arc
end

---------------------------------------------------------------------------
-- Absorb updates (events only)
---------------------------------------------------------------------------

local function TotalAbsorbs()
  local ok, value = pcall(UnitGetTotalAbsorbs, "player")
  if ok then return value end
end

local function SetTop(value, how)
  absorb.top = value
  for _, arc in ipairs(absorbArcs) do
    if arc.bar then Fill(arc.bar) end
  end
  -- For the debug companion: how each top was found, and whether the total was hidden then.
  P:Debug("absorbTop", { how = how, hidden = P.IsSecret(value) })
end

local SAME_MOMENT = 0.2  -- seconds: a buff added and the total changing count as one shield landing

local function OnAbsorbChanged()
  if #absorbArcs == 0 then return end
  local value = TotalAbsorbs()
  if value == nil then return end
  local now = GetTime()
  absorb.value, absorb.changedAt = value, now
  local landed = absorb.addedAt ~= nil and now - absorb.addedAt <= SAME_MOMENT
  if not P.IsSecret(value) then
    -- Readable (out of combat): a rise is a new shield. `plain` is the last readable total, unknown after a
    -- hidden one (a fight), so the first readable total after a fight doesn't count as a rise.
    if absorb.plain ~= nil then
      if value > absorb.plain then SetTop(value, "rise") end
    elseif landed or absorb.top == nil then
      SetTop(value, landed and "buff added" or "first seen")
    end
    absorb.plain = value
  else
    absorb.plain = nil
    if landed then
      SetTop(value, "buff added")
    elseif absorb.top == nil then
      SetTop(value, "first seen")
    end
  end
  for _, arc in ipairs(absorbArcs) do
    if arc.bar then pcall(arc.bar.SetValue, arc.bar, value) end
  end
end

-- A buff added to you (also in combat, where which one is hidden): if the total changed in the same moment, that
-- change was a shield landing (the two events may come in either order).
local function OnAura(_, _, info)
  if #absorbArcs == 0 then return end
  local added = info == nil or info.isFullUpdate or (type(info.addedAuras) == "table" and #info.addedAuras > 0)
  if not added then return end
  local now = GetTime()
  absorb.addedAt = now
  if absorb.changedAt and now - absorb.changedAt <= SAME_MOMENT and P.IsSecret(absorb.value) then
    SetTop(absorb.value, "buff added")
  end
end

P:OnUnit("UNIT_ABSORB_AMOUNT_CHANGED", "player", OnAbsorbChanged)
P:OnUnit("UNIT_AURA", "player", OnAura)

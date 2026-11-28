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
--               game's total absorb on you (UnitGetTotalAbsorbs), always a hidden value on Forever, handed to the
--               bar unread on every "absorb changed" event (UNIT_ABSORB_AMOUNT_CHANGED; no polling). The arc's top
--               is the amount right after your (or your pet's) cast of the shield. Limits (to confirm in game): the
--               game gives one total for all absorb shields on you, and a shield someone else cast keeps the last
--               top Procable knew.
-- Settings: the profile's `reticle` (distance, height, width); each arc has its own on/off, colour and opacity
-- (Power Word: Shield for every class: Shield.lua).

local _, P = ...

local R = {}
P.Reticle = R

local TEXTURE = "Interface\\AddOns\\Procable\\Media\\ReticleArc"
local absorbArcs = {}  -- every absorb arc: { bar, castNames = { [name] = true }, pending, topSet }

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

-- castNames: names of the spells whose cast puts the shield up (yours or your pet's).
function R.AbsorbArc(state, key, side, ids, filter, color, castNames, alpha)
  local container = Container(state)
  if not container then return end
  local arc = { state = state, castNames = castNames }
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

local function OnAbsorbChanged()
  if #absorbArcs == 0 then return end
  local value = TotalAbsorbs()
  if value == nil then return end
  for _, arc in ipairs(absorbArcs) do
    if arc.bar then
      -- The top: the first amount after a cast of the shield (or the first one ever seen). Never compared:
      -- the value is hidden, the bar just takes it.
      if arc.pending or not arc.topSet then
        pcall(arc.bar.SetMinMaxValues, arc.bar, 0, value)
        arc.pending, arc.topSet = false, true
      end
      pcall(arc.bar.SetValue, arc.bar, value)
    end
  end
end

local function OnCast(_, _, _, spellID)
  if #absorbArcs == 0 or P.IsSecret(spellID) then return end
  local name = P.SpellName(spellID)
  if not name then return end
  for _, arc in ipairs(absorbArcs) do
    if arc.castNames[name] then arc.pending = true end
  end
end

P:OnUnit("UNIT_ABSORB_AMOUNT_CHANGED", "player", OnAbsorbChanged)
P:OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", OnCast)
P:OnUnit("UNIT_SPELLCAST_SUCCEEDED", "pet", OnCast)

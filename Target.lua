-- Procable: the target area, shared by every class. A class gives its spells and a layout:
--   row    its spells in the class's order: a row that keeps that order and closes up when one ends (the "Rows
--          close up" setting, on by default; off: every spell keeps its own fixed slot). No special places: every
--          class's target spells are one row (decided 2026-11-27: fixed places left gaps).
-- Every spell is yours only unless its "anyone's" setting is on (decided 2026-11-26: own by default; Curse of the
-- Elements on by default). Per-spell settings: classes.<CLASS>.target.<key>.enabled / .anyone.

local _, P = ...

local T = {}
P.Target = T

local function Setting(classFile, key, field, default)
  local value = P:Get("classes." .. classFile .. ".target." .. key .. "." .. field)
  if value == nil then return default end
  return value
end

-- Resolves the class's spells: key -> { name, ids, anyone, unit } for every enabled spell the game knows.
-- A spell may say:
--   unit = "player"   it's a buff on you, shown in the target area's order (e.g. Life Tap's, if it has one)
--   listIDs = true    its written IDs count even when yours only: for auras that aren't spells in your spellbook
--                     (a Paladin's Judgement debuffs) and whose names no other class uses
--   knownID = id      only while you know that spell (a passive talent whose debuff isn't in your spellbook:
--                     Shadow Weaving). Passive talents aren't in the spellbook, but the game says they're known
--                     (PsiLab 2026-11-27: Vengeance, IsSpellKnownOrInSpellBook true, IsSpellInSpellBook false)
local function Resolve(classFile, spells)
  local out = {}
  for key, spell in pairs(spells) do
    if Setting(classFile, key, "enabled", spell.enabled ~= false) then
      local anyone = Setting(classFile, key, "anyone", spell.anyone or false)
      local name = P.Spells.Name(spell.nameIDs, anyone)
      -- Yours only: IDs from your spellbook and your own casts. Anyone's: also the written ranks of that name.
      local ids = P.Spells.IDs(name, (anyone or spell.listIDs) and spell.nameIDs or nil)
      if name and next(ids) and (not spell.knownID or P.Spells.KnowsID(spell.knownID)) then
        out[key] = { name = name, ids = ids, anyone = anyone, unit = spell.unit or "target" }
      end
    end
  end
  return out
end

local function Filter(entry)
  local kind = entry.unit == "player" and "HELPFUL" or "HARMFUL"
  return entry.anyone and kind or (kind .. "|PLAYER")
end

-- state: the module's own table (keeps its containers and holders between builds).
local BuildRow
function T.Build(state, classFile, spells, layout)
  local start = P:Now()
  BuildRow(state, classFile, spells, layout)
  P:BuildPart("target", start)  -- its share of the build, for the debug companion
end

BuildRow = function(state, classFile, spells, layout)
  local size, spacing = P:Get("iconSize"), P:Get("rowSpacing")
  local closingUp = P:Get("closingUp")
  local resolved = Resolve(classFile, spells)
  for key, e in pairs(resolved) do P:Track("target", key, e.ids) end
  local parts = { tostring(size), tostring(spacing), tostring(closingUp), tostring(P:Get("swipe")) }
  local keys = {}
  for key in pairs(resolved) do keys[#keys + 1] = key end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local e = resolved[key]
    parts[#parts + 1] = key .. (e.anyone and "*" or "") .. "=" .. P.Spells.Signature(e.ids)
  end
  local signature = table.concat(parts, ";")
  if signature == state.targetSignature then return end
  state.targetSignature = signature

  for _, container in ipairs(state.targetContainers or {}) do P.Auras.Clear(container) end
  state.targetContainers = {}
  T.containers = state.targetContainers
  state.targetHolders = state.targetHolders or {}
  local area = P.areas.target
  local used = 0
  local function Holder(x, level)
    used = used + 1
    local holder = state.targetHolders[used] or CreateFrame("Frame", nil, area)
    state.targetHolders[used] = holder
    holder:SetSize(size, size)
    holder:ClearAllPoints()
    holder:SetPoint("LEFT", area, "LEFT", x, 0)
    holder:SetFrameLevel(area:GetFrameLevel() + level)
    holder:Show()
    return holder
  end
  local function Container(unit, holder)
    local container = P.Auras.NewContainer(unit, holder)
    if container then
      pcall(container.SetFrameLevel, container, holder:GetFrameLevel())
      state.targetContainers[#state.targetContainers + 1] = container
    end
    return container
  end

  local x = 0
  local row = {}
  for _, key in ipairs(layout.row or {}) do
    if resolved[key] then row[#row + 1] = key end
  end
  if #row > 0 then
    if closingUp then
      local rowFrame = Holder(x, 5)
      rowFrame:SetSize(#row * (size + spacing), size)
      local container = Container("target", rowFrame)
      if container then
        -- One group per spell, in the class's order: a spell that isn't up takes no space (see AddIconGroup).
        for order, key in ipairs(row) do
          P.Auras.AddIconGroup(container, "procable_" .. classFile .. "_row_" .. key, Filter(resolved[key]),
            resolved[key].ids, size, spacing, order)
        end
      end
    else
      for _, key in ipairs(row) do
        local holder = Holder(x, 5)
        local container = Container("target", holder)
        if container then
          P.Auras.AddIconSlot(container, "procable_" .. classFile .. "_slot_" .. key, Filter(resolved[key]),
            resolved[key].ids, holder, size)
        end
        x = x + size + spacing
      end
    end
  end
  for i = used + 1, #state.targetHolders do state.targetHolders[i]:Hide() end
end

-- A new target: Blizzard's containers don't follow target changes on their own (they only fully refresh on combat
-- start/end, zoning and faction or flag changes: Blizzard_CustomAuraContainer.lua, FullAuraRefreshEvents), so
-- without this they keep the previous target's auras, e.g. its Lacerate stacks on the next enemy. UpdateAllAuras
-- is the container's public refresh "for external events ... (e.g. target changes)" (Blizzard_AuraContainer.lua);
-- it only marks the container for a full rebuild, which the game does in its own code, also in combat.
P:On("PLAYER_TARGET_CHANGED", function()
  for _, container in ipairs(T.containers or {}) do pcall(container.UpdateAllAuras, container) end
end)

local FROM_OTHERS_COLUMN = 260
local FROM_OTHERS_TIP = "Also shows it when another player put it on, not only you (e.g. another Warlock's Curse "
  .. "of the Elements)."

-- The class page's part for its target spells: column headers "Track debuff" and "From others (?)" (by request: one
-- header, not the same label on every line; the header's tooltip explains it), then per spell a checkbox with its
-- name and, on the same line under "From others", a plain checkbox.
function T.Options(L, classFile, spells, order)
  L:ColumnHeads("Track debuff", "From others", FROM_OTHERS_TIP, FROM_OTHERS_COLUMN)
  for _, key in ipairs(order) do
    local spell = spells[key]
    local name = P.Spells.Name(spell.nameIDs) or spell.label or key
    L:Check(name, nil, function() return Setting(classFile, key, "enabled", spell.enabled ~= false) end, function(on)
      P:Set("classes." .. classFile .. ".target." .. key .. ".enabled", on)
      P:BuildClass()
    end)
    L:Check("", nil,
      function() return Setting(classFile, key, "anyone", spell.anyone or false) end, function(on)
        P:Set("classes." .. classFile .. ".target." .. key .. ".anyone", on)
        P:BuildClass()
      end, FROM_OTHERS_COLUMN)
  end
end

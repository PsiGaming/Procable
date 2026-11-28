-- Procable: spells by name. A class module names the spells it tracks; the game supplies their IDs.
--
-- Every spell entry has one or more "name IDs": spell IDs used only to ask the game for the spell's (localized)
-- name. The IDs Procable actually tracks then come from:
--   * the character's own spellbook (every item with that name), so another class's spell of the same name (a
--     Warrior's Lacerate) never gets in;
--   * every rank seen on this character: its own casts of that name, and out of combat its buffs and its target's
--     debuffs of that name (saved, so the next fight knows them).
-- Name IDs written in the class modules are each spell's rank 1 from original Vanilla unless noted (from memory,
-- not yet confirmed for Forever: if Forever doesn't know one, that entry stays empty; PsiLab's Procable module
-- collects Forever's real data). A rank Procable learns while in combat is used from the next rebuild (after the
-- fight), because Blizzard's displays can't be changed in combat.

local _, P = ...

local S = {}
P.Spells = S

-- name -> "own" or "any", for learning: every name a module asked about; "any" when it is tracked from anyone
-- (Curse of the Elements), so other casters' ranks of it are learned too. For "own" names only ranks you cast or
-- applied are learned, so another class's spell of the same name (a Warrior's Lacerate) never gets in.
local tracked = {}

-- The spell's name from its name IDs (first one the client knows), or nil. `anyone`: tracked from any caster.
function S.Name(nameIDs, anyone)
  for _, id in ipairs(nameIDs) do
    local name = P.SpellName(id)
    if name then
      if anyone then tracked[name] = "any" else tracked[name] = tracked[name] or "own" end
      return name
    end
  end
end

-- Spellbook: name -> { [spellID] = true }, read once per SPELLS_CHANGED.
local book
local function Spellbook()
  if book then return book end
  book = {}
  if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines) then return book end
  local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
  for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
    local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
    if type(line) == "table" then
      for index = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
        local ok, item = pcall(C_SpellBook.GetSpellBookItemInfo, index, bank)
        if ok and type(item) == "table" and type(item.spellID) == "number" then
          -- Filed under the ID's own name, not the name the spellbook shows: an entry can show another spell than
          -- its ID (a form or talent replacing it), and the ID would then be tracked as the wrong spell (seen
          -- 2026-11-27: Lacerate's icon showing for a Rip).
          local name = P.SpellName(item.spellID) or item.name
          if type(name) == "string" then
            book[name] = book[name] or {}
            book[name][item.spellID] = true
          end
        end
      end
    end
  end
  return book
end

P:On("SPELLS_CHANGED", function() book = nil end)

-- True when the character has a spell of that name in its spellbook.
function S.Knows(name)
  return name ~= nil and Spellbook()[name] ~= nil
end

-- Your spec: the position (1-3) of the talent tree with the most points, or nil (none spent, or unreadable).
-- Trees by position: Forever's own order (the Paladin's in game, PsiLab 2026-11-23; every class's confirmed by the
-- author, 2026-11-27).
function S.SpecIndex()
  if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits) then return nil end
  local configID = C_ClassTalents.GetActiveConfigID()
  if type(configID) ~= "number" then return nil end
  local info = C_Traits.GetConfigInfo(configID)
  local treeID = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
  if type(treeID) ~= "number" then return nil end
  local groups = C_Traits.GetGroupDisplayInfoByTreeID(treeID)
  local byGroup, groupIDs = {}, {}
  for _, g in ipairs(type(groups) == "table" and groups or {}) do
    if type(g) == "table" and type(g.groupID) == "number" and type(g.orderIndex) == "number" then
      byGroup[g.groupID] = { position = g.orderIndex + 1, points = 0 }
      groupIDs[#groupIDs + 1] = g.groupID
    end
  end
  local spent = C_Traits.GetGroupCurrencyInfo(configID, groupIDs)
  for _, s in ipairs(type(spent) == "table" and spent or {}) do
    local tree = type(s) == "table" and byGroup[s.traitNodeGroupID]
    local currency = tree and type(s.currencyInfos) == "table" and s.currencyInfos[1]
    if type(currency) == "table" and type(currency.spent) == "number" then tree.points = tree.points + currency.spent end
  end
  local best
  for _, tree in pairs(byGroup) do
    if tree.points > 0 and (not best or tree.points > best.points) then best = tree end
  end
  return best and best.position
end

-- Whether you know this spell ID, also a passive talent (not in the spellbook).
function S.KnowsID(spellID)
  if not (C_SpellBook and C_SpellBook.IsSpellKnownOrInSpellBook) then return false end
  local ok, known = pcall(C_SpellBook.IsSpellKnownOrInSpellBook, spellID)
  return ok and known == true
end

local function Learned()
  P.char.learned.spells = P.char.learned.spells or {}
  return P.char.learned.spells
end

-- { [spellID] = true } for every ID Procable knows for that name: your spellbook and what was learned. `extraIDs`
-- (only for spells tracked from anyone): IDs that count too when the game gives them the same name, e.g. other
-- ranks of Curse of the Elements another Warlock may cast. Your own spells never take IDs from a written list,
-- because a list can hold another class's spell of the same name.
function S.IDs(name, extraIDs)
  local set = {}
  if not name then return set end
  for id in pairs(Spellbook()[name] or {}) do set[id] = true end
  for id in pairs(Learned()[name] or {}) do set[id] = true end
  for _, id in ipairs(extraIDs or {}) do
    if P.SpellName(id) == name then set[id] = true end
  end
  return set
end

-- A stable text for an ID set (for the modules' "did anything change?" signatures).
function S.Signature(set)
  local list = {}
  for id in pairs(set) do list[#list + 1] = id end
  table.sort(list)
  return table.concat(list, ",")
end

---------------------------------------------------------------------------
-- Learning ranks
---------------------------------------------------------------------------

local function Learn(name, spellID)
  if not (name and tracked[name]) or type(spellID) ~= "number" or P.IsSecret(spellID) then return end
  local learned = Learned()
  learned[name] = learned[name] or {}
  if learned[name][spellID] then return end
  learned[name][spellID] = true
  P:BuildClass()  -- waits for the fight to end if in combat
end

-- Out of combat: ranks of tracked names on `unit`. Only auras you applied, unless the name is tracked from anyone.
local function LearnFromAuras(unit, filter)
  if P.InCombat() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
  for i = 1, 40 do
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
    if not ok or aura == nil then break end
    local name = aura.name
    if not P.IsSecret(name) and tracked[name] then
      local mine = aura.isFromPlayerOrPlayerPet == true
      if mine or tracked[name] == "any" then Learn(name, aura.spellId) end
    end
  end
end

P:OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", function(_, _, _, spellID)
  if not P.IsSecret(spellID) then Learn(P.SpellName(spellID), spellID) end
end)
P:OnUnit("UNIT_AURA", "player", function() LearnFromAuras("player", "HELPFUL") end)
P:On("PLAYER_TARGET_CHANGED", function() LearnFromAuras("target", "HARMFUL") end)
P:OnUnit("UNIT_AURA", "target", function() LearnFromAuras("target", "HARMFUL") end)

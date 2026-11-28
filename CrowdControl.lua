-- Procable: crowd control you cast, in two areas of their own: "Crowd control" (what disables the target or holds
-- it in place) and "Slows" (decided 2026-11-27; plan/DESIGN.md §13).
--
-- How (modelled on MageProcs' Polymorph timer, ideas only): one Blizzard aura display per unit that can carry your
-- CC: your target, your focus and every enemy nameplate. Each is filtered to your class's CC spells, cast by you or
-- your pet. The game shows an icon while the CC is really there, counts its time down and drops it when it ends,
-- breaks or never landed; Procable never guesses with timers. All the units' displays sit on top of each other in
-- the area, so the same spell on several enemies looks like one icon.
-- Each unit's display is a row that closes up and grows LEFT from the area's primary spot (its right edge; the
-- author's choice); one aura group per unit and category, so the game orders two CCs on one enemy (see AddUnit).
-- Known limit: two different CCs on two different enemies at
-- the same time share the primary spot, so one covers the other (rare: usually one CC per target).
-- The game doesn't tell a display in combat that a nameplate moved to another enemy or that a target changed, so
-- Procable asks it to refresh (UpdateAllAuras) on those events; a nameplate that goes away, or a target or focus
-- that dies, switches its display off (our own frame's opacity, fine in combat).
-- Enemy nameplates must be on for enemies you don't target (with them off the game has no nameplate units at all):
-- Procable says so once per character and the General page has the switch; it never changes the setting itself.
--
-- Spell IDs: Forever's own (the game client's tables via wago.tools, product wowf, 2026-11-27); the tracked IDs are
-- your spellbook's and these written ranks of the same name (others never get in: the display only shows your own
-- auras). Mind Control is followed on the Priest's own aura (one of its effects is on the caster; the controlled
-- enemy may count as friendly, where debuffs can't be matched). Subjugate Demon isn't tracked: all its effects are
-- on the demon, which turns friendly.

local _, P = ...

local CC = {}
P.CrowdControl = CC

local NAMEPLATES = 40
local LISTS = {
  PALADIN = {
    cc = {
      { key = "hammerOfJustice", nameIDs = { 853, 5588, 5589, 10308 } },
      { key = "repentance", nameIDs = { 20066 } },
      { key = "turnUndead", nameIDs = { 2878, 5627, 10326 } },
    },
    slows = {},
  },
  WARLOCK = {
    cc = {
      { key = "fear", nameIDs = { 5782, 6213, 6215 } },
      { key = "howlOfTerror", nameIDs = { 5484, 17928 } },
      { key = "deathCoil", nameIDs = { 6789, 17925, 17926 } },
      { key = "banish", nameIDs = { 710, 18647 } },
      { key = "seduction", nameIDs = { 6358 }, pet = true },  -- the Succubus's: not in your spellbook
    },
    slows = {
      { key = "curseOfExhaustion", nameIDs = { 18223 } },
    },
  },
  PRIEST = {
    cc = {
      { key = "psychicScream", nameIDs = { 8122, 8124, 10888, 10890 } },
      { key = "shackleUndead", nameIDs = { 9484, 9485, 10955 } },
      { key = "mindControl", nameIDs = { 605, 10911, 10912 }, onCaster = true },
      { key = "chastise", nameIDs = { 1277331, 1277332, 1277333, 1277334, 1277335 } },
      { key = "confoundingFlash", nameIDs = { 1277455 } },
      { key = "silence", nameIDs = { 15487 } },  -- Shadow talent, 5 s (Method's Forever Shadow talents page)
    },
    slows = {
      { key = "mindFlay", nameIDs = { 15407, 17311, 17312, 17313, 17314, 18807 } },
    },
  },
  DRUID = {
    cc = {
      { key = "hibernate", nameIDs = { 2637, 18657, 18658 } },
      { key = "entanglingRoots", nameIDs = { 339, 1062, 5195, 5196, 9852, 9853 } },
      { key = "bash", nameIDs = { 5211, 6798, 8983 } },
      { key = "pounce", nameIDs = { 9005, 9823, 9827 } },
    },
    slows = {},
  },
  HUNTER = {
    cc = {
      -- Freezing Trap's debuff has the trap's own name on Forever ("Freezing Trap", not "... Effect").
      { key = "freezingTrap", nameIDs = { 3355, 14308, 14309, 1294353 } },
      { key = "scareBeast", nameIDs = { 1513, 14326, 14327 } },
      { key = "wyvernSting", nameIDs = { 24335, 26180, 1215753 } },
      { key = "scatterShot", nameIDs = { 19503 } },
      { key = "intimidation", nameIDs = { 24394 } },
      { key = "counterattack", nameIDs = { 19306, 20909, 20910, 1242634 } },
      { key = "entrapment", nameIDs = { 19185 } },
    },
    slows = {
      { key = "concussiveShot", nameIDs = { 5116 } },
      -- Frost Trap's ground effect (13810) puts its slow, named like the trap, on every enemy inside.
      { key = "frostTrap", nameIDs = { 13810 } },
      { key = "wingClip", nameIDs = { 2974, 14267, 14268 } },
    },
  },
  -- Mage (2026-11-27; the module is incomplete, see Classes/Mage.lua). Polymorph is followed like Freezing Trap
  -- (the author). Frost Nova and Frostbite are roots, so they sit with the crowd control like Entangling Roots.
  -- Talent procs aren't spells in your spellbook: knownID is the talent (Forever has one ID per talent).
  MAGE = {
    cc = {
      -- 28271 / 28272 are the Turtle and Pig versions, also named "Polymorph" on Forever.
      { key = "polymorph", nameIDs = { 118, 12824, 12825, 12826, 28271, 28272 } },
      { key = "polymorphCow", nameIDs = { 28270 } },
      { key = "frostNova", nameIDs = { 122, 865, 6131, 10230 } },
      { key = "frostbite", nameIDs = { 12494 }, knownID = 11071 },
      { key = "impact", nameIDs = { 12355 }, knownID = 11103 },
    },
    slows = {
      { key = "frostbolt", nameIDs = { 116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304 } },
      { key = "coneOfCold", nameIDs = { 120, 8492, 10159, 10160, 10161 } },
      -- Blizzard's slow (the Improved Blizzard talent); Frost / Ice Armor's "Chilled" on attackers has other IDs.
      { key = "chilled", nameIDs = { 12484 }, knownID = 11185, label = "Chilled (Blizzard)" },
      { key = "blastWave", nameIDs = { 11113, 13018, 13019, 13020, 13021 } },
    },
  },
}
local CATEGORIES = { "cc", "slows" }

local state = { signature = nil, units = {} }  -- units[i] = { unit, holder, container, area }
local byUnit = {}  -- unit token -> its entries (one per category)

local function Setting(classFile, key)
  local value = P:Get("classes." .. classFile .. ".cc." .. key .. ".enabled")
  return value == nil or value == true
end

-- The spells of one category the character can use, in priority order: { key, name, ids, onCaster }.
local function Resolve(classFile, list)
  local out = {}
  for _, spell in ipairs(list or {}) do
    local name = P.Spells.Name(spell.nameIDs)
    local known = spell.pet or (spell.knownID and P.Spells.KnowsID(spell.knownID))
      or (not spell.knownID and P.Spells.Knows(name))
    if name and Setting(classFile, spell.key) and known then
      local ids = P.Spells.IDs(name, spell.nameIDs)
      if next(ids) then
        out[#out + 1] = { key = spell.key, name = name, ids = ids, onCaster = spell.onCaster }
      end
    end
  end
  return out
end

local function UnitList()
  local units = { "target", "focus" }
  for i = 1, NAMEPLATES do units[#units + 1] = "nameplate" .. i end
  return units
end

-- One unit's display: a row in the area, anchored at its right edge, growing left.
local function AddUnit(category, area, unit, spells, filter, size, spacing)
  local holder = CreateFrame("Frame", nil, area)
  holder:SetSize(#spells * (size + spacing), size)
  holder:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, 0)
  local container = P.Auras.NewContainer(unit, holder)
  if not container then return nil end
  pcall(container.SetFlowLayoutAnchorPoint, container, "TOPRIGHT")
  local left = AnchorUtil and AnchorUtil.FlowDirection and AnchorUtil.FlowDirection.Left or -1
  local down = AnchorUtil and AnchorUtil.FlowDirection and AnchorUtil.FlowDirection.Down or -1
  pcall(container.SetFlowLayoutGrowthDirection, container, left, down)
  -- One group for all the category's spells (not one per spell): the game makes 10 buttons for every group up
  -- front (Blizzard_CustomAuraContainer.lua, AddAuraGroup; FrameCreationBatchSize = 10), and there are 42 units.
  -- The game's own sort then decides the order when two of them are on one enemy (rare).
  local ids = {}
  for _, spell in ipairs(spells) do
    for id in pairs(spell.ids) do ids[id] = true end
  end
  P.Auras.AddIconGroup(container, "procable_" .. category .. "_" .. unit, filter, ids, size, spacing, 1, #spells)
  local entry = { unit = unit, holder = holder, container = container, category = category }
  state.units[#state.units + 1] = entry
  byUnit[unit] = byUnit[unit] or {}
  table.insert(byUnit[unit], entry)
  return entry
end

-- Out of combat (from P:BuildClass): Blizzard's displays are only rebuilt when something they depend on changed.
function CC.Build()
  local classFile = P.classFile
  local lists = LISTS[classFile]
  if not lists or P.InCombat() then return end
  local size, spacing = P:Get("iconSize"), P:Get("rowSpacing")
  local resolved, parts = {}, { tostring(size), tostring(spacing), tostring(P:Get("swipe")) }
  for _, category in ipairs(CATEGORIES) do
    resolved[category] = Resolve(classFile, lists[category])
    for _, spell in ipairs(resolved[category]) do
      parts[#parts + 1] = category .. ":" .. spell.key .. "=" .. P.Spells.Signature(spell.ids)
      P:Track(category, spell.key, spell.ids)
    end
  end
  local signature = table.concat(parts, ";")
  if signature == state.signature then return end
  state.signature = signature

  for _, entry in ipairs(state.units) do
    P.Auras.Clear(entry.container)
    entry.holder:Hide()
  end
  wipe(state.units)
  wipe(byUnit)
  for _, category in ipairs(CATEGORIES) do
    local area = P.areas[category]
    local onEnemy, onCaster = {}, {}
    for _, spell in ipairs(resolved[category]) do
      if spell.onCaster then onCaster[#onCaster + 1] = spell else onEnemy[#onEnemy + 1] = spell end
    end
    if area and #onEnemy > 0 then
      for _, unit in ipairs(UnitList()) do AddUnit(category, area, unit, onEnemy, "HARMFUL|PLAYER", size, spacing) end
    end
    if area and #onCaster > 0 then AddUnit(category, area, "player", onCaster, "HELPFUL|PLAYER", size, spacing) end
  end
  CC.UpdateAll()
end

-- Whether a unit's display may show: the unit exists and isn't dead (our frame's opacity: fine in combat). When
-- the game hides whether it's dead, the display stays as it is.
-- Also returns what the game said, for the debug data: "exists" / "dead" as plain answers, or "secret".
local function Alive(unit)
  if unit == "player" then return true, "player" end
  local okE, exists = pcall(UnitExists, unit)
  local existsSecret = okE and P.IsSecret(exists)
  if okE and not existsSecret and not exists then return false, "gone" end
  local okD, dead = pcall(UnitIsDead, unit)
  if not okD then return true, "dead: error" end
  if P.IsSecret(dead) then return true, "dead: secret" end
  if dead then return false, "dead" end
  return true, existsSecret and "alive (exists: secret)" or "alive"
end

function CC.UpdateUnit(unit, refresh)
  local alive, why = Alive(unit)
  for _, entry in ipairs(byUnit[unit] or {}) do
    if refresh then pcall(entry.container.UpdateAllAuras, entry.container) end
    entry.holder:SetAlpha(alive and 1 or 0)
  end
  if byUnit[unit] then P:Debug("unit", { unit = unit, shown = alive, why = why, refresh = refresh and true or nil }) end
end

function CC.UpdateAll()
  for unit in pairs(byUnit) do CC.UpdateUnit(unit, true) end
end

-- Once per character: enemy nameplates are off, so CC on enemies you don't target can't be followed.
local function NameplateNotice()
  if not LISTS[P.classFile] or not P.char then return end
  local ok, on = pcall(GetCVarBool, "nameplateShowEnemies")
  if not ok or on then return end
  P.char.notices = P.char.notices or {}
  if P.char.notices.nameplates then return end
  P.char.notices.nameplates = true
  P:Print("enemy nameplates are off, so your crowd control is only followed on your target and focus. Turn them "
    .. "on in /pro > General (or with the V key).")
end

P:On("PLAYER_TARGET_CHANGED", function() CC.UpdateUnit("target", true) end)
P:On("PLAYER_FOCUS_CHANGED", function() CC.UpdateUnit("focus", true) end)
P:On("NAME_PLATE_UNIT_ADDED", function(_, unit) CC.UpdateUnit(unit, true) end)
P:On("NAME_PLATE_UNIT_REMOVED", function(_, unit)
  for _, entry in ipairs(byUnit[unit] or {}) do entry.holder:SetAlpha(0) end
  if byUnit[unit] then P:Debug("unit", { unit = unit, shown = false, why = "nameplate removed" }) end
end)
P:OnUnit("UNIT_HEALTH", "target", function() CC.UpdateUnit("target") end)
P:OnUnit("UNIT_HEALTH", "focus", function() CC.UpdateUnit("focus") end)
P:On("PLAYER_ENTERING_WORLD", function()
  CC.UpdateAll()
  NameplateNotice()
end)

-- The class page's part: one checkbox per spell, per category.
function CC.Options(L, classFile)
  local lists = LISTS[classFile]
  if not lists then return end
  for _, category in ipairs(CATEGORIES) do
    local list = lists[category]
    if list and #list > 0 then
      L:Heading(category == "cc" and "Crowd control" or "Slows")
      for _, spell in ipairs(list) do
        L:Check(spell.label or P.Spells.Name(spell.nameIDs) or spell.key, nil,
          function() return Setting(classFile, spell.key) end,
          function(on)
            P:Set("classes." .. classFile .. ".cc." .. spell.key .. ".enabled", on)
            P:BuildClass()
          end)
      end
    end
  end
end

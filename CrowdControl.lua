-- Procable: crowd control you cast, in two areas of their own: "Crowd control" (what disables the target or holds
-- it in place) and "Slows" (decided 2026-11-27; plan/DESIGN.md §13).
--
-- How (modelled on MageProcs' Polymorph timer, ideas only): one Blizzard aura display per unit that can carry your
-- CC: your target, your focus and every enemy nameplate. Each is filtered to your class's CC spells, cast by you or
-- your pet. The game shows an icon while the CC is really there, counts its time down and drops it when it ends,
-- breaks or never landed; Procable never guesses with timers. All the units' displays sit on top of each other in
-- the area, so the same spell on several enemies looks like one icon.
-- Each unit's display is ONE icon: a Blizzard aura slot, one button. Not an aura group: the game makes 10 buttons
-- for every group up front (Blizzard_CustomAuraContainer.lua, AddAuraGroup: "Allocate a batch of frames
-- up-front"), which made 420-840 buttons at login; ForeverAuras uses a slot for any display that draws one aura,
-- "cheaper to build and to re-read". With two CCs of one display on one enemy the game shows one of them (rare).
-- Hard CC has three fixed slots in its area, right to left (primary, secondary, tertiary): every spell belongs to
-- one (its list's default, or the class page's choice), and each unit gets one display per slot in use, filtered
-- to that slot's spells. Procable can't tell in combat when a CC lands or ends, so slots can't be handed out as
-- CCs come; fixed slots keep two different CCs on two enemies apart, and the same CC on several enemies (or on the
-- target and its own nameplate) stays one icon. Spells sharing a slot still cover each other. Soft CC has one slot.
-- Efficiency (plan/DESIGN.md §2, guidelines 2 and 3):
--   * a new CC spell (learned, a pet's, a setting) only changes the displays' spell lists in place
--     (SetAuraSlotCandidateFilters); displays are made again only when their look changes (icon size, spacing,
--     swipe) or a category gets its first spell;
--   * nameplate displays are made on demand, never in combat: the first FIRST_PLATES at login, then STEP_PLATES more
--     whenever a nameplate within STEP_PLATES of the last one made shows up (in a fight: right after it), up to the
--     game's 40.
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

local NAMEPLATES = 40   -- the game's most
local FIRST_PLATES = 15 -- nameplate displays made at login
local STEP_PLATES = 5   -- made at a time after that
local SLOTS = 3         -- hard CC's slots
-- slot: the hard CC slot a spell uses unless the class page says otherwise (1 primary, rightmost).
local LISTS = {
  PALADIN = {
    cc = {
      { key = "hammerOfJustice", nameIDs = { 853, 5588, 5589, 10308 }, slot = 1 },
      { key = "repentance", nameIDs = { 20066 }, slot = 2 },
      { key = "turnUndead", nameIDs = { 2878, 5627, 10326 }, slot = 3 },
    },
    slows = {},
  },
  WARLOCK = {
    cc = {
      { key = "fear", nameIDs = { 5782, 6213, 6215 }, slot = 1 },
      { key = "howlOfTerror", nameIDs = { 5484, 17928 }, slot = 2 },
      { key = "deathCoil", nameIDs = { 6789, 17925, 17926 }, slot = 2 },
      { key = "banish", nameIDs = { 710, 18647 }, slot = 3 },
      { key = "seduction", nameIDs = { 6358 }, pet = true, slot = 3 },  -- the Succubus's: not in your spellbook
    },
    slows = {
      { key = "curseOfExhaustion", nameIDs = { 18223 } },
    },
  },
  PRIEST = {
    cc = {
      { key = "psychicScream", nameIDs = { 8122, 8124, 10888, 10890 }, slot = 1 },
      { key = "shackleUndead", nameIDs = { 9484, 9485, 10955 }, slot = 2 },
      { key = "mindControl", nameIDs = { 605, 10911, 10912 }, onCaster = true, slot = 2 },
      { key = "chastise", nameIDs = { 1277331, 1277332, 1277333, 1277334, 1277335 }, slot = 3 },
      { key = "confoundingFlash", nameIDs = { 1277455 }, slot = 3 },
    },
    slows = {
      { key = "mindFlay", nameIDs = { 15407, 17311, 17312, 17313, 17314, 18807 } },
      { key = "silence", nameIDs = { 15487 } },  -- Shadow talent, 5 s (Method's Forever Shadow talents page)
    },
  },
  DRUID = {
    cc = {
      { key = "entanglingRoots", nameIDs = { 339, 1062, 5195, 5196, 9852, 9853 }, slot = 1 },
      { key = "bash", nameIDs = { 5211, 6798, 8983 }, slot = 2 },
      { key = "pounce", nameIDs = { 9005, 9823, 9827 }, slot = 2 },
      { key = "hibernate", nameIDs = { 2637, 18657, 18658 }, slot = 3 },
    },
    slows = {},
  },
  HUNTER = {
    cc = {
      -- Freezing Trap's debuff has the trap's own name on Forever ("Freezing Trap", not "... Effect").
      { key = "freezingTrap", nameIDs = { 3355, 14308, 14309, 1294353 }, slot = 1 },
      { key = "scareBeast", nameIDs = { 1513, 14326, 14327 }, slot = 2 },
      { key = "wyvernSting", nameIDs = { 24335, 26180, 1215753 }, slot = 2 },
      { key = "scatterShot", nameIDs = { 19503 }, slot = 3 },
      { key = "intimidation", nameIDs = { 24394 }, slot = 3 },
      { key = "counterattack", nameIDs = { 19306, 20909, 20910, 1242634 }, slot = 3 },
      { key = "entrapment", nameIDs = { 19185 }, slot = 3 },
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
      { key = "polymorph", nameIDs = { 118, 12824, 12825, 12826, 28271, 28272 }, slot = 1 },
      { key = "polymorphCow", nameIDs = { 28270 }, slot = 1 },
      { key = "frostNova", nameIDs = { 122, 865, 6131, 10230 }, slot = 2 },
      { key = "frostbite", nameIDs = { 12494 }, knownID = 11071, slot = 2 },
      { key = "impact", nameIDs = { 12355 }, knownID = 11103, slot = 3 },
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

-- look: what the displays depend on besides their spells; units[i] = { unit, category, holder, container, key };
-- plates: nameplate displays made so far; ids: each category's spell IDs now (on enemies / on you).
local state = { look = nil, units = {}, plates = 0, ids = {}, filters = {} }
local byUnit = {}  -- unit token -> its entries (one per category)

local function Setting(classFile, key)
  local value = P:Get("classes." .. classFile .. ".cc." .. key .. ".enabled")
  return value == nil or value == true
end

-- A hard CC spell's slot (1-3): the class page's choice, else the list's default. Soft CC has one slot.
local function SlotOf(classFile, category, spell)
  if category ~= "cc" then return 1 end
  local slot = P:Get("classes." .. classFile .. ".cc." .. spell.key .. ".slot")
  if type(slot) == "number" and slot >= 1 and slot <= SLOTS then return slot end
  return spell.slot or 1
end

-- The spells of one category the character can use, in priority order: { key, name, ids, onCaster, slot }.
local function Resolve(classFile, category, list)
  local out = {}
  for _, spell in ipairs(list or {}) do
    local name = P.Spells.Name(spell.nameIDs)
    local known = spell.pet or (spell.knownID and P.Spells.KnowsID(spell.knownID))
      or (not spell.knownID and P.Spells.Knows(name))
    if name and Setting(classFile, spell.key) and known then
      local ids = P.Spells.IDs(name, spell.nameIDs)
      if next(ids) then
        out[#out + 1] = { key = spell.key, name = name, ids = ids, onCaster = spell.onCaster,
          slot = SlotOf(classFile, category, spell) }
      end
    end
  end
  return out
end

-- Where a display's spell IDs are kept in state.ids: per category, whose aura, and slot.
local function IdsKey(category, which, slot)
  return category .. ":" .. which .. ":" .. slot
end

-- One unit's display for one category and slot: one icon (a Blizzard aura slot, one button) at the slot's spot,
-- counted from the area's right edge. `which`: "enemy" (target, focus, nameplates: your debuffs) or "you" (your
-- own aura, e.g. Mind Control's).
local function AddUnit(category, which, unit, slot)
  local area = P.areas[category]
  local ids = state.ids[IdsKey(category, which, slot)]
  if not area or not ids then return nil end
  local size = P:Get("iconSize")
  local holder = CreateFrame("Frame", nil, area)
  holder:SetSize(size, size)
  holder:SetPoint("TOPRIGHT", area, "TOPRIGHT", -(slot - 1) * (size + P:Get("rowSpacing")), 0)
  local container = P.Auras.NewContainer(unit, holder)
  if not container then return nil end
  local key = "procable_" .. category .. "_" .. slot .. "_" .. unit
  local filter = which == "you" and "HELPFUL|PLAYER" or "HARMFUL|PLAYER"
  P.Auras.AddIconSlot(container, key, filter, ids, holder, size)
  local entry = { unit = unit, holder = holder, container = container, category = category, key = key, which = which,
    slot = slot }
  state.units[#state.units + 1] = entry
  byUnit[unit] = byUnit[unit] or {}
  table.insert(byUnit[unit], entry)
  return entry
end

-- Every category's and slot's display for one unit (target, focus or a nameplate).
local function AddEnemyUnit(unit)
  for _, category in ipairs(CATEGORIES) do
    for slot = 1, SLOTS do
      if state.ids[IdsKey(category, "enemy", slot)] then AddUnit(category, "enemy", unit, slot) end
    end
  end
end

-- More nameplate displays, up to `upTo` (out of combat only: the game forbids making them in a fight).
local function GrowPlates(upTo, why)
  upTo = math.min(NAMEPLATES, upTo)
  if P.InCombat() or upTo <= state.plates then return end
  local from = state.plates
  for i = state.plates + 1, upTo do
    local unit = "nameplate" .. i
    AddEnemyUnit(unit)
    CC.UpdateUnit(unit, true)
  end
  state.plates = upTo
  P:Debug("ccPlates", { from = from, to = upTo, why = why })
end

-- A nameplate showed up: when it's within STEP_PLATES of the last display made, make STEP_PLATES more (now, or
-- right after the fight).
local function PlateSeen(unit)
  local index = type(unit) == "string" and tonumber(unit:match("^nameplate(%d+)$"))
  if not index or not next(state.ids) then return end
  CC.highestPlate = math.max(CC.highestPlate or 0, index)
  if index > state.plates - STEP_PLATES and state.plates < NAMEPLATES then
    local want = math.max(state.plates, index) + STEP_PLATES
    P:OutOfCombat("cc nameplates", function() GrowPlates(math.max(want, state.plates + STEP_PLATES), unit) end)
  end
end

-- Out of combat (from P:BuildClass). A change of spells only changes the displays' spell lists; the displays are
-- made again only when their look changes or a category gets (or loses) its spells.
function CC.Build()
  local classFile = P.classFile
  local lists = LISTS[classFile]
  if not lists or P.InCombat() then return end
  local size, spacing = P:Get("iconSize"), P:Get("rowSpacing")
  local ids, look = {}, { tostring(size), tostring(spacing), tostring(P:Get("swipe")) }
  for _, category in ipairs(CATEGORIES) do
    for _, spell in ipairs(Resolve(classFile, category, lists[category])) do
      local which = spell.onCaster and "you" or "enemy"
      local key = IdsKey(category, which, spell.slot)
      ids[key] = ids[key] or {}
      for id in pairs(spell.ids) do ids[key][id] = true end
      P:Track(category, spell.key, spell.ids)
    end
  end
  for key in pairs(ids) do look[#look + 1] = key end
  table.sort(look)
  local newLook = table.concat(look, ";")
  if newLook == state.look then
    -- Same displays: new spell lists, in place.
    state.ids = ids
    for _, entry in ipairs(state.units) do
      local list = ids[IdsKey(entry.category, entry.which, entry.slot)]
      local signature = P.Spells.Signature(list)
      if state.filters[entry] ~= signature then
        state.filters[entry] = signature
        pcall(entry.container.SetAuraSlotCandidateFilters, entry.container, entry.key, { includeSpellIDs = list })
      end
    end
    return
  end
  state.look, state.ids = newLook, ids

  for _, entry in ipairs(state.units) do
    P.Auras.Clear(entry.container)
    entry.holder:Hide()
  end
  wipe(state.units)
  wipe(byUnit)
  wipe(state.filters)
  local plates = math.max(state.plates, FIRST_PLATES)
  state.plates = 0
  if next(ids) then
    AddEnemyUnit("target")
    AddEnemyUnit("focus")
    local enemy = false
    for _, category in ipairs(CATEGORIES) do
      for slot = 1, SLOTS do
        if ids[IdsKey(category, "you", slot)] then AddUnit(category, "you", "player", slot) end
        enemy = enemy or ids[IdsKey(category, "enemy", slot)] ~= nil
      end
    end
    if enemy then GrowPlates(plates, "build") end
  end
  for _, entry in ipairs(state.units) do
    state.filters[entry] = P.Spells.Signature(ids[IdsKey(entry.category, entry.which, entry.slot)])
  end
  CC.UpdateAll()
end

-- For the debug companion: nameplate displays made, and the highest nameplate number seen.
function CC.DebugPlates()
  return state.plates, CC.highestPlate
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
P:On("NAME_PLATE_UNIT_ADDED", function(_, unit)
  CC.UpdateUnit(unit, true)
  PlateSeen(unit)
end)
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

local SLOT_CHOICES = {
  { key = 1, label = "Primary slot" },
  { key = 2, label = "Secondary slot" },
  { key = 3, label = "Tertiary slot" },
  { key = "off", label = "Off" },
}

-- The class page's part: hard CC, a dropdown per spell (its slot, or off); slows, a checkbox per spell.
function CC.Options(L, classFile)
  local lists = LISTS[classFile]
  if not lists then return end
  for _, category in ipairs(CATEGORIES) do
    local list = lists[category]
    if list and #list > 0 then
      L:Heading(P.AREA_LABELS[category])
      for _, spell in ipairs(list) do
        local label = spell.label or P.Spells.Name(spell.nameIDs) or spell.key
        local path = "classes." .. classFile .. ".cc." .. spell.key
        if category == "cc" then
          L:Choice(label, SLOT_CHOICES,
            function() return Setting(classFile, spell.key) and SlotOf(classFile, category, spell) or "off" end,
            function(choice)
              P:Set(path .. ".enabled", choice ~= "off")
              if choice ~= "off" then P:Set(path .. ".slot", choice) end
              P:BuildClass()
            end)
        else
          L:Check(label, nil,
            function() return Setting(classFile, spell.key) end,
            function(on)
              P:Set(path .. ".enabled", on)
              P:BuildClass()
            end)
        end
      end
    end
  end
end

-- Crowd control and slows (CrowdControl.lua): what gets built per class, the per-unit rows growing left, refreshes
-- on target / focus / nameplate changes, dead or gone units switched off, the nameplate notice. Any class.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")

-- One display per unit, category and slot ("procable_<category>_<slot>_<unit>"), the slot's IDs in it; the slot's
-- spot is its holder's offset from the area's right edge.
local function entries(category)
  local units, spells, filters = {}, {}, {}
  for _, s in ipairs(SLOTS) do
    local cat, slot, unit = s.key:match("^procable_(%a+)_(%d)_([%w]+)$")
    if cat == category then
      units[unit] = true
      local ids = {} for id in pairs(s.options.candidateFilters.includeSpellIDs) do ids[#ids+1] = id end table.sort(ids)
      local key = (unit == "player" and "player" or "enemy") .. " slot " .. slot
      local point = rawget(rawget(s.container, "parent"), "point")
      spells[key] = table.concat(ids, ",") .. " (" .. s.filter .. ", max " .. tostring(s.options.maxFrameCount)
        .. ", x " .. tostring(point and point[4]) .. ")"
      filters[unit] = s.filter
    end
  end
  local n = 0 for _ in pairs(units) do n = n + 1 end
  return n, spells, units
end
for _, category in ipairs({ "cc", "slows" }) do
  local n, spells, units = entries(category)
  print(CLASS, category, "units:", n, "(target " .. tostring(units.target) .. ", nameplate40 " .. tostring(units.nameplate40) .. ", player " .. tostring(units.player) .. ")")
  local keys = {} for k in pairs(spells) do keys[#keys+1] = k end table.sort(keys)
  for _, k in ipairs(keys) do print("   ", k, spells[k]) end
end

-- the container of one unit in a category
local function container(category, unit)
  for _, s in ipairs(SLOTS) do
    if s.key == "procable_" .. category .. "_1_" .. unit then return s.container end
  end
end
local c = container("cc", "nameplate3") or container("slows", "nameplate3")
if c then
  local holder = rawget(c, "parent")
  print("nameplate3: grows left:", tostring(rawget(c, "calls").SetFlowLayoutGrowthDirection == 1), "anchored", rawget(holder, "point")[1])
  local before = rawget(c, "calls").UpdateAllAuras or 0
  fire("NAME_PLATE_UNIT_REMOVED", "nameplate3")
  print("nameplate3 removed: alpha", holder.alpha)
  UNITS.nameplate3 = { exists = true }
  fire("NAME_PLATE_UNIT_ADDED", "nameplate3")
  print("nameplate3 added (another enemy): alpha", holder.alpha, "refreshed:", (rawget(c, "calls").UpdateAllAuras or 0) - before)
  local t = container("cc", "target") or container("slows", "target")
  local th = rawget(t, "parent")
  UNITS.target = { exists = true }
  fire("PLAYER_TARGET_CHANGED")
  print("target: alpha", th.alpha)
  UNITS.target.dead = true
  INCOMBAT = true
  fire("UNIT_HEALTH", "target")
  print("target died in combat: alpha", th.alpha)
  INCOMBAT = false
end
local notices = 0
for _, line in ipairs(OUT) do if line:find("enemy nameplates are off") then notices = notices + 1 end end
fire("PLAYER_ENTERING_WORLD")
local again = 0
for _, line in ipairs(OUT) do if line:find("enemy nameplates are off") then again = again + 1 end end
print("nameplate notice shown:", notices, "after another loading screen:", again)
local rowKeys = {}
for _, s in ipairs(SLOTS) do if s.key:find("^procable_" .. CLASS .. "_row_") then rowKeys[s.key:gsub("^procable_" .. CLASS .. "_row_", "")] = true end end
print("Concussive Shot still in the target row:", tostring(rowKeys.concussiveShot == true))
SlashCmdList.PROCABLE("options")
local heads = {}
for _, f in ipairs(FRAMES) do if f.kind == "CreateFontString" and (f.text == "Major CC" or f.text == "Minor CC") then heads[f.text] = (heads[f.text] or 0) + 1 end end
print("options headings: Major CC", heads["Major CC"] or 0, "Minor CC", heads["Minor CC"] or 0)

-- Character key: first and last name; an entry from the old "First - <realm>" key moves over.
print("character key:", P:CharacterKey(), "entry is this character's:", tostring(ProcableDB.characters[P:CharacterKey()] == P.char))
ProcableDB.characters["Tester - Testrealm"] = { profile = "Universal", learned = { spells = { Fear = { [6215] = true } } } }
ProcableDB.characters[P:CharacterKey()] = nil
LASTNAME = "Otherlast"
P:CheckCharacterKey()
print("after a key change:", P:CharacterKey(), "took over the old entry:", tostring(P.char.learned.spells and P.char.learned.spells.Fear and P.char.learned.spells.Fear[6215]), "old key left:", tostring(ProcableDB.characters["Tester - Testrealm"] ~= nil))

-- Hard CC slots from the class page: the primary spell moved to the tertiary slot, then turned off.
local PRIMARY = { PALADIN = "hammerOfJustice", WARLOCK = "fear", PRIEST = "psychicScream", DRUID = "entanglingRoots",
  HUNTER = "freezingTrap", MAGE = "polymorph" }
-- The target's hard CC displays made since SLOTS[from] (a rebuild makes them all again), with each one's spells.
local function slotsOnTarget(from)
  local found = {}
  for i = from + 1, #SLOTS do
    local s = SLOTS[i]
    local slot = s.key:match("^procable_cc_(%d)_target$")
    if slot then
      local ids = {} for id in pairs(s.options.candidateFilters.includeSpellIDs) do ids[#ids + 1] = id end
      table.sort(ids)
      found[#found + 1] = slot .. "=" .. table.concat(ids, ",")
    end
  end
  table.sort(found)
  return #found > 0 and table.concat(found, " ") or "(not rebuilt)"
end
local path = "classes." .. CLASS .. ".cc." .. PRIMARY[CLASS]
print("hard CC slots on target:", slotsOnTarget(0))
local mark = #SLOTS
P:Set(path .. ".slot", 3); P:BuildClass()
print("primary spell set to tertiary: slots on target:", slotsOnTarget(mark))
mark = #SLOTS
P:Set(path .. ".enabled", false); P:BuildClass()
print("primary spell off: slots on target:", slotsOnTarget(mark))

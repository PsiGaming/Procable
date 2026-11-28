-- Reminders with choices (Reminders.lua): a Paladin's blessing, a Mage's armor. One display per known choice in the
-- reminder's slot; only the chosen one shows: the last one cast this session (also in combat), the first known before.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local function state()
  local out = {}
  for _, s in ipairs(P.Reminders.DebugSlots()) do
    out[#out + 1] = s.debugKey .. "=" .. ((rawget(s.frame, "alpha") or 1) > 0 and "shown" or "hidden")
  end
  return table.concat(out, " ")
end
local slotX = {}
for _, s in ipairs(P.Reminders.DebugSlots()) do slotX[#slotX + 1] = s.debugKey .. "@" .. tostring(rawget(s.frame, "point")[4]) end
print(CLASS, "slots:", table.concat(slotX, " "))
print("at login:", state())
local cast = CLASS == "PALADIN" and 25782 or 7302  -- Greater Blessing of Might / Ice Armor
INCOMBAT = true; fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", cast); print("cast in combat (no change):", state()); INCOMBAT = false
-- The choice comes from your own buff on you, out of combat (2026-11-28: a Wisdom cast on a Mage made the reminder
-- want Wisdom over the Might on you), and is saved per character.
if CLASS == "PALADIN" or CLASS == "MAGE" then
  local other = CLASS == "PALADIN" and 19742 or 168  -- Blessing of Wisdom / Frost Armor
  PLAYERAURAS = { { name = "x", spellId = other, sourceUnit = "party1" } }
  fire("UNIT_AURA", "player"); print("someone else's on you (no change):", state())
  PLAYERAURAS = { { name = "x", spellId = cast, sourceUnit = "player" } }
  fire("UNIT_AURA", "player"); print("your own on you:", state())
  print("saved per character:", tostring(P.char.learned.choices[CLASS == "PALADIN" and "blessing" or "armor"]))
  PLAYERAURAS = {}
  fire("UNIT_AURA", "player")
end
local cc = {}
for _, s in ipairs(SLOTS) do
  local cat = s.key:match("^procable_(%a+)_target$")
  if cat == "cc" or cat == "slows" then
    local ids = {} for id in pairs(s.options.candidateFilters.includeSpellIDs) do ids[#ids + 1] = id end table.sort(ids)
    cc[#cc + 1] = cat .. ": " .. table.concat(ids, ",")
  end
end
print("crowd control on target:", table.concat(cc, " | "))
SlashCmdList.PROCABLE("options"); print("options pages:", #_G.ProcableOptions.entries)

-- Hunter: no combat aspect; any combat aspect hides it (anyChoice), only in combat or with a living enemy targeted.
if CLASS == "HUNTER" then
  local s1 = P.Reminders.DebugSlots()[1]
  local ids = {} for id in pairs(s1.ids) do ids[#ids + 1] = id end table.sort(ids)
  print("aspect displays count these IDs (any combat aspect):", table.concat(ids, ","))
  print("no target, out of combat:", state())
  UNITS.target = { exists = true, enemy = true }; fire("PLAYER_TARGET_CHANGED"); print("enemy targeted:", state())
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 13163); print("cast Monkey:", state())
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 5118); print("cast Cheetah (travel, no change):", state())
  UNITS.target.dead = true; fire("PLAYER_TARGET_CHANGED"); print("target dead:", state())
  UNITS.target = nil; INCOMBAT = true; fire("PLAYER_REGEN_DISABLED"); print("in combat, no target:", state()); INCOMBAT = false
end

-- Combat-only reminders (Ice Barrier: in combat only; Inner Fire / Shadowform: in combat and 10 s after), and
-- campfires as rest areas for the other reminders (Welcoming Campfire, not Campfire Nearby).
if CLASS == "MAGE" or CLASS == "PRIEST" then
  local function find(key) for _, s in ipairs(P.Reminders.DebugSlots()) do if s.debugKey == key then return s end end end
  local key = CLASS == "MAGE" and "iceBarrier" or "innerFire"
  local s = find(key)
  local function st(slot) return (rawget(slot.frame, "alpha") or 1) > 0 and "shown" or ("hidden (" .. tostring(slot.hiddenBy) .. ")") end
  print(key, "out of combat:", st(s))
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED"); print(key, "in combat:", st(s))
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED"); print(key, "just after the fight:", st(s))
  ADVANCE(NOW + 5); print(key, "5 s after:", st(s))
  ADVANCE(NOW + 6); print(key, "11 s after:", st(s))
  RESTING = true; fire("PLAYER_UPDATE_RESTING"); INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  print(key, "in combat in a rest area:", st(s)); INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  RESTING = false; fire("PLAYER_UPDATE_RESTING")
  local other = find(CLASS == "MAGE" and "arcaneIntellect" or "fortitude")
  ADVANCE(NOW + 20)
  C_UnitAuras.GetAuraDataByIndex = function(unit, i) if unit == "player" and i == 1 and CAMP then return { name = "Camp", spellId = CAMP } end end
  CAMP = 1283391; fire("UNIT_AURA", "player"); print("Campfire Nearby (100 yd):", other.debugKey, st(other))
  CAMP = 1229739; fire("UNIT_AURA", "player"); print("Welcoming Campfire (at it):", other.debugKey, st(other), "| combat-only", st(s))
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED"); print("at the campfire, in combat:", other.debugKey, st(other))
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED"); print("at the campfire, fight over:", other.debugKey, st(other))
  RESTING = true; fire("PLAYER_UPDATE_RESTING"); INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  print("in a city, in combat:", other.debugKey, st(other)); INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  RESTING = false; fire("PLAYER_UPDATE_RESTING")
  CAMP = nil; fire("UNIT_AURA", "player"); print("left the campfire:", other.debugKey, st(other))
end

-- The rebuff countdown pulses in its last 25 s: two countdowns on one spot (normal down to 25 s, pulsing below);
-- never for a short buff (Ice Barrier), even with a rebuff warning set.
if CLASS == "MAGE" then
  P:Set("classes.MAGE.reminders.iceBarrier.warn", 30)
  wipe(SLOTS); P.Reminders.Build()
end
local function countdowns(prefix)
  local out = {}
  for _, s in ipairs(SLOTS) do
    local k = s.key:match("^procable_reminder_(.+)$")
    if k and k:find("^" .. prefix) and (k:find("_warn$") or k:find("_pulse$")) then
      out[#out + 1] = k
    end
  end
  table.sort(out)
  return table.concat(out, " ")
end
if CLASS == "PRIEST" then
  print("Fortitude countdowns:", countdowns("fortitude"))
  P:Set("reminderPulse.enabled", false); wipe(SLOTS); P.Reminders.Build()
  print("pulse switched off (Shared page):", countdowns("fortitude"))
  P:Set("reminderPulse.enabled", true); P:Set("reminderPulse.seconds", 40); wipe(SLOTS); P.Reminders.Build()
  print("pulse on, 40 s:", countdowns("fortitude"))
  P:Set("reminderPulse.seconds", nil)
end
if CLASS == "MAGE" then
  print("Arcane Intellect countdowns:", countdowns("arcaneIntellect"))
  print("Ice Barrier countdowns (warn 30, short):", countdowns("iceBarrier"))
end
local p = P.Auras.countdownParts
for key, parts in pairs(p) do
  if key:find("_pulse$") then
    local anim = rawget(parts.text, "calls") and rawget(parts.text, "calls").CreateAnimationGroup
    print("pulsing text:", key, "animation made:", tostring(anim and anim > 0))
    break
  end
end

-- Paladin: no aura of yours, in combat only; any of your auras clears it (your own only); the icon is the first free
-- aura in the order (Devotion solo), not the last one cast.
if CLASS == "PALADIN" then
  local function aura() local t = {} for _, s in ipairs(P.Reminders.DebugSlots()) do if s.reminder.key == "aura" then t[#t+1] = s.debugKey .. "=" .. ((rawget(s.frame, "alpha") or 1) > 0 and "shown" or "hidden") end end return table.concat(t, " ") end
  local one
  for _, s in ipairs(SLOTS) do if s.key == "procable_reminder_aura_devotion" then one = s end end
  local ids = {} for id in pairs(one.options and one.options.candidateFilters.includeSpellIDs or {}) do ids[#ids + 1] = id end table.sort(ids)
  print("aura display filter:", one.filter, "IDs:", table.concat(ids, ","), "slot x:", tostring(rawget(P.Reminders.DebugSlots()[4].frame, "point")[4]))
  print("aura, out of combat:", aura())
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED"); print("aura, in combat:", aura())
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 7294); print("aura, cast Retribution Aura (icon stays Devotion):", aura())
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED"); print("aura, fight over:", aura())
end

-- Paladin auras in a group: only your own overlap counts; the suggestion is the first free aura in the order.
if CLASS == "PALADIN" then
  GROUPED = true
  UNITS.party1 = { exists = true }; UNITS.party2 = { exists = true }
  function UnitGUID(unit) return "G-" .. unit end
  AURAS_ON = {}  -- unit -> list of { spellId, sourceUnit }
  C_UnitAuras.GetAuraDataByIndex = function(unit, i)
    local a = (AURAS_ON[unit] or {})[i]
    if a then return { name = "Aura", spellId = a[1], sourceUnit = a[2] } end
  end
  local mod = P:ClassModule()
  local function scan() mod:ScanGroupAuras(); mod:UpdateOverlap(); P.Reminders.Update() end
  local function state()
    local f = mod.overlapFrame
    return "suggest " .. tostring(mod:SuggestedAura()) .. ", switch warning " .. ((rawget(f, "alpha") or 1) > 0 and "shown" or "hidden")
  end
  -- 2 Paladins, both Devotion (yours shows on you, theirs on them)
  AURAS_ON = { player = { { 465, "player" } }, party1 = { { 465, "party1" } }, party2 = { { 465, "party1" } } }
  scan(); print("you + 1 other, both Devotion:", state())
  AURAS_ON = { player = { { 7294, "player" } }, party1 = { { 465, "party1" }, { 7294, "player" } }, party2 = { { 465, "party1" } } }
  scan(); print("you switched to Retribution:", state())
  -- 3 Paladins (party1, party2): both others Devotion, you none
  AURAS_ON = { player = { { 465, "party1" } }, party1 = { { 465, "party1" } }, party2 = { { 465, "party2" } } }
  scan(); print("3 Paladins, 2 others Devotion, you none:", state())
  AURAS_ON = { player = { { 7294, "player" }, { 465, "party1" } }, party1 = { { 465, "party1" } }, party2 = { { 465, "party2" } } }
  scan(); print("  you run Retribution (2x Devotion theirs):", state())
  AURAS_ON = { player = { { 465, "player" } }, party1 = { { 465, "party1" } }, party2 = { { 465, "party2" } } }
  scan(); print("  all three Devotion:", state())
  GROUPED = false; UNITS.party1 = nil; UNITS.party2 = nil; AURAS_ON = { player = {} }
  scan(); print("solo, no aura:", state())
end

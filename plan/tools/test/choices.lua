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
INCOMBAT = true; fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", cast); print("cast in combat:", state()); INCOMBAT = false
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

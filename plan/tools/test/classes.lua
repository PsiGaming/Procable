local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
local function ids(set) local t = {} for id in pairs(set) do t[#t+1] = id end table.sort(t) return table.concat(t, ",") end
local function dump(from)
  for i = from or 1, #(SLOTS or {}) do local s = SLOTS[i]
    print(string.format("  %s %s %s ids=%s", s.method, s.key, s.filter, ids(s.options.candidateFilters.includeSpellIDs))) end
end
-- Reminder slots that show (their frame's opacity; whether the buff is up is Blizzard's part, not stubbed).
local function reminders()
  local shown = {}
  for _, s in ipairs(SLOTS or {}) do
    local key = s.key:match("^procable_reminder_(.+)")
    local frame = key and rawget(s.container, "parent")
    if frame and frame.shown and frame.alpha == 1 then shown[#shown+1] = key end
  end
  return table.concat(shown, ",")
end
fire("ADDON_LOADED", "Procable")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
print(CLASS, "containers:", CONTAINERS, "displays:", #(SLOTS or {}))
dump()
print("  missing-buff reminder slots shown:", reminders())
if CLASS == "DRUID" then
  FORM = 1; fire("UPDATE_SHAPESHIFT_FORM")
  print("  bear form: reminders:", reminders())
  PLAYERAURAS = { { name = "Gift of the Wild", spellId = 21849 } }; fire("UNIT_AURA", "player")
  print("  Gift of the Wild up: reminders:", reminders())
  -- learn a new Rake rank from a cast in combat, rebuilt after the fight
  local before = #SLOTS
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 1823)
  print("  in combat after a new Rake rank: new displays", #SLOTS - before)
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  print("  after the fight: rebuilt with it:"); dump(before + 1)
end
if CLASS == "WARLOCK" then
  P:Set("classes.WARLOCK.target.curseOfTheElements.anyone", false); P:BuildClass()
  print("  CoE switched to yours only:"); local n = #SLOTS; dump(n - 1)
end
if CLASS == "DRUID" then
  -- a Warrior's Lacerate (and another Druid's) on the target out of combat: never learned; your own is
  local saved = C_UnitAuras.GetAuraDataByIndex
  C_UnitAuras.GetAuraDataByIndex = function(unit, i) if unit ~= "target" then return saved(unit, i) end
    return ({ { name = "Lacerate", spellId = 414644, isFromPlayerOrPlayerPet = false }, { name = "Rip", spellId = 9492, isFromPlayerOrPlayerPet = true } })[i] end
  fire("PLAYER_TARGET_CHANGED")
  C_UnitAuras.GetAuraDataByIndex = saved
  print("  learned from target: Lacerate 414644?", tostring(P.char.learned.spells.Lacerate and P.char.learned.spells.Lacerate[414644]), "own Rip 9492?", tostring(P.char.learned.spells.Rip and P.char.learned.spells.Rip[9492]))
end
if CLASS == "PRIEST" then
  PLAYERAURAS = { { name = "Prayer of Fortitude", spellId = 21562 } }; fire("UNIT_AURA", "player")
  print("  Prayer of Fortitude up: reminders:", reminders())
end
SlashCmdList.PROCABLE("options")
print("  options pages:", #_G.ProcableOptions.entries)

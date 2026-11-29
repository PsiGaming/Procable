-- Inner Fire's rules (Classes/Priest.lua): everywhere "in combat only" (default) or "outside rest areas"; in a
-- dungeon or raid its own rule replaces them when the box is ticked (default: out of combat only; or in combat only,
-- or always). Each line: before a fight, in it, just after, 11 s after.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
INSTANCE = false
function IsInInstance() if INSTANCE then return true, "party" end return false, "none" end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local function st() for _, s in ipairs(P.Reminders.DebugSlots()) do if s.reminder.key == "innerFire" then return ((rawget(s.shown, "alpha") or 1) > 0 and "shown" or ("hidden (" .. tostring(s.hiddenBy) .. ")")) end end end
local function cycle(label)
  local a = st()
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED"); local b = st()
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED"); local c = st()
  ADVANCE(NOW + 11); local d = st()
  print(label .. ": before " .. a .. " | in combat " .. b .. " | just after " .. c .. " | 11 s after " .. d)
end
cycle("world, defaults")
P:Set("classes.PRIEST.reminders.innerFire.when", "outside"); P.Reminders.Update(); cycle("world, outside rest areas")
P:Set("classes.PRIEST.reminders.innerFire.when", "combat")
INSTANCE = true; fire("ZONE_CHANGED_NEW_AREA"); cycle("dungeon, defaults (out of combat only)")
P:Set("classes.PRIEST.reminders.innerFire.dungeonWhen", "combat"); P.Reminders.Update(); cycle("dungeon, in combat only")
P:Set("classes.PRIEST.reminders.innerFire.dungeonWhen", "always"); P.Reminders.Update(); cycle("dungeon, always")
P:Set("classes.PRIEST.reminders.innerFire.dungeonRules", false); P.Reminders.Update(); cycle("dungeon, box unticked")
INSTANCE = false; fire("ZONE_CHANGED_NEW_AREA")
SlashCmdList.PROCABLE("options")

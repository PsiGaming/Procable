-- The Druid's Eclipse arc: only with the talent, what the game fills (charges, timer arc, number), its settings one
-- at a time, when it shows (combat and a delay after), a respec; and the Druid's default row. Run as DRUID.
local P = NS
if CLASS ~= "DRUID" then return end
local M, R = P:ClassModule(), P.Reminders
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
local original = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) if id == 408255 or id == 408248 then return "Eclipse" end return original(id) end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")

local ARC = "classes.DRUID.eclipseReticle."
local function check(what, got, wanted)
  print(what, tostring(got))
  assert(got == wanted, what .. ": expected " .. tostring(wanted))
end
local function Button()
  local found
  for _, s in ipairs(SLOTS) do if s.key == "procable_druid_eclipse" then found = s.button end end
  return found
end
local function rebuild() wipe(SLOTS); P:BuildClass() end
local function visible() return M.reticleHolder.alpha == 1 end
local function fight(on) INCOMBAT = on; fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end

check("default row", table.concat(R.Order(), ","), "frenziedRegeneration,barkskin,omenOfClarity,markOfTheWild,thorns")
check("without the talent: an arc", Button() ~= nil, false)
KNOWN[408248] = true; wipe(SLOTS); fire("TRAIT_CONFIG_UPDATED")
local b = Button()
check("with the talent: an arc", b ~= nil, true)
check("  charges: the bar's maximum", b.appBarOptions.maxApplications, 4)
check("  the timer arc drains", b.durationBarOptions.direction, Enum.StatusBarTimerDirection.RemainingTime)
check("  a number", rawget(b, "durationText") ~= nil, true)
check("  the empty pieces shown", M.reticleTrack.shown, true)

check("out of combat", visible(), false)
fight(true); check("  in combat", visible(), true)
fight(false); local ended = NOW; check("  the fight ended", visible(), true)
ADVANCE(ended + 14); check("  14 s later", visible(), true)
fight(true); ADVANCE(ended + 16); check("  a new fight, past the first one's 15 s", visible(), true)
fight(false); ended = NOW
ADVANCE(ended + 16); check("  16 s after it", visible(), false)

local before = b
P:Set(ARC .. "timerColor", { 1, 0, 0 }); rebuild(); b = Button()
check("another timer colour: rebuilt", b ~= nil and b ~= before, true)
P:Reset(ARC .. "timerColor"); rebuild()

P:Set(ARC .. "timerArc", false); rebuild(); b = Button()
check("timer arc off: a timer arc", rawget(b, "durationBar") ~= nil, false)
check("  a number", rawget(b, "durationText") ~= nil, true)
P:Set(ARC .. "timerArc", true); P:Set(ARC .. "number", false); rebuild(); b = Button()
check("number off: a timer arc", rawget(b, "durationBar") ~= nil, true)
check("  a number", rawget(b, "durationText") ~= nil, false)
P:Set(ARC .. "number", true); P:Set(ARC .. "numberSeconds", 5); rebuild()
check("number in the last 5 s: built", rawget(Button(), "durationText") ~= nil, true)
P:Set(ARC .. "enabled", false); rebuild()
check("switched off: an arc", Button() ~= nil, false)
check("  the empty pieces shown", M.reticleTrack.shown, false)
P:Set(ARC .. "enabled", true); rebuild(); check("on again", Button() ~= nil and M.reticleTrack.shown, true)
KNOWN[408248] = nil; wipe(SLOTS); fire("TRAIT_CONFIG_UPDATED")
check("respec without the talent: the empty pieces shown", M.reticleTrack.shown, false)
SlashCmdList.PROCABLE("options")
local errors = 0
for _, l in ipairs(OUT) do if l:find("error|r in") or l:find("disallowed") then errors = errors + 1; print("ERR", l) end end
check("errors", errors, 0)
check("writes the game would refuse", #(DENIEDCALLS or {}), 0)

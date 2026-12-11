-- The debug companion (Procable_Debug): loaded only when "Collect debug data" is on; what it records. Any class.
-- Run from the repo root (it loads Procable_Debug/Debug.lua as the game would on demand).
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
date = os.date
function GetBuildInfo() return "1.60.1", "71139", "Nov 2026", 16001 end
function GetCVar(name) return CVARS[name] end
C_NamePlate = { GetNamePlates = function() return { {}, {} } end }
Enum.AddOnProfilerMetric = { RecentAverageTime = 1, PeakTime = 2, EncounterAverageTime = 3 }
C_AddOnProfiler = { GetAddOnMetric = function(addon, metric) return metric * 0.01 end }
local loads = 0
C_AddOns.LoadAddOn = function(name)
  loads = loads + 1
  local chunk = assert(loadfile("Procable_Debug/Debug.lua"))
  chunk("Procable_Debug", {})
  fire("ADDON_LOADED", "Procable_Debug")
  return true
end

fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
print("setting off: loaded", loads, "sink", tostring(P.debugSink ~= nil))
P:SetGlobal("debug.collect", true); P:LoadDebug()
print("setting on: loaded", loads, "sink", tostring(P.debugSink ~= nil), "db", tostring(ProcableDebugDB ~= nil))
local info = ProcableDebugDB.info
print("info:", info.why, info.class, info.procable, "build", info.build.build, "nameplates", info.gameSettings.nameplateShowEnemies)
local cats = {} for c in pairs(info.tracked) do cats[#cats+1] = c end table.sort(cats)
print("tracked categories:", table.concat(cats, ","))

-- a cast, an error, a fight with a dead target, auras out of combat
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 5782)
P:Call("test", function() error("boom") end)
INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
UNITS.target = { exists = true }; fire("PLAYER_TARGET_CHANGED")
for _ = 1, 5 do fire("UNIT_HEALTH", "target") end  -- only the first is logged (no change)
UNITS.target.dead = true; fire("UNIT_HEALTH", "target")
INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
C_UnitAuras.GetAuraDataByIndex = function(unit, i) if unit == "target" and i == 1 then return { name = "Fear", spellId = 5782 } end if unit == "target" and i == 2 then return { name = "Fear", spellId = 99999 } end end
fire("PLAYER_TARGET_CHANGED")
local log = ProcableDebugDB.log
local function count(kind) return #(ProcableDebugDB.log[kind] or {}) end  -- clearing replaces the table
print("logged: cast", count("cast"), "error", count("error"), "unit", count("unit"), "fight", count("fight"), "auras", count("auras"))
local c = log.cast[1]; print("cast:", c.name, c.id, "tracked in", c.tracked, "nameplates", c.nameplates)
print("error:", log.error[1].text)
local whys = {} for _, u in ipairs(log.unit) do if u.unit == "target" then whys[#whys+1] = u.why .. (u.refresh and "(refresh)" or "") end end
print("target states:", table.concat(whys, " > "))
local f = log.fight[1]; print("fight: nameplates added", f.nameplatesAdded, "Procable peak", f.profiler.Procable.PeakTime)
local a = log.auras[#log.auras]; print("auras on target (new):", table.concat(a.new, "; "))
fire("UNIT_AURA", "target"); print("same auras again: auras entries", count("auras"), "(unchanged)")
-- every unit refreshed (as at login): units that never existed log nothing
local before = count("unit"); P.CrowdControl.UpdateAll(); print("refresh all: new unit entries", count("unit") - before)
P:BuildClass(); print("builds logged (5 ms or more only):", count("build"))
-- probes: a CC cast on the target (its plate nameplate7), the plate goes, comes back as nameplate9; in a group
local GUIDS = { target = "Creature-1", nameplate7 = "Creature-1", nameplate9 = "Creature-1", nameplate2 = "Creature-2" }
function UnitGUID(unit) return GUIDS[unit] end
function IsInGroup() return true end
C_NamePlate.GetNamePlateForUnit = function(unit) if unit == "target" then return { namePlateUnitToken = "nameplate7" } end end
INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 5782)
fire("UNIT_AURA", "party1target"); fire("UNIT_AURA", "party2target"); fire("UNIT_TARGET", "party1")
fire("NAME_PLATE_UNIT_REMOVED", "nameplate7")
fire("NAME_PLATE_UNIT_ADDED", "nameplate2"); fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
local castEntry = log.cast[#log.cast]
print("CC cast probe:", castEntry.probe and castEntry.probe.targetPlate, castEntry.probe and castEntry.probe.targetGUID)
for _, e in ipairs(ProcableDebugDB.log.probe or {}) do print("probe:", e.what, "guid", tostring(e.guid), "dead", tostring(e.dead), "compare", tostring(e.canCompare)) end
local lf = log.fight[#log.fight]
print("fight: in group", lf.inGroup, "party target aura events", lf.partyTargetAuraEvents, "party target changes", lf.partyTargetChanges, "added plate IDs plain", lf.addedPlateGUID.plain)
local saved = 0 for _, kind in pairs(ProcableDebugDB.log) do for _, e in ipairs(kind) do for _, v in pairs(e) do if v == "Creature-1" then saved = saved + 1 end end end end
print("IDs saved in the log:", saved)
-- layout snapshots: a followed buff (the first missing-buff item, or the seal) with 100 s left, then gone
local slots = {}
for _, s in ipairs(P.Reminders.DebugSlots and P.Reminders.DebugSlots() or {}) do
  if s.container then slots[#slots + 1] = s end
end
local module = P:ClassModule()
if #slots == 0 and module.DebugSlots then slots = module:DebugSlots() end
local slot = slots[1]
if slot then
  local id = next(slot.ids)
  C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
    if unit == "player" and i == 1 and BUFF_UP then return { name = "Buff", spellId = id, expirationTime = GetTime() + 100 } end
  end
  BUFF_UP = true; fire("UNIT_AURA", "player"); ADVANCE(NOW + 1)
  BUFF_UP = false; fire("UNIT_AURA", "player"); ADVANCE(NOW + 1)
  for _, e in ipairs(ProcableDebugDB.log.layout or {}) do
    print("layout:", e.what, e.why, "left", tostring(e.buffLeft), "warn", e.warn, "slot", e.slot and "rect" or "nil",
      "missing icon", e.missingIcon and "rect" or "nil", "countdown", e.countdown and "parts" or "nil")
  end
else
  print("layout: no reminder or seal slot for", CLASS)
end
P.DebugClear(); print("after clear: entries", count("cast") + count("error"), "info", ProcableDebugDB.info.why)
P:SetGlobal("debug.collect", false); fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 5782)
print("setting off again: casts logged", count("cast"))

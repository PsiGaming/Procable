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
local a = log.auras[#log.auras]; print("auras on target:", table.concat(a.auras, "; "))
P.DebugClear(); print("after clear: entries", count("cast") + count("error"), "info", ProcableDebugDB.info.why)
P:SetGlobal("debug.collect", false); fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 5782)
print("setting off again: casts logged", count("cast"))

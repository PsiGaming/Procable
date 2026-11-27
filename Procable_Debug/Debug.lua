-- Procable_Debug: Procable's debug companion (same zip, loaded on demand). Procable loads it at login, or when the
-- player ticks "Collect debug data" (General page), and it collects what helps improve Procable into its own saved
-- file, ProcableDebug.lua (written on /reload or logout), apart from Procable's settings. While the setting is off
-- nothing is loaded; switched off after loading, nothing more is recorded.
--
-- What it keeps (each kind capped at LIMIT entries, oldest dropped):
--   info     the client build, Procable's version, class, profile, settings that differ from the defaults, learned
--            spell IDs, game settings that matter (enemy nameplates, Cooldown Manager), every tracked ID list
--   error    every "Procable: error in ..." (also the repeats chat doesn't show)
--   cast     your casts: spell, ID, which tracked list has it, target there or not, nameplates up
--   unit     the crowd control displays per unit: shown or not and why ("dead", "gone", "nameplate removed",
--            "dead: secret" when the game hides it); only changes are logged (UNIT_HEALTH fires all the time)
--   auras    out of combat: your own auras on your target and on you, and which tracked list has each ID, or "not
--            tracked" (finds IDs Procable misses); only when the set changes
--   fight    per fight: length, nameplates added / removed, Procable's (and this addon's) cost from Blizzard's addon
--            profiler
-- It never records your character's name; only a profile you copied for one character carries that name (the file
-- stays on your computer; send it to the author yourself).

local ADDON = ...
local P = _G.Procable
if not P then return end

local LIMIT = 300
local PROFILED = { "Procable", "Procable_Debug" }
local METRICS = { "RecentAverageTime", "PeakTime", "EncounterAverageTime" }

local db
local frame = CreateFrame("Frame")

local function Collecting()
  return db ~= nil and P:GetGlobal("debug.collect") == true
end

local function Add(kind, entry)
  if not Collecting() then return end
  entry.time = date("%Y-%m-%d %H:%M:%S")
  entry.uptime = GetTime()
  entry.combat = InCombatLockdown() and true or nil
  local list = db.log[kind] or {}
  db.log[kind] = list
  list[#list + 1] = entry
  while #list > LIMIT do table.remove(list, 1) end
end

local function IdList(set)
  local list = {}
  for id in pairs(set or {}) do list[#list + 1] = id end
  table.sort(list)
  return list
end

-- A plain copy (ID sets as sorted lists of IDs), nothing secret.
local function Copy(value, depth)
  if type(value) ~= "table" then
    if P.IsSecret(value) then return "<secret>" end
    return value
  end
  if (depth or 0) > 6 then return "..." end
  local out = {}
  for k, v in pairs(value) do out[k] = Copy(v, (depth or 0) + 1) end
  return out
end

local function Tracked()
  local out = {}
  for category, keys in pairs(P.tracked or {}) do
    out[category] = {}
    for key, ids in pairs(keys) do out[category][key] = IdList(ids) end
  end
  return out
end

-- Which tracked lists have this spell ID ("target:lacerate, cc:fear"), or nil.
local function InWhich(id)
  local found = {}
  for category, keys in pairs(P.tracked or {}) do
    for key, ids in pairs(keys) do
      if ids[id] then found[#found + 1] = category .. ":" .. key end
    end
  end
  table.sort(found)
  return #found > 0 and table.concat(found, ", ") or nil
end

local function CVar(name)
  local ok, value = pcall(GetCVar, name)
  return ok and value or nil
end

local function Snapshot(why)
  local build = { GetBuildInfo() }
  db.info = {
    why = why,
    time = date("%Y-%m-%d %H:%M:%S"),
    build = { version = build[1], build = build[2], interface = build[4] },
    procable = P.version,
    debug = C_AddOns.GetAddOnMetadata(ADDON, "Version"),
    class = P.classFile,
    profile = P:ProfileName(),
    changedSettings = Copy(P:Profile()),
    changedGlobal = Copy(P.db and P.db.global),
    learned = Copy(P.char and P.char.learned),
    gameSettings = { nameplateShowEnemies = CVar("nameplateShowEnemies"),
      cooldownViewerEnabled = CVar("cooldownViewerEnabled") },
    tracked = Tracked(),
  }
end

local function NameplateCount()
  if not (C_NamePlate and C_NamePlate.GetNamePlates) then return nil end
  local ok, plates = pcall(C_NamePlate.GetNamePlates)
  return ok and type(plates) == "table" and #plates or nil
end

local function Profiler()
  if not (C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric and Enum and Enum.AddOnProfilerMetric) then
    return nil
  end
  local out = {}
  for _, addon in ipairs(PROFILED) do
    out[addon] = {}
    for _, name in ipairs(METRICS) do
      local metric = Enum.AddOnProfilerMetric[name]
      if metric ~= nil then
        local ok, value = pcall(C_AddOnProfiler.GetAddOnMetric, addon, metric)
        out[addon][name] = ok and Copy(value) or nil
      end
    end
  end
  return out
end

-- Out of combat only (auras are hidden in combat): your own auras on a unit, logged when the set changes.
local lastAuras = {}
local function Auras(unit, filter)
  if InCombatLockdown() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
  local list = {}
  for i = 1, 40 do
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
    if not ok or aura == nil then break end
    local id, name = aura.spellId, aura.name
    if not P.IsSecret(id) and not P.IsSecret(name) then
      list[#list + 1] = tostring(name) .. " " .. tostring(id) .. " -> " .. (InWhich(id) or "not tracked")
    end
  end
  local key = unit .. "|" .. filter .. "|" .. table.concat(list, "; ")
  if lastAuras[unit .. filter] == key then return end
  lastAuras[unit .. filter] = key
  if #list > 0 then Add("auras", { unit = unit, filter = filter, auras = list }) end
end

-- Unit states from Procable's crowd control: only changes (UNIT_HEALTH fires constantly), and every refresh.
local lastUnit = {}
local function Sink(kind, data)
  if kind == "unit" then
    local state = tostring(data.shown) .. "|" .. tostring(data.why)
    if not data.refresh and lastUnit[data.unit] == state then return end
    lastUnit[data.unit] = state
  end
  Add(kind, data)
end

local fight
local handlers = {
  UNIT_SPELLCAST_SUCCEEDED = function(unit, _, spellID)
    if unit ~= "player" or P.IsSecret(spellID) then return end
    local okT, target = pcall(UnitExists, "target")
    Add("cast", { id = spellID, name = P.SpellName(spellID), tracked = InWhich(spellID),
      target = okT and not P.IsSecret(target) and target or nil, nameplates = NameplateCount() })
  end,
  PLAYER_REGEN_DISABLED = function()
    fight = { start = GetTime(), added = 0, removed = 0 }
  end,
  PLAYER_REGEN_ENABLED = function()
    if fight then
      Add("fight", { seconds = GetTime() - fight.start, nameplatesAdded = fight.added,
        nameplatesRemoved = fight.removed, profiler = Profiler() })
      fight = nil
    end
    Auras("target", "HARMFUL|PLAYER")
    Auras("player", "HELPFUL")
  end,
  NAME_PLATE_UNIT_ADDED = function() if fight then fight.added = fight.added + 1 end end,
  NAME_PLATE_UNIT_REMOVED = function() if fight then fight.removed = fight.removed + 1 end end,
  PLAYER_TARGET_CHANGED = function() Auras("target", "HARMFUL|PLAYER") end,
  UNIT_AURA = function(unit)
    if unit == "target" then Auras("target", "HARMFUL|PLAYER") elseif unit == "player" then Auras("player", "HELPFUL") end
  end,
  PLAYER_LOGOUT = function() Snapshot("logout") end,
}

local function Start()
  ProcableDebugDB = type(ProcableDebugDB) == "table" and ProcableDebugDB or {}
  db = ProcableDebugDB
  db.version = 1
  db.log = db.log or {}
  P.debugSink = Sink
  P.DebugClear = function()
    db.log = {}
    wipe(lastAuras)
    wipe(lastUnit)
    Snapshot("cleared")
    P:Print("debug data cleared.")
  end
  Snapshot("start")
  for event in pairs(handlers) do
    if event == "UNIT_AURA" then frame:RegisterUnitEvent(event, "player", "target")
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then frame:RegisterUnitEvent(event, "player")
    else frame:RegisterEvent(event) end
  end
  P:Print("collecting debug data into ProcableDebug.lua (written on /reload or logout).")
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, ...)
  if event == "ADDON_LOADED" then
    if ... == ADDON then
      frame:UnregisterEvent("ADDON_LOADED")
      P:Call("debug start", Start)
    end
    return
  end
  local handler = handlers[event]
  if handler then P:Call("debug " .. event, handler, ...) end
end)

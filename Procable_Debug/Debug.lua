-- Procable_Debug: Procable's debug companion (same zip, loaded on demand). Procable loads it at login, or when the
-- player ticks "Collect debug data" (Debug page), and it collects what helps improve Procable into its own saved
-- file, Procable_Debug.lua (written on /reload or logout), apart from Procable's settings. While the setting is off
-- nothing is loaded; switched off after loading, nothing more is recorded.
--
-- What it keeps (each kind capped at LIMIT entries, oldest dropped):
--   info     the client build, Procable's version, class, profile, settings that differ from the defaults, learned
--            spell IDs, game settings that matter (enemy nameplates, Cooldown Manager), every tracked ID list
--   error    every "Procable: error in ..." (also the repeats chat doesn't show)
--   cast     your casts: spell, ID, which tracked list has it, target there or not, nameplates up
--   unit     the crowd control displays per unit: shown or not and why ("dead", "gone", "nameplate removed",
--            "dead: secret" when the game hides it); only real changes ("gone" and "nameplate removed" count as one
--            state, a unit that never existed isn't logged going away, and nameplates only during fights)
--   auras    out of combat: your own auras on your target and on you, and which tracked list has each ID, or "not
--            tracked" (finds IDs Procable misses); each ID once per session per unit
--   build    Procable's displays being (re)built, in milliseconds, when it took 5 ms or more: the total and each
--            part's share (class widgets, target row, reminders, crowd control, shield), nameplate displays made
--            and the highest nameplate number seen so far
--   ccPlates  each time more nameplate displays were made for crowd control (from, to, the nameplate that asked)
--   probe    for a guessed CC countdown: when the enemy your last CC went on loses its nameplate (whether its ID and
--            death were readable then) and when its nameplate comes back; casts of CC also say whether your
--            target's nameplate and ID were readable
--   layout   where each buff reminder's and the seal's parts really are on screen (its slot, the "missing" icon,
--            the countdown's text): taken just inside the warning window, just after the buff ends, and when it's
--            missing
--   fight    per fight: length, nameplates added / removed (and whether added plates' IDs were readable), in a group
--            how many aura and target events came for party members' targets, how many "absorb changed" events
--            came for you, the highest nameplate number in the fight and the nameplate displays made then,
--            Procable's (and this addon's) cost from Blizzard's addon profiler
--            and how many writes to the shield arcs the game refused in the fight (with the first refusal's message),
--            and what your own aura events said about added auras (none / hidden / readable: whether "a buff was
--            added" can be told in combat)
--   absorbTop  each time a shield arc's 100% was set (a shield landed): what showed it (your cast, a shield added,
--            a buff added in combat)
--   taxi     each start and end of a flight path as Procable saw it (the Situational area hides while flying)
--   dead     each death and return to life as Procable saw it (the Situational area hides while dead or a ghost)
--   sound    each alert sound Procable played (the seal's "about to run out" and "missing"), in combat or not:
--            which sound, whether the game said it would play it, and the Blizzard fallback when it wouldn't
--   absorbSetup  when a shield arc's display is made: which arc, and whether the game's heal prediction calculator
--            exists
-- It never records your character's name; only a profile you copied for one character carries that name (the file
-- stays on your computer; send it to Procable's developer yourself).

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
      cooldownViewerEnabled = CVar("cooldownViewerEnabled"), nameplateMaxDistance = CVar("nameplateMaxDistance") },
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

-- Out of combat only (auras are hidden in combat): your own auras on a unit, each ID logged once per session (with
-- what else of yours was there at the time), so buffs coming and going don't fill the log.
local seenAuras = {}
local function Auras(unit, filter)
  if InCombatLockdown() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
  local list, new = {}, {}
  local seen = seenAuras[unit .. filter] or {}
  seenAuras[unit .. filter] = seen
  for i = 1, 40 do
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
    if not ok or aura == nil then break end
    local id, name = aura.spellId, aura.name
    if not P.IsSecret(id) and not P.IsSecret(name) then
      local text = tostring(name) .. " " .. tostring(id) .. " -> " .. (InWhich(id) or "not tracked")
      list[#list + 1] = text
      if not seen[id] then
        seen[id] = true
        new[#new + 1] = text
      end
    end
  end
  if #new > 0 then Add("auras", { unit = unit, filter = filter, new = new, all = list }) end
end

-- Unit states from Procable's crowd control: only changes (UNIT_HEALTH and refreshes come all the time).
local lastUnit = {}
local function UnitState(data)
  if data.shown then return "shown" end
  if data.why == "nameplate removed" then return "gone" end
  return tostring(data.why)
end

local function Sink(kind, data)
  if kind == "unit" then
    local state = UnitState(data)
    local last = lastUnit[data.unit]
    lastUnit[data.unit] = state
    if state == last or (last == nil and state == "gone") then return end
    -- Nameplates coming and going out of combat tell nothing (and were half of a file's unit entries).
    if not InCombatLockdown() and type(data.unit) == "string" and data.unit:find("^nameplate") then return end
    data.refresh = nil
  elseif kind == "build" then
    if type(data.ms) ~= "number" or data.ms < 5 then return end
  end
  Add(kind, data)
end

-- Probes for a guessed countdown once an enemy's nameplate goes (plan/DESIGN.md §13): in combat, can Procable tell
-- which nameplate your CC went on, is that enemy's ID and death readable when its plate goes and when a plate comes
-- back, and does the game send aura events for a party member's target? Only whether things are readable is
-- logged; IDs stay in memory for the comparison and are never saved.
local function Readable(fn, ...)
  if type(fn) ~= "function" then return "missing" end
  local ok, value = pcall(fn, ...)
  if not ok then return "error" end
  if P.IsSecret(value) then return "secret" end
  if value == nil then return "nil" end
  return "plain"
end

local function DeadState(unit)
  local ok, dead = pcall(UnitIsDead, unit)
  if not ok then return "error" end
  if P.IsSecret(dead) then return "secret" end
  return tostring(dead)
end

local function PlateToken(unit)
  if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return nil, "missing" end
  local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
  if not ok then return nil, "error" end
  if P.IsSecret(plate) then return nil, "secret" end
  if not plate then return nil, "nil" end
  local token = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
  if type(token) ~= "string" or P.IsSecret(token) then return nil, "no token" end
  return token, "plain"
end

local function PlainGUID(unit)
  local ok, guid = pcall(UnitGUID, unit)
  if ok and type(guid) == "string" and not P.IsSecret(guid) then return guid end
end

-- Where the reminders' and the seal's parts really are on screen. The countdown (the game's text with the icon in
-- it) and the "missing" icon should cover the same square; logged automatically: when a buff of yours that a
-- reminder or the seal follows is found with time left, snapshots are scheduled just inside its warning window and
-- just after it ends; and one when it's missing. Positions are the game's screen units with each part's scale.
local function Num(v)
  if v == nil then return "nil" end
  if P.IsSecret(v) then return "secret" end
  if type(v) ~= "number" then return tostring(v) end
  return math.floor(v * 10 + 0.5) / 10
end

local function Get(region, method)
  if not region or not region[method] then return nil end
  local ok, value = pcall(region[method], region)
  if not ok then return "error" end
  return Num(value)
end

local function Rect(region)
  if not region then return nil end
  local ok, l, b, w, h = pcall(region.GetRect, region)
  if not ok then return "error" end
  return { left = Num(l), bottom = Num(b), width = Num(w), height = Num(h), scale = Get(region, "GetEffectiveScale"),
    visible = Get(region, "IsVisible") }
end

local function LayoutSlots()
  local list = {}
  if P.Reminders and P.Reminders.DebugSlots then
    -- Not the "while up" items: no missing icon and no warning window, and a short proc would fill the log.
    for _, s in ipairs(P.Reminders.DebugSlots() or {}) do
      if s.mode ~= "up" then list[#list + 1] = s end
    end
  end
  local module = P.ClassModule and P:ClassModule()
  if module and module.DebugSlots then
    for _, s in ipairs(module:DebugSlots() or {}) do list[#list + 1] = s end
  end
  return list
end

local function Countdowns(slot)
  local out = {}
  for _, key in ipairs(slot.warnKeys or { slot.warnKey }) do
    local parts = P.Auras.countdownParts and P.Auras.countdownParts[key]
    if parts then
      out[key] = { button = Rect(parts.button), text = Rect(parts.text),
        textWidth = Get(parts.text, "GetStringWidth"), textHeight = Get(parts.text, "GetStringHeight"),
        markupSize = parts.markupSize }
    end
  end
  return next(out) and out or nil
end

-- Out of combat: the matching buff's expiration time, or nil when it's not on you.
local function BuffExpires(slot)
  if InCombatLockdown() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return "unknown" end
  for i = 1, 40 do
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
    if not ok or aura == nil then break end
    if not P.IsSecret(aura.spellId) and slot.ids and slot.ids[aura.spellId] then
      return (not P.IsSecret(aura.expirationTime)) and aura.expirationTime or "unknown"
    end
  end
  return nil
end

local function LayoutSnapshot(slot, why)
  local expires = BuffExpires(slot)
  local okR, resting = pcall(IsResting)
  Add("layout", { what = slot.debugKey or slot.reminder.key, why = why, warn = slot.warn,
    hiddenBy = slot.hiddenBy, resting = okR and Num(resting) or "error",
    atCampfire = P.Reminders.AtCampfire and P.Reminders.AtCampfire() or nil,
    inInstance = P.Reminders.InInstance and P.Reminders.InInstance() or nil,
    -- An aura with no end (a Paladin's aura) has expiration time 0.
    buffLeft = type(expires) == "number" and (expires == 0 and "no end" or Num(expires - GetTime()))
      or (expires or "missing"),
    slotAlpha = Get(slot.shown or slot.frame, "GetAlpha"), slot = Rect(slot.frame), missingIcon = Rect(slot.icon),
    countdownPlace = slot.spot and Rect(slot.spot) or nil, countdownOpen = slot.open,
    missingClip = Rect(slot.clip), missingDisplay = Rect(slot.container), countdown = Countdowns(slot),
    mode = slot.mode, upIcon = Rect(slot.upContainer) })
end

local layoutState, layoutToken = {}, {}
local function CheckLayout()
  if InCombatLockdown() then return end
  for _, slot in ipairs(LayoutSlots()) do
    local key = slot.debugKey or slot.reminder.key
    local expires = BuffExpires(slot)
    local state = type(expires) == "number" and ("up:" .. math.floor(expires)) or tostring(expires or "missing")
    if state ~= layoutState[key] then
      layoutState[key] = state
      layoutToken[key] = (layoutToken[key] or 0) + 1
      local token = layoutToken[key]
      local function Later(delay, why)
        C_Timer.After(math.max(0.5, delay), function()
          if layoutToken[key] == token then P:Call("debug layout", LayoutSnapshot, slot, why) end
        end)
      end
      if expires == nil then
        Later(0.5, "missing")
      elseif type(expires) == "number" then
        local left = expires - GetTime()
        if type(slot.warn) == "number" and slot.warn > 0 then Later(left - slot.warn + 1, "in the warning window") end
        Later(left + 1, "just after it ended")
      end
    end
  end
end

local CC_MEMORY = 60  -- seconds a CC cast is followed (longer than any CC lasts)
local lastCC  -- { at, token, guid, away }: in memory only
local PARTY_TARGETS = { party1target = true, party2target = true, party3target = true, party4target = true }
local PARTY = { party1 = true, party2 = true, party3 = true, party4 = true }

local function Count(t, key) t[key] = (t[key] or 0) + 1 end

local fight
local handlers = {
  UNIT_SPELLCAST_SUCCEEDED = function(unit, _, spellID)
    if unit ~= "player" or P.IsSecret(spellID) then return end
    local okT, target = pcall(UnitExists, "target")
    local tracked = InWhich(spellID)
    local entry = { id = spellID, name = P.SpellName(spellID), tracked = tracked,
      target = okT and not P.IsSecret(target) and target or nil, nameplates = NameplateCount() }
    if tracked and (tracked:find("cc:") or tracked:find("slows:")) then
      local token, plate = PlateToken("target")
      lastCC = { at = GetTime(), token = token, guid = PlainGUID("target") }
      entry.probe = { targetPlate = plate, targetGUID = Readable(UnitGUID, "target") }
    end
    Add("cast", entry)
  end,
  PLAYER_REGEN_DISABLED = function()
    fight = { start = GetTime(), added = 0, removed = 0, plateGUID = {}, partyTargetAura = 0, partyTargetChanged = 0,
      absorbChanged = 0, highestPlate = 0, auraAdded = { none = 0, hidden = 0, readable = 0 } }
    if P.Reticle and P.Reticle.DebugRefused then P.Reticle.DebugRefused() end
  end,
  UNIT_ABSORB_AMOUNT_CHANGED = function(unit)
    if fight and unit == "player" then fight.absorbChanged = fight.absorbChanged + 1 end
  end,
  PLAYER_REGEN_ENABLED = function()
    if fight then
      local inGroup = IsInGroup and IsInGroup() or false
      local refused, refusedMessage
      if P.Reticle and P.Reticle.DebugRefused then refused, refusedMessage = P.Reticle.DebugRefused() end
      Add("fight", { seconds = GetTime() - fight.start, nameplatesAdded = fight.added,
        nameplatesRemoved = fight.removed, profiler = Profiler(), addedPlateGUID = fight.plateGUID,
        inGroup = inGroup, partyTargetAuraEvents = inGroup and fight.partyTargetAura or nil,
        partyTargetChanges = inGroup and fight.partyTargetChanged or nil, absorbChanged = fight.absorbChanged,
        absorbRefused = refused, absorbRefusedMessage = refusedMessage, playerAuraAdded = fight.auraAdded,
        highestPlate = fight.highestPlate, ccPlates = P.CrowdControl and (P.CrowdControl.DebugPlates()) or nil })
      fight = nil
    end
    Auras("target", "HARMFUL|PLAYER")
    Auras("player", "HELPFUL")
    CheckLayout()
  end,
  NAME_PLATE_UNIT_ADDED = function(unit)
    if not fight then return end
    fight.added = fight.added + 1
    -- Whether the game numbers nameplates lowest first (5 enemies: 1-5) or keeps counting up (CrowdControl.lua
    -- makes nameplate displays on demand).
    local index = type(unit) == "string" and tonumber(unit:match("^nameplate(%d+)$"))
    if index and index > fight.highestPlate then fight.highestPlate = index end
    Count(fight.plateGUID, Readable(UnitGUID, unit))
    if lastCC and lastCC.away and lastCC.guid and GetTime() - lastCC.at < CC_MEMORY and PlainGUID(unit) == lastCC.guid then
      lastCC.away, lastCC.token = nil, unit
      Add("probe", { what = "CC'd enemy's nameplate back", seconds = GetTime() - lastCC.at })
    end
  end,
  NAME_PLATE_UNIT_REMOVED = function(unit)
    if fight then fight.removed = fight.removed + 1 end
    if lastCC and lastCC.token == unit and GetTime() - lastCC.at < CC_MEMORY then
      lastCC.away, lastCC.token = true, nil
      Add("probe", { what = "CC'd enemy's nameplate gone", seconds = GetTime() - lastCC.at,
        guid = Readable(UnitGUID, unit), dead = DeadState(unit), canCompare = lastCC.guid ~= nil })
    end
  end,
  UNIT_TARGET = function(unit) if fight and PARTY[unit] then fight.partyTargetChanged = fight.partyTargetChanged + 1 end end,
  PLAYER_TARGET_CHANGED = function() Auras("target", "HARMFUL|PLAYER") end,
  -- Every unit's aura events (also to count those for a party member's target, if the game sends any).
  UNIT_AURA = function(unit, info)
    if unit == "target" then Auras("target", "HARMFUL|PLAYER")
    elseif unit == "player" then
      if fight then
        local added  -- maybe hidden: never tested, only its type read
        if type(info) == "table" then added = info.addedAuras end
        local shape = type(added) == "nil" and "none" or (P.IsSecret(added) and "hidden" or "readable")
        fight.auraAdded[shape] = fight.auraAdded[shape] + 1
      end
      Auras("player", "HELPFUL")
      CheckLayout()
    elseif fight and PARTY_TARGETS[unit] then fight.partyTargetAura = fight.partyTargetAura + 1 end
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
    wipe(seenAuras)
    wipe(lastUnit)
    Snapshot("cleared")
    P:Print("debug data cleared.")
  end
  Snapshot("start")
  for event in pairs(handlers) do
    if event == "UNIT_SPELLCAST_SUCCEEDED" or event == "UNIT_ABSORB_AMOUNT_CHANGED" then
      frame:RegisterUnitEvent(event, "player")
    else frame:RegisterEvent(event) end
  end
  P:Print("collecting debug data into Procable_Debug.lua (written on /reload or logout).")
  C_Timer.After(5, function() P:Call("debug layout", CheckLayout) end)  -- after Procable's displays are built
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

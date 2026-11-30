-- Procable: the core. Namespace, events, combat handling, slash commands.
--
-- Files (Procable.toc order):
--   Core.lua     this file
--   Data.lua     saved settings: profiles ("Universal" first), defaults, overrides
--   Sounds.lua   the sound list and playing a sound
--   Layout.lua   the centre anchor, the areas around it, unlocking, the grid, snapping
--   Auras.lua    Blizzard's aura display (the only thing that can show auras in combat on Forever)
--   Spells.lua   spells by name: their IDs from the spellbook and from what Procable sees (no rank lists)
--   Target.lua   the target area: one row per class that closes up; yours or anyone's per spell
--   Reminders.lua  missing-buff reminders (Fortitude, Mark of the Wild, Demon Armor, ...)
--   Reticle.lua  arcs beside your character that drain (Inner Fire's charges, shields); Media/ has their textures
--   Classes/*    one module per class: what that class tracks and how
--   Options.lua  the options window and the same pages in Blizzard's Options > AddOns
--   Minimap.lua  the minimap button
--
-- Performance (plan/BRIEF.md "Performance: core guidelines"): react to game events, don't poll; build Blizzard's
-- displays out of combat only, once; in combat only Blizzard's code and our own frames' visibility change.

local ADDON_NAME, P = ...
_G.Procable = P  -- for /dump and other addons; nothing in Procable relies on the global

P.name = ADDON_NAME
P.version = C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "?"
P.classFile = select(2, UnitClass("player"))
P.modules = {}  -- class modules, by class file name ("PALADIN")

local PREFIX = "|cffffb833Procable:|r "

function P:Print(msg)
  print(PREFIX .. msg)
end

-- Runs fn in pcall; each different error is printed once (test builds: the tester should see them).
local shownErrors = {}
function P:Call(label, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then
    local text = label .. ": " .. tostring(err)
    self:Debug("error", { text = text })
    if not shownErrors[text] then
      shownErrors[text] = true
      self:Print("|cffff4040error|r in " .. text)
    end
  end
  return ok
end

---------------------------------------------------------------------------
-- Debug data: the companion addon Procable_Debug (same zip, loaded on demand) collects it into its own saved file
-- when "Collect debug data" is on (Debug page). It sets P.debugSink when it loads; until then P:Debug does
-- nothing, so without it Procable pays nothing.
---------------------------------------------------------------------------

function P:Debug(kind, data)
  local sink = self.debugSink
  if sink then pcall(sink, kind, data) end
end

-- Spell ID sets the displays track, by category and key (Target, Reminders, CrowdControl fill it when they build):
-- the debug companion compares what's really on you and your target with them, out of combat.
P.tracked = {}
function P:Track(category, key, ids)
  self.tracked[category] = self.tracked[category] or {}
  self.tracked[category][key] = ids
end

-- Loads the debug companion (out of combat). Returns nothing; prints why when it can't.
function P:LoadDebug()
  if self.bypassedBy then return end
  self:OutOfCombat("load debug", function()
    if self.debugSink then return end
    local ok, loaded, reason = pcall(C_AddOns.LoadAddOn, "Procable_Debug")
    if not ok or not loaded then
      self:Print("couldn't load Procable_Debug (" .. tostring(ok and reason or loaded) .. "): is it installed and "
        .. "enabled in the AddOns list?")
    end
  end)
end

function P.IsSecret(value)
  return issecretvalue ~= nil and issecretvalue(value) or false
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local handlers = {}

-- P:On(event, fn): fn(event, ...) runs on every `event`. Several handlers per event are fine.
function P:On(event, fn)
  if not handlers[event] then
    handlers[event] = {}
    if not P.bypassedBy then eventFrame:RegisterEvent(event) end
  end
  table.insert(handlers[event], fn)
end

-- P:OnUnit(event, unit, fn): only for that unit (RegisterUnitEvent: the game doesn't wake us for other units).
local unitFrames = {}
function P:OnUnit(event, unit, fn)
  local key = event .. "|" .. unit
  local f = unitFrames[key]
  if not f then
    f = CreateFrame("Frame")
    f.handlers = {}
    if not P.bypassedBy then f:RegisterUnitEvent(event, unit) end
    f:SetScript("OnEvent", function(_, e, ...)
      for _, h in ipairs(f.handlers) do P:Call(e, h, e, ...) end
    end)
    unitFrames[key] = f
  end
  table.insert(f.handlers, fn)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
  for _, fn in ipairs(handlers[event] or {}) do P:Call(event, fn, event, ...) end
end)

---------------------------------------------------------------------------
-- Combat: the game forbids changing Blizzard's aura displays in combat, so setup work waits for the fight's end.
---------------------------------------------------------------------------

local afterCombat = {}  -- key -> fn
local afterCombatOrder = {}

function P.InCombat()
  return InCombatLockdown() and true or false
end

-- Runs fn now, or once after the current fight if in combat. The same key queued twice runs once.
function P:OutOfCombat(key, fn)
  if not P.InCombat() then
    P:Call(key, fn)
    return
  end
  if not afterCombat[key] then afterCombatOrder[#afterCombatOrder + 1] = key end
  afterCombat[key] = fn
end

P:On("PLAYER_REGEN_ENABLED", function()
  local order = afterCombatOrder
  local queued = afterCombat
  afterCombat, afterCombatOrder = {}, {}
  for _, key in ipairs(order) do P:Call(key, queued[key]) end
end)

---------------------------------------------------------------------------
-- Class modules
---------------------------------------------------------------------------

-- Classes/*.lua register themselves: P:RegisterClass("PALADIN", { Build = fn, Refresh = fn, options = fn, ... }).
function P:RegisterClass(classFile, module)
  module.classFile = classFile
  self.modules[classFile] = module
end

-- Companions: a class module may name another addon that already does its job (M.companion: MageProcs for the
-- Mage, Huntard for the Hunter). When that addon is loaded on this character, Procable is off here unless the
-- class's "Enable Procable while ... is active" setting is on: nothing is built and every game event Procable
-- listens to is unregistered, so it costs nothing; the options stay open (the class page says why and has the
-- switch; the other pages are greyed). Decided at login: a change of the setting applies after a reload.
local function LoadedCompanion()
  local module = P:ClassModule()
  local name = module and module.companion
  if not name then return nil end
  local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
  if ok and loaded == true then return name end
end

function P:Companion()
  return LoadedCompanion()
end

local function Bypass()
  local name = LoadedCompanion()
  if not name or P:Get("classes." .. P.classFile .. ".withCompanion") then return false end
  P.bypassedBy = name
  eventFrame:UnregisterAllEvents()
  for _, f in pairs(unitFrames) do f:UnregisterAllEvents() end
  P:Print(name .. " is active on this character, so Procable is off here. To run both, use the switch on "
    .. "Procable's " .. (P:ClassModule().title or P.classFile) .. " page (/pro).")
  return true
end

function P:ClassModule()
  return self.modules[self.classFile]
end

-- Builds the current class's widgets (out of combat). Called at login and when settings change.
-- For the debug companion: each part's share of a build, in milliseconds. Parts that time themselves (Target,
-- Reminders) add to the current build's table.
function P:Now()
  return debugprofilestop and debugprofilestop() or nil
end

function P:BuildPart(name, start)
  local now = self:Now()
  if not (self.buildParts and start and now) then return end
  self.buildParts[name] = (self.buildParts[name] or 0) + (now - start)
end

-- A slider being dragged (Options.lua) asks for one build when it stops (0.3 s after the last change) instead of
-- one per step.
local buildSoonToken = 0
function P:BuildClass()
  if self.bypassedBy then return end
  local module = self:ClassModule()
  if not module or not module.Build then return end
  if self.buildSoon then
    buildSoonToken = buildSoonToken + 1
    local token = buildSoonToken
    C_Timer.After(0.3, function() if token == buildSoonToken then P:BuildClass() end end)
    return
  end
  self:OutOfCombat("build class", function()
    local start = P:Now()
    P.buildParts = {}
    local t = P:Now()
    module:Build()
    P:BuildPart("class", t)
    t = P:Now()
    if P.CrowdControl then P.CrowdControl.Build() end
    P:BuildPart("crowdControl", t)
    t = P:Now()
    if P.Shield then P.Shield.Build() end
    P:BuildPart("shield", t)
    local parts = P.buildParts
    P.buildParts = nil
    -- The class's own widgets: its whole build less the parts timed inside it.
    if parts.class then parts.class = parts.class - (parts.target or 0) - (parts.reminders or 0) end
    if start then
      local plates, highest
      if P.CrowdControl and P.CrowdControl.DebugPlates then plates, highest = P.CrowdControl.DebugPlates() end
      P:Debug("build", { ms = P:Now() - start, parts = parts, ccPlates = plates, highestPlate = highest })
    end
  end)
end

---------------------------------------------------------------------------
-- Login
---------------------------------------------------------------------------

P:On("ADDON_LOADED", function(_, name)
  if name ~= ADDON_NAME then return end
  P:InitData()
end)

P:On("PLAYER_LOGIN", function()
  P.classFile = select(2, UnitClass("player"))
  P:CheckCharacterKey()
  P:BuildLayout()
  if not Bypass() then
    if P:GetGlobal("debug.collect") then P:LoadDebug() end
    P:BuildClass()
  end
  if P.CreateMinimapButton then P:Call("minimap", P.CreateMinimapButton, P) end
  if P.RegisterBlizzardOptions then P:Call("options", P.RegisterBlizzardOptions, P) end
end)

---------------------------------------------------------------------------
-- Slash command: /procable, /pro
---------------------------------------------------------------------------

SLASH_PROCABLE1 = "/procable"
SLASH_PROCABLE2 = "/pro"
SlashCmdList.PROCABLE = function(msg)
  if not P.db then return end
  msg = strtrim(msg or ""):lower()
  if msg == "" or msg == "settings" or msg == "options" or msg == "config" then
    P:ToggleOptions()
  elseif msg == "unlock" then
    P:SetUnlocked(true)
  elseif msg == "lock" then
    P:SetUnlocked(false)
  elseif msg == "reset" then
    P:ResetPositions()
  else
    P:Print("commands: /pro (options; also /pro settings), /pro unlock, /pro lock, /pro reset (positions)")
  end
end

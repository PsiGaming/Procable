NS = {}
OUT = {}
local function out(s) OUT[#OUT+1] = tostring(s) end
print = function(...) local t = {} for i=1,select("#",...) do t[#t+1]=tostring(select(i,...)) end out(table.concat(t," ")) end
local Obj = {}
local frames = {}
local function new(kind, name)
  local o = setmetatable({ kind = kind, _name = name, scripts = {}, hooks = {}, shown = true, events = {} }, Obj)
  frames[#frames+1] = o
  return o
end
Obj.__index = function(t, k)
  if k == "Text" then local f = new("FontString"); rawset(t, k, f); return f end
  return function(self, ...) return Obj.method(self, k, ...) end
end
function Obj.method(self, k, ...)
  local a = {...}
  if k == "CreateFontString" or k == "CreateTexture" or k == "CreateMaskTexture" then return new(k) end
  if k == "SetScript" then self.scripts[a[1]] = a[2]; return end
  if k == "HookScript" then self.hooks[a[1]] = self.hooks[a[1]] or {}; table.insert(self.hooks[a[1]], a[2]); return end
  if k == "GetScript" then return self.scripts[a[1]] end
  if k == "Show" then self.shown = true; Obj.fire(self, "OnShow"); return end
  if k == "Hide" then self.shown = false; return end
  if k == "SetShown" then if a[1] then Obj.method(self, "Show") else self.shown = false end; return end
  if k == "IsShown" or k == "IsVisible" then return self.shown end
  if k == "SetChecked" then self.checked = a[1]; return end
  if k == "GetChecked" then return self.checked end
  if k == "SetText" then self.text = a[1]; return end
  if k == "GetText" then return self.text end
  if k == "GetStringHeight" then return 12 end
  if k == "GetName" then return self._name end
  if k == "RegisterEvent" then
    if a[1] == "COMBAT_LOG_EVENT_UNFILTERED" then CLEU_TOUCHED = (CLEU_TOUCHED or 0) + 1; error("COMBAT_LOG_EVENT_UNFILTERED is restricted") end
    self.events[a[1]] = true; REGISTERED = REGISTERED or {}; if not rawget(self, "reg") then rawset(self, "reg", true); REGISTERED[#REGISTERED+1] = self end; return end
  if k == "GetAlpha" then return 0 end
  if k == "GetItemFrames" then return self.items or {} end
  return nil
end
function Obj.fire(self, script, ...)
  if self.scripts[script] then self.scripts[script](self, ...) end
  for _, h in ipairs(self.hooks[script] or {}) do h(self, ...) end
end
FIRE = Obj.fire
FRAMES = frames
function CreateFrame(kind, name, parent, template) local f = new(kind, name); f.template = template; if name then _G[name] = f end; return f end
UIParent = CreateFrame("Frame", "UIParent")
GameTooltip = CreateFrame("Frame", "GameTooltip")
UISpecialFrames = {}
function hooksecurefunc(t, m, fn) local orig = t[m]; HOOKS = (HOOKS or 0) + 1; rawset(t, m, function(...) local r = {orig(...)}; fn(...); return unpack(r) end) end
TIMERS = {}
C_Timer = { After = function(s, fn) TIMERS[#TIMERS+1] = fn end, NewTicker = function() end }
function RUNTIMERS() local t = TIMERS; TIMERS = {}; for _, fn in ipairs(t) do fn() end end
function GetTime() return 100 end
function time() return 1795500000 end
date = os.date
function GetBuildInfo() return "1.60.1", "71139", "Nov 25 2026", 16001 end
function GetRealmName() return "Testrealm" end
function GetNormalizedRealmName() return "Testrealm" end
function GetRealmID() return 1 end
function UnitFactionGroup() return "Alliance" end
function GetLocale() return "enUS" end
function UnitName() return "Tester" end
function UnitFullName() return "Tester", "Testlast" end
function UnitClass() return "Paladin", "PALADIN" end
function UnitLevel() return 34 end
INCOMBAT = false
function InCombatLockdown() return INCOMBAT end
function UnitExists(u) return u == "target" or u == "nameplate1" or u == "nameplate2" end
function UnitPower() if INCOMBAT then return SECRET end return 500 end
function IsInRaid() return false end
function IsInGroup() return false end
function IsInInstance() return false end
function GetNumGroupMembers() return 0 end
function UnitPowerMax() return 1200 end
function UnitHealth() return 900 end
function UnitGetTotalAbsorbs() return 0 end
function UnitCanAttack() return true end
function GetShapeshiftForm() return 0 end
function ReloadUI() end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
SECRET = setmetatable({}, { __tostring = function() return "SECRET" end })
function issecretvalue(v) return v == SECRET end
function issecrettable(v) return false end
function canaccesstable(v) return true end
C_CVar = { GetCVar = function(n) return "1" end }
C_AddOns = { GetNumAddOns = function() return 1 end, GetAddOnInfo = function() return "PsiLab", "PsiLab" end,
  IsAddOnLoaded = function(n) return n == "PsiLab" or n == "PallySealCooldowns" end, GetAddOnMetadata = function() return "0.1.8" end }
C_AutoComplete = nil
C_Spell = { GetSpellName = function(id) return "Spell " .. id end, GetSpellCooldown = function() return { startTime = 0, duration = 0 } end,
  IsSpellUsable = function() return true, false end, IsSpellInRange = function() if INCOMBAT then return SECRET end return true end }
Enum = { CooldownViewerCategory = { Essential = 0, Utility = 1, TrackedBuff = 2, TrackedBar = 3 }, SpellBookSpellBank = { Player = 0, Pet = 1 },
  AddOnProfilerMetric = { SessionAverageTime = 0, RecentAverageTime = 1, EncounterAverageTime = 2, LastTime = 3, PeakTime = 4 } }
C_CooldownViewer = {
  IsCooldownViewerAvailable = function() return true end,
  GetLayoutData = function() return "abc" end,
  GetCooldownViewerCategorySet = function(cat, unlearned) if cat == 2 then return { 11, 12 } end return { 1 } end,
  GetCooldownViewerCooldownInfo = function(id) return { cooldownID = id, spellID = 20154 + id, linkedSpellIDs = { 21084 }, selfAura = true, hasAura = true, isKnown = id ~= 12, category = 2 } end,
}
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 2 end,
  GetSpellBookSkillLineInfo = function(i) return { name = i == 1 and "General" or "Retribution", itemIndexOffset = (i-1)*2, numSpellBookItems = 2, specID = 0 } end,
  GetSpellBookItemInfo = function(index) return { spellID = 20000 + index, actionID = index, name = "Item" .. index, itemType = 1, isPassive = index == 3, isOffSpec = false } end,
  IsSpellKnown = function(id) return id ~= 20166 end, IsSpellInSpellBook = function() return true end, IsSpellKnownOrInSpellBook = function() return true end,
}
C_ClassTalents = { GetActiveConfigID = function() return 7 end }
C_Traits = { GetConfigInfo = function() return { treeIDs = { 9 } } end,
  GetGroupDisplayInfoByTreeID = function() return { { groupID = 1, displayName = "Holy", orderIndex = 0 }, { groupID = 2, displayName = "Protection", orderIndex = 1 }, { groupID = 3, displayName = "Retribution", orderIndex = 2 } } end,
  GetGroupCurrencyInfo = function() return { { traitNodeGroupID = 3, currencyInfos = { { spent = 21 } } }, { traitNodeGroupID = 1, currencyInfos = { { spent = 5 } } } } end }
C_UnitAuras = {
  GetAuraDataByIndex = function(unit, i, filter) if i > 2 then return nil end
    if INCOMBAT and unit == "target" then return { spellId = SECRET, name = SECRET, auraInstanceID = SECRET } end
    return { spellId = 20154 + i, name = "Aura" .. i, applications = i == 1 and 20 or 0, duration = 30, auraInstanceID = 500 + i, isFromPlayerOrPlayerPet = true, points = { 42 } } end,
  GetAuraDataByAuraInstanceID = function(unit, id) return { spellId = 20155, applications = SECRET } end,
}
C_AddOnProfiler = { IsEnabled = function() return true end, GetOverallMetric = function() return 0.5 end, GetApplicationMetric = function() return 3.2 end, GetAddOnMetric = function(a) return a == "PsiLab" and 0.01 or 0.2 end }
Settings = { RegisterCanvasLayoutCategory = function(f, n) SETTINGS = (SETTINGS or 0) + 1; return { name = n } end, RegisterAddOnCategory = function() end,
  RegisterCanvasLayoutSubcategory = function(p, f, n) SUBCATS = (SUBCATS or {}); SUBCATS[#SUBCATS+1] = n; return { name = n } end }
SlashCmdList = {}
SLASH_SOMEPRO1 = "/pro"

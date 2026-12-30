NS = {}
OUT = {}
local function out(s) OUT[#OUT+1] = tostring(s) end
print = function(...) local t = {} for i=1,select("#",...) do t[#t+1]=tostring(select(i,...)) end out(table.concat(t," ")) end
local Obj = {}
FRAMES = {}
local function new(kind, name)
  local o = setmetatable({ kind = kind, _name = name, scripts = {}, hooks = {}, shown = true, events = {}, alpha = 1, calls = {} }, Obj)
  FRAMES[#FRAMES+1] = o
  return o
end
NEWOBJ = new
local CHILD = { Text = true, Slider = true, Back = true, Forward = true }
Obj.__index = function(t, k)
  if CHILD[k] then local f = new("child"); rawset(t, k, f); return f end
  return function(self, ...) return Obj.method(self, k, ...) end
end
-- The game's rule (Blizzard_AuraContainerFrameProviders.lua): after initializeFrame, each aura button gets
-- DenyTaintedAccessWhenAurasAreSecret, so in combat addon code may not change the button or anything in it.
local DENIED = { SetValue = true, SetMinMaxValues = true, SetAlpha = true, SetStatusBarColor = true, SetShown = true,
  Show = true, Hide = true, SetPoint = true, SetAllPoints = true, ClearAllPoints = true, SetSize = true }
local function InsideAuraButton(o)
  while o do
    if rawget(o, "restricted") then return true end
    o = rawget(o, "parent")
  end
  return false
end
function Obj.method(self, k, ...)
  local a = {...}
  local calls = rawget(self, "calls"); calls[k] = (calls[k] or 0) + 1
  if INCOMBAT and DENIED[k] and InsideAuraButton(self) then
    DENIEDCALLS = DENIEDCALLS or {}
    DENIEDCALLS[#DENIEDCALLS + 1] = k .. " on " .. tostring(rawget(self, "kind")) .. ": " .. debug.traceback("", 2):gsub("\n", " | "):sub(1, 300)
    error("Attempt to access forbidden object from code tainted by an AddOn (" .. k .. ")")
  end
  if k == "CreateFontString" or k == "CreateTexture" or k == "CreateMaskTexture" then
    local region = new(k); rawset(region, "parent", self); return region
  end
  if k == "CreateAnimationGroup" or k == "CreateAnimation" then return new(k) end
  -- The game plays these when it assigns a new aura to the button (a test plays them with PLAYASSIGNED).
  if k == "AddAuraAssignedAnimation" then ASSIGNED = ASSIGNED or {}; ASSIGNED[#ASSIGNED+1] = a[1]; return end
  if k == "SetScript" then self.scripts[a[1]] = a[2]; return end
  if k == "HookScript" then self.hooks[a[1]] = self.hooks[a[1]] or {}; table.insert(self.hooks[a[1]], a[2]); return end
  if k == "Show" then self.shown = true; Obj.fire(self, "OnShow"); return end
  if k == "Hide" then self.shown = false; return end
  if k == "SetShown" then if a[1] then Obj.method(self, "Show") else self.shown = false end; return end
  if k == "IsShown" or k == "IsVisible" then return self.shown end
  if k == "SetAlpha" then self.alpha = a[1]; return end
  if k == "GetAlpha" then return self.alpha end
  if k == "SetChecked" then self.checked = a[1]; return end
  if k == "GetChecked" then return self.checked end
  if k == "SetText" then self.text = a[1]; return end
  if k == "GetText" then return self.text end
  if k == "SetTexture" then self.texture = a[1]; return end
  if k == "SetVertexColor" then rawset(self, "vertex", a); return end
  if k == "GetStringHeight" then return 12 end
  -- An icon in a text renders bigger than stated (the game scales it with the font): 1.5 times here.
  if k == "GetStringWidth" then
    local n = tostring(self.text or ""):match("^|T[^:]+:(%d+):")
    return n and tonumber(n) * 1.5 or 0
  end
  if k == "GetFrameLevel" then return rawget(self, "level") or 1 end
  if k == "SetFrameLevel" then rawset(self, "level", a[1]); return end
  if k == "GetSize" then return 1920, 1080 end
  if k == "GetEffectiveScale" then return 1 end
  if k == "GetCenter" then return rawget(self, "cx") or 960, rawget(self, "cy") or 540 end
  -- The game's rule (2026-11-28, test.14 on a Paladin: "Anchoring disallowed as dependent object would inherit
  -- forbidden aspects: UntrustedLayoutScriptExecution"): a plain frame may not hang from a frame that opts out of
  -- untrusted layout scripts (DisableUntrustedLayoutScriptsTemplate) or from the game's aura display.
  if (k == "SetPoint" or k == "SetAllPoints") and self.kind == "Frame"
    and rawget(self, "template") ~= "DisableUntrustedLayoutScriptsTemplate" then
    local target = k == "SetAllPoints" and a[1] or a[2]
    if type(target) == "table" and (rawget(target, "template") == "DisableUntrustedLayoutScriptsTemplate"
      or rawget(target, "kind") == "AuraContainer") then
      error("Frame:" .. k .. "(): Anchoring disallowed as dependent object would inherit forbidden aspects: UntrustedLayoutScriptExecution")
    end
  end
  if k == "SetPoint" then
    rawset(self, "point", a)
    local points = rawget(self, "points") or {}
    points[a[1]] = a
    rawset(self, "points", points)
    return
  end
  if k == "ClearAllPoints" then rawset(self, "points", {}); return end
  if k == "SetSize" then rawset(self, "w", a[1]); rawset(self, "h", a[2]); return end
  if k == "SetWidth" then rawset(self, "w", a[1]); return end
  -- Buttons (the sliders' − / +): a click runs OnClick unless disabled.
  if k == "Click" then if not rawget(self, "disabled") then Obj.fire(self, "OnClick") end; return end
  if k == "Disable" then rawset(self, "disabled", true); return end
  if k == "Enable" then rawset(self, "disabled", false); return end
  if k == "IsEnabled" then return not rawget(self, "disabled") end
  if k == "UnregisterAllEvents" then self.events = {}; return end
  if k == "UnregisterEvent" then self.events[a[1]] = nil; return end
  if k == "RegisterEvent" or k == "RegisterUnitEvent" then self.events[a[1]] = true; REGISTERED = REGISTERED or {}; if not rawget(self, "reg") then rawset(self, "reg", true); REGISTERED[#REGISTERED+1] = self end; return end
  -- slider template
  if k == "Init" then rawset(self, "value", a[1]); rawset(self, "range", { a[2], a[3] }); return end
  if k == "RegisterCallback" then rawset(self, "cb", a[2]); return end
  if k == "SetValue" then rawset(self, "value", a[1]); rawset(self, "lastValue", a[1]); local cb = rawget(self, "cb"); if cb then cb(nil, a[1]) end; return end
  if k == "SetupMenu" then rawset(self, "menu", a[1]); return end
  -- aura container
  if k == "AddAuraSlot" or k == "AddAuraGroup" then
    SLOTS = SLOTS or {}
    local b = new("AuraButton")
    SLOTS[#SLOTS+1] = { container = self, method = k, key = a[1], filter = a[2], options = a[3], button = b }
    rawset(b, "parent", self)
    if a[3] and a[3].initializeFrame then a[3].initializeFrame(b) end
    rawset(b, "restricted", true)
    return b
  end
  if k == "SetDurationText" then rawset(self, "durationText", a[2]); return end
  if k == "SetMinMaxValues" then rawset(self, "minmax", { a[1], a[2] }); return end
  if k == "SetApplicationBar" then rawset(self, "appBar", a[1]); rawset(self, "appBarOptions", a[2]); return end
  if k == "SetDurationBar" then rawset(self, "durationBar", a[1]); rawset(self, "durationBarOptions", a[2]); return end
  if k == "SetUnit" then rawset(self, "unit", a[1]); return end
  return nil
end
function Obj.fire(self, script, ...)
  if self.scripts[script] then self.scripts[script](self, ...) end
  for _, h in ipairs(self.hooks[script] or {}) do h(self, ...) end
end
FIRE = Obj.fire
function CreateFrame(kind, name, parent, template)
  local f = new(kind, name); rawset(f, "template", template); rawset(f, "parent", parent)
  if kind == "AuraContainer" then CONTAINERS = (CONTAINERS or 0) + 1 end
  if name then _G[name] = f end
  return f
end
UIParent = CreateFrame("Frame", "UIParent")
Minimap = CreateFrame("Frame", "Minimap")
GameTooltip = CreateFrame("Frame", "GameTooltip")
UISpecialFrames = {}
STANDARD_TEXT_FONT = "font"
NOW = 1000
function GetTime() return NOW end
PHYSICAL = { 1920, 1080 }  -- the screen in pixels (grid.lua sets others)
function GetPhysicalScreenSize() return PHYSICAL[1], PHYSICAL[2] end
TIMERS = {}
C_Timer = {
  After = function(s, fn) TIMERS[#TIMERS+1] = { at = NOW + s, fn = fn } end,
  NewTimer = function(s, fn) local t = { at = NOW + s, fn = fn }; t.Cancel = function() t.cancelled = true end; TIMERS[#TIMERS+1] = t; return t end,
  -- A ticker: re-armed after each run until cancelled (ADVANCE runs it once per call that passes its time).
  NewTicker = function(s, fn)
    local t = { cancelled = false }
    local function arm() TIMERS[#TIMERS+1] = { at = NOW + s, fn = function() if not t.cancelled then fn(); arm() end end } end
    t.Cancel = function() t.cancelled = true end
    arm()
    return t
  end,
}
function ADVANCE(to) NOW = to; local due = {}; for i = #TIMERS, 1, -1 do local t = TIMERS[i]; if t.at <= NOW then table.remove(TIMERS, i); if not t.cancelled then due[#due+1] = t end end end; table.sort(due, function(a,b) return a.at < b.at end); for _, t in ipairs(due) do t.fn() end end
function UnitName() return "Tester" end
function GetRealmName() return "Testrealm" end
function UnitClass() return CLASS, CLASS end
function UnitIsUnit(a, b) return a == b end
function IsInRaid() return false end
function IsInGroup() return GROUPED == true end
INCOMBAT = false
function InCombatLockdown() return INCOMBAT end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
HIDDEN = {}  -- values a test treats as hidden (secret), e.g. absorb totals in combat
function issecretvalue(v) return v ~= nil and HIDDEN[v] == true end
function ReloadUI() end
function GetCursorPosition() return 0, 0 end
SOUNDS = {}
function PlaySound(id) SOUNDS[#SOUNDS+1] = "kit:" .. tostring(id) end
function PlaySoundFile(f) SOUNDS[#SOUNDS+1] = "file:" .. tostring(f) end
-- The names Procable uses, as in Forever's Blizzard_SharedXML/Mainline/SoundKitConstants.lua (no LEVELUPSOUND there).
SOUNDKIT = { READY_CHECK = 8960, RAID_WARNING = 8959, ALARM_CLOCK_WARNING_3 = 12889, TELL_MESSAGE = 3081,
  IG_MAINMENU_OPTION = 852 }
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
C_StringUtil = { CreateNumericRuleFormatter = function() local f = {}; f.SetBreakpoints = function(self, p) self.points = p end; return f end }
C_CurveUtil = { CreateColorCurve = function() local c = { pts = {} }; c.SetType = function() end; c.AddPoint = function(self, x, col) self.pts[#self.pts+1] = col end; return c end }
Enum = { StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 }, NumericRuleFormatRounding = { Up = 1 }, LuaCurveType = { Step = 1 }, DurationTextBindingProperty = { RemainingDuration = 0 }, SpellBookSpellBank = { Player = 0 } }
MinimalSliderWithSteppersMixin = { Event = { OnValueChanged = "OnValueChanged" } }
local names = { [20154] = "Seal of Righteousness", [21084] = "Seal of Righteousness", [20375] = "Seal of Command", [20424] = "Seal of Command", [21082] = "Seal of the Crusader", [20164] = "Seal of Justice", [20165] = "Seal of Light", [20166] = "Seal of Wisdom", [1311649] = "Seal of Fury", [20271] = "Judgement", [642] = "Divine Shield", [659] = "Divine Shield", [1020] = "Divine Shield", [13874] = "Divine Shield", [498] = "Divine Protection", [5573] = "Divine Protection",
  [5422] = "Lacerate", [24118] = "Lacerate", [414644] = "Lacerate", [1079] = "Rip", [9492] = "Rip", [22842] = "Frenzied Regeneration",
  [440892] = "Curse of the Elements", [1311676] = "Curse of the Elements", [348] = "Immolate", [25309] = "Immolate", [172] = "Corruption", [980] = "Curse of Agony", [18265] = "Siphon Life",
  [99] = "Demoralizing Roar", [9898] = "Demoralizing Roar", [1160] = "Demoralizing Shout", [11556] = "Demoralizing Shout", [1822] = "Rake", [1823] = "Rake", [8921] = "Moonfire", [5570] = "Insect Swarm", [1126] = "Mark of the Wild", [21849] = "Gift of the Wild", [467] = "Thorns",
  [1243] = "Power Word: Fortitude", [21562] = "Prayer of Fortitude", [588] = "Inner Fire", [706] = "Demon Armor", [687] = "Demon Skin", [589] = "Shadow Word: Pain", [17] = "Power Word: Shield", [10901] = "Power Word: Shield", [7812] = "Sacrifice", [19443] = "Sacrifice", [1454] = "Life Tap", [770] = "Faerie Fire", [9907] = "Faerie Fire", [21183] = "Judgement of the Crusader", [20303] = "Judgement of the Crusader", [20185] = "Judgement of Light", [20186] = "Judgement of Wisdom", [20184] = "Judgement of Justice", [2944] = "Devouring Plague", [14914] = "Holy Fire",
  [1130] = "Hunter's Mark", [14325] = "Hunter's Mark", [5116] = "Concussive Shot", [1978] = "Serpent Sting", [13549] = "Serpent Sting", [3034] = "Viper Sting", [1293241] = "Summon Hawk", [1312637] = "Summon Hawk",
  [853] = "Hammer of Justice", [5588] = "Hammer of Justice", [20066] = "Repentance", [2878] = "Turn Undead",
  [5782] = "Fear", [6213] = "Fear", [6358] = "Seduction", [18223] = "Curse of Exhaustion", [710] = "Banish",
  [8122] = "Psychic Scream", [605] = "Mind Control", [10911] = "Mind Control", [15407] = "Mind Flay",
  [15286] = "Vampiric Embrace", [15257] = "Shadow Weaving", [15258] = "Shadow Weaving", [15487] = "Silence",
  [15473] = "Shadowform", [14752] = "Divine Spirit", [27681] = "Prayer of Spirit",
  [20217] = "Blessing of Kings", [25898] = "Greater Blessing of Kings", [19740] = "Blessing of Might",
  [25782] = "Greater Blessing of Might", [19742] = "Blessing of Wisdom", [25894] = "Greater Blessing of Wisdom",
  [1459] = "Arcane Intellect", [23028] = "Arcane Brilliance", [6117] = "Mage Armor", [7302] = "Ice Armor",
  [168] = "Frost Armor", [11426] = "Ice Barrier", [118] = "Polymorph", [28271] = "Polymorph", [28272] = "Polymorph",
  [28270] = "Polymorph: Cow", [122] = "Frost Nova", [12494] = "Frostbite", [12355] = "Impact", [116] = "Frostbolt",
  [120] = "Cone of Cold", [12484] = "Chilled", [11113] = "Blast Wave",
  [465] = "Devotion Aura", [7294] = "Retribution Aura", [19746] = "Concentration Aura",
  [13165] = "Aspect of the Hawk", [13163] = "Aspect of the Monkey", [5118] = "Aspect of the Cheetah",
  [339] = "Entangling Roots", [1062] = "Entangling Roots", [2637] = "Hibernate",
  [1499] = "Freezing Trap", [3355] = "Freezing Trap", [14308] = "Freezing Trap", [13809] = "Frost Trap", [13810] = "Frost Trap", [2974] = "Wing Clip" }
-- Forever: first and last name (UnitName returns both too); no real realm name while loading
LASTNAME = "Testlast"
function UnitFullName() return "Tester", LASTNAME end
UNITS = {}  -- unit token -> { exists = bool, dead = bool }
function UnitExists(unit) local u = UNITS[unit]; if u == nil then return unit == "player" end return u.exists end
function UnitIsDead(unit) local u = UNITS[unit]; return u ~= nil and u.dead == true end
function UnitCanAttack(_, unit) local u = UNITS[unit]; return u ~= nil and u.exists == true and u.enemy == true end
function UnitAffectingCombat() return INCOMBAT end
AnchorUtil = { FlowDirection = { Left = -1, Right = 1, Up = 1, Down = -1 } }
C_Spell = { GetSpellName = function(id) return names[id] end, GetSpellTexture = function(id) return 100000 + id end }
KNOWN = { [20154] = true, [20375] = true, [21084] = true }
BOOKS = {
  PALADIN = { 21084, 20375, 853, 20066, 20217, 19740, 19742, 465, 7294 },
  MAGE = { 1459, 6117, 7302, 168, 11426, 118, 122, 116, 120 },
  WARLOCK = { 348, 25309, 172, 980, 440892, 687, 1454, 5782, 18223 },
  DRUID = { 99, 5422, 1079, 1822, 8921, 1126, 467, 22842, 770, 339, 2637 },
  PRIEST = { 1243, 21562, 588, 589, 14914, 17, 8122, 605, 15407 },
  HUNTER = { 1130, 5116, 13549, 1293241, 1499, 13809, 2974, 13165, 13163, 5118 },
}
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 1 end,
  GetSpellBookSkillLineInfo = function() return { name = "Class", itemIndexOffset = 0, numSpellBookItems = #(BOOKS[CLASS] or {}) } end,
  GetSpellBookItemInfo = function(i) local id = BOOKS[CLASS][i]; return { spellID = id, name = names[id] } end,
  IsSpellKnownOrInSpellBook = function(id) return KNOWN[id] == true end,
}
C_ClassTalents = { GetActiveConfigID = function() return 1 end }
C_Traits = { GetConfigInfo = function() return { treeIDs = { 5 } } end,
  GetGroupDisplayInfoByTreeID = function() return { { groupID = 1, orderIndex = 0 }, { groupID = 2, orderIndex = 1 }, { groupID = 3, orderIndex = 2 } } end,
  GetGroupCurrencyInfo = function() return { { traitNodeGroupID = 3, currencyInfos = { { spent = 31 } } } } end }
PLAYERAURAS = {}
FORM = 0
ABSORB = 0
function UnitGetTotalAbsorbs() return ABSORB end
-- The heal prediction calculator (what SUF reads); NOCALC = true makes it missing.
function CreateUnitHealPredictionCalculator()
  if NOCALC then error("no calculator") end
  return { GetTotalDamageAbsorbs = function() return ABSORB end, GetMaximumHealth = function() return MAXHEALTH end }
end
MAXHEALTH = 1000
function UnitGetDetailedHealPrediction() end
function PLAYASSIGNED() for _, g in ipairs(ASSIGNED or {}) do FIRE(g, "OnPlay") end end
function GetShapeshiftForm() return FORM end
RESTING = false
function IsResting() return RESTING end
ONTAXI = false
function UnitOnTaxi() return ONTAXI end
DEAD = false  -- you're dead or a ghost
function UnitIsDeadOrGhost() return DEAD end
CVARS = { nameplateShowEnemies = "0", nameplateMaxDistance = "45" }
function GetCVar(name) return CVARS[name] end
function GetCVarBool(name) return CVARS[name] == "1" end
function SetCVar(name, value) CVARS[name] = tostring(value) end
C_UnitAuras = { GetAuraDataByIndex = function(unit, i) return PLAYERAURAS[i] end }
LOADEDADDONS = {}  -- other addons loaded on the character (a test sets LOADEDADDONS.MageProcs = true)
C_AddOns = { GetAddOnMetadata = function() return "0.1-test.00" end, GetAddOnInfo = function(n) return n, n, "", true, "DEMAND_LOADED" end,
  IsAddOnLoaded = function(n) return LOADEDADDONS[n] == true, LOADEDADDONS[n] == true end }
Settings = { RegisterCanvasLayoutCategory = function(f, n) return { name = n } end, RegisterAddOnCategory = function() end,
  RegisterCanvasLayoutSubcategory = function(p, f, n) SUBCATS = SUBCATS or {}; SUBCATS[#SUBCATS+1] = n
    return { GetID = function() return n end } end,
  OpenToCategory = function(id) OPENEDCATEGORY = id end }
SlashCmdList = {}
function debugprofilestop() return os.clock() * 1000 end

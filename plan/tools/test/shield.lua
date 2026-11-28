-- Power Word: Shield for every class (Shield.lua): the General setting, each class's Default / Always on / Always off
-- / Custom (ticked specs OR ticked forms), the side (left on a Warlock), colour and opacity. Any class.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
-- Druid forms: index 1 Bear, 2 Cat (the stubs' talents: the third tree has the points)
FORM_SPELLS = { 5487, 768 }
function GetNumShapeshiftForms() return #FORM_SPELLS end
function GetShapeshiftFormInfo(i) return 100 + i, true, true, FORM_SPELLS[i] end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")

local function arc()
  local found
  for _, s in ipairs(SLOTS) do if s.key == "procable_shield_pws" then found = s end end
  return found
end
local function shown()
  local s = arc()
  if not s then return "no arc" end
  local holder = rawget(s.container, "parent")
  return (rawget(holder, "alpha") or 1) > 0 and "shown" or "hidden"
end
local function rebuild() wipe(SLOTS); P:BuildClass() end

local s = arc()
local bar = s and rawget(s.button or {}, "children")
print(CLASS, "default (General on):", shown(), "filter", s and s.filter)
local button = s and s.button
if button then FIRE_INIT = true end
P:Set("shieldArc.enabled", false); rebuild(); print("General off, class on Default:", shown())
P:Set("classes." .. CLASS .. ".shield.mode", "on"); rebuild(); print("Always on:", shown())
P:Set("classes." .. CLASS .. ".shield.mode", "off"); P:Set("shieldArc.enabled", true); rebuild(); print("Always off (General on):", shown())
P:Set("classes." .. CLASS .. ".shield.mode", "custom"); rebuild(); print("Custom, nothing ticked:", shown())
P:Set("classes." .. CLASS .. ".shield.specs.3", true); P.Shield.Update(); print("Custom, spec 3 ticked (the current one):", shown())
P:Set("classes." .. CLASS .. ".shield.specs.3", nil); P:Set("classes." .. CLASS .. ".shield.specs.1", true); P.Shield.Update()
print("Custom, only spec 1 ticked:", shown())
if CLASS == "DRUID" then
  P:Set("classes.DRUID.shield.forms.bear", true)
  FORM = 0; fire("UPDATE_SHAPESHIFT_FORM"); print("  Bear ticked, no form:", shown())
  FORM = 1; fire("UPDATE_SHAPESHIFT_FORM"); print("  Bear ticked, in Bear Form:", shown())
  FORM = 2; fire("UPDATE_SHAPESHIFT_FORM"); print("  Bear ticked, in Cat Form:", shown())
  INCOMBAT = true; FORM = 1; fire("UPDATE_SHAPESHIFT_FORM"); print("  in combat, into Bear Form:", shown()); INCOMBAT = false
end
-- the arc's side and look
local made
for _, f in ipairs(FRAMES) do if f.kind == "StatusBar" then made = f end end
P:Set("classes." .. CLASS .. ".shield.mode", "on"); P:Set("shieldArc.color", { 0.2, 0.3, 0.4 }); P:Set("shieldArc.alpha", 0.5)
rebuild()
local s2 = arc()
print("rebuilt with a new colour: arc", s2 and "built" or "none")

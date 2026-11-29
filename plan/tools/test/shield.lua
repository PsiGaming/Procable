-- Power Word: Shield for every class (Shield.lua): the General setting, each class's Default / Always on / Always off
-- / Custom (ticked specs OR ticked forms), the side (left on a Warlock), colour and opacity. Any class.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
-- Druid forms: index 1 Bear, 2 Cat (the stubs' talents: the third tree has the points)
FORM_SPELLS = { 5487, 768, 783 }  -- Bear, Cat, Travel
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
  -- Hidden when any frame the arc's display sits in has opacity 0.
  local frame = rawget(s.container, "parent")
  while frame do
    if (rawget(frame, "alpha") or 1) <= 0 then return "hidden" end
    frame = rawget(frame, "parent")
  end
  return "shown"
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
  FORM = 3; fire("UPDATE_SHAPESHIFT_FORM"); print("  Bear ticked, Cat -> Travel (Cat's answer):", shown())
  FORM = 1; fire("UPDATE_SHAPESHIFT_FORM"); FORM = 3; fire("UPDATE_SHAPESHIFT_FORM")
  print("  Bear ticked, Bear -> Travel (Bear's answer):", shown())
  P:Set("classes.DRUID.shield.forms.bear", nil); P:Set("classes.DRUID.shield.forms.none", true)
  FORM = 0; fire("UPDATE_SHAPESHIFT_FORM"); FORM = 3; fire("UPDATE_SHAPESHIFT_FORM")
  print("  caster ticked, caster -> Travel:", shown())
  SlashCmdList.PROCABLE("options")
  local labels = {}
  for _, f in ipairs(FRAMES) do
    if f.kind == "CheckButton" and rawget(f, "Text") then
      local t = rawget(f, "Text").text
      if t == "Balance" or t == "Restoration" or t == "No form (caster)" or t == "Feral Combat" or t == "bear"
        or t == "cat" or t == "moonkin" or t == "travel" or t == "aquatic" then
        local p = rawget(f, "point")
        labels[#labels + 1] = t .. "@" .. tostring(p and p[2]) .. "," .. tostring(p and p[3])
      end
    end
    if #labels == 7 then break end  -- the window's page (Blizzard's Options builds a second copy)
  end
  print("  Shared page checkboxes (label@x,y):", table.concat(labels, "  "))
  P:Set("classes.DRUID.shield.forms.bear", true); P:Set("classes.DRUID.shield.forms.none", nil)
  -- Thorns missing in the forms ticked (Bear only by default), the same forms and Travel rule as the shield
  local thorns
  for _, s in ipairs(P.Reminders.DebugSlots()) do if s.reminder.key == "thorns" then thorns = s end end
  local function th() return (rawget(thorns.frame, "alpha") or 1) > 0 and "shown" or ("hidden (" .. tostring(thorns.hiddenBy) .. ")") end
  FORM = 0; fire("UPDATE_SHAPESHIFT_FORM"); print("  Thorns, default, no form:", th())
  FORM = 2; fire("UPDATE_SHAPESHIFT_FORM"); print("  Thorns, default, Cat Form:", th())
  FORM = 3; fire("UPDATE_SHAPESHIFT_FORM"); print("  Thorns, default, Cat -> Travel:", th())
  FORM = 0; fire("UPDATE_SHAPESHIFT_FORM"); FORM = 3; fire("UPDATE_SHAPESHIFT_FORM")
  print("  Thorns, default, caster -> Travel:", th())
  FORM = 1; fire("UPDATE_SHAPESHIFT_FORM"); print("  Thorns, default, Bear Form:", th())
  P:Set("classes.DRUID.reminders.thorns.forms.bear", false)
  FORM = 1; fire("UPDATE_SHAPESHIFT_FORM"); print("  Thorns, Bear unticked, Bear Form:", th())
  P:Set("classes.DRUID.reminders.thorns.forms.bear", nil)
  INCOMBAT = true; FORM = 1; fire("UPDATE_SHAPESHIFT_FORM"); print("  in combat, into Bear Form:", shown()); INCOMBAT = false
end
-- the arc's side and look
local made
for _, f in ipairs(FRAMES) do if f.kind == "StatusBar" then made = f end end
P:Set("classes." .. CLASS .. ".shield.mode", "on"); P:Set("shieldArc.color", { 0.2, 0.3, 0.4 }); P:Set("shieldArc.alpha", 0.5)
rebuild()
local s2 = arc()
print("rebuilt with a new colour: arc", s2 and "built" or "none")

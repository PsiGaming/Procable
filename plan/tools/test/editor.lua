-- The Situational editor (Editor.lua, Reminders.lua): the class's list and its default order, the Add list,
-- adding / moving / removing / resetting, an item's "show" (while up, when missing, both) laid out as the game
-- would (the same resolver as row.lua), its "when" and delay, forms, opacities, edit-mode previews, every item's
-- settings panel and the Add list built without errors. Any class; DRUID adds Regrowth, PALADIN moves the seal.
local P = NS
local R, E = P.Reminders, P.Editor
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
-- Regrowth in the Druid's spellbook (the stubs don't know it); Druid forms as in shield.lua.
-- Demon Armor in the Warlock's too, next to Demon Skin.
local name = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id)
  if id == 8936 then return "Regrowth" end
  if id == 706 then return "Demon Armor" end
  return name(id)
end
table.insert(BOOKS.DRUID, 8936)
table.insert(BOOKS.WARLOCK, 706)
FORM_SPELLS = { 5487, 768, 783 }  -- Bear, Cat, Travel
function GetNumShapeshiftForms() return #FORM_SPELLS end
function GetShapeshiftFormInfo(i) return 100 + i, true, true, FORM_SPELLS[i] end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local M = P:ClassModule()
local area = P.areas.situational
local size, spacing = P:Get("iconSize"), P:Get("rowSpacing")
local function rebuild() P:BuildClass(); ADVANCE(NOW + 1) end

-- The layout resolver (row.lua's): widths the game would give, positions from the anchors.
local up, widthOf = {}, {}
local function Points(f) return rawget(f, "points") or {} end
local X
local function Width(f) if widthOf[f] then return widthOf[f]() end return rawget(f, "w") or 0 end
local function Right(f)
  local p = Points(f)
  local a = p.TOPRIGHT or p.BOTTOMRIGHT or p.RIGHT
  if a then return X(a[2], a[3]) + (a[4] or 0) end
  return X(p.TOPLEFT[2], p.TOPLEFT[3]) + (p.TOPLEFT[4] or 0) + Width(f)
end
local function Left(f)
  local p = Points(f)
  if p.TOPLEFT then return X(p.TOPLEFT[2], p.TOPLEFT[3]) + (p.TOPLEFT[4] or 0) end
  return Right(f) - Width(f)
end
X = function(region, point)
  if region == area then return point:find("LEFT") and -Width(area) or 0 end
  return point:find("LEFT") and Left(region) or Right(region)
end
local function Setup()
  for _, s in ipairs(R.DebugSlots()) do
    local key, margin = s.reminder.key, spacing / 2
    if s.container then widthOf[s.container] = function() return up[key] and size + 1 + 2 * margin or 1 end end
    if s.upContainer then widthOf[s.upContainer] = function() return up[key] and size + spacing + 1 or 1 end end
  end
end
local function Show()
  Setup()
  local icons = {}
  if M.holder and (rawget(M.sealShown, "alpha") or 1) > 0 and M.sealContainer then icons[#icons + 1] = { "seal", Right(M.holder) } end
  for _, s in ipairs(R.DebugSlots()) do
    local key = s.reminder.key
    if (rawget(s.shown, "alpha") or 1) > 0 then
      if s.upContainer and up[key] then icons[#icons + 1] = { key .. "(up)", Right(s.upContainer) } end
      if s.container and not up[key] then icons[#icons + 1] = { key, Right(s.frame) } end
    end
  end
  table.sort(icons, function(a, b) return a[2] > b[2] end)
  local out = {}
  for _, i in ipairs(icons) do out[#out + 1] = i[1] .. "@" .. i[2] end
  return table.concat(out, "  ")
end
local function Order() return table.concat(R.Order(), ",") end
local function Labels(list) local t = {} for _, e in ipairs(list) do t[#t + 1] = R.Label(e) .. (e.special and "*" or "") end return table.concat(t, ", ") end

print(CLASS, "default list:", Order(), "| area slots:", P.situationalSlots)
print("add list:", Labels(E.Addable()))
local errors = 0
for _, line in ipairs(OUT) do if line:find("error") then errors = errors + 1 end end

-- Every item's settings panel, and the Add list (Procable's own frames), out of combat.
local built = 0
for _, entry in ipairs(R.Catalogue()) do
  local ok, err = pcall(E.OpenPanel, entry.key)
  if ok then built = built + 1 else print("PANEL ERROR", entry.key, err) end
end
local okAdd, errAdd = pcall(E.OpenAdd)
print("settings panels built:", built, "of", #R.Catalogue(), "| add list:", okAdd and "ok" or errAdd)
E.ClosePopups()
-- Right-click the same icon again closes its panel; another icon's opens; "+" again closes the Add list.
local k1, k2 = R.Order()[1], R.Order()[2]
E.TogglePanel(k1); local first = tostring(E.PanelOpenFor())
E.TogglePanel(k1); local closed = tostring(E.PanelOpenFor())
E.TogglePanel(k1); if k2 then E.TogglePanel(k2) end
print("panel: right-click", first, "| again:", closed, "| another icon:", tostring(E.PanelOpenFor()))
E.ClosePopups()
local addFrame = _G.ProcableAddList
E.ToggleAdd(); local shown1 = addFrame == nil and tostring(rawget(_G.ProcableAddList, "shown")) or tostring(rawget(addFrame, "shown"))
E.ToggleAdd(); print("add list: '+'", shown1, "| '+' again:", tostring(rawget(_G.ProcableAddList, "shown")))
E.ClosePopups()

-- Moving, removing, adding, resetting.
local keys = R.Order()
if #keys >= 2 then
  R.Move(keys[1], #keys); rebuild(); print("first moved to the end:", Order())
  R.Move(keys[1], 1); rebuild(); print("and back:", Order())
  R.Remove(keys[2]); rebuild(); print("second removed:", Order(), "| add list now has it:", (function()
    for _, e in ipairs(E.Addable()) do if e.key == keys[2] then return "yes" end end return "no (not known)" end)())
  R.Add(keys[2]); rebuild(); print("added back (at the end):", Order())
  -- A full reset: the default list, and the items' own settings gone.
  local path = "classes." .. CLASS .. ".reminders." .. keys[1] .. "."
  P:Set(path .. "alphaMissing", 0.3); P:Set(path .. "when", "always"); R.SetEnabled(CLASS, R.Entry(keys[1]), false)
  R.Move(keys[1], #keys)
  R.ResetAll(); rebuild()
  print("reset everything:", Order(), "| first item's own settings left:", tostring(P:Get(path .. "alphaMissing")),
    tostring(P:Get(path .. "when") == "always"), "| on:", tostring(R.Enabled(CLASS, R.Entry(keys[1]))))
  -- The class page's button opens a dialog; Cancel keeps everything, Reset resets.
  SlashCmdList.PROCABLE("options")
  local button
  for _, f in ipairs(FRAMES) do if rawget(f, "text") == "Reset this bar to its defaults" then button = f end end
  R.Move(keys[1], #keys); rebuild()
  local moved = Order()
  button:Click(); rebuild()
  local dialog = _G.ProcableResetConfirm
  print("reset button: dialog shown", tostring(dialog and dialog:IsShown()), "| list unchanged",
    tostring(Order() == moved), "| title:", dialog and dialog.title:GetText())
  print("  text:", dialog and dialog.text:GetText())
  dialog.no:Click(); rebuild()
  print("  Cancel: dialog shown", tostring(dialog:IsShown()), "| list unchanged", tostring(Order() == moved))
  button:Click(); dialog.yes:Click(); rebuild()
  print("  Reset: dialog shown", tostring(dialog:IsShown()), "| list:", Order())
  button:Click(); E.ClosePopups()
  print("  closing the options closes it:", tostring(not dialog:IsShown()))
end

-- Edit mode: previews instead of the real items.
P:SetUnlocked(true)
local hidden = 0
for _, s in ipairs(R.DebugSlots()) do if rawget(s.shown, "alpha") == 0 then hidden = hidden + 1 end end
local previews = 0
for _, f in ipairs(FRAMES) do
  if f.kind == "CreateTexture" and rawget(f, "parent") and rawget(rawget(f, "parent"), "parent") == area
    and rawget(f, "shown") ~= false and (rawget(f, "points") or {}).TOPRIGHT
    and rawget(f, "points").TOPRIGHT[2] == area then previews = previews + 1 end
end
print("unlocked: real items hidden", hidden, "of", #R.DebugSlots(), "| preview icons", previews)
P:SetUnlocked(false)
local back = 0
for _, s in ipairs(R.DebugSlots()) do if rawget(s.shown, "alpha") == 0 then back = back + 1 end end
print("locked again: hidden", back)

-- Settings change out of combat (a change in a fight is built after it); then a fight.
local function fight(on) INCOMBAT = on; fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end

if CLASS == "DRUID" then
  R.Add("regrowth"); rebuild()
  print("Regrowth added:", Order(), "| area slots:", P.situationalSlots)
  up.markOfTheWild, up.thorns = true, true
  fight(true); print("in combat, Mark and Thorns up:", Show())
  up.regrowth = true; print("Regrowth up (last in the list):", Show())
  up.frenziedRegeneration = true; print("and Frenzied Regeneration up:", Show())
  fight(false); R.Move("regrowth", 1); rebuild(); fight(true)
  print("Regrowth moved first:", Order(), "->", Show())
  up.regrowth = nil; print("Regrowth over (Frenzied slides right):", Show())
  -- Both: the row icon while up, the missing icon otherwise, in one place.
  fight(false); P:Set("classes.DRUID.reminders.regrowth.show", "both"); rebuild(); fight(true)
  local s
  for _, x in ipairs(R.DebugSlots()) do if x.reminder.key == "regrowth" then s = x end end
  print("Regrowth 'both': row icon", tostring(s.upContainer ~= nil), "missing icon", tostring(s.container ~= nil))
  print("  missing:", Show())
  up.regrowth = true; print("  up:", Show())
  up.markOfTheWild = nil; print("  up, Mark missing too:", Show())
  up.regrowth = nil; print("  missing, Mark missing:", Show())
  up.frenziedRegeneration = nil; print("  missing, Mark missing, no Frenzied:", Show())
  -- Forms: Regrowth not in Bear Form (a form change in combat re-hangs the row).
  P:Set("classes.DRUID.reminders.regrowth.forms.bear", false)
  FORM = 1; fire("UPDATE_SHAPESHIFT_FORM"); print("Bear Form, Regrowth not ticked for it:", Show())
  FORM = 0; fire("UPDATE_SHAPESHIFT_FORM"); print("no form:", Show())
  fight(false)
  -- When: Regrowth in combat, then 10 s.
  P:Set("classes.DRUID.reminders.regrowth.when", "delay"); P:Set("classes.DRUID.reminders.regrowth.delay", 10)
  fight(true); fight(false)
  local t0 = NOW
  print("delay 10 s, fight just over:", Show())
  ADVANCE(t0 + 11); print("  11 s later:", Show())
  P:Set("classes.DRUID.reminders.regrowth.when", "combat"); R.Update(); print("  'in combat only', out of combat:", Show())
  P:Set("classes.DRUID.reminders.regrowth.when", "default"); R.Update(); print("  Default (the area's: outside rest areas):", Show())
  RESTING = true; fire("PLAYER_UPDATE_RESTING"); print("  in a city:", Show())
  RESTING = false; fire("PLAYER_UPDATE_RESTING")
  -- Opacities: the area's by default, an item's own.
  local function Mark() for _, x in ipairs(R.DebugSlots()) do if x.reminder.key == "markOfTheWild" then return x end end end
  print("Mark's missing icon opacity (default = the area's):", Mark().icon.alpha)
  P:Set("classes.DRUID.reminders.markOfTheWild.alphaMissing", 0.5); R.ApplyAlpha(); print("  its own 0.5:", Mark().icon.alpha)
  P:Set("areas.situational.alpha", 0.6); P:ApplyLayout(); ADVANCE(NOW + 1)
  print("  area to 0.6 (Mark keeps its own):", Mark().icon.alpha, "| area frame alpha", area.alpha)
  P:Set("classes.DRUID.reminders.markOfTheWild.alphaMissing", "default"); R.ApplyAlpha(); print("  back to default:", Mark().icon.alpha)
  P:Set("classes.DRUID.reminders.regrowth.alphaUp", 0.3); rebuild()
  local found = 0
  for _, f in ipairs(FRAMES) do if f.kind == "CreateTexture" and rawget(f, "alpha") == 0.3 then found = found + 1 end end
  print("Regrowth's row icon at its own 0.3: textures", found)
  P:Set("areas.situational.alpha", nil); P:ApplyLayout(); ADVANCE(NOW + 1)
end

if CLASS == "PALADIN" then
  -- The seal moved third, behind Divine Shield and the blessing.
  R.Move("seal", 3); rebuild()
  up.blessing, up.aura = true, true
  fight(true); print("seal third:", Order(), "->", Show())
  up.divineShield = true; print("  Divine Shield up:", Show())
  up.blessing = nil; print("  blessing missing:", Show())
  fight(false); R.Remove("seal"); rebuild(); fight(true)
  print("seal removed:", Order(), "->", Show(), "| seal shown (alpha)", M.sealShown.alpha)
  fight(false); R.Add("seal"); rebuild(); fight(true)
  print("seal added back:", Order(), "->", Show())
  fight(false)
  print("add list (Blessing of Freedom: anyone's, addable unknown):", Labels(E.Addable()))
  -- The seal's "about to run out" sound in the wait after a fight (delay mode, the default).
  -- Sounds counted from the seal cast on (entering a fight with no seal plays the "missing" sound first).
  P:Set("classes.PALADIN.seal.when", "delay")
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154)  -- a seal, 30 s
  wipe(SOUNDS)
  local cast = NOW
  -- After the fight the seal is read from your buffs (readable then).
  PLAYERAURAS = { { name = C_Spell.GetSpellName(20154), spellId = 20154, duration = 30, expirationTime = cast + 30 } }
  ADVANCE(cast + 5); INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  ADVANCE(cast + 25); print("seal cast in a 5 s fight; 25 s after the cast: sounds", #SOUNDS)
  ADVANCE(cast + 27); print("  27 s (its last 4 s, in the wait after the fight): sounds", table.concat(SOUNDS, ","))
  ADVANCE(cast + 31); print("  31 s (seal over, still in the wait after the fight): sounds", table.concat(SOUNDS, ","))
  -- A seal running out out of combat with nothing on screen ("in combat only"): no sound.
  P:Set("classes.PALADIN.seal.when", "combat")
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154)
  wipe(SOUNDS)
  cast = NOW
  PLAYERAURAS = { { name = C_Spell.GetSpellName(20154), spellId = 20154, duration = 30, expirationTime = cast + 30 } }
  ADVANCE(cast + 5); INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  ADVANCE(cast + 31); print("'in combat only', seal ran out after the fight: sounds", #SOUNDS)
  P:Set("classes.PALADIN.seal.when", "delay")
  -- Delay over before the seal ends (a 5 s wait): nothing on screen, no sound.
  P:Set("classes.PALADIN.seal.delay", 5)
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154)
  wipe(SOUNDS)
  cast = NOW
  PLAYERAURAS = { { name = C_Spell.GetSpellName(20154), spellId = 20154, duration = 30, expirationTime = cast + 30 } }
  ADVANCE(cast + 5); INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  ADVANCE(cast + 31); print("delay 5 s, seal ran out 25 s after the fight (not shown): sounds", #SOUNDS)
  P:Set("classes.PALADIN.seal.delay", nil)
  PLAYERAURAS = { { name = C_Spell.GetSpellName(20154), spellId = 20154, duration = 30, expirationTime = NOW + 30 } }
  P:Set("classes.PALADIN.seal.when", "combat")
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154)
  wipe(SOUNDS)
  cast = NOW
  ADVANCE(cast + 5); INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  ADVANCE(cast + 27); print("'in combat only', same fight: sounds", #SOUNDS, "(no seal on screen after it)")
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154)
  wipe(SOUNDS)
  cast = NOW
  ADVANCE(cast + 27); print("'in combat only', still fighting at 27 s: sounds", table.concat(SOUNDS, ","))
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  P:Set("classes.PALADIN.seal.when", nil)
  -- The seal's "Default": the area's when.
  P:Set("classes.PALADIN.seal.when", "default"); P:Set("areas.situational.when", "always")
  print("seal on Default, area 'always', out of combat:", tostring(M:SealShown(false)))
  P:Set("areas.situational.when", nil); P:Set("classes.PALADIN.seal.when", nil)
  -- "Always": a seal cast in a city, no fight at all, plays both sounds.
  P:Set("classes.PALADIN.seal.when", "always"); P:BuildClass(); ADVANCE(NOW + 1)
  RESTING = true; fire("PLAYER_UPDATE_RESTING")
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154)
  wipe(SOUNDS)
  local cast = NOW
  PLAYERAURAS = { { name = C_Spell.GetSpellName(20154), spellId = 20154, duration = 30, expirationTime = cast + 30 } }
  print("'Always', in a city, never in combat: seal shown", tostring(M:SealShown(false)), "| alpha", M.sealShown.alpha)
  ADVANCE(cast + 27); print("  27 s:", table.concat(SOUNDS, ","))
  PLAYERAURAS = {}
  ADVANCE(cast + 31); print("  31 s:", table.concat(SOUNDS, ","))
  RESTING = false; fire("PLAYER_UPDATE_RESTING")
  P:Set("classes.PALADIN.seal.when", nil)
end

if CLASS == "WARLOCK" then
  -- Demon Armor on you, both armors known: the item's choice settles (test.21 learned it as each choice in turn,
  -- rebuilding and scanning again until the stack overflowed).
  PLAYERAURAS = { { name = "Demon Armor", spellId = 706, sourceUnit = "player", duration = 1800,
    expirationTime = NOW + 1000 } }
  local ok, err = pcall(fire, "UNIT_AURA", "player")
  print("Demon Armor on you, a buff update:", ok and "ok" or ("ERROR " .. tostring(err):sub(1, 120)),
    "| learned:", tostring(P.char.learned.choices and P.char.learned.choices.demonArmor))
  ok, err = pcall(fire, "UNIT_AURA", "player")
  print("  again:", ok and "ok" or ("ERROR " .. tostring(err):sub(1, 120)))
  PLAYERAURAS = { { name = "Demon Skin", spellId = 687, sourceUnit = "player", duration = 1800,
    expirationTime = NOW + 1000 } }
  ok, err = pcall(fire, "UNIT_AURA", "player")
  print("Demon Skin instead:", ok and "ok" or ("ERROR " .. tostring(err):sub(1, 120)),
    "| learned:", tostring(P.char.learned.choices and P.char.learned.choices.demonArmor))
  PLAYERAURAS = {}
end

local after = 0
for _, line in ipairs(OUT) do if line:find("error") then after = after + 1 end end
print("errors:", after - errors)

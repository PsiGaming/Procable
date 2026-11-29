-- The first in-game findings (2026-11-26): seal and Judgement, clock swipe, "From others" column, target
-- changes, reminders in combat and in rest areas. Run with PALADIN and with DRUID.
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
local function count(kind) local n = 0 for _, f in ipairs(FRAMES) do if f.kind == kind then n = n + 1 end end return n end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local M = P:ClassModule()

-- Clock swipe: off by default (no cooldown frames at all), on after the setting.
print("swipe default:", tostring(P:Get("swipe")), "cooldown frames:", count("Cooldown"))
P:Set("swipe", true); P:BuildClass()
print("swipe on: cooldown frames:", count("Cooldown"))
P:Set("swipe", false); P:BuildClass()

-- Target changes refresh every target container.
local refreshed = 0
fire("PLAYER_TARGET_CHANGED")
for _, c in ipairs(P.Target.containers or {}) do refreshed = refreshed + (rawget(c, "calls").UpdateAllAuras or 0) end
print("target containers:", #(P.Target.containers or {}), "refreshed on target change:", refreshed)

-- "From others": one column header (with the (?) tooltip), plain checkboxes on each spell's line under it.
SlashCmdList.PROCABLE("options")
local heads = 0
for _, f in ipairs(FRAMES) do
  if f.kind == "CreateFontString" and type(f.text) == "string" and f.text:find("^From others") then heads = heads + 1 end
end
print("From others column headers:", heads)
local prev, same, total = nil, 0, 0
for _, f in ipairs(FRAMES) do
  if f.kind == "CheckButton" then
    local text = rawget(f, "Text") and rawget(f, "Text").text or ""
    if text == "" then
      total = total + 1
      if prev and rawget(prev, "point")[3] == rawget(f, "point")[3] and rawget(f, "point")[2] > rawget(prev, "point")[2] then same = same + 1 end
    else
      prev = f
    end
  end
end
print("From others boxes:", total, "on their spell's line:", same)

-- Position sliders: one push moves up to 100 either way, release springs back to the middle; − / + move by 1.
local nudge
for _, f in ipairs(FRAMES) do
  local r = rawget(f, "range")
  if rawget(f, "template") == "MinimalSliderWithSteppersTemplate" and r and r[1] == -100 then nudge = f; break end
end
local slider = rawget(nudge, "Slider")
print("defaults: situational", P:Get("areas.situational.x"), P:Get("areas.situational.y"), "scale", P:Get("areas.situational.scale"))
print("first position slider: range", rawget(nudge, "range")[1], rawget(nudge, "range")[2], "anchor.x", P:Get("anchor.x"))
FIRE(slider, "OnMouseDown"); nudge:SetValue(50); nudge:SetValue(100)
print("dragging +100: anchor.x", P:Get("anchor.x"), "slider", rawget(nudge, "lastValue"))
FIRE(slider, "OnMouseUp")
print("released: anchor.x", P:Get("anchor.x"), "slider back to", rawget(nudge, "lastValue"))
FIRE(slider, "OnMouseDown"); nudge:SetValue(100); FIRE(slider, "OnMouseUp")
print("second push: anchor.x", P:Get("anchor.x"))
nudge:SetValue(1)
print("+ button: anchor.x", P:Get("anchor.x"), "slider", rawget(nudge, "lastValue"))
for _ = 1, 7 do FIRE(slider, "OnMouseDown"); nudge:SetValue(100); FIRE(slider, "OnMouseUp") end
print("seven more pushes, clamped at 800:", P:Get("anchor.x"))
P:Set("anchor.x", 0); P:SyncOptions()

-- Enemy nameplates: the checkbox switches the game's setting, out of combat at once, in combat after the fight.
local plates
for _, f in ipairs(FRAMES) do
  if f.kind == "CheckButton" and rawget(f, "Text") and rawget(f, "Text").text == "Show enemy nameplates" then plates = f; break end
end
plates.checked = true; FIRE(plates, "OnClick")
print("nameplates checkbox, out of combat: setting", CVARS.nameplateShowEnemies)
INCOMBAT = true; plates.checked = false; FIRE(plates, "OnClick")
print("in combat: setting still", CVARS.nameplateShowEnemies)
INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
print("after the fight: setting", CVARS.nameplateShowEnemies)

-- Nameplate distance: the game's setting, shown as it is, changed only when moved (in combat after the fight).
local distance
for _, f in ipairs(FRAMES) do
  local r = rawget(f, "range")
  if rawget(f, "template") == "MinimalSliderWithSteppersTemplate" and r and r[1] == 20 and r[2] == 100 then distance = f; break end
end
print("distance slider shows", rawget(distance, "value"), "setting", CVARS.nameplateMaxDistance)
distance:SetValue(60); print("moved to 60: setting", CVARS.nameplateMaxDistance)
INCOMBAT = true; distance:SetValue(70); distance:SetValue(80); print("in combat to 80: setting still", CVARS.nameplateMaxDistance)
INCOMBAT = false; fire("PLAYER_REGEN_ENABLED"); print("after the fight: setting", CVARS.nameplateMaxDistance)

-- The options window: resizable, its size remembered.
local grip
for _, f in ipairs(FRAMES) do if rawget(f, "parent") == _G.ProcableOptions and rawget(f, "scripts").OnMouseDown then grip = f end end
FIRE(grip, "OnMouseUp")
print("window size saved:", P:GetGlobal("optionsWindow.width"), P:GetGlobal("optionsWindow.height"))

if CLASS == "PALADIN" then
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 21084)
  local expires = M.state.expires
  print("seal cast: expires in", expires - NOW, "timer says missing:", tostring(M:SealMissing()))
  ADVANCE(NOW + 10)
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20271)
  print("after Judgement: seal still up:", tostring(M.state.expires == expires), "timer says missing:", tostring(M:SealMissing()))
  M.state.key = "command"
  fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20424)
  print("after Seal of Command's damage effect: timer unchanged:", tostring(M.state.expires == expires))
  SOUNDS = {}
  ADVANCE(expires)
  print("after 30 s: timer says missing:", tostring(M:SealMissing()), "sounds:", table.concat(SOUNDS, ","))
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  -- the missing icon: one game display for every seal rank, inside the combat-only holder
  for _, s in ipairs(SLOTS) do
    if s.key == "procable_seal_missing" then
      local t = {} for id in pairs(s.options.candidateFilters.includeSpellIDs) do t[#t+1] = id end table.sort(t)
      print("seal missing icon:", s.method, s.filter, "ids=" .. table.concat(t, ","), "in holder:", tostring(rawget(s.container, "parent") == M.holder))
    end
  end
end

if CLASS == "DRUID" then
  local function slots()
    local t = {}
    for _, s in ipairs(SLOTS) do
      local key = s.key:match("^procable_reminder_(.+)")
      local frame = key and rawget(s.container, "parent")
      if frame and frame.shown then t[#t+1] = key .. "=" .. frame.alpha end
    end
    return table.concat(t, " ")
  end
  print("reminder slots (opacity), not in Bear Form:", slots())
  FORM = 1; fire("UPDATE_SHAPESHIFT_FORM")
  print("Bear Form:", slots())
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  local saved = issecretvalue
  issecretvalue = function(v) return v == FORM end  -- the form unreadable in combat: last answer stays
  FORM = 0; fire("UPDATE_SHAPESHIFT_FORM")
  print("in combat, form hidden:", slots())
  issecretvalue = saved
  FORM = 0; fire("UPDATE_SHAPESHIFT_FORM")
  print("in combat, left Bear Form:", slots())
  INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
  RESTING = true; fire("PLAYER_UPDATE_RESTING")
  print("resting:", slots())
  P:Set("reminders.hideResting", false); P.Reminders.Update()
  print("resting, setting off:", slots())
  -- the missing icon's clip hangs on the container's right edge and the slot's right edge
  for _, f in ipairs(FRAMES) do
    if rawget(f, "template") == "DisableUntrustedLayoutScriptsTemplate" then
      local p = rawget(f, "point")
      print("clip last anchor:", p[1], rawget(p[2], "kind"), p[3]); break
    end
  end
  -- rebuff warnings: a countdown slot per reminder, its window from the setting; minutes above 60 s
  local function warnings()
    local t = {}
    for _, s in ipairs(SLOTS) do
      local key = s.key:match("^procable_reminder_(.+)_warn$")
      local dt = key and rawget(s.button, "durationText")
      if dt then
        local pts, minutes = dt.textFormatter.points, "no"
        for _, p in ipairs(pts) do if p.components then minutes = "from " .. p.threshold .. " s, div " .. p.components[1].div end end
        t[#t+1] = key .. ": window " .. pts[#pts].threshold .. " s, minutes " .. minutes .. ", colour " .. (dt.textColor and "yes" or "no")
      end
    end
    return table.concat(t, "; ")
  end
  print("rebuff warnings:", warnings())
  local before = #SLOTS
  P:Set("classes.DRUID.reminders.thorns.warn", 0); P:BuildClass()
  local rebuilt = {}
  for i = before + 1, #SLOTS do rebuilt[#rebuilt+1] = SLOTS[i].key end
  print("Thorns warning off, rebuilt:", table.concat(rebuilt, ","))
  -- a spellbook entry that shows "Lacerate" but carries Rip's ID: the ID counts as Rip, never as Lacerate
  local saved = C_SpellBook.GetSpellBookItemInfo
  C_SpellBook.GetSpellBookItemInfo = function(i)
    local item = saved(i)
    if item.spellID == 1079 then item.name = "Lacerate" end
    return item
  end
  fire("SPELLS_CHANGED")
  local function list(name) local t = {} for id in pairs(P.Spells.IDs(name)) do t[#t+1] = id end table.sort(t) return table.concat(t, ",") end
  print("entry 'Lacerate' with Rip's ID 1079: Lacerate tracks", list("Lacerate"), "Rip tracks", list("Rip"))
  C_SpellBook.GetSpellBookItemInfo = saved
  fire("SPELLS_CHANGED")
end

-- The alignment grid in whole screen pixels (PixelUtil, as Dominos' grid): every line at least a pixel thick and
-- on a pixel, also on screens where a UI unit isn't a whole number of pixels.
local pixelCalls = { SetPoint = 0, SetWidth = 0, SetHeight = 0, min = true }
PixelUtil = {
  SetPoint = function(r, ...) pixelCalls.SetPoint = pixelCalls.SetPoint + 1; r:SetPoint(...) end,
  SetWidth = function(r, w, m) pixelCalls.SetWidth = pixelCalls.SetWidth + 1; pixelCalls.min = pixelCalls.min and m == 1; r:SetWidth(w) end,
  SetHeight = function(r, h, m) pixelCalls.SetHeight = pixelCalls.SetHeight + 1; pixelCalls.min = pixelCalls.min and m == 1; r:SetHeight(h) end,
}
P:SetGlobal("grid.show", true); P:SetUnlocked(true)
print("grid in pixels: points", pixelCalls.SetPoint, "vertical lines", pixelCalls.SetWidth, "horizontal lines", pixelCalls.SetHeight, "at least 1 px:", tostring(pixelCalls.min))
local before = pixelCalls.SetHeight; fire("UI_SCALE_CHANGED"); print("UI scale changed: grid redrawn:", tostring(pixelCalls.SetHeight > before))
P:SetUnlocked(false); PixelUtil = nil

-- The countdown's icon is text markup, which the game draws bigger than stated (1.5 times in the stubs): its stated
-- size is measured so it renders at the icon size, like the "missing" icon beside it (2026-11-28).
if CLASS == "PALADIN" then
  local parts = P.Auras.countdownParts.procable_seal_command
  local size = P:Get("iconSize")
  print("seal countdown icon: size", size, "stated in markup", parts and parts.markupSize,
    "renders", parts and parts.markupSize * 1.5)
  local f = P.Auras.CountdownFormatter(135966, parts.markupSize, 4, 0)
  print("markup:", f.points[2].format:gsub("\n", "\\n"))
end

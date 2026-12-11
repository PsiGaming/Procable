local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable")
fire("PLAYER_LOGIN")
local M = P:ClassModule()
print("class module:", M and M.title, "containers:", CONTAINERS, "slots:", #(SLOTS or {}))
for _, s in ipairs(SLOTS) do
  local ids = {} for id in pairs(s.options.candidateFilters.includeSpellIDs) do ids[#ids+1] = id end table.sort(ids)
  local dt = rawget(s.button, "durationText")
  local fmt = dt and dt.textFormatter
  print(string.format("  %s %s %s ids=%s window=%s colour=%s", s.method, s.key, s.filter, table.concat(ids, ","),
    fmt and fmt.points and fmt.points[3] and tostring(fmt.points[3].threshold) or "-", dt and dt.textColor and "yes" or "no"))
end
-- The missing icon itself is the game's (hidden while a seal is up); here: the timer the sounds use.
local function missing() return tostring(M:SealMissing()) end
print("default seal icon:", M.missingIcon.texture, "(Command known, Ret spec ->", 100000 + 20375, ")")
print("out of combat: holder alpha", M.sealShown.alpha)
-- enter combat with no seal
INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
print("combat, no seal: timer says missing", missing(), "holder alpha", M.sealShown.alpha, "sounds", table.concat(SOUNDS, ","))
-- cast Seal of Righteousness
SOUNDS = {}
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 21084)
print("after seal cast: timer says missing", missing())
ADVANCE(NOW + 26)
print("at 26 s: sounds", table.concat(SOUNDS, ","))
ADVANCE(NOW + 4)
print("at 30 s: timer says missing", missing(), "sounds", table.concat(SOUNDS, ","))
-- recast then Judgement (Forever: Judgement leaves the seal up)
SOUNDS = {}
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20375)
print("Command cast: timer says missing", missing())
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20271)
print("Judgement: timer says missing", missing(), "sounds", table.concat(SOUNDS, ","))
ADVANCE(NOW + 40)
print("40 s later, the Command seal ran out (missing sound only):", table.concat(SOUNDS, ","))
-- leave combat with a seal up read from auras
INCOMBAT = false
PLAYERAURAS = { { name = "Seal of Command", spellId = 20920, duration = 30, expirationTime = NOW + 20 } }
local slotsBefore = #SLOTS
fire("PLAYER_REGEN_ENABLED")
print("after combat: timer says missing", missing(), "alpha", M.sealShown.alpha, "learned rank 20920:", tostring(P.char.learned.seals.command[20920]), "rebuilt:", #SLOTS > slotsBefore)
-- enter combat with that seal up: no missing; warn at 16 s from now
SOUNDS = {}
INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
print("combat with seal up: timer says missing", missing(), "sounds", table.concat(SOUNDS, ","))
ADVANCE(NOW + 16)
print("16 s later (4 s left): sounds", table.concat(SOUNDS, ","))
INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
-- SPELLS_CHANGED with nothing new: no rebuild
local before = #SLOTS
fire("SPELLS_CHANGED")
print("SPELLS_CHANGED, nothing new -> new slots:", #SLOTS - before)
-- options window
SlashCmdList.PROCABLE("")
local w = _G.ProcableOptions
print("options shown:", w.shown, "pages:", #w.entries, "Blizzard subcategories:", table.concat(SUBCATS or {}, ","))
-- find the threshold slider (Init value 4) and type 6 into its box
local thresholdBox
for _, f in ipairs(FRAMES) do if rawget(f, "template") == "MinimalSliderWithSteppersTemplate" and rawget(f, "value") == 4 then thresholdBox = f end end
print("threshold slider found:", thresholdBox ~= nil)
thresholdBox:SetValue(6)
print("threshold now:", P:Get("classes.PALADIN.seal.threshold"), "stored override:", P:Profile().classes.PALADIN.seal.threshold)
local wheel = rawget(thresholdBox, "Slider").scripts.OnMouseWheel
wheel(nil, 1)
print("mouse wheel (off by default) changed it?", P:Get("classes.PALADIN.seal.threshold") ~= 6)
P:SetGlobal("sliderMouseWheel", true); wheel(nil, 1)
print("mouse wheel on: threshold", P:Get("classes.PALADIN.seal.threshold"))
-- unlock and drag the target area to (1000+163, 540+77): snaps to grid 16 -> 160, 80
SlashCmdList.PROCABLE("unlock")
local area = P.areas.target
rawset(area, "cx", 960 + 163); rawset(area, "cy", 540 + 77)
area.mover.scripts.OnDragStop(area.mover)
print("dragged target area ->", P:Get("areas.target.x"), P:Get("areas.target.y"))
INCOMBAT = true; fire("PLAYER_REGEN_DISABLED"); print("fight locks layout:", tostring(P.unlocked)); INCOMBAT = false; fire("PLAYER_REGEN_ENABLED")
SlashCmdList.PROCABLE("reset")
print("after reset:", P:Get("areas.target.x"), P:Get("areas.target.y"))
-- profiles
local name = P:CopyUniversalForCharacter()
print("copied profile:", name, "uses:", P:ProfileName(), "names:", table.concat(P:ProfileNames(), "|"))

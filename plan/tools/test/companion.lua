-- Companions (Core.lua): MageProcs on a Mage, Huntard on a Hunter. Loaded on the character: Procable is off (nothing
-- built, every event unregistered, unlocking refused, other option pages greyed, the class page shows the switch).
-- With the class's "Enable Procable while ... is active" on (environment WITH=1): Procable runs as usual. Run as
-- MAGE or HUNTER; any other class: the companion is ignored (both addons loaded).
local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
LOADEDADDONS.MageProcs, LOADEDADDONS.Huntard = true, true
fire("ADDON_LOADED", "Procable")
if os.getenv("WITH") == "1" then P:Set("classes." .. CLASS .. ".withCompanion", true) end
fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local registered = 0
for _, f in ipairs(REGISTERED) do for _ in pairs(rawget(f, "events")) do registered = registered + 1 end end
print(CLASS, "off because of:", tostring(P.bypassedBy), "| displays made:", CONTAINERS or 0, "| events still registered:", registered)
P:SetUnlocked(true); print("  unlock ->", tostring(P.unlocked))
P:BuildClass(); print("  a build ->", "displays", CONTAINERS or 0)
SlashCmdList.PROCABLE("options")
local greyed, notes = 0, {}
for _, f in ipairs(FRAMES) do
  if f.kind == "Frame" and rawget(f, "alpha") == 0.35 then greyed = greyed + 1 end
  if f.kind == "CreateFontString" and type(f.text) == "string" and (f.text:find("detected") or f.text:find("is off on")
    or f.text:find("Enable Procable while") or f.text:find("runs alongside")) then notes[f.text] = true end
end
print("  option pages greyed:", greyed)
-- The greyed pages' "Go to the ... page" buttons: the floating window's switch to the class page, Blizzard's Options'
-- open its class category.
local window = _G.ProcableOptions
local clicked = 0
for _, f in ipairs(FRAMES) do
  if f.kind == "Button" and type(f.text) == "string" and f.text:find("^Go to the") then
    FIRE(f, "OnClick"); clicked = clicked + 1
  end
end
local shown
if window and window.entries then
  for i, entry in ipairs(window.entries) do if entry.page.shown then shown = i end end
end
print("  go-to buttons:", clicked, "| window shows page", tostring(shown), "| Blizzard Options opened:", tostring(OPENEDCATEGORY))
for text in pairs(notes) do print("   ", text) end
for _, l in ipairs(OUT) do if l:find("error") then print("ERR", l) end end

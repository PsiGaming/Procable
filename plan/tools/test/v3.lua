local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
print(CLASS, "displays:", CONTAINERS)
for _, s in ipairs(SLOTS) do
  local t = {} for id in pairs(s.options.candidateFilters.includeSpellIDs) do t[#t+1] = id end table.sort(t)
  local lay = s.options.layout
  local unit = rawget(s.container, "unit")
  local opt = rawget(s.button, "appBarOptions")
  print("  ", s.method, s.key, unit, s.filter, table.concat(t, ","), lay and lay.layoutIndex and ("order " .. lay.layoutIndex) or "", opt and ("stacks 0-" .. opt.maxApplications) or "")
end
-- absorb arc: full when a shield lands, draining as it absorbs. Its 100% is the total when a shield lands (a sign
-- and a change of the total in the same moment); before any landing, maximum health (SUF's scale). The bar must not
-- be inside one of the game's aura buttons (the stubs refuse writes there in combat, as the game does).
local arcBar, shieldID
for _, f in ipairs(FRAMES) do
  if f.kind == "StatusBar" and rawget(f, "template") == "DisableUntrustedLayoutScriptsTemplate" then arcBar = f end
end
for _, s in ipairs(SLOTS) do
  if s.key == "procable_shield_pws" or s.key == "procable_warlock_sacrifice" then
    shieldID = next(s.options.candidateFilters.includeSpellIDs)
  end
end
if arcBar then
  local clip = rawget(arcBar, "parent")
  local function anchoredTo(frame)
    for _, pt in pairs(rawget(frame, "points") or {}) do if type(pt[2]) == "table" then return rawget(pt[2], "kind") end end
  end
  print("  arc bar in a clip:", tostring(clip and rawget(clip, "template") == "DisableUntrustedLayoutScriptsTemplate"),
    "clip sized by:", tostring(clip and anchoredTo(clip)))
  local function absorb(v) ABSORB = v; fire("UNIT_ABSORB_AMOUNT_CHANGED", "player") end
  local function aura(info) fire("UNIT_AURA", "player", info) end
  local function cast(id) fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", id) end
  local function show(what) print("  " .. what .. ": 100% =", arcBar.minmax[2], "now", arcBar.lastValue) end
  local function later(s) NOW = NOW + (s or 1) end
  absorb(0); show("nothing on you (no landing seen: max health)")
  later(); aura({ addedAuras = { { spellId = shieldID } } }); absorb(300); show("someone's shield, out of combat")
  later(); absorb(180); show("after a hit")
  later(); aura({ addedAuras = { { spellId = 1243 } } }); absorb(150); show("another buff, out of combat, and a hit")
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  local hiddenList = {}
  HIDDEN = { [120] = true, [400] = true, [300] = true, [250] = true, [0] = true, [500] = true, [1000] = true, [hiddenList] = true }
  later(); absorb(120); show("in combat, a hit (hidden)")
  later(); absorb(400); aura({ addedAuras = hiddenList }); show("in combat, someone's new shield (total first, then the buff)")
  later(); aura({ updatedAuraInstanceIDs = hiddenList }); absorb(300); show("in combat, a hit using an Inner Fire charge")
  later(); cast(shieldID); absorb(500); aura({ addedAuras = hiddenList }); show("in combat, your own shield on you")
  later(); ABSORB = 250; ADVANCE(NOW + 0.5); show("in combat, a hit with no event: the half-second refresh")
  later(); cast(shieldID); later(2); absorb(0); show("your shield on someone else, 2 s later yours breaks")
  local refused, message = P.Reticle.DebugRefused()
  print("  writes refused in combat:", refused, tostring(message))
  INCOMBAT = false; HIDDEN = {}; fire("PLAYER_REGEN_ENABLED")
end
SlashCmdList.PROCABLE("options"); print("  options pages:", #_G.ProcableOptions.entries)

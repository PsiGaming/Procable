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
-- absorb arc: its top is the total when a shield lands, from anyone (no cast of yours needed). Out of combat the
-- total is readable (a rise = a new shield); in combat it's hidden (the total in the moment a buff is added).
local arcBar
for _, f in ipairs(FRAMES) do if f.kind == "StatusBar" and rawget(f, "minmax") and rawget(f, "minmax")[2] == 1 then arcBar = f end end
if arcBar then
  local function absorb(v) ABSORB = v; fire("UNIT_ABSORB_AMOUNT_CHANGED", "player") end
  local function added() fire("UNIT_AURA", "player", { addedAuras = { {} } }) end
  local function show(what) print("  " .. what .. ": top", arcBar.minmax[2], "value", arcBar.lastValue) end
  absorb(0); show("nothing on you")
  absorb(1500); show("someone's shield, out of combat")
  NOW = NOW + 1; absorb(900); show("after a hit")
  INCOMBAT = true; fire("PLAYER_REGEN_DISABLED")
  HIDDEN = { [600] = true, [1200] = true, [700] = true, [400] = true, [1100] = true }
  NOW = NOW + 1; absorb(600); show("in combat, a hit (hidden)")
  NOW = NOW + 1; added(); absorb(1200); show("in combat, a new shield (buff added, then the total)")
  NOW = NOW + 1; absorb(700); show("in combat, a hit")
  NOW = NOW + 1; absorb(1100); added(); show("in combat, a new shield (the total, then buff added)")
  NOW = NOW + 1; added(); NOW = NOW + 2; absorb(400); show("in combat, another buff, 2 s later a hit")
  INCOMBAT = false; HIDDEN = {}; fire("PLAYER_REGEN_ENABLED")
  NOW = NOW + 1; absorb(400); show("fight over, readable again (no new top)")
end
SlashCmdList.PROCABLE("options"); print("  options pages:", #_G.ProcableOptions.entries)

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
-- absorb arc: after a shield cast (player for Priest, pet for Warlock), the first absorb amount becomes the top
local arcBar
for _, f in ipairs(FRAMES) do if f.kind == "StatusBar" and rawget(f, "minmax") and rawget(f, "minmax")[2] == 1 then arcBar = f end end
if arcBar then
  ABSORB = 1500
  if CLASS == "PRIEST" then fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 10901) else fire("UNIT_SPELLCAST_SUCCEEDED", "pet", "g", 19443) end
  fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
  print("  absorb arc after cast: top", arcBar.minmax[2], "value", arcBar.lastValue)
  ABSORB = 900; fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
  print("  after a hit: top", arcBar.minmax[2], "value", arcBar.lastValue)
end
SlashCmdList.PROCABLE("options"); print("  options pages:", #_G.ProcableOptions.entries)

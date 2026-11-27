local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
print(CLASS, "displays:", CONTAINERS)
for _, s in ipairs(SLOTS) do
  local t = {} for id in pairs(s.options.candidateFilters.includeSpellIDs) do t[#t+1] = id end table.sort(t)
  local lay = s.options.layout
  print("  ", s.method, s.key, s.filter, table.concat(t, ","), lay and ("order " .. tostring(lay.layoutIndex) .. ", max " .. tostring(s.options.maxFrameCount) .. ", gap " .. tostring(lay.groupSpacing)) or "")
end

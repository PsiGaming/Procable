local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
for _, s in ipairs(SLOTS) do
  local t = {} for id in pairs(s.options.candidateFilters.includeSpellIDs) do t[#t+1] = id end table.sort(t)
  local opt = rawget(s.button, "appBarOptions")
  local bar = rawget(s.button, "appBar")
  print(s.method, s.key, s.filter, table.concat(t, ","), opt and ("charges " .. opt.minApplications .. "-" .. opt.maxApplications) or "",
    bar and ("bar at x=" .. tostring(rawget(bar, "point")[4])) or "")
end
P:Set("classes.PRIEST.innerFireReticle.maxCharges", 25); P:BuildClass()
local last
for _, s in ipairs(SLOTS) do if s.key == "procable_priest_innerfire" then last = s end end
print("after setting 25 charges:", last.key, rawget(last.button, "appBarOptions").maxApplications)
SlashCmdList.PROCABLE("options"); print("options pages:", #_G.ProcableOptions.entries)

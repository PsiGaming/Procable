local P = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable")
fire("PLAYER_LOGIN")
local M = P:ClassModule()
print(CLASS, "module:", M and M.title, "containers:", CONTAINERS, "slots/rows:", #(SLOTS or {}))
for _, s in ipairs(SLOTS or {}) do
  local n = 0 for _ in pairs(s.options.candidateFilters.includeSpellIDs) do n = n + 1 end
  print(string.format("  %s %s %s unit=%s ids=%d max=%s", s.method, s.key, s.filter, tostring(rawget(s.container, "unit")), n, tostring(s.options.maxFrameCount)))
end
if CLASS == "WARLOCK" then
  P:Set("closingUp", false); P:BuildClass()
  print("closing up off -> slots/rows now:", #SLOTS)
  for i = 5, #SLOTS do print("  ", SLOTS[i].method, SLOTS[i].key) end
end
if CLASS == "DRUID" then
  for p, h in ipairs(M.targetHolders) do print("  target holder", p, "frame level", rawget(h, "level")) end
end
SlashCmdList.PROCABLE("options")
print("options pages:", #_G.ProcableOptions.entries)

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

-- Shadow Priest (2026-11-27): Vampiric Embrace, Silence, Shadowform, Divine Spirit learned, the Shadow Weaving talent
-- known (passive: not in the spellbook). Before: no Shadow Weaving without the talent.
local function rowKeys()
  local keys = {}
  for _, s in ipairs(SLOTS) do
    local k = s.key:match("^procable_PRIEST_row_(%w+)$")
    if k and rawget(s.container, "enabled") ~= false then keys[k] = true end
  end
  return keys
end
print("without the talent: Shadow Weaving in the row:", tostring(rowKeys().shadowWeaving == true))
local book = BOOKS.PRIEST
for _, id in ipairs({ 15286, 15487, 15473, 14752 }) do book[#book + 1] = id end
KNOWN[15257] = true
wipe(SLOTS); fire("SPELLS_CHANGED")
local keys = rowKeys()
local order = {}
for _, s in ipairs(SLOTS) do
  local k = s.key:match("^procable_PRIEST_row_(%w+)$")
  if k then order[#order + 1] = k .. "(" .. tostring(s.options.layout.layoutIndex) .. ")" end
end
print("row now:", table.concat(order, " "))
local reminders, cc = {}, {}
for _, s in ipairs(SLOTS) do
  local r = s.key:match("^procable_reminder_(%w+)$")
  if r then reminders[#reminders + 1] = r end
  if s.key:match("^procable_cc_%d_target$") then for id in pairs(s.options.candidateFilters.includeSpellIDs) do cc[#cc + 1] = id end end
end
table.sort(cc)
print("reminders:", table.concat(reminders, " "))
print("cc on target:", table.concat(cc, ","))

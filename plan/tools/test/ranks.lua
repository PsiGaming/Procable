-- Buffs others can cast on you: every rank counts on a fresh character that knows rank 1 only and has learned
-- nothing (in a battleground the game may hide buffs, so nothing can be learned there). DRUID also: the Omen of
-- Clarity and Eclipse items, offered only when known, tracking the buffs they give. Run as DRUID and PRIEST.
local P = NS
local R, E = P.Reminders, P.Editor
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end

-- Ranks by name, from the game client's tables (wago.tools, product wowf).
local RANKS = {
  ["Mark of the Wild"] = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, ["Gift of the Wild"] = { 21849, 21850 },
  ["Thorns"] = { 467, 782, 1075, 8914, 9756, 9910 },
  ["Power Word: Fortitude"] = { 1243, 1244, 1245, 2791, 10937, 10938 }, ["Prayer of Fortitude"] = { 21562, 21564 },
  ["Divine Spirit"] = { 14752, 14818, 14819, 27841 }, ["Prayer of Spirit"] = { 27681 },
  ["Omen of Clarity"] = { 16864 }, ["Clearcasting"] = { 16870 }, ["Eclipse"] = { 408248, 408255 },
}
local nameOf, original = {}, C_Spell.GetSpellName
for name, ids in pairs(RANKS) do for _, id in ipairs(ids) do nameOf[id] = name end end
C_Spell.GetSpellName = function(id) return nameOf[id] or original(id) end
table.insert(BOOKS.PRIEST, 14752)

local EXPECTED = {
  DRUID = { markOfTheWild = { "Mark of the Wild", "Gift of the Wild" }, thorns = { "Thorns" } },
  PRIEST = { fortitude = { "Power Word: Fortitude", "Prayer of Fortitude" },
    divineSpirit = { "Divine Spirit", "Prayer of Spirit" } },
}
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")

local function Slot(key)
  for _, s in ipairs(R.DebugSlots()) do if s.reminder.key == key then return s end end
end
for key, wanted in pairs(EXPECTED[CLASS] or {}) do
  local slot, missing, count = Slot(key), {}, 0
  for _, name in ipairs(wanted) do
    for _, id in ipairs(RANKS[name]) do
      count = count + 1
      if not (slot and slot.ids[id]) then missing[#missing + 1] = id end
    end
  end
  print(key .. ":", count, "ranks, not counted:", #missing > 0 and table.concat(missing, ",") or "none")
  assert(#missing == 0, key .. ": ranks not counted")
end

if CLASS == "DRUID" then
  local function Offered()
    local found = {}
    for _, e in ipairs(E.Addable()) do
      if e.key == "omenOfClarity" or e.key == "eclipse" then found[#found + 1] = R.Label(e) end
    end
    return #found > 0 and table.concat(found, ", ") or "neither"
  end
  R.Remove("omenOfClarity")  -- in the default row: taken out to see it offered
  print("unknown to the character, offered:", Offered())
  assert(Offered() == "neither")
  KNOWN[16864], KNOWN[408248] = true, true
  print("known, offered:", Offered())
  assert(Offered() == "Omen of Clarity, Eclipse")
  for key, id in pairs({ omenOfClarity = 16870, eclipse = 408255 }) do
    R.Add(key); P:BuildClass(); ADVANCE(NOW + 1)
    local slot = Slot(key)
    print("added", key, "shown while up:", tostring(slot and slot.upContainer ~= nil), "tracks its buff:",
      tostring(slot and slot.ids[id] == true))
    assert(slot and slot.upContainer and slot.ids[id])
  end
end
for _, l in ipairs(OUT) do if l:find("error") then print("ERR", l) end end

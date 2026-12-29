-- The items every class has (Reminders.lua SHARED): Tracking (who gets it by default, which buffs count, its icon,
-- when it shows) and Well Fed (offered, never by default, dungeons and raids only unless unticked). Any class; the
-- tracking spells known are HUNTER: Track Beasts and Find Minerals (by ID only), PALADIN: Sense Undead first, then
-- Find Herbs, others: none at first, then Find Minerals.
local P = NS
local R, E = P.Reminders, P.Editor
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
local NAMES = { [1494] = "Track Beasts", [2580] = "Find Minerals", [8388] = "Find Minerals", [2383] = "Find Herbs",
  [8387] = "Find Herbs", [5502] = "Sense Undead", [1249519] = "Well Fed", [19705] = "Well Fed", [1319310] = "Well Fed" }
local original = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) return NAMES[id] or original(id) end
local INSTANCE = false
function IsInInstance() if INSTANCE then return true, "party" end return false, "none" end
if CLASS == "HUNTER" then table.insert(BOOKS.HUNTER, 1494) end
if CLASS == "PALADIN" then table.insert(BOOKS.PALADIN, 5502) end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")

local function rebuild() fire("SPELLS_CHANGED"); P:BuildClass(); ADVANCE(NOW + 1) end
local function Has(list, key) for i, k in ipairs(list) do if k == key then return i end end end
local function Offered(key) for _, e in ipairs(E.Addable()) do if e.key == key then return true end end return false end
local function Slot(key) for _, s in ipairs(R.DebugSlots()) do if s.reminder.key == key then return s end end end
local function Shown(key) local s = Slot(key); return s ~= nil and rawget(s.shown, "alpha") == 1 end
local function fight(on) INCOMBAT = on; fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end
local function check(what, got, wanted)
  print(what, tostring(got))
  assert(got == wanted, what .. ": expected " .. tostring(wanted))
end

local hunter = CLASS == "HUNTER"
check("tracking in the row at first", Has(R.Order(), "tracking") ~= nil, hunter)
check("tracking offered with +", Offered("tracking"), CLASS == "PALADIN")
if CLASS == "PALADIN" then
  check("  its icon: Sense Undead", R.Icon(R.Entry("tracking")) == P.SpellIcon(5502), true)
  table.insert(BOOKS.PALADIN, 2383)
else
  KNOWN[2580] = true  -- known by ID, not in the spellbook's pages
end
rebuild()
check("with a gathering profession: in the row", Has(R.Order(), "tracking") == #R.Order(), true)
local slot = Slot("tracking")
check("  built", slot ~= nil, true)
check("  counts the profession's tracking", slot.ids[CLASS == "PALADIN" and 2383 or 2580] == true, true)
if CLASS == "PALADIN" then check("  counts Sense Undead", slot.ids[5502] == true, true) end
if hunter then check("  counts Track Beasts", slot.ids[1494] == true, true) end

local used = CLASS == "PALADIN" and 5502 or 2580
PLAYERAURAS = { { name = NAMES[used], spellId = used, sourceUnit = "player", duration = 0, expirationTime = 0,
  isFromPlayerOrPlayerPet = true } }
fire("UNIT_AURA", "player", {}); ADVANCE(NOW + 1)
check("the icon: the last tracking used", Slot("tracking").iconID, used)
PLAYERAURAS = {}; fire("UNIT_AURA", "player", {}); ADVANCE(NOW + 1)

check("tracking out in the world", Shown("tracking"), true)
fight(true); check("  in a fight", Shown("tracking"), false); fight(false)
RESTING = true; fire("PLAYER_UPDATE_RESTING"); check("  in a city", Shown("tracking"), false)
RESTING = false; fire("PLAYER_UPDATE_RESTING"); check("  left the city", Shown("tracking"), true)

check("Well Fed in the row by itself", Has(R.Order(), "wellFed") ~= nil, false)
check("Well Fed offered with +", Offered("wellFed"), true)
R.Add("wellFed"); ADVANCE(NOW + 1)
local fed = Slot("wellFed")
check("added: built as a missing item", fed ~= nil and fed.container ~= nil and fed.warn == 120, true)
check("  counts the written IDs", fed.ids[1249519] and fed.ids[19705] and fed.ids[1319310] and true or false, true)
check("  out in the world", Shown("wellFed"), false)
INSTANCE = true; fire("ZONE_CHANGED_NEW_AREA"); check("  in a dungeon", Shown("wellFed"), true)
fight(true); check("  in a fight there", Shown("wellFed"), false); fight(false)
INSTANCE = false; fire("ZONE_CHANGED_NEW_AREA"); check("  back outside", Shown("wellFed"), false)
P:Set("classes." .. CLASS .. ".reminders.wellFed.instanceOnly", false); R.Update()
check("  \"only in dungeons and raids\" unticked", Shown("wellFed"), true)
RESTING = true; fire("PLAYER_UPDATE_RESTING"); check("  then in a city", Shown("wellFed"), false)
RESTING = false; fire("PLAYER_UPDATE_RESTING")

-- A bar the player has changed keeps exactly their list.
R.Remove("tracking"); rebuild()
check("removed: stays out of the row", Has(R.Order(), "tracking") ~= nil, false)
check("  offered with + again", Offered("tracking"), true)
for _, key in ipairs({ "tracking", "wellFed" }) do
  if key == "tracking" then R.Add(key); ADVANCE(NOW + 1) end
  E.OpenPanel(key); ADVANCE(NOW + 1)
end
local errors = 0
for _, l in ipairs(OUT) do if l:find("error|r in") or l:find("disallowed") then errors = errors + 1; print("ERR", l) end end
check("errors", errors, 0)

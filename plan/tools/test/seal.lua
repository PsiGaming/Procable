-- The Paladin seal's "Track your seal" setting (in combat, then a delay (the default) / in combat only / outside
-- rest areas / off), the active seal icon's opacity and size, the no-seal icon's own
-- opacity, and the Situational area hiding on a flight path (any class; run as PALADIN).
local P = NS
local M = P:ClassModule()
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
fire("ADDON_LOADED", "Procable"); fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD")
local function rebuild() P:BuildClass(); ADVANCE(NOW + 1) end
local function seal() return M.sealShown and M.sealShown.alpha or "none" end
local function fight(on) INCOMBAT = on; fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end

print("default (in combat, then a delay): out of combat", seal()); fight(true); print("  in combat", seal())
fight(false); print("  fight ended", seal())
ADVANCE(NOW + 46); print("  46 s later", seal())

P:Set("classes.PALADIN.seal.when", "combat"); rebuild()
print("in combat only: out of combat", seal()); fight(true); print("  in combat", seal()); fight(false)
print("  out of combat again", seal())

P:Set("classes.PALADIN.seal.when", "outside"); rebuild()
print("outside rest areas: out of combat, not resting", seal())
RESTING = true; fire("PLAYER_UPDATE_RESTING"); print("  in a city or inn", seal())
fight(true); print("  in combat in a city", seal()); fight(false)
RESTING = false; fire("PLAYER_UPDATE_RESTING"); print("  left the city", seal())

-- "In combat, then a delay" (45 s by default): stays after a fight; a seal cast or a new fight restarts the wait.
P:Set("classes.PALADIN.seal.when", "delay"); rebuild()
local start = NOW
print("in combat, then a delay: out of combat", seal()); fight(true); print("  in combat", seal()); fight(false)
print("  fight ended", seal())
ADVANCE(start + 30); print("  30 s later", seal())
local name = P.SpellName(20154)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154)
print("  cast " .. tostring(name) .. " at 30 s; at 74 s:", (function() ADVANCE(start + 74); return seal() end)())
ADVANCE(start + 76); print("  at 76 s (45 s after the cast)", seal())
fight(true); fight(false); local ended = NOW
ADVANCE(ended + 44); print("  another fight; 44 s after it", seal())
ADVANCE(ended + 46); print("  46 s after it", seal())
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154); print("  a seal cast after the wait", seal())
P:Set("classes.PALADIN.seal.when", nil); rebuild()

P:Set("classes.PALADIN.seal.enabled", false); rebuild()
print("off: container", tostring(M.sealContainer ~= nil), "out of combat", seal()); fight(true)
print("  in combat", seal()); fight(false)
P:Set("classes.PALADIN.seal.enabled", true); P:Set("classes.PALADIN.seal.when", nil); rebuild()

print("no-seal icon opacity (default):", M.missingIcon and M.missingIcon.alpha)
P:Set("classes.PALADIN.seal.missingAlpha", 0.4); rebuild()
print("  set to 0.4, after a rebuild:", M.missingIcon and M.missingIcon.alpha)
P:Set("classes.PALADIN.seal.missingAlpha", nil); rebuild()

local function activeIcons()
  local alphas = {}
  for _, s in ipairs(SLOTS) do
    if type(s.key) == "string" and s.key:find("^procable_seal_") and s.key ~= "procable_seal_missing" then
      local found = "hidden"
      for _, f in ipairs(FRAMES) do
        if f.kind == "CreateTexture" and rawget(f, "parent") == s.button and rawget(f, "alpha") ~= 1 then found = f.alpha end
      end
      alphas[#alphas + 1] = tostring(found)
    end
  end
  return table.concat(alphas, ",")
end
print("active seal icon (default 0), per seal slot:", activeIcons())
P:Set("classes.PALADIN.seal.activeAlpha", 0.3); wipe(SLOTS); rebuild()
print("  set to 0.3, per seal slot:", activeIcons())
-- Its size: the whole button by default; a share of the place, centred, with "Active seal size".
local function activeSizes()
  local sizes = {}
  for _, s in ipairs(SLOTS) do
    if type(s.key) == "string" and s.key:find("^procable_seal_") and s.key ~= "procable_seal_missing" then
      for _, f in ipairs(FRAMES) do
        if f.kind == "CreateTexture" and rawget(f, "parent") == s.button and rawget(f, "alpha") ~= 1 then
          local point = rawget(f, "point")
          sizes[#sizes + 1] = point and (tostring(rawget(f, "w")) .. " at " .. point[1]) or "all points"
        end
      end
    end
  end
  return table.concat(sizes, ",")
end
print("  size (default 1):", activeSizes())
P:Set("classes.PALADIN.seal.activeScale", 0.5); wipe(SLOTS); rebuild()
print("  size 0.5 (icon size " .. P:Get("iconSize") .. "):", activeSizes())
P:Set("classes.PALADIN.seal.activeScale", nil)
P:Set("classes.PALADIN.seal.activeAlpha", nil); wipe(SLOTS); rebuild()

local area = P.areas.situational
local function visible() return tostring(area.shown and area.alpha == 1) end
print("flight: before", visible())
ONTAXI = true; fire("PLAYER_CONTROL_LOST"); print("  flight starts", visible())
ADVANCE(NOW + 2); print("  a second later", visible())
ONTAXI = false; fire("PLAYER_CONTROL_GAINED"); print("  landed", visible())
ONTAXI = false; fire("PLAYER_CONTROL_LOST"); ADVANCE(NOW + 2); print("  control lost without a flight (a stun)", visible())

-- Death: hidden from dying to being alive again, a released spirit included; no seal sounds meanwhile.
fight(true); fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154); wipe(SOUNDS)
print("death: alive in a fight", visible())
DEAD = true; fire("PLAYER_DEAD"); print("  died in the fight", visible())
ADVANCE(NOW + 40); print("  40 s later (the seal's time is up): sounds", #SOUNDS)
P:ApplyLayout(); print("  the layout applied again", visible())
DEAD = false; fire("PLAYER_ALIVE"); print("  resurrected in the fight", visible())
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 20154); ADVANCE(NOW + 40); print("  a seal running out alive: sounds", #SOUNDS)
fight(false)
DEAD = true; fire("PLAYER_DEAD"); fire("PLAYER_ALIVE"); print("  released (a ghost)", visible())
fire("PLAYER_UNGHOST"); print("  back alive, the flag a moment late", visible())
DEAD = false; ADVANCE(NOW + 2); print("  a second later", visible())
for _, l in ipairs(OUT) do if l:find("error") then print("ERR", l) end end

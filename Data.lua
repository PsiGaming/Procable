-- Procable: saved settings.
--
-- ProcableDB (account-wide, one file for every character):
--   profiles[name]      only what the player changed in that profile ("overrides"); everything else comes from the
--                       defaults below, so improved defaults in an update reach everyone except where they changed
--                       something on purpose. "Universal" always exists and is every character's starting profile.
--   characters[key]     per character ("First Last"): which profile it uses, and what Procable learned about it
--                       (e.g. the spell IDs of its seals, seen on it out of combat)
--   global              settings that are the same everywhere (minimap button, mouse wheel on sliders, the grid)
--
-- Settings are read with P:Get("areas.target.x") and written with P:Set(path, value); P:Reset(path) removes the
-- override, so the default applies again. Colours are "unset" (nil) by default: nil means "the class setup's own
-- colour", and resetting a colour sets it back to nil.

local _, P = ...

local DB_VERSION = 1
P.UNIVERSAL = "Universal"

-- Profile defaults. Area positions are offsets from the centre anchor, in screen units (rounded
-- from a TellMeWhen setup, to be fine-tuned in game).
P.profileDefaults = {
  anchor = { x = 0, y = 0 },
  -- Every area at 80 % opacity by default.
  areas = {
    target = { x = 160, y = 80, scale = 1, alpha = 0.8 },       -- your debuffs on the target, top right
    -- Seal, Divine Shield, always-up buffs, reminders, bottom left. when / delay: when its items set to "Default"
    -- show ("combat", "delay" (in combat and `delay` seconds after), "outside" (not in rest areas out of combat),
    -- "out", "always"); its opacity is also its items' default (Reminders.lua).
    situational = { x = -100, y = -50, scale = 1.4, alpha = 0.8, when = "outside", delay = 45 },
    -- Your crowd control (bigger) and your slows (smaller, right below), mirroring the Target area on the left,
    -- both growing left from their right edges, which line up (to tune in game). With 40 px
    -- icons: crowd control 128 x 40 at 1.2 (right edge -83, bottom 56), slows 128 x 40 at 0.8 (right edge -83,
    -- top 52).
    cc = { x = -160, y = 80, scale = 1.2, alpha = 0.8 },
    slows = { x = -134, y = 36, scale = 0.8, alpha = 0.8 },
  },
  iconSize = 40,
  rowSpacing = 4,
  closingUp = true,  -- rows close up when an aura ends; off: every spell keeps its own fixed slot
  swipe = false,  -- the dark clock sweep over icons (off by default; the seconds stay)
  -- The older "Hide in rest areas" switch: off turns the Situational area's "outside" into "always" (Reminders.lua).
  reminders = { hideResting = true },
  classes = {
    PALADIN = {
      -- when: "combat" (in combat only), "delay" (in combat and `delay` seconds after, a seal cast restarting the
      -- wait), "outside" (also out of combat outside rest areas) or "default" (the Situational area's); enabled =
      -- false: off. missingAlpha: the no-seal icon's own opacity; activeAlpha: the seal's own icon while it's up
      -- (0: not shown); activeScale: that icon's size, a share of its place (centred). "default" (opacities,
      -- delay): the Situational area's.
      seal = { enabled = true, when = "delay", missingAlpha = "default", activeAlpha = 0, activeScale = 1,
        delay = "default", threshold = 4, sound = true, refreshSound = "default", missingSound = "default" },
      divineShield = { enabled = true },
      auraOverlap = { enabled = true },  -- same aura as another Paladin in your group
      -- When "no aura" shows: "combat" (in combat only) or "outside" (also out of combat, except in rest areas).
      reminders = { aura = { when = "combat" } },
    },
    -- Target spells (classes.<CLASS>.target.<key>) and reminders (classes.<CLASS>.reminders.<key>) default to on
    -- and "yours only" in code (Target.lua, Reminders.lua); a spell can default to "anyone's" (Curse of the Elements).
    -- Thorns missing: in every form but caster by default; per form in the Situational editor.
    -- Eclipse's charges on the left arc, in combat and `delay` seconds after; timerArc: the thin arc with its time
    -- left; number: the seconds left below the arc, in the last numberSeconds (15: the whole time). The colour is
    -- the Eclipse icon's dark turquoise, brightened (its own is about as dark as the empty pieces); the timer's is the
    -- pale silver-blue of the icon's rim.
    DRUID = { frenziedRegeneration = { enabled = true },
      eclipseReticle = { enabled = true, color = { 0.03, 0.55, 0.65 }, alpha = 0.95, trackAlpha = 0.3, delay = 15,
        timerArc = true, timerColor = { 0.78, 0.85, 0.96 }, number = true, numberSeconds = 15 },
      reminders = { thorns = { forms = { bear = true, cat = true, moonkin = true } } } },
    -- Inner Fire's charges (20, unconfirmed for Forever) on the left arc, orange-yellow. Power Word: Shield is every class's (shieldArc below, Shield.lua).
    PRIEST = { innerFireReticle = { enabled = true, maxCharges = 20, color = { 1, 0.65, 0.15 }, alpha = 0.95,
      trackAlpha = 0.35 },
      -- Inner Fire's reminder: when = "combat" (in combat and 10 s after) or "outside" (also out of combat, not in
      -- rest areas); in dungeons and raids, when dungeonRules is on, dungeonWhen decides instead: "out" (out of
      -- combat only: a healer's mana goes to heals mid-pull), "combat" or "always".
      reminders = { innerFire = { when = "combat", dungeonRules = true, dungeonWhen = "out" } } },
    -- side: "left" or "right" (Sacrifice left by default; Power Word: Shield takes the other).
    -- withCompanion: Procable runs even while the class's companion addon (MageProcs, Huntard) is loaded.
    MAGE = { withCompanion = false },
    HUNTER = { withCompanion = false },
    WARLOCK = { sacrificeReticle = { enabled = true, side = "left", color = { 0.7, 0.4, 1 }, alpha = 0.95,
      trackAlpha = 0.35 } },
  },
  -- The reticle arcs beside the character (P.Reticle): distance from the centre anchor, size. Each arc has its own
  -- colour and opacity.
  reticle = { gap = 110, height = 200, width = 50 },
  -- Power Word: Shield on you, every class (Shield.lua): on by default, light yellow;
  -- each class page can follow this, always / never show it, or pick specs and forms.
  -- trackAlpha (every arc): the opacity of the dark arc behind the colour, where the arc has drained.
  shieldArc = { enabled = true, color = { 1, 0.95, 0.6 }, alpha = 0.95, trackAlpha = 0.35 },
  -- The rebuff countdown of long class buffs (over 4 minutes) pulses in its last seconds (on,
  -- 25 s by default; Shared page, 5-60 s).
  reminderPulse = { enabled = true, seconds = 25 },
}

P.globalDefaults = {
  minimap = { hide = false, angle = 225 },
  sliderMouseWheel = false,  -- off by default, so scrolling over a slider never changes it
  locked = true,
  grid = { show = true, size = 16, snap = true },
  optionsWindow = {},  -- width, height: the options window's last size (unset: its default)
  debug = { collect = false },  -- the debug companion (Procable_Debug) loads and collects only when this is on
}

---------------------------------------------------------------------------
-- Paths
---------------------------------------------------------------------------

local function Split(path)
  local parts = {}
  for part in path:gmatch("[^%.]+") do parts[#parts + 1] = part end
  return parts
end

local function Lookup(t, parts)
  for _, key in ipairs(parts) do
    if type(t) ~= "table" then return nil end
    t = t[key]
  end
  return t
end

local function Store(t, parts, value)
  for i = 1, #parts - 1 do
    local key = parts[i]
    if type(t[key]) ~= "table" then t[key] = {} end
    t = t[key]
  end
  t[parts[#parts]] = value
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------

-- A character's key: first and last name ("First Last"). Forever characters have both, and UnitFullName / UnitName
-- return them as two values (not name and realm); there's no real realm name, only one megaserver per ruleset
-- (tested in game). Older Procable versions keyed "First - <realm name>", which on Forever came out as
-- "First - " (the realm name was still empty while the addon loaded), so two characters with the same first name
-- shared one entry; P:CheckCharacterKey moves such an entry to the new key.
function P:CharacterKey()
  local first, last = UnitFullName("player")
  first = tostring(first or UnitName("player"))
  if type(last) == "string" and last ~= "" and not P.IsSecret(last) then return first .. " " .. last end
  return first
end

local function OldKeys()
  local first = tostring(UnitName("player"))
  return { first .. " - " .. tostring(GetRealmName()), first .. " - " }
end

-- This character's entry under its current key, taking over an entry from an older key (or an earlier, still
-- incomplete name) if there's none yet.
local function TakeOver(db, key, ...)
  if db.characters[key] then return db.characters[key] end
  for i = 1, select("#", ...) do
    local old = select(i, ...)
    if old and old ~= key and db.characters[old] then
      db.characters[key] = db.characters[old]
      db.characters[old] = nil
      return db.characters[key]
    end
  end
  db.characters[key] = {}
  return db.characters[key]
end

-- At login the full name is surely known (while the addon loads it may not be yet): if the key changed since
-- InitData, the entry moves to it.
function P:CheckCharacterKey()
  local key = self:CharacterKey()
  if key == self.charKey then return end
  local char = TakeOver(self.db, key, self.charKey, unpack(OldKeys()))
  if not char.profile or not self.db.profiles[char.profile] then char.profile = self.UNIVERSAL end
  char.learned = char.learned or {}
  self.char, self.charKey = char, key
end

function P:InitData()
  local db = type(ProcableDB) == "table" and ProcableDB or {}
  ProcableDB = db
  db.version = db.version or DB_VERSION
  db.profiles = db.profiles or {}
  db.profiles[self.UNIVERSAL] = db.profiles[self.UNIVERSAL] or {}
  db.characters = db.characters or {}
  db.global = db.global or {}
  self.db = db
  local key = self:CharacterKey()
  local char = TakeOver(db, key, unpack(OldKeys()))
  if not char.profile or not db.profiles[char.profile] then char.profile = self.UNIVERSAL end
  char.learned = char.learned or {}
  self.char, self.charKey = char, key
end

function P:ProfileName()
  return self.char.profile
end

function P:Profile()
  return self.db.profiles[self.char.profile]
end

---------------------------------------------------------------------------
-- Reading and writing
---------------------------------------------------------------------------

function P:Get(path)
  local parts = Split(path)
  local value = Lookup(self:Profile(), parts)
  if value ~= nil then return value end
  return Lookup(self.profileDefaults, parts)
end

function P:Set(path, value)
  Store(self:Profile(), Split(path), value)
end

function P:Reset(path)
  Store(self:Profile(), Split(path), nil)
end

function P:GetGlobal(path)
  local parts = Split(path)
  local value = Lookup(self.db.global, parts)
  if value ~= nil then return value end
  return Lookup(self.globalDefaults, parts)
end

function P:SetGlobal(path, value)
  Store(self.db.global, Split(path), value)
end

---------------------------------------------------------------------------
-- Profiles
---------------------------------------------------------------------------

local function DeepCopy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = DeepCopy(v) end
  return out
end

-- A copy of Universal for this character (its own positions etc. from then on). Returns the new profile's name.
function P:CopyUniversalForCharacter()
  local name = self:CharacterKey()
  self.db.profiles[name] = DeepCopy(self.db.profiles[self.UNIVERSAL])
  self.char.profile = name
  return name
end

function P:UseProfile(name)
  if self.db.profiles[name] then self.char.profile = name end
end

function P:ProfileNames()
  local names = {}
  for name in pairs(self.db.profiles) do names[#names + 1] = name end
  table.sort(names, function(a, b)
    if a == self.UNIVERSAL then return true end
    if b == self.UNIVERSAL then return false end
    return a < b
  end)
  return names
end

-- Every override in the current profile removed: everything back to the defaults.
function P:ResetProfile()
  wipe(self:Profile())
end

-- Procable: saved settings.
--
-- ProcableDB (account-wide, one file for every character):
--   profiles[name]      only what the player changed in that profile ("overrides"); everything else comes from the
--                       defaults below, so improved defaults in an update reach everyone except where they changed
--                       something on purpose. "Universal" always exists and is every character's starting profile.
--   characters[key]     per character ("Name - Realm"): which profile it uses, and what Procable learned about it
--                       (e.g. the spell IDs of its seals, seen on it out of combat)
--   global              settings that are the same everywhere (minimap button, mouse wheel on sliders, the grid)
--
-- Settings are read with P:Get("areas.target.x") and written with P:Set(path, value); P:Reset(path) removes the
-- override, so the default applies again. Colours are "unset" (nil) by default: nil means "the class setup's own
-- colour" (decided 2026-11-26), and resetting a colour sets it back to nil.

local _, P = ...

local DB_VERSION = 1
P.UNIVERSAL = "Universal"

-- Profile defaults. Area positions are offsets from the centre anchor, in screen units (2026-11-26:
-- rounded from the author's TellMeWhen profiles, to be fine-tuned in game).
P.profileDefaults = {
  anchor = { x = 0, y = 0 },
  areas = {
    target = { x = 160, y = 80, scale = 1, alpha = 1 },       -- your debuffs on the target, top right
    situational = { x = -100, y = -50, scale = 1.4, alpha = 1 }, -- seal, always-up buffs, reminders, bottom left (decided 2026-11-27)
    alerts = { x = -260, y = 60, scale = 1, alpha = 1 },       -- big alerts (Divine Shield), off to the side
  },
  iconSize = 40,
  rowSpacing = 4,
  closingUp = true,  -- rows close up when an aura ends; off: every spell keeps its own fixed slot
  swipe = false,  -- the dark clock sweep over icons (decided 2026-11-26: never by default; the seconds stay)
  reminders = { hideResting = true },  -- no missing-buff reminders in rest areas (cities, inns)
  classes = {
    PALADIN = {
      seal = { enabled = true, threshold = 4, sound = true, refreshSound = "default", missingSound = "default",
        holySeal = "wisdom" },
      divineShield = { enabled = true },
    },
    -- Target spells (classes.<CLASS>.target.<key>) and reminders (classes.<CLASS>.reminders.<key>) default to on
    -- and "yours only" in code (Target.lua, Reminders.lua); a spell can default to "anyone's" (Curse of the Elements).
    DRUID = { frenziedRegeneration = { enabled = true } },
    -- Inner Fire's charges (the author's count: 20, unconfirmed for Forever) on the left arc, Power Word: Shield on the right.
    PRIEST = { innerFireReticle = { enabled = true, maxCharges = 20 }, shieldReticle = { enabled = true } },
    WARLOCK = { sacrificeReticle = { enabled = true } },
  },
  -- The reticle arcs beside the character (P.Reticle): distance from the centre anchor, size, opacity.
  reticle = { gap = 110, height = 200, width = 50, alpha = 0.95 },
}

P.globalDefaults = {
  minimap = { hide = false, angle = 225 },
  sliderMouseWheel = false,  -- decided 2026-11-26: off by default, so scrolling over a slider never changes it
  locked = true,
  grid = { show = true, size = 16, snap = true },
  optionsWindow = {},  -- width, height: the options window's last size (unset: its default)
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

function P:CharacterKey()
  return tostring(UnitName("player")) .. " - " .. tostring(GetRealmName())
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
  local char = db.characters[self:CharacterKey()] or {}
  db.characters[self:CharacterKey()] = char
  if not char.profile or not db.profiles[char.profile] then char.profile = self.UNIVERSAL end
  char.learned = char.learned or {}
  self.char = char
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

-- Procable: sounds. The list offered in every sound setting, and playing one.
--
-- Two sources, both always there (the defaults come from these):
--   * Procable's own sound files in Media/Sounds/ (their licence: Media/Sounds/LICENSE.md), each also in a
--     louder copy;
--   * Blizzard's game sounds, by SOUNDKIT name or sound kit ID (Forever's SoundKitConstants.lua).
-- Plus, as extra choices only, sounds other addons share through LibSharedMedia when it's loaded.

local _, P = ...

local FOLDER = "Interface\\AddOns\\Procable\\Media\\Sounds\\"

-- Procable's files: { key, label, file name without ".wav" }; each has a "Loud: " copy (<file>Loud.wav).
local FILES = {
  { "glass", "Glass ping", "GlassPing" },
  { "doublechime", "Double chime", "DoubleChime" },
  { "chime", "Gentle chime", "RefreshChime" },
  { "bell", "Bright bell", "BrightBell" },
  { "arpeggio", "Rising arpeggio", "RisingArpeggio" },
  { "shimmer", "Holy shimmer", "HolyShimmer" },
  { "harp", "Harp pluck", "HarpPluck" },
  { "gong", "Soft gong", "SoftGong" },
  { "woodblock", "Wood block", "WoodBlock" },
  { "bubble", "Bubble pop", "BubblePop" },
  { "beeps", "Urgent beeps", "UrgentBeeps" },
  { "radiant", "Radiant burst", "RadiantBurst" },
  { "hammer", "Hammer of light", "HammerOfLight" },
  { "triple", "Triple strike", "TripleStrike" },
  { "echo", "Echo release", "EchoRelease" },
  { "meow", "Cat meow", "CatMeow" },
}

-- Blizzard's sounds: { key, label, kit = SOUNDKIT name | id = sound kit ID | file = file ID }
local GAME = {
  { key = "readycheck", label = "Ready check", kit = "READY_CHECK" },
  { key = "raidwarning", label = "Raid warning", kit = "RAID_WARNING" },
  { key = "alarm", label = "Alarm clock", kit = "ALARM_CLOCK_WARNING_3" },
  { key = "whisper", label = "Whisper", kit = "TELL_MESSAGE" },
  { key = "click", label = "Soft UI click", kit = "IG_MAINMENU_OPTION" },
  { key = "duck", label = "Rubber ducky", file = 566121 },
  { key = "shing", label = "Shing!", file = 566240 },
  { key = "orbimpact", label = "Game: Orb impact", id = 97597 },
  { key = "rankup", label = "Game: Power rank up", id = 54129 },
  { key = "warmode", label = "Game: War Mode on", id = 118563 },
  { key = "specswap", label = "Game: Specialization activate", id = 207761 },
  { key = "reforge", label = "Game: Reforge", id = 23291 },
}

-- The full list in display order (built once: nothing in it changes while playing).
local LIST, BY_KEY = {}, {}
for _, f in ipairs(FILES) do
  LIST[#LIST + 1] = { key = f[1], label = f[2], file = FOLDER .. f[3] .. ".wav" }
end
for _, s in ipairs(GAME) do LIST[#LIST + 1] = s end
for _, f in ipairs(FILES) do
  LIST[#LIST + 1] = { key = f[1] .. "loud", label = "Loud: " .. f[2], file = FOLDER .. f[3] .. "Loud.wav" }
end
for _, s in ipairs(LIST) do BY_KEY[s.key] = s end

-- Extra choices, never a default: sounds other installed addons register with LibSharedMedia, offered when that
-- library is loaded (Procable doesn't ship it). Read when asked, since addons register sounds as they load.
local function SharedMedia()
  return LibStub and LibStub("LibSharedMedia-3.0", true)
end

local function SharedSound(key)
  local name = type(key) == "string" and key:match("^lsm:(.+)$")
  local LSM = name and SharedMedia()
  if not LSM or not LSM:IsValid("sound", name) then return nil end
  return { key = key, label = name .. " (shared media)", file = LSM:Fetch("sound", name) }
end

function P:SoundList()
  local LSM = SharedMedia()
  if not LSM then return LIST end
  local list = {}
  for _, s in ipairs(LIST) do list[#list + 1] = s end
  for _, name in ipairs(LSM:List("sound")) do
    if name ~= "None" then list[#list + 1] = SharedSound("lsm:" .. name) end
  end
  return list
end

-- Whether a saved sound key is one on offer (a key from an older build, or a shared sound whose addon is gone,
-- isn't, and then means "default").
function P:KnownSound(key)
  return key ~= nil and (BY_KEY[key] ~= nil or SharedSound(key) ~= nil)
end

-- What "default" means for each kind of alert.
local DEFAULTS = { refresh = "glass", missing = "doublechime" }

function P:ResolveSound(key, kind)
  if key and key ~= "default" then
    local sound = BY_KEY[key] or SharedSound(key)
    if sound then return sound end
  end
  return BY_KEY[DEFAULTS[kind] or ""] or LIST[1]
end

-- Blizzard's own sound for each kind, when a file won't play (a broken install).
local FALLBACK = { refresh = "READY_CHECK", missing = "RAID_WARNING" }

local function PlayKit(kit)
  local id = type(kit) == "number" and kit or (SOUNDKIT and SOUNDKIT[kit])
  if not id then return false end
  local ok, willPlay = pcall(PlaySound, id, "Master")
  return ok and willPlay ~= false
end

-- Plays a sound; the game says whether it will (willPlay). A file that won't play falls back to Blizzard's sound
-- for the kind. Returns what was played, for the debug data.
function P:PlaySound(key, kind)
  local sound = self:ResolveSound(key, kind)
  if not sound then return nil end
  if sound.kit or sound.id then
    return { sound = sound.key, played = PlayKit(sound.kit or sound.id) }
  end
  local ok, willPlay = pcall(PlaySoundFile, sound.file, "Master")
  if ok and willPlay ~= false then return { sound = sound.key, played = true } end
  local fallback = FALLBACK[kind]
  return { sound = sound.key, played = false, file = tostring(sound.file),
    fallback = fallback, fallbackPlayed = fallback and PlayKit(fallback) or nil }
end

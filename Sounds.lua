-- Procable: sounds. The list offered in every sound setting, and playing one.
--
-- Two sources, both always there:
--   * Procable's own sound files in Media/Sounds/ (their licence: Media/Sounds/LICENSE.md), each also in a
--     louder copy;
--   * Blizzard's game sounds, by SOUNDKIT name or sound kit ID (Forever's SoundKitConstants.lua).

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
  { key = "levelup", label = "Level up", kit = "LEVELUPSOUND" },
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

function P:SoundList()
  return LIST
end

-- Whether a saved sound key is one on offer (a key from an older build isn't, and then means "default").
function P:KnownSound(key)
  return key ~= nil and BY_KEY[key] ~= nil
end

-- What "default" means for each kind of alert.
local DEFAULTS = { refresh = "glass", missing = "doublechime" }

function P:ResolveSound(key, kind)
  if key and key ~= "default" and BY_KEY[key] then return BY_KEY[key] end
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

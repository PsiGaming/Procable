-- Procable: sounds. The list offered in every sound setting, and playing one.
--
-- Where sounds come from (licences decide, plan/BRIEF.md "Sounds"):
--   * Blizzard's own game sounds, by sound kit name or file ID: always there, nothing shipped.
--   * Sounds other installed addons register with LibSharedMedia (TellMeWhen, ForeverAuras, ...): offered when
--     LibSharedMedia is loaded; Procable doesn't ship LibSharedMedia or any of those files.
--   * Pally Seal Cooldowns' own sounds, played from its folder when it is installed (they are its files; Procable
--     never ships them). Its "Glass ping" and "Double chime" are the author's seal sounds (their settings, 2026-11-26).

local _, P = ...

local PSC_FOLDER = "Interface\\AddOns\\PallySealCooldowns\\Sounds\\"

-- { key, label, kit = SOUNDKIT name | file = path or file ID }
local BUILTIN = {
  { key = "readycheck", label = "Ready check", kit = "READY_CHECK" },
  { key = "raidwarning", label = "Raid warning", kit = "RAID_WARNING" },
  { key = "alarm", label = "Alarm clock", kit = "ALARM_CLOCK_WARNING_3" },
  { key = "levelup", label = "Level up", kit = "LEVELUPSOUND" },
  { key = "duck", label = "Rubber ducky", file = 566121 },
  { key = "shing", label = "Shing!", file = 566240 },
}

local PSC = {
  { key = "psc_glass", label = "Glass ping (Pally Seal Cooldowns)", file = PSC_FOLDER .. "GlassPing.wav" },
  { key = "psc_doublechime", label = "Double chime (Pally Seal Cooldowns)", file = PSC_FOLDER .. "DoubleChime.wav" },
  { key = "psc_brightbell", label = "Bright bell (Pally Seal Cooldowns)", file = PSC_FOLDER .. "BrightBell.wav" },
  { key = "psc_holyshimmer", label = "Holy shimmer (Pally Seal Cooldowns)", file = PSC_FOLDER .. "HolyShimmer.wav" },
  { key = "psc_softgong", label = "Soft gong (Pally Seal Cooldowns)", file = PSC_FOLDER .. "SoftGong.wav" },
}

local function PallySealCooldownsInstalled()
  -- GetAddOnInfo returns name, title, notes, loadable, reason; reason is "MISSING" when it isn't installed.
  local ok, name, _, _, _, reason = pcall(C_AddOns.GetAddOnInfo, "PallySealCooldowns")
  return ok and name ~= nil and reason ~= "MISSING"
end

-- The sounds on offer right now, in display order.
function P:SoundList()
  local list = {}
  for _, s in ipairs(BUILTIN) do list[#list + 1] = s end
  if PallySealCooldownsInstalled() then
    for _, s in ipairs(PSC) do list[#list + 1] = s end
  end
  local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
  if LSM then
    for _, name in ipairs(LSM:List("sound")) do
      if name ~= "None" then
        list[#list + 1] = { key = "lsm:" .. name, label = name .. " (shared media)", file = LSM:Fetch("sound", name) }
      end
    end
  end
  return list
end

-- What "default" means for each kind of alert: the author's Pally Seal Cooldowns sounds when that addon is
-- installed, else a Blizzard sound.
local DEFAULTS = {
  refresh = { "psc_glass", "readycheck" },
  missing = { "psc_doublechime", "raidwarning" },
}

function P:ResolveSound(key, kind)
  local list = self:SoundList()
  local byKey = {}
  for _, s in ipairs(list) do byKey[s.key] = s end
  if key and key ~= "default" and byKey[key] then return byKey[key] end
  for _, candidate in ipairs(DEFAULTS[kind] or {}) do
    if byKey[candidate] then return byKey[candidate] end
  end
  return list[1]
end

function P:PlaySound(key, kind)
  local sound = self:ResolveSound(key, kind)
  if not sound then return end
  if sound.kit then
    local id = SOUNDKIT and SOUNDKIT[sound.kit]
    if id then PlaySound(id, "Master") end
  elseif sound.file then
    PlaySoundFile(sound.file, "Master")
  end
end

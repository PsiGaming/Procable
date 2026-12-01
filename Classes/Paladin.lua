-- Procable: Paladin.
--
-- SEAL (the author's setup, 2026-11-26, plan/BRIEF.md "Seal widget"):
--   * when it shows (a setting): in combat only (the default; out of combat nothing shows), or outside rest areas
--     (also out of combat, but not in cities, inns or at a campfire), or off;
--   * no seal up: one generic seal icon in black and white, the same for every spec (Pally Seal Cooldowns'
--     missing-seal icon), with an opacity of its own (a setting);
--   * a seal up: its own icon, at the "active seal" opacity (a setting, 0 by default: not shown);
--   * any seal up: the no-seal icon vanishes;
--   * in the seal's last seconds (4 by default): its icon with a yellow countdown;
--   * sounds: one when the seal is about to run out, one when it's missing in combat.
-- How: both icons are Blizzard's aura display, so the game decides from the real seal, also in combat: the
-- countdown (the real time left) and the missing icon (P.Auras.AddMissingIcon: hidden while any seal of yours is
-- up), so a seal clicked off or dispelled mid-fight shows as missing at once. Nothing reads the seal in combat.
-- The sounds can't come from the display (its state is hidden from addons), so they are timed from your own seal
-- casts, which stay visible in combat: a seal cast starts one timer (no polling); out of combat the seal is read
-- directly. So after a seal is clicked off or dispelled in combat there's no "missing" sound, and the "about to
-- run out" sound may still play for it (the same limit as Pally Seal Cooldowns: its notes, 2026-10-12, found
-- UNIT_AURA's removed-aura IDs hidden and the combat log unavailable in combat).
-- Judgement does NOT end the seal on Forever: the seal lasts its full 30 seconds unless another seal replaces it
-- (tested in game, 2026-11-26; knowledge/forever-vs-vanilla.md). Pally Seal Cooldowns ignores Judgement too. Seal of
-- Command's damage effect (spell 20424) has the seal's name but isn't a new seal (Pally Seal Cooldowns'
-- PallySealCooldowns.lua says the same and skips it), so it doesn't restart the timer.
--
-- DIVINE SHIELD: Divine Shield and Divine Protection (every rank; IDs from the author's TellMeWhen Paladin profile
-- and, for Divine Protection, Forever's tables)
-- shown in the situational area (its second slot, after the seal) while up.
--
-- Seal spell IDs: only one ID per seal is written here, to ask the game for the seal's name; the IDs of every rank
-- come from the spellbook and from the seals Procable sees on the character (saved, so later fights know them).

local _, P = ...

local SEALS = {  -- key -> one ID of the seal (any rank), to get its name
  righteousness = 20154, command = 20375, crusader = 21082, justice = 20164, light = 20165, wisdom = 20166,
  fury = 1311649,
}
local SEAL_ORDER = { "command", "righteousness", "fury", "wisdom", "light", "crusader", "justice" }
local COMMAND_DAMAGE = 20424  -- Seal of Command's damage effect: same name, not a seal cast
-- Divine Shield 642 / 659 / 1020 / 13874 and Divine Protection 498 / 5573 (Forever's tables, 2026-11-28: the
-- TellMeWhen list had only Divine Shield's IDs, so Divine Protection never showed).
local DIVINE_SHIELD = { 642, 659, 1020, 13874, 498, 5573 }

-- TARGET AREA (P.Target): what your judged seal leaves on the target, a row that closes up like every class's,
-- the Crusader's first (decided 2026-11-26: "seals applied to target, the main one being Seal of the Crusader";
-- 2026-11-27: a normal row, no special place). In original Vanilla judging a
-- seal puts a "Judgement of ..." debuff on the target, with IDs of its own (not spells in your spellbook), so
-- their written ranks count (listIDs). IDs: original Vanilla's, not yet confirmed for Forever.
local JUDGEMENTS = {
  judgementOfTheCrusader = { nameIDs = { 21183, 20188, 20300, 20301, 20302, 20303 }, listIDs = true },
  judgementOfLight = { nameIDs = { 20185, 20344, 20345, 20346 }, listIDs = true },
  judgementOfWisdom = { nameIDs = { 20186, 20354, 20355 }, listIDs = true },
  judgementOfJustice = { nameIDs = { 20184 }, listIDs = true },
}
local JUDGEMENT_LAYOUT = {
  row = { "judgementOfTheCrusader", "judgementOfLight", "judgementOfWisdom", "judgementOfJustice" },
}
local JUDGEMENT_ORDER = { "judgementOfTheCrusader", "judgementOfLight", "judgementOfWisdom", "judgementOfJustice" }
-- Forever's auras (the game client's tables, wago.tools wowf), in the author's priority order (2026-11-28): the
-- suggestion when none of yours is on, and the alternative when yours overlaps another Paladin's in your group.
local AURAS = {
  { key = "devotion", nameIDs = { 465, 643, 1032, 10290, 10291, 10292, 10293 } },
  { key = "retribution", nameIDs = { 7294, 10298, 10299, 10300, 10301 } },
  { key = "concentration", nameIDs = { 19746 } },
  { key = "frostResistance", nameIDs = { 19888, 19897, 19898 } },
  { key = "shadowResistance", nameIDs = { 19876, 19895, 19896 } },
  { key = "fireResistance", nameIDs = { 19891, 19899, 19900 } },
}
local auraByID = {}
for _, aura in ipairs(AURAS) do
  for _, id in ipairs(aura.nameIDs) do auraByID[id] = aura.key end
end
local M = { state = {} }  -- the module (the reminders' suggest() needs it already)

-- REMINDER (P.Reminders, 2026-11-27, the author): no blessing on you. Any blessing on you clears it, from anyone
-- (anyChoice; 2026-11-28: it wanted Wisdom while Might was up). Every Paladin prefers another, so its icon is the
-- last blessing of yours seen on you (the Greater one counts; saved per character), Blessing of Kings before any.
-- Forever's long blessings (the game client's tables, wago.tools wowf): Kings, Might, Wisdom and their Greater
-- versions, 60 minutes; Salvation, Light and Sanctuary don't exist on Forever. IDs: every rank of each.
local REMINDERS = {
  { key = "blessing", warn = 180, anyChoice = true, choices = {
    { key = "kings", nameIDs = { 20217 }, alsoNameIDs = { 25898 } },
    { key = "might", nameIDs = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, alsoNameIDs = { 25782, 25916 } },
    { key = "wisdom", nameIDs = { 19742, 19850, 19852, 19853, 19854, 25290 }, alsoNameIDs = { 25894, 25918 } },
  } },
  -- No aura of yours on (the author, 2026-11-28): in combat only; any of your auras clears it (anyChoice; another
  -- Paladin's on you doesn't, ownOnly); the icon is the first aura in AURAS' order you know that no other Paladin in
  -- your group runs (M:SuggestedAura), so Devotion when nobody runs one. Auras don't end, so no countdown.
  -- When it shows is a setting: in combat only (the default), or also out of combat except in rest areas.
  { key = "aura", warn = 0, ownOnly = true, anyChoice = true, choices = AURAS,
    combat = function() return P:Get("classes.PALADIN.reminders.aura.when") ~= "outside" end,
    suggest = function() return M:SuggestedAura() end },
}
local DEFAULT_DURATION = 30
local YELLOW = { 1, 0.82, 0 }

local timers = {}

---------------------------------------------------------------------------
-- What the character has
---------------------------------------------------------------------------

function M:SealNames()
  local names = {}
  for key, id in pairs(SEALS) do
    local name = P.SpellName(id)
    if name then names[name] = key end
  end
  return names
end

-- key -> { [spellID] = true } for every seal rank known from the spellbook, learned on this character, or written.
function M:SealIDs()
  local names = self:SealNames()
  local ids = {}
  for key, id in pairs(SEALS) do ids[key] = { [id] = true } end
  local learned = P.char.learned.seals or {}
  for key, set in pairs(learned) do
    ids[key] = ids[key] or {}
    for id in pairs(set) do ids[key][id] = true end
  end
  if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
      local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
      if type(line) == "table" then
        for index = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
          local ok, item = pcall(C_SpellBook.GetSpellBookItemInfo, index, bank)
          -- By the ID's own name, not the name the entry shows (see Spells.lua's Spellbook).
          local id = ok and type(item) == "table" and item.spellID
          local key = type(id) == "number" and names[P.SpellName(id) or item.name]
          if key then ids[key][id] = true end
        end
      end
    end
  end
  return ids
end

-- No seal up: one generic icon for every spec, black and white (the one Pally Seal Cooldowns shows for a missing
-- seal, Spell_Holy_SealOfMight desaturated, which is also Procable's minimap icon).
local NO_SEAL_ICON = "Interface\\Icons\\Spell_Holy_SealOfMight"

---------------------------------------------------------------------------
-- Seal state (from your casts in combat, read directly out of combat)
---------------------------------------------------------------------------

local function CancelTimers()
  for key, timer in pairs(timers) do
    timer:Cancel()
    timers[key] = nil
  end
end

function M:SealMissing()
  local expires = self.state.expires
  return expires == nil or GetTime() >= expires
end

-- The "missing" sound (the icon is the game's, see the top of this file).
function M:MissingAlert()
  if P.InCombat() and self:SealMissing() and P:Get("classes.PALADIN.seal.sound") then
    P:PlaySound(P:Get("classes.PALADIN.seal.missingSound"), "missing")
  end
end

-- Schedules the refresh sound and the "missing" switch for the current seal.
function M:Schedule()
  CancelTimers()
  local expires = self.state.expires
  if not expires or not P.InCombat() then return end
  local now = GetTime()
  local warnAt = expires - P:Get("classes.PALADIN.seal.threshold")
  if warnAt > now then
    timers.warn = C_Timer.NewTimer(warnAt - now, function()
      timers.warn = nil
      if P.InCombat() and P:Get("classes.PALADIN.seal.sound") and not M:SealMissing() then
        P:PlaySound(P:Get("classes.PALADIN.seal.refreshSound"), "refresh")
      end
    end)
  end
  if expires > now then
    timers.expire = C_Timer.NewTimer(expires - now, function()
      timers.expire = nil
      M:MissingAlert()
    end)
  end
end

-- Out of combat: read the seal that's up (and learn its rank's ID and duration).
function M:ReadSeal()
  if P.InCombat() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
  local names = self:SealNames()
  self.state.expires, self.state.key = nil, nil
  for i = 1, 40 do
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
    if not ok or aura == nil then break end
    local key = not P.IsSecret(aura.name) and names[aura.name]
    if key then
      P.char.learned.seals = P.char.learned.seals or {}
      P.char.learned.seals[key] = P.char.learned.seals[key] or {}
      local new = not P.char.learned.seals[key][aura.spellId]
      P.char.learned.seals[key][aura.spellId] = true
      if type(aura.duration) == "number" and aura.duration > 0 then
        P.char.learned.sealDurations = P.char.learned.sealDurations or {}
        P.char.learned.sealDurations[key] = aura.duration
      end
      self.state.key = key
      self.state.expires = (type(aura.expirationTime) == "number" and aura.expirationTime > 0) and aura.expirationTime
        or nil
      if new then P:BuildClass() end  -- a rank not in the display's list yet
      break
    end
  end
end

function M:OnCast(spellID)
  if P.IsSecret(spellID) or spellID == COMMAND_DAMAGE then return end
  if auraByID[spellID] then
    lastAuraCast = auraByID[spellID]
    self:QueueGroupScan()
  end
  local name = P.SpellName(spellID)
  if not name then return end
  local key = self:SealNames()[name]
  if key then
    local durations = P.char.learned.sealDurations or {}
    self.state.key = key
    self.state.expires = GetTime() + (durations[key] or DEFAULT_DURATION)
    self:Schedule()
    -- A seal cast in the wait after a fight starts the wait again.
    if not P.InCombat() and self:Lingering() then self:Linger() end
  end
end

---------------------------------------------------------------------------
-- Building the widgets (out of combat)
---------------------------------------------------------------------------

-- "In combat, then a delay": after a fight the seal's place stays until `delay` seconds pass without a new fight or
-- a seal cast (each starts the wait again). lingerUntil: when it goes; the timer updates the row then.
local lingerUntil, lingerTimer

function M:Linger()
  if lingerTimer then lingerTimer:Cancel() end
  local delay = P:Get("classes.PALADIN.seal.delay")
  lingerUntil = GetTime() + delay
  lingerTimer = C_Timer.NewTimer(delay + 0.05, function()
    lingerTimer = nil
    P.Reminders.Update()
  end)
  P.Reminders.Update()
end

function M:Lingering()
  return lingerUntil ~= nil and GetTime() < lingerUntil
end

-- Whether the seal's place shows (its square in the Situational row, the countdown and the no-seal icon in it):
-- always in a fight; out of combat with "outside rest areas" (not in a city, an inn or at a campfire), or with
-- "in combat, then a delay" while the wait after the fight runs.
function M:SealShown(fighting)
  if not self.sealContainer then return false end
  if fighting then return true end
  local when = P:Get("classes.PALADIN.seal.when")
  if when == "delay" then return self:Lingering() end
  return when == "outside" and not P.Reminders.Resting()
end

function M:Build()
  P.Target.Build(self, "PALADIN", JUDGEMENTS, JUDGEMENT_LAYOUT)
  P.Reminders.Build()
  -- Its own step: whatever goes wrong there never stops the seal and Divine Shield (test.11-14 it did).
  P:Call("aura overlap warning", function() self:BuildOverlap() end)
  local area = P.areas.situational
  local size = P:Get("iconSize")
  -- The holder shows by its opacity, when M:SealShown says (set by P.Reminders.Update through M:RowItems): the
  -- countdown and the missing icon are inside it. It's the Situational row's first item (the place nearest you;
  -- P.Reminders places it).
  if not self.holder then self.holder = CreateFrame("Frame", nil, area) end
  self.holder:SetSize(size, size)

  local ids = self:SealIDs()
  for key, set in pairs(ids) do P:Track("seal", key, set) end
  P:Track("situational", "divineShield", P.IdSet(DIVINE_SHIELD))

  -- Blizzard's displays are only rebuilt when something they depend on changed (SPELLS_CHANGED fires often,
  -- and every rebuild creates new displays).
  local parts = { tostring(P:Get("classes.PALADIN.seal.enabled")), tostring(P:Get("classes.PALADIN.seal.threshold")),
    tostring(P:Get("classes.PALADIN.seal.activeAlpha")), tostring(P:Get("classes.PALADIN.seal.activeScale")),
    tostring(P:Get("classes.PALADIN.divineShield.enabled")), tostring(size), tostring(P:Get("rowSpacing")),
    tostring(P:Get("swipe")) }
  for _, key in ipairs(SEAL_ORDER) do
    local list = {}
    for id in pairs(ids[key] or {}) do list[#list + 1] = id end
    table.sort(list)
    parts[#parts + 1] = key .. "=" .. table.concat(list, ",")
  end
  local signature = table.concat(parts, ";")
  if signature == self.signature then
    self:ApplyMissingAlpha()
    self:RowItems()
    self:ReadSeal()
    return
  end
  self.signature = signature

  -- One container on you; one countdown slot per seal, each with its own icon. And the missing icon: the spec's
  -- seal, hidden by the game while any of your seals is up.
  P.Auras.Clear(self.sealContainer)
  P.Auras.Clear(self.missingContainer)
  if self.missingClip then self.missingClip:Hide() end
  self.sealContainer, self.missingContainer, self.missingClip, self.missingIcon = nil, nil, nil, nil
  if P:Get("classes.PALADIN.seal.enabled") then
    self.sealContainer = P.Auras.NewContainer("player", self.holder)
    local window = P:Get("classes.PALADIN.seal.threshold")
    local any = {}
    for _, key in ipairs(SEAL_ORDER) do
      local set = ids[key]
      local first = set and next(set)
      if first then
        for id in pairs(set) do any[id] = true end
        if self.sealContainer then
          P.Auras.AddCountdownSlot(self.sealContainer, "procable_seal_" .. key, "HELPFUL|PLAYER", set, self.holder,
            size, window, P.SpellIcon(first) or 134400, YELLOW[1], YELLOW[2], YELLOW[3],
            { iconAlpha = P:Get("classes.PALADIN.seal.activeAlpha"),
              iconScale = P:Get("classes.PALADIN.seal.activeScale") })
        end
      end
    end
    self.sealAny = any
    if next(any) then
      self.missingContainer, self.missingClip = P.Auras.AddMissingIcon("player", self.holder, "procable_seal_missing",
        "HELPFUL|PLAYER", any, size, 1, function(clip)
          self.missingIcon = clip:CreateTexture(nil, "ARTWORK")
          self.missingIcon:SetAllPoints(self.holder)
          self.missingIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
          self.missingIcon:SetTexture(NO_SEAL_ICON)
          self.missingIcon:SetDesaturated(true)
        end)
    end
  end

  -- Divine Shield and Divine Protection: the Situational row's second item (after the seal) while up, taking no
  -- place otherwise (the author's choice, 2026-11-27: the Alerts area is gone; 2026-11-28: next after the seal in
  -- priority, and the row closes up).
  P.Auras.Clear(self.shieldContainer)
  self.shieldContainer = nil
  if P:Get("classes.PALADIN.divineShield.enabled") then
    if not self.shieldHolder then
      self.shieldHolder = CreateFrame("Frame", nil, area, "DisableUntrustedLayoutScriptsTemplate")
    end
    self.shieldHolder:SetSize(1, 1)
    self.shieldContainer = P.Auras.AddRowIcon("player", self.shieldHolder, "procable_divine_shield",
      "HELPFUL|PLAYER", P.IdSet(DIVINE_SHIELD), size, P:Get("rowSpacing"))
  end

  self:ApplyMissingAlpha()
  self:RowItems()
  self:ReadSeal()
end

-- The no-seal icon's own opacity (a setting; the icon is Procable's texture, so it may change at any time).
function M:ApplyMissingAlpha()
  if self.missingIcon then self.missingIcon:SetAlpha(P:Get("classes.PALADIN.seal.missingAlpha")) end
end

-- The Situational row's first items (P.Reminders: the row): the seal, its place always in combat and none out of
-- combat (nothing of it shows then); then Divine Shield / Divine Protection, a place only while up.
function M:RowItems()
  local spacing = P:Get("rowSpacing")
  local items = {}
  if self.holder then
    items[#items + 1] = { anchor = self.holder, edge = { self.holder, "TOPLEFT", -spacing, 0 },
      active = function(fighting) return M:SealShown(fighting) end,
      onActive = function(on) M.holder:SetAlpha(on and 1 or 0) end }
  end
  if self.shieldContainer then
    items[#items + 1] = { anchor = self.shieldHolder, edge = { self.shieldContainer, "TOPLEFT", 1, 0 },
      active = function() return true end }
  end
  P.Reminders.SetOwnItems(items)
end

---------------------------------------------------------------------------
-- Auras in a group (2026-11-28, the author): don't run the same aura as another Paladin
---------------------------------------------------------------------------
-- Only your own overlap counts: two other Paladins on the same aura is theirs to sort out. Read out of combat only
-- (in combat Forever hides every aura's data, its source too); the last answer stays through the fight. Who runs what:
-- the source of each aura buff on you and your group (an aura is on everyone in range). Your own: the aura with you
-- as its source, else the last aura you cast this session. Not known yet: how Forever shows two Paladins' same aura
-- (in original Vanilla only one shows on each person, the stronger), so the debug data records what was seen.

local group = { own = nil, ownFrom = nil, others = {}, paladins = 0, overlap = false }
local lastAuraCast
local scanPending = false

local function Plain(value)
  if value == nil or P.IsSecret(value) then return nil end
  return value
end

local function GroupUnits()
  local units = {}
  if IsInRaid and IsInRaid() then
    for i = 1, 40 do units[#units + 1] = "raid" .. i end
  elseif IsInGroup and IsInGroup() then
    for i = 1, 4 do units[#units + 1] = "party" .. i end
  end
  return units
end

local function IsMe(unit)
  local ok, me = pcall(UnitIsUnit, unit, "player")
  return ok and me == true
end

function M:ScanGroupAuras()
  if P.InCombat() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
  local units, others, own, paladins = GroupUnits(), {}, nil, 0
  local all = { "player" }
  for _, unit in ipairs(units) do
    local ok, exists = pcall(UnitExists, unit)
    if ok and exists == true and not IsMe(unit) then
      all[#all + 1] = unit
      local okC, _, classFile = pcall(UnitClass, unit)
      if okC and Plain(classFile) == "PALADIN" then paladins = paladins + 1 end
    end
  end
  for _, unit in ipairs(all) do
    for i = 1, 40 do
      local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
      if not ok or aura == nil then break end
      local key = auraByID[Plain(aura.spellId) or 0]
      local source = key and Plain(aura.sourceUnit)
      if source then
        if IsMe(source) then
          own = key
        else
          local okG, guid = pcall(UnitGUID, source)
          guid = okG and Plain(guid)
          if guid then
            others[key] = others[key] or {}
            others[key][guid] = true
          end
        end
      end
    end
  end
  local ownFrom = own and "buff" or nil
  if not own and lastAuraCast then own, ownFrom = lastAuraCast, "last cast" end
  local before = table.concat({ tostring(group.own), tostring(group.overlap), tostring(group.paladins) }, "|")
  group.own, group.ownFrom, group.others, group.paladins = own, ownFrom, others, paladins
  group.overlap = paladins > 0 and own ~= nil and others[own] ~= nil
  if before ~= table.concat({ tostring(group.own), tostring(group.overlap), tostring(group.paladins) }, "|") then
    local counts = {}
    for key, sources in pairs(others) do
      local n = 0
      for _ in pairs(sources) do n = n + 1 end
      counts[key] = n
    end
    -- No names or IDs: which aura is yours (and from where), how many other Paladins run each.
    P:Debug("paladinAuras", { otherPaladins = paladins, own = own, ownFrom = ownFrom, others = counts,
      overlap = group.overlap, suggestion = self:SuggestedAura() })
  end
end

-- The aura to suggest: the first in AURAS' order you know that no other Paladin in your group runs.
function M:SuggestedAura()
  local known = {}
  for _, key in ipairs(P.Reminders.KnownChoices("aura")) do known[key] = true end
  for _, aura in ipairs(AURAS) do
    if known[aura.key] and not (group.paladins > 0 and group.others[aura.key]) then return aura.key end
  end
  for _, aura in ipairs(AURAS) do
    if known[aura.key] then return aura.key end
  end
end

-- The warning: in a group, your aura is also another Paladin's. In the aura reminder's slot (that one is hidden
-- while your aura is up): the suggested aura's icon, pulsing, "switch" below. Our own frame: shows in and out of
-- combat (its opacity), out of combat not in rest areas when the reminders hide there.
-- It hangs on the aura reminder's square, one of the Situational row's frames that hang from the game's sized
-- displays, so it needs the same template as they do (2026-11-28, test.11-14: without it the game refused the
-- anchor, "Anchoring disallowed ... UntrustedLayoutScriptExecution", and the error stopped the Paladin's build
-- before the seal and Divine Shield were made). Its opacity is a plain frame above it (as each row item's `shown`),
-- so showing and hiding it never touches a frame hung from the game's displays.
function M:BuildOverlap()
  local area = P.areas.situational
  if not self.overlapShown then
    self.overlapShown = CreateFrame("Frame", nil, area)
    self.overlapShown:SetAllPoints(area)
    self.overlapShown:SetAlpha(0)
  end
  if not self.overlapFrame then
    local f = CreateFrame("Frame", nil, self.overlapShown, "DisableUntrustedLayoutScriptsTemplate")
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.text:SetPoint("TOP", f, "BOTTOM", 0, -2)
    f.text:SetText("switch")
    f.text:SetTextColor(1, 0.35, 0.3)
    pcall(P.Auras.Pulse, f.icon)
    self.overlapFrame = f
  end
  local slot = P.Reminders.SlotFrame("aura")
  self.overlapFrame:ClearAllPoints()
  if slot then self.overlapFrame:SetAllPoints(slot) end
  self:UpdateOverlap()
end

function M:UpdateOverlap()
  local f = self.overlapFrame
  if not f or not self.overlapShown then return end
  local show = P:Get("classes.PALADIN.auraOverlap.enabled") ~= false and group.overlap
    and P.Reminders.SlotFrame("aura") ~= nil and (IsInGroup and IsInGroup() or false)
  if show and not P.InCombat() and P:Get("reminders.hideResting") and P.Reminders.Resting() then show = false end
  if show then
    local wanted = self:SuggestedAura()
    for _, aura in ipairs(AURAS) do
      if aura.key == wanted then f.icon:SetTexture(P.SpellIcon(aura.nameIDs[1]) or 134400) end
    end
  end
  self.overlapShown:SetAlpha(show and 1 or 0)
end

-- Out of combat, a moment after things change (many aura events come at once in a group).
function M:QueueGroupScan()
  if scanPending or P.InCombat() then return end
  scanPending = true
  C_Timer.After(0.5, function()
    scanPending = false
    M:ScanGroupAuras()
    M:UpdateOverlap()
    P.Reminders.Build()  -- the suggested aura may have changed: its icon (rebuilt only if it did)
    P:Call("aura overlap warning", function() M:BuildOverlap() end)  -- on the aura reminder's square (new after a rebuild)
  end)
end

-- For the debug companion: the seal's parts, shaped like P.Reminders.DebugSlots' entries.
function M:DebugSlots()
  if not self.sealContainer then return {} end
  local warnKeys = {}
  for _, key in ipairs(SEAL_ORDER) do warnKeys[#warnKeys + 1] = "procable_seal_" .. key end
  return { { reminder = { key = "seal" }, frame = self.holder, ids = self.sealAny or {},
    warn = P:Get("classes.PALADIN.seal.threshold"), container = self.missingContainer, clip = self.missingClip,
    icon = self.missingIcon, warnKeys = warnKeys } }
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

function M:Init()
  P.Reminders.Register("PALADIN", REMINDERS, 2)  -- the seal and Divine Shield have the first two slots
  -- Auras in a group: rescan out of combat when auras or the group change (also after a fight).
  P:On("UNIT_AURA", function() M:QueueGroupScan() end)
  P:On("GROUP_ROSTER_UPDATE", function() M:QueueGroupScan() end)
  P:On("PLAYER_REGEN_ENABLED", function() M:QueueGroupScan() end)
  P:On("PLAYER_REGEN_DISABLED", function() M:UpdateOverlap() end)
  P:On("PLAYER_UPDATE_RESTING", function() M:UpdateOverlap() end)
  P:OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", function(_, _, _, spellID) M:OnCast(spellID) end)
  P:OnUnit("UNIT_AURA", "player", function()
    if not P.InCombat() then M:ReadSeal() end
  end)
  P:On("PLAYER_REGEN_DISABLED", function()
    M:Schedule()
    M:MissingAlert()
  end)
  P:On("PLAYER_REGEN_ENABLED", function()
    CancelTimers()
    M:ReadSeal()
    if P:Get("classes.PALADIN.seal.when") == "delay" then M:Linger() end
  end)
  -- New ranks or talents: rebuild (out of combat; P:BuildClass waits for the fight to end).
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
  P:On("TRAIT_CONFIG_UPDATED", function() P:BuildClass() end)
end

---------------------------------------------------------------------------
-- Options page
---------------------------------------------------------------------------

function M:OptionsPage(L)
  L:Heading("Seal")
  L:Text("With no seal up, a seal icon shows in black and white; with a seal up, your seal's icon (if its opacity "
    .. "is above 0), and in its last seconds a yellow countdown.", "GameFontDisableSmall")
  L:Choice("Track your seal", {
    { key = "combat", label = "In combat only" },
    { key = "delay", label = "In combat, then a delay" },
    { key = "outside", label = "Outside rest areas" },
    { key = "off", label = "Off" },
  }, function()
    if P:Get("classes.PALADIN.seal.enabled") == false then return "off" end
    return P:Get("classes.PALADIN.seal.when") or "combat"
  end, function(key)
    P:Set("classes.PALADIN.seal.enabled", key ~= "off")
    if key ~= "off" then P:Set("classes.PALADIN.seal.when", key) end
    P:BuildClass()
  end)
  L:Text("Outside rest areas: also out of combat, but not in cities, inns or at a campfire; always in combat.",
    "GameFontDisableSmall")
  L:Slider("Delay after combat (seconds)", 5, 300, 5, function() return P:Get("classes.PALADIN.seal.delay") end,
    function(v) P:Set("classes.PALADIN.seal.delay", v) end)
  L:Text("In combat, then a delay: the seal stays this long after a fight; casting a seal or a new fight in that "
    .. "time starts it again.", "GameFontDisableSmall")
  L:Slider("Active seal opacity", 0, 1, 0.05, function() return P:Get("classes.PALADIN.seal.activeAlpha") end,
    function(v) P:Set("classes.PALADIN.seal.activeAlpha", v); P:BuildClass() end)
  L:Text("Your seal's own icon while it's up (0 = not shown). Its last seconds' countdown is always at full opacity.",
    "GameFontDisableSmall")
  L:Slider("Active seal size", 0.25, 1, 0.05, function() return P:Get("classes.PALADIN.seal.activeScale") end,
    function(v) P:Set("classes.PALADIN.seal.activeScale", v); P:BuildClass() end)
  L:Text("The same icon's size, centred in its place (1 = the full place). Its last seconds' countdown is always "
    .. "full size.", "GameFontDisableSmall")
  L:Slider("Missing seal opacity", 0.1, 1, 0.05, function() return P:Get("classes.PALADIN.seal.missingAlpha") end,
    function(v)
      P:Set("classes.PALADIN.seal.missingAlpha", v)
      M:ApplyMissingAlpha()
    end)
  L:Slider("Countdown from (seconds)", 1, 10, 1, function() return P:Get("classes.PALADIN.seal.threshold") end,
    function(v) P:Set("classes.PALADIN.seal.threshold", v); P:BuildClass() end)
  L:Check("Sounds", "A sound when the seal is about to run out, and one when it's missing in combat.",
    function() return P:Get("classes.PALADIN.seal.sound") end,
    function(on) P:Set("classes.PALADIN.seal.sound", on) end)
  L:SoundChoice("About to run out", "refresh", function() return P:Get("classes.PALADIN.seal.refreshSound") end,
    function(key) P:Set("classes.PALADIN.seal.refreshSound", key) end)
  L:SoundChoice("Missing in combat", "missing", function() return P:Get("classes.PALADIN.seal.missingSound") end,
    function(key) P:Set("classes.PALADIN.seal.missingSound", key) end)
  L:Heading("Target")
  L:Text("What your judged seal leaves on the target: a row in this order that closes up. Yours only, unless "
    .. "\"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "PALADIN", JUDGEMENTS, JUDGEMENT_ORDER)
  L:Heading("Situational")
  -- One label for both (the author, 2026-11-28: like "Demon Armor missing", which counts Demon Skin too).
  L:Check(P.SpellName(642) or "Divine Shield", "Shown in the situational area, next to the seal, while it's up "
    .. "(" .. (P.SpellName(498) or "Divine Protection") .. " too).",
    function() return P:Get("classes.PALADIN.divineShield.enabled") end,
    function(on) P:Set("classes.PALADIN.divineShield.enabled", on); P:BuildClass() end)
  L:Heading("Reminders")
  P.Reminders.Options(L, "PALADIN", REMINDERS, { blessing = "Blessing missing (any counts; shows the last of yours on you, "
    .. (P.SpellName(20217) or "Blessing of Kings") .. " to start)",
    aura = "No aura (suggests the first free one: Devotion, Retribution, Concentration, Frost, Shadow, Fire)" })
  L:Choice("No aura shows", {
    { key = "combat", label = "In combat only" },
    { key = "outside", label = "Outside rest areas" },
  }, function() return P:Get("classes.PALADIN.reminders.aura.when") or "combat" end,
    function(key) P:Set("classes.PALADIN.reminders.aura.when", key); P.Reminders.Update() end)
  L:Text("Outside rest areas: also out of combat, but not in cities, inns or at a campfire; always in combat.",
    "GameFontDisableSmall")
  L:Check("Same aura as another Paladin in your group", "Your aura is also another Paladin's in your group: its "
    .. "icon shows the first aura in the order above that no other Paladin runs, pulsing, with \"switch\". Seen out "
    .. "of combat (Forever hides who cast an aura in combat); the last answer stays through a fight.",
    function() return P:Get("classes.PALADIN.auraOverlap.enabled") ~= false end,
    function(on) P:Set("classes.PALADIN.auraOverlap.enabled", on); M:UpdateOverlap() end)
end

M.title = "Paladin"
P:RegisterClass("PALADIN", M)
if P.classFile == "PALADIN" then M:Init() end

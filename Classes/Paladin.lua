-- Procable: Paladin.
--
-- SEAL (the author's setup, 2026-11-26, plan/BRIEF.md "Seal widget"):
--   * out of combat nothing shows;
--   * entering combat with no seal up: the spec's seal icon at full brightness (Retribution: Seal of Command if
--     known, else Seal of Righteousness; Protection: Seal of Fury; Holy: a setting, Wisdom by default);
--   * any seal up: the icon vanishes;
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
-- DIVINE SHIELD: Divine Shield and Divine Protection (every rank; IDs from the author's TellMeWhen Paladin profile)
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
local DIVINE_SHIELD = { 642, 659, 1020, 13874 }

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
-- REMINDER (P.Reminders, 2026-11-27, the author): your blessing missing on you. Every Paladin prefers another, so
-- it suggests the last one you cast this session (the Greater one counts), Blessing of Kings before any. Forever's
-- long blessings (the game client's tables, wago.tools wowf): Kings, Might, Wisdom and their Greater versions, 60
-- minutes; Salvation, Light and Sanctuary don't exist on Forever. IDs: every rank of each.
local REMINDERS = {
  { key = "blessing", warn = 180, choices = {
    { key = "kings", nameIDs = { 20217 }, alsoNameIDs = { 25898 } },
    { key = "might", nameIDs = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, alsoNameIDs = { 25782, 25916 } },
    { key = "wisdom", nameIDs = { 19742, 19850, 19852, 19853, 19854, 25290 }, alsoNameIDs = { 25894, 25918 } },
  } },
}
local DEFAULT_DURATION = 30
local YELLOW = { 1, 0.82, 0 }
local TREES = { "holy", "protection", "retribution" }  -- talent trees by position (PsiLab, 2026-11-23)

local M = { state = {} }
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

local function Known(spellID)
  if not (C_SpellBook and C_SpellBook.IsSpellKnownOrInSpellBook) then return true end
  local ok, known = pcall(C_SpellBook.IsSpellKnownOrInSpellBook, spellID)
  return not ok or known == true
end

function M:KnowsSeal(key, ids)
  for id in pairs(ids[key] or {}) do
    if Known(id) then return true end
  end
  return false
end

-- The talent tree with the most points ("holy", "protection", "retribution"), or nil.
function M:Spec()
  return TREES[P.Spells.SpecIndex()]
end

-- The seal whose icon shows when none is up (the author's rules).
function M:DefaultSeal(ids)
  local spec = self:Spec()
  local wanted
  if spec == "retribution" then wanted = { "command", "righteousness" }
  elseif spec == "protection" then wanted = { "fury", "righteousness" }
  elseif spec == "holy" then wanted = { P:Get("classes.PALADIN.seal.holySeal"), "righteousness" }
  else wanted = { "righteousness" } end
  for _, key in ipairs(wanted) do
    if self:KnowsSeal(key, ids) then return key end
  end
  return "righteousness"
end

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
  local name = P.SpellName(spellID)
  if not name then return end
  local key = self:SealNames()[name]
  if key then
    local durations = P.char.learned.sealDurations or {}
    self.state.key = key
    self.state.expires = GetTime() + (durations[key] or DEFAULT_DURATION)
    self:Schedule()
  end
end

---------------------------------------------------------------------------
-- Building the widgets (out of combat)
---------------------------------------------------------------------------

function M:Build()
  P.Target.Build(self, "PALADIN", JUDGEMENTS, JUDGEMENT_LAYOUT)
  P.Reminders.Build()
  local area = P.areas.situational
  local size = P:Get("iconSize")
  -- The holder shows only in combat (its opacity): the countdown and the missing icon are inside it.
  if not self.holder then self.holder = CreateFrame("Frame", nil, area) end
  self.holder:SetSize(size, size)
  self.holder:ClearAllPoints()
  self.holder:SetPoint("LEFT", area, "LEFT", 0, 0)
  self.holder:SetAlpha(P.InCombat() and 1 or 0)

  local ids = self:SealIDs()
  for key, set in pairs(ids) do P:Track("seal", key, set) end
  P:Track("situational", "divineShield", P.IdSet(DIVINE_SHIELD))
  local default = self:DefaultSeal(ids)
  local defaultID = next(ids[default] or {}) or SEALS[default]
  self.defaultIcon = P.SpellIcon(defaultID) or 134400
  if self.missingIcon then self.missingIcon:SetTexture(self.defaultIcon) end

  -- Blizzard's displays are only rebuilt when something they depend on changed (SPELLS_CHANGED fires often,
  -- and every rebuild creates new displays).
  local parts = { tostring(P:Get("classes.PALADIN.seal.enabled")), tostring(P:Get("classes.PALADIN.seal.threshold")),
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
            size, window, P.SpellIcon(first) or 134400, YELLOW[1], YELLOW[2], YELLOW[3])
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
          self.missingIcon:SetTexture(self.defaultIcon)
        end)
    end
  end

  -- Divine Shield and Divine Protection: in the situational area's second slot (after the seal) while up (the
  -- author's choice, 2026-11-27: the Alerts area is gone).
  P.Auras.Clear(self.shieldContainer)
  self.shieldContainer = nil
  if P:Get("classes.PALADIN.divineShield.enabled") then
    if not self.shieldHolder then self.shieldHolder = CreateFrame("Frame", nil, area) end
    self.shieldHolder:SetSize(size, size)
    self.shieldHolder:ClearAllPoints()
    self.shieldHolder:SetPoint("LEFT", area, "LEFT", size + P:Get("rowSpacing"), 0)
    self.shieldContainer = P.Auras.NewContainer("player", self.shieldHolder)
    if self.shieldContainer then
      P.Auras.AddIconSlot(self.shieldContainer, "procable_divine_shield", "HELPFUL|PLAYER", P.IdSet(DIVINE_SHIELD),
        self.shieldHolder, size)
    end
  end

  self:ReadSeal()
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
  P:OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", function(_, _, _, spellID) M:OnCast(spellID) end)
  P:OnUnit("UNIT_AURA", "player", function()
    if not P.InCombat() then M:ReadSeal() end
  end)
  P:On("PLAYER_REGEN_DISABLED", function()
    if M.holder then M.holder:SetAlpha(1) end
    M:Schedule()
    M:MissingAlert()
  end)
  P:On("PLAYER_REGEN_ENABLED", function()
    CancelTimers()
    if M.holder then M.holder:SetAlpha(0) end
    M:ReadSeal()
  end)
  -- New ranks or talents: rebuild (out of combat; P:BuildClass waits for the fight to end).
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
  P:On("TRAIT_CONFIG_UPDATED", function() P:BuildClass() end)
end

---------------------------------------------------------------------------
-- Options page
---------------------------------------------------------------------------

local HOLY_SEALS = { "wisdom", "righteousness", "light", "justice", "crusader" }

function M:OptionsPage(L)
  L:Heading("Seal")
  L:Text("Out of combat nothing shows. In combat with no seal up, your spec's seal shows at full brightness; with a "
    .. "seal up it vanishes, and comes back with a yellow countdown in its last seconds.", "GameFontDisableSmall")
  L:Check("Track your seal", nil, function() return P:Get("classes.PALADIN.seal.enabled") end,
    function(on) P:Set("classes.PALADIN.seal.enabled", on); P:BuildClass() end)
  L:Slider("Countdown from (seconds)", 1, 10, 1, function() return P:Get("classes.PALADIN.seal.threshold") end,
    function(v) P:Set("classes.PALADIN.seal.threshold", v); P:BuildClass() end)
  L:Check("Sounds", "A sound when the seal is about to run out, and one when it's missing in combat.",
    function() return P:Get("classes.PALADIN.seal.sound") end,
    function(on) P:Set("classes.PALADIN.seal.sound", on) end)
  L:SoundChoice("About to run out", "refresh", function() return P:Get("classes.PALADIN.seal.refreshSound") end,
    function(key) P:Set("classes.PALADIN.seal.refreshSound", key) end)
  L:SoundChoice("Missing in combat", "missing", function() return P:Get("classes.PALADIN.seal.missingSound") end,
    function(key) P:Set("classes.PALADIN.seal.missingSound", key) end)
  local holyChoices = {}
  for _, key in ipairs(HOLY_SEALS) do holyChoices[#holyChoices + 1] = { key = key, label = P.SpellName(SEALS[key]) or key } end
  L:Choice("Holy's seal", holyChoices, function() return P:Get("classes.PALADIN.seal.holySeal") end,
    function(key) P:Set("classes.PALADIN.seal.holySeal", key); P:BuildClass() end)
  L:Heading("Target")
  L:Text("What your judged seal leaves on the target: a row in this order that closes up. Yours only, unless "
    .. "\"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "PALADIN", JUDGEMENTS, JUDGEMENT_ORDER)
  L:Heading("Situational")
  L:Check("Divine Shield and Divine Protection", "Shown in the situational area, next to the seal, while they're up.",
    function() return P:Get("classes.PALADIN.divineShield.enabled") end,
    function(on) P:Set("classes.PALADIN.divineShield.enabled", on); P:BuildClass() end)
  L:Heading("Reminders")
  P.Reminders.Options(L, "PALADIN", REMINDERS, { blessing = "Blessing missing (the last one you cast; "
    .. (P.SpellName(20217) or "Blessing of Kings") .. " to start)" })
  P.Shield.Options(L, "PALADIN")
end

M.title = "Paladin"
P:RegisterClass("PALADIN", M)
if P.classFile == "PALADIN" then M:Init() end

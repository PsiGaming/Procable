-- Procable: missing-buff reminders, shared by every class (decided 2026-11-26): an important buff that isn't on
-- you shows as its icon alone (no border or background, decided 2026-11-27) in the situational area (Priest: Power Word: Fortitude; Warlock: Demon Armor
-- or Demon Skin; Druid: Mark of the Wild, and Thorns while in Bear Form).
--
-- How, also in combat (where the game hides your buffs from addons): every reminder has its own slot after the
-- situational area's first slot (the class's own widget), holding a Blizzard "missing icon" (P.Auras.AddMissingIcon):
-- the game itself hides the icon while the buff is up, from any caster, the group version counting (Prayer of
-- Fortitude, Gift of the Wild). Nothing reads the buff.
-- Blizzard matches buffs only by spell ID, so a reminder counts the IDs Procable knows for its names: your
-- spellbook, the written ranks, and every rank seen on you out of combat from any caster (P.Spells learns them;
-- a new one rebuilds after the fight). A rank never seen and not written (another Druid's higher Thorns) shows the
-- reminder although the buff is up, until Procable has seen it once out of combat.
-- Rebuff warning (decided 2026-11-26): before the buff runs out, from a set time before its end (per reminder,
-- seconds, 0 = off), the same slot shows its icon with a yellow countdown (Blizzard countdown slot, like the seal's:
-- the game decides when, from the real buff, also in combat).
-- Whether a slot shows at all is our own frame's opacity, which may change in combat: the reminder is on, you
-- know the spell (checked when building), its condition holds (Thorns only in Bear Form), and you're not in a rest
-- area (city, inn) when "Hide in rest areas" is on (the default). Blizzard's displays are built out of combat only.
--
-- A class gives a list: { key, nameIDs = {...}, alsoNameIDs = {...} (other buffs that count),
-- condition = function() return true/false, or nil when it can't tell (then the last answer stays) end (optional),
-- warn = seconds (the rebuff warning's default), settingKey (share another reminder's settings) }, or instead of
-- nameIDs / alsoNameIDs: choices = { { key, nameIDs, alsoNameIDs }, ... } (one of several buffs: see Chosen), and
-- anyChoice = true when any choice being up counts (see R.Build); combat = true: only in combat (short buffs;
-- rest areas don't matter), afterCombat = seconds it stays after the fight (2026-11-28, the author); short = true
-- for a buff of 4 minutes or less (Ice Barrier): its rebuff countdown never pulses; ownOnly = true: only your own
-- cast counts (a Paladin's aura).
-- Settings: classes.<CLASS>.reminders.<key>.enabled and .warn.

local _, P = ...

local R = {}
P.Reminders = R

local list, classFile
local firstSlot = 0  -- slots before the reminders (1 when the class has its own widget there, e.g. the Druid)
local slots = {}      -- the built slots, in order: { reminder = ..., frame = ... }
local frames = {}     -- slot frames, reused between builds
local built = {}      -- containers and clips of the current build (hidden on the next)
local lastCondition = {}  -- reminder key -> the condition's last known answer
local signature
local MARGIN = 1  -- room in the clip around the icon (as for the seal's missing icon)
-- The rebuff countdown's last seconds pulse: the Shared page's setting (reminderPulse: on, 25 s by default).
local function PulseSeconds()
  if not P:Get("reminderPulse.enabled") then return 0 end
  return P:Get("reminderPulse.seconds") or 25
end
local YELLOW = { 1, 0.82, 0 }

-- A reminder can share another's settings (settingKey), e.g. Demon Skin uses Demon Armor's.
local function Setting(class, reminder, field)
  return P:Get("classes." .. class .. ".reminders." .. (reminder.settingKey or reminder.key) .. "." .. field)
end

local function Enabled(reminder)
  local value = Setting(classFile, reminder, "enabled")
  return value == nil or value == true
end

-- Seconds before the buff ends that the rebuff warning starts (0: off).
local function Warn(class, reminder)
  local value = Setting(class, reminder, "warn")
  if value == nil then value = reminder.warn or 0 end
  return value
end

-- The buff's name and every ID that counts for it, from any caster: its own ranks and its group versions'.
local function Resolve(buff)
  local name = P.Spells.Name(buff.nameIDs, true)
  local ids = P.Spells.IDs(name, buff.nameIDs)
  for _, id in ipairs(buff.alsoNameIDs or {}) do
    local also = P.Spells.Name({ id }, true)
    for alsoID in pairs(P.Spells.IDs(also, buff.alsoNameIDs)) do ids[alsoID] = true end
  end
  return name, ids
end

-- Choices (2026-11-27, the author): a reminder for one of several buffs (a Paladin's blessings, a Mage's armors),
-- where the player's preference isn't known. Each choice you know gets its own display in the reminder's slot, and
-- only the chosen one shows (our frame's opacity, so a new choice applies at once, also in combat): the last one of
-- yours seen on you (out of combat, saved per character: a blessing cast on someone else doesn't count, and a
-- /reload keeps it; 2026-11-28, after a Wisdom cast on a Mage made the reminder want Wisdom over the Might on you),
-- or before any, the first in the list you know (Blessing of Kings).
local function Learned()
  if not P.char then return {} end
  P.char.learned.choices = P.char.learned.choices or {}
  return P.char.learned.choices
end

local function Chosen(reminder)
  -- A module may decide instead (suggest(): a choice key, or nil for the default): the Paladin's aura in a group.
  if reminder.suggest then
    local wanted = reminder.suggest()
    for _, slot in ipairs(slots) do
      if slot.reminder == reminder and slot.choice == wanted then return wanted end
    end
    for _, slot in ipairs(slots) do
      if slot.reminder == reminder then return slot.choice end
    end
  end
  local last = Learned()[reminder.key]
  for _, slot in ipairs(slots) do
    if slot.reminder == reminder and slot.choice == last then return last end
  end
  for _, slot in ipairs(slots) do
    if slot.reminder == reminder then return slot.choice end
  end
end

local function DrawIcon(clip, holder, spellID)
  local icon = clip:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(holder)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon:SetTexture(P.SpellIcon(spellID) or 134400)
  return icon
end

-- Out of combat (from the class module's Build): one slot per reminder that's on and known. Blizzard's displays
-- are only rebuilt when something they depend on changed.
function R.Build()
  if not list or P.InCombat() then return end
  local size, spacing = P:Get("iconSize"), P:Get("rowSpacing")
  local due, parts = {}, { tostring(size), tostring(spacing), tostring(PulseSeconds()) }
  local index = 0  -- the reminder's place in the row (a reminder's choices share one)
  for _, reminder in ipairs(list) do
    if Enabled(reminder) then
      local entries = {}
      for _, buff in ipairs(reminder.choices or { reminder }) do
        local name, ids = Resolve(buff)
        if name and P.Spells.Knows(name) and next(ids) then
          -- choiceIDs: this choice's own IDs (ids may become every choice's, below), to learn the choice from.
          entries[#entries + 1] = { reminder = reminder, buff = buff, choice = reminder.choices and buff.key or nil,
            ids = ids, choiceIDs = ids }
        end
      end
      -- anyChoice: the reminder is about any of the choices being up (a Hunter's combat aspects), not just the
      -- chosen one, so each display hides while any of them is up; the chosen one only decides the icon.
      if reminder.anyChoice and #entries > 1 then
        local all = {}
        for _, entry in ipairs(entries) do
          for id in pairs(entry.ids) do all[id] = true end
        end
        for _, entry in ipairs(entries) do entry.ids = all end
      end
      if #entries > 0 then
        index = index + 1
        local warn = Warn(classFile, reminder)
        for _, entry in ipairs(entries) do
          entry.warn, entry.index = warn, index
          due[#due + 1] = entry
          local key = reminder.key .. (entry.choice and (":" .. entry.choice) or "")
          P:Track("reminders", key, entry.ids)
          parts[#parts + 1] = key .. "=" .. P.Spells.Signature(entry.ids) .. "/" .. warn
        end
      end
    end
  end
  -- The Situational area is as wide as the slots in use: the class's own ones, then one per reminder (Layout.lua).
  P:SetSituationalSlots(firstSlot + index)
  local new = table.concat(parts, ";")
  if new ~= signature then
    signature = new
    for _, part in ipairs(built) do
      if part.container then P.Auras.Clear(part.container) end
      if part.clip then part.clip:Hide() end
    end
    wipe(built)
    wipe(slots)
    local area = P.areas.situational
    for i, entry in ipairs(due) do
      local frame = frames[i] or CreateFrame("Frame", nil, area)
      frames[i] = frame
      frame:SetSize(size, size)
      frame:ClearAllPoints()
      -- Right to left from the slot nearest you (Layout.lua): the class's own slots first, then the reminders.
      frame:SetPoint("RIGHT", area, "RIGHT", -(firstSlot + entry.index - 1) * (size + spacing), 0)
      frame:Show()
      local icon
      local key = "procable_reminder_" .. entry.reminder.key .. (entry.choice and ("_" .. entry.choice) or "")
      local iconID = entry.buff.nameIDs[1]
      -- ownOnly: only your own cast of the buff counts (a Paladin's aura: another Paladin's on you doesn't).
      local filter = entry.reminder.ownOnly and "HELPFUL|PLAYER" or "HELPFUL"
      local container, clip = P.Auras.AddMissingIcon("player", frame, key,
        filter, entry.ids, size, MARGIN, function(c) icon = DrawIcon(c, frame, iconID) end)
      built[#built + 1] = { container = container, clip = clip }
      local warnKey, pulseKey = key .. "_warn", key .. "_pulse"
      if entry.warn > 0 then
        local warning = P.Auras.NewContainer("player", frame)
        if warning then
          -- The last seconds pulse (2026-11-28, the author: class buffs lasting over 4 minutes; `short` reminders
          -- such as Ice Barrier never do). Two of the game's countdowns on the same spot: the normal one down to the
          -- pulse's start, the pulsing one below; the game picks which shows from the real time left.
          local pulse = (not entry.reminder.short) and math.min(PulseSeconds(), entry.warn) or 0
          local texture = P.SpellIcon(iconID) or 134400
          if entry.warn > pulse then
            P.Auras.AddCountdownSlot(warning, warnKey, filter, entry.ids, frame, size, entry.warn, texture,
              YELLOW[1], YELLOW[2], YELLOW[3], { from = pulse })
          end
          if pulse > 0 then
            P.Auras.AddCountdownSlot(warning, pulseKey, filter, entry.ids, frame, size, pulse, texture,
              YELLOW[1], YELLOW[2], YELLOW[3], { pulse = true })
          end
          built[#built + 1] = { container = warning }
        end
      end
      -- Everything after `choiceIDs` is for the debug companion (where each part really is).
      slots[#slots + 1] = { reminder = entry.reminder, frame = frame, choice = entry.choice,
        choiceIDs = entry.choiceIDs, ids = entry.ids, warn = entry.warn, container = container, clip = clip,
        icon = icon, warnKeys = { warnKey, pulseKey },
        debugKey = entry.reminder.key .. (entry.choice and (":" .. entry.choice) or "") }
    end
    for i = #due + 1, #frames do frames[i]:Hide() end
  end
  R.Scan(true)
end

-- At a campfire (2026-11-28, the author: really at it, not just nearby): Forever's "Welcoming Campfire" buff
-- (1229739; 1289723 the crafting campfire's), "camp benefits after 60 sec spent sitting near the campfire", which
-- the campfire gives within 20 yards (its area effect, radius index 9 = 20 yd; the game client's tables via
-- wago.tools wowf). Not "Campfire Nearby" (1283391: 100 yards, "smoke ... from somewhere nearby"), nor the hour-long
-- "Camp Benefits" (1229741) that stays after you leave. Read out of combat only (your buffs are hidden in combat);
-- the last answer stays meanwhile.
local AT_CAMPFIRE = { [1229739] = true, [1289723] = true }
local campfire = false

local function IsYou(unit)
  if unit == nil or P.IsSecret(unit) then return false end
  local ok, you = pcall(UnitIsUnit, unit, "player")
  return ok and you == true
end

-- Out of combat: your buffs. Whether you're at a campfire, and each choice of yours on you becomes the suggested
-- one (see Chosen); true when a suggestion changed.
local function ScanYourBuffs()
  if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return false, false end
  local near, changed, learned = false, false, Learned()
  for i = 1, 40 do
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
    if not ok or aura == nil then break end
    local id = aura.spellId
    if not P.IsSecret(id) then
      if AT_CAMPFIRE[id] then near = true end
      for _, slot in ipairs(slots) do
        if slot.choice and slot.choiceIDs[id] and IsYou(aura.sourceUnit)
          and learned[slot.reminder.key] ~= slot.choice then
          learned[slot.reminder.key] = slot.choice
          changed = true
        end
      end
    end
  end
  return near, changed
end

-- A rest area: a city or inn (the game's resting), or a campfire.
local function Resting()
  if campfire then return true end
  if not IsResting then return false end
  local ok, resting = pcall(IsResting)
  return ok and not P.IsSecret(resting) and resting == true
end

-- Combat reminders: our own flag from the fight events (InCombatLockdown isn't true yet while
-- PLAYER_REGEN_DISABLED runs), and when the last fight ended.
local fighting, fightEnded = false, nil

local function InCombatWindow(reminder)
  if fighting then return true end
  return reminder.afterCombat ~= nil and fightEnded ~= nil and GetTime() - fightEnded < reminder.afterCombat
end

-- Which slots show (our own frames' opacity: fine in combat). The buff itself is left to the game.
function R.Update()
  if not list then return end
  local resting = P:Get("reminders.hideResting") and Resting()
  for _, slot in ipairs(slots) do
    local reminder = slot.reminder
    local show, hiddenBy = true, nil
    if reminder.combat then
      if not InCombatWindow(reminder) then show, hiddenBy = false, "not in combat" end
    elseif resting and not fighting then
      -- Combat beats rest areas and campfires (the author, 2026-11-28: a world boss pulled into Stormwind, a tiger
      -- dragged to your campfire): in a fight every reminder counts.
      show, hiddenBy = false, "rest area"
    end
    -- hiddenBy: why the slot is hidden, for the debug companion ("rest area", "not in combat", "condition", ...).
    slot.hiddenBy = hiddenBy
    if reminder.condition then
      local answer = reminder.condition()
      if answer ~= nil then lastCondition[reminder.key] = answer end
      if lastCondition[reminder.key] ~= true then
        show = false
        slot.hiddenBy = slot.hiddenBy or "condition"
      end
    end
    if slot.choice and Chosen(reminder) ~= slot.choice then
      show = false
      slot.hiddenBy = slot.hiddenBy or "not chosen"
    end
    slot.frame:SetAlpha(show and 1 or 0)
  end
end

-- The slot frame of a reminder (its first choice's), for a module's own widget in the same place; and the choices
-- you know (in the list's order).
function R.SlotFrame(key)
  for _, slot in ipairs(slots) do
    if slot.reminder.key == key then return slot.frame end
  end
end

function R.KnownChoices(key)
  local out = {}
  for _, slot in ipairs(slots) do
    if slot.reminder.key == key and slot.choice then out[#out + 1] = slot.choice end
  end
  return out
end

function R.Resting()
  return Resting()
end

-- For the debug companion: the built slots (see R.Build), and whether you're at a campfire.
function R.DebugSlots()
  return slots
end

function R.AtCampfire()
  return campfire
end

-- Called by a class module once, at login. `reserved`: how many slots at the start of the situational area the
-- class uses itself (default none: the reminders start in the first slot; decided 2026-11-27, no empty slot).
function R.Register(class, reminders, reserved)
  classFile, list = class, reminders
  firstSlot = reserved or 0
  P:On("PLAYER_ENTERING_WORLD", R.Update)
  P:On("PLAYER_UPDATE_RESTING", R.Update)
  P:On("UPDATE_SHAPESHIFT_FORM", R.Update)
  -- Conditions about the fight (a Hunter's aspect: only with an enemy to fight; combat reminders).
  P:On("PLAYER_TARGET_CHANGED", R.Update)
  P:On("PLAYER_REGEN_DISABLED", function()
    fighting = true
    R.Update()
  end)
  P:On("PLAYER_REGEN_ENABLED", function()
    fighting, fightEnded = false, GetTime()
    R.Update()
    -- Hide each combat reminder again when its time after the fight is up (unless a new fight started).
    local ended = fightEnded
    for _, reminder in ipairs(list or {}) do
      if reminder.combat and reminder.afterCombat then
        C_Timer.After(reminder.afterCombat + 0.05, function()
          if fightEnded == ended and not fighting then R.Update() end
        end)
      end
    end
  end)
  -- Campfires count as rest areas (2026-11-28, the author), and choices are learned from your buffs: both
  -- readable out of combat only.
  P:OnUnit("UNIT_AURA", "player", function() R.Scan(false) end)
end

-- Reads your buffs (out of combat) and updates the slots when something changed, or always with `force` (after
-- a build: the buffs were already on you).
function R.Scan(force)
  if P.InCombat() then
    if force then R.Update() end
    return
  end
  local near, changed = ScanYourBuffs()
  if near ~= campfire or changed or force then
    campfire = near
    R.Update()
  end
end

-- The class page's part: one hint for the section, then per reminder a checkbox and its rebuff warning time.
function R.Options(L, class, reminders, labels)
  L:Text("Rebuff warning: how many seconds before the buff ends its countdown starts (0 = off).",
    "GameFontDisableSmall")
  for _, reminder in ipairs(reminders) do
    local path = "classes." .. class .. ".reminders." .. reminder.key
    local label = (labels and labels[reminder.key])
      or P.SpellName((reminder.nameIDs or reminder.choices[1].nameIDs)[1]) or reminder.key
    L:Check(label, nil, function()
      local value = P:Get(path .. ".enabled")
      return value == nil or value == true
    end, function(on)
      P:Set(path .. ".enabled", on)
      P:BuildClass()
    end)
    L:Slider("Rebuff warning", 0, 600, 15, function() return Warn(class, reminder) end,
      function(v) P:Set(path .. ".warn", v); P:BuildClass() end)
  end
end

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
-- anyChoice = true when any choice being up counts (see R.Build).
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

-- The buff's name and every ID that counts for it, from any caster: its own ranks and its group versions'. Also
-- the names whose cast puts it up (for choices: the last one cast is the one suggested).
local function Resolve(buff)
  local name = P.Spells.Name(buff.nameIDs, true)
  local ids = P.Spells.IDs(name, buff.nameIDs)
  local castNames = { [name or ""] = true }
  for _, id in ipairs(buff.alsoNameIDs or {}) do
    local also = P.Spells.Name({ id }, true)
    if also then castNames[also] = true end
    for alsoID in pairs(P.Spells.IDs(also, buff.alsoNameIDs)) do ids[alsoID] = true end
  end
  return name, ids, castNames
end

-- Choices (2026-11-27, the author): a reminder for one of several buffs (a Paladin's blessings, a Mage's armors),
-- where the player's preference isn't known. Each choice you know gets its own display in the reminder's slot, and
-- only the chosen one shows (our frame's opacity, so a new choice applies at once, also in combat): the last one you
-- cast this session, or before any, the first in the list you know (Blessing of Kings).
local lastChoice = {}  -- reminder key -> choice key (this session only)

local function Chosen(reminder)
  local last = lastChoice[reminder.key]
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
  local due, parts = {}, { tostring(size), tostring(spacing) }
  local index = 0  -- the reminder's place in the row (a reminder's choices share one)
  for _, reminder in ipairs(list) do
    if Enabled(reminder) then
      local entries = {}
      for _, buff in ipairs(reminder.choices or { reminder }) do
        local name, ids, castNames = Resolve(buff)
        if name and P.Spells.Knows(name) and next(ids) then
          entries[#entries + 1] = { reminder = reminder, buff = buff, choice = reminder.choices and buff.key or nil,
            ids = ids, castNames = castNames }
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
      frame:SetPoint("LEFT", area, "LEFT", (firstSlot + entry.index - 1) * (size + spacing), 0)
      frame:Show()
      local icon
      local key = "procable_reminder_" .. entry.reminder.key .. (entry.choice and ("_" .. entry.choice) or "")
      local iconID = entry.buff.nameIDs[1]
      local container, clip = P.Auras.AddMissingIcon("player", frame, key,
        "HELPFUL", entry.ids, size, MARGIN, function(c) icon = DrawIcon(c, frame, iconID) end)
      built[#built + 1] = { container = container, clip = clip }
      local warnKey = key .. "_warn"
      if entry.warn > 0 then
        local warning = P.Auras.NewContainer("player", frame)
        if warning then
          P.Auras.AddCountdownSlot(warning, warnKey, "HELPFUL",
            entry.ids, frame, size, entry.warn, P.SpellIcon(iconID) or 134400,
            YELLOW[1], YELLOW[2], YELLOW[3])
          built[#built + 1] = { container = warning }
        end
      end
      -- Everything after `castNames` is for the debug companion (where each part really is).
      slots[#slots + 1] = { reminder = entry.reminder, frame = frame, choice = entry.choice,
        castNames = entry.castNames, ids = entry.ids, warn = entry.warn, container = container, clip = clip,
        icon = icon, warnKey = warnKey, debugKey = entry.reminder.key .. (entry.choice and (":" .. entry.choice) or "") }
    end
    for i = #due + 1, #frames do frames[i]:Hide() end
  end
  R.Update()
end

local function Resting()
  if not IsResting then return false end
  local ok, resting = pcall(IsResting)
  return ok and not P.IsSecret(resting) and resting == true
end

-- Which slots show (our own frames' opacity: fine in combat). The buff itself is left to the game.
function R.Update()
  if not list then return end
  local hidden = P:Get("reminders.hideResting") and Resting()
  for _, slot in ipairs(slots) do
    local reminder = slot.reminder
    local show = not hidden
    if reminder.condition then
      local answer = reminder.condition()
      if answer ~= nil then lastCondition[reminder.key] = answer end
      show = show and lastCondition[reminder.key] == true
    end
    if slot.choice then show = show and Chosen(reminder) == slot.choice end
    slot.frame:SetAlpha(show and 1 or 0)
  end
end

-- For the debug companion: the built slots (see R.Build).
function R.DebugSlots()
  return slots
end

-- Called by a class module once, at login. `reserved`: how many slots at the start of the situational area the
-- class uses itself (default none: the reminders start in the first slot; decided 2026-11-27, no empty slot).
function R.Register(class, reminders, reserved)
  classFile, list = class, reminders
  firstSlot = reserved or 0
  P:On("PLAYER_ENTERING_WORLD", R.Update)
  P:On("PLAYER_UPDATE_RESTING", R.Update)
  P:On("UPDATE_SHAPESHIFT_FORM", R.Update)
  -- Conditions about the fight (a Hunter's aspect: only with an enemy to fight).
  P:On("PLAYER_TARGET_CHANGED", R.Update)
  P:On("PLAYER_REGEN_DISABLED", R.Update)
  P:On("PLAYER_REGEN_ENABLED", R.Update)
  -- Choices: your cast of one makes it the suggested one (casts stay readable in combat).
  P:OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", function(_, _, _, spellID)
    if P.IsSecret(spellID) then return end
    local name = P.SpellName(spellID)
    if not name then return end
    local changed = false
    for _, slot in ipairs(slots) do
      if slot.choice and slot.castNames[name] and lastChoice[slot.reminder.key] ~= slot.choice then
        lastChoice[slot.reminder.key] = slot.choice
        changed = true
      end
    end
    if changed then R.Update() end
  end)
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

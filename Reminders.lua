-- Procable: missing-buff reminders, shared by every class (decided 2026-11-26): an important buff that isn't on
-- you shows as its icon alone (no border or background, decided 2026-11-27) in the situational area (Priest: Power Word: Fortitude; Warlock: Demon Armor
-- or Demon Skin; Druid: Mark of the Wild, and Thorns while in Bear Form).
--
-- How, also in combat (where the game hides your buffs from addons): every reminder is an item in the Situational
-- row (after the class's own items; see "THE SITUATIONAL ROW" below), holding a Blizzard "missing icon"
-- (P.Auras.AddMissingIcon): the game itself hides the icon while the buff is up, from any caster, the group version
-- counting (Prayer of Fortitude, Gift of the Wild). Nothing reads the buff. The list's order is the priority order.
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
-- rest areas don't matter; or a function deciding it, e.g. a setting: the Paladin's aura), when = a function
-- returning "combat", "outside", "out" or "always" (instead of `combat`; see When: Inner Fire's rules, dungeons
-- included), afterCombat = seconds it stays after the fight; short = true for a buff of 4 minutes or less (Ice
-- Barrier): its rebuff countdown never pulses; ownOnly = true: only your own cast counts (a Paladin's aura).
-- Settings: classes.<CLASS>.reminders.<key>.enabled and .warn.

local _, P = ...

local R = {}
P.Reminders = R

local list, classFile
local firstSlot = 0  -- the class's own items before the reminders (the seal and Divine Shield; Frenzied Regeneration)
local slots = {}      -- the built reminder items, in priority order (see R.Build)
-- Each item's frames (new on every build, see R.Build): shown (its opacity), anchor (where the row puts it), spot
-- (its countdown's place), holder (its missing icon's square).
local built = {}      -- containers and clips of the current build (hidden on the next)
local lastCondition = {}  -- reminder key -> the condition's last known answer
local knownChoices = {}   -- reminder key -> { choice key, ... } you know, in the list's order
local ownItems = {}       -- the class's own items, in priority order (R.SetOwnItems)
local signature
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
-- where the player's preference isn't known. The reminder shows the chosen one's icon: the last one of yours seen on
-- you (out of combat, saved per character: a blessing cast on someone else doesn't count, and a /reload keeps it;
-- 2026-11-28, after a Wisdom cast on a Mage made the reminder want Wisdom over the Might on you), or before any, the
-- first in the list you know (Blessing of Kings). A new choice rebuilds the reminder (out of combat, where choices
-- are learned).
local function Learned()
  if not P.char then return {} end
  P.char.learned.choices = P.char.learned.choices or {}
  return P.char.learned.choices
end

-- entries: the choices you know ({ choice = key, ... }), in the list's order. Returns the chosen entry.
local function Chosen(reminder, entries)
  local function Find(choice)
    for _, entry in ipairs(entries) do
      if entry.choice == choice then return entry end
    end
  end
  -- A module may decide instead (suggest(): a choice key, or nil for the default): the Paladin's aura in a group.
  local wanted
  if reminder.suggest then wanted = reminder.suggest() else wanted = Learned()[reminder.key] end
  return Find(wanted) or entries[1]
end

local function DrawIcon(clip, holder, spellID)
  local icon = clip:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(holder)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon:SetTexture(P.SpellIcon(spellID) or 134400)
  return icon
end

-- THE SITUATIONAL ROW (2026-11-28, the author: "like the target line but opposite direction"): it starts at the
-- area's right edge, next to your character, and grows left in priority order, collapsing: only what shows takes a
-- place. First the class's own items (the Paladin's seal, then Divine Shield; the Druid's Frenzied Regeneration;
-- R.SetOwnItems), then the reminders in their list's order. The game decides in combat whether a buff is up and
-- Procable can't read it, so the row is a chain the game's own layout resolves: each item hangs by its top right
-- corner from the previous item's left edge, and an item that shows nothing has no width:
--   * a reminder's "missing" icon: the clip around it (P.Auras.AddMissingIcon) has the icon's width plus the gap
--     while the buff is missing and none while it's up (its margin is half the gap, so the edges meet exactly);
--   * its rebuff countdown (the buff is up then): the game draws it in the item's countdown place, Procable's own
--     frame (one slot) at the item's start; from the start of the buff's last seconds to its end the missing icon's
--     square hangs left of it (so the place takes room), otherwise at the item's start (the place takes none; no
--     frame of no width, test.14). The game won't tell the layout when a buff's last seconds start, so Procable times it from the
--     buff's end time, read out of combat (2026-11-28, test.12; the author: a buff running out is a buff that's
--     there). The place closes at once when the game gives the countdown a new buff (yours or someone else's,
--     R.Renewed), else after the fight. Nothing hangs from the game's countdown text: the game locks it, and in
--     test.11 a frame hung from it became "forbidden" in combat;
--   * a buff that shows while up (Divine Shield): P.Auras.AddRowIcon, a container the game sizes to its one icon;
--   * the seal: always its place in combat (the author: "always there, in front of anything else"), none out of
--     combat (nothing of it shows then).
-- What Procable hides itself (combat-only reminders out of combat, rest areas, conditions, the seal out of combat)
-- is taken out of the chain by re-hanging the next item (our own frames, R.Update; also in combat). Its opacity is a
-- separate plain frame per item (`shown`) that nothing of the game's hangs from, so hiding always works in combat.
-- Each item: { anchor = our frame the row moves, edge = { region, point, x, y }: where the next item hangs }.

local placedAt = setmetatable({}, { __mode = "k" })  -- frame -> where it hangs now (only moved on a change)
local rowStart  -- the row's start: the area's top right corner
local function Place(frame, at)
  if placedAt[frame] == at then return end
  frame:ClearAllPoints()
  frame:SetPoint("TOPRIGHT", at[1], at[2], at[3] or 0, at[4] or 0)
  placedAt[frame] = at
end

-- Moving the row's frames in combat isn't confirmed to be allowed (they hang from the game's sized displays): a
-- refusal is caught, and the debug companion told once per fight.
local refusedThisFight = false
local function Moved(ok, err)
  if ok or refusedThisFight then return end
  refusedThisFight = true
  P:Debug("rowMoveRefused", { error = tostring(err):sub(1, 200), combat = P.InCombat() or nil })
end

-- Out of combat (from the class module's Build): one item per reminder that's on and known. Blizzard's displays
-- are only rebuilt when something they depend on changed.
local BuildReminders
function R.Build()
  local start = P:Now()
  BuildReminders()
  P:BuildPart("reminders", start)  -- its share of the build, for the debug companion
end

BuildReminders = function()
  if not list or P.InCombat() then return end
  local size, spacing = P:Get("iconSize"), P:Get("rowSpacing")
  local due, parts = {}, { tostring(size), tostring(spacing), tostring(PulseSeconds()) }
  for _, reminder in ipairs(list) do
    if Enabled(reminder) then
      local entries = {}
      for _, buff in ipairs(reminder.choices or { reminder }) do
        local name, ids = Resolve(buff)
        if name and P.Spells.Knows(name) and next(ids) then
          entries[#entries + 1] = { buff = buff, choice = reminder.choices and buff.key or nil, ids = ids }
        end
      end
      if #entries > 0 then
        local known = {}
        for _, entry in ipairs(entries) do known[#known + 1] = entry.choice end
        knownChoices[reminder.key] = known
        local chosen = Chosen(reminder, entries)
        -- anyChoice: the reminder is about any of the choices being up (a Hunter's combat aspects), not just the
        -- chosen one; the chosen one only decides the icon.
        local ids = chosen.ids
        if reminder.anyChoice and #entries > 1 then
          ids = {}
          for _, entry in ipairs(entries) do
            for id in pairs(entry.ids) do ids[id] = true end
          end
        end
        local warn = Warn(classFile, reminder)
        due[#due + 1] = { reminder = reminder, entries = entries, chosen = chosen, ids = ids, warn = warn }
        local key = reminder.key .. (chosen.choice and (":" .. chosen.choice) or "")
        P:Track("reminders", reminder.key, ids)
        parts[#parts + 1] = key .. "=" .. P.Spells.Signature(ids) .. "/" .. warn
      else
        knownChoices[reminder.key] = nil
      end
    end
  end
  -- The Situational area is as wide as its items: the class's own ones, then one per reminder (Layout.lua).
  P:SetSituationalSlots(firstSlot + #due)
  local new = table.concat(parts, ";")
  if new ~= signature then
    signature = new
    -- The previous build's displays go, also if the game won't hide one of them: each item's own plain frame (its
    -- opacity) hides everything in it (2026-11-28, test.12: a rebuff countdown stayed on screen whatever the buff
    -- did, most likely a previous build's display the game wouldn't hide; frames are no longer reused).
    for _, item in ipairs(slots) do
      pcall(item.shown.SetAlpha, item.shown, 0)
      pcall(item.shown.Hide, item.shown)
    end
    for _, part in ipairs(built) do
      if part.container then P.Auras.Clear(part.container) end
      if part.clip then pcall(part.clip.Hide, part.clip) end
    end
    wipe(built)
    wipe(slots)
    P:Debug("remindersRebuilt", { reminders = #due })
    local area = P.areas.situational
    local margin = spacing / 2
    for _, d in ipairs(due) do
      -- shown: the item's opacity (what Procable hides itself), a plain frame over the area that nothing of the
      -- game's hangs from, so it can always be changed in combat (2026-11-28, test.11: a frame hung from the game's
      -- countdown text became "forbidden" in combat). Everything else of the item is inside it.
      local shown = CreateFrame("Frame", nil, area)
      shown:SetAllPoints(area)
      -- Frames anchored to the game's sized displays opt out of untrusted layout scripts (see AddMissingIcon).
      local anchor = CreateFrame("Frame", nil, shown, "DisableUntrustedLayoutScriptsTemplate")
      anchor:SetSize(1, 1)
      -- The countdown's place: always one slot (icon and gap) at the item's start. The missing icon's square hangs
      -- from the item's start while the place is closed and from the place's left edge while it's open (the buff's
      -- last seconds, R.Update). Never a frame of no width: the game gives such a frame, and everything hung from
      -- it, no position at all, so nothing showed (2026-11-28, test.12/13: no missing icons unless a countdown ran).
      local spot = CreateFrame("Frame", nil, shown, "DisableUntrustedLayoutScriptsTemplate")
      spot:SetSize(size + spacing, size)
      spot:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, 0)
      local holder = CreateFrame("Frame", nil, shown, "DisableUntrustedLayoutScriptsTemplate")
      holder:SetSize(size, size)
      holder:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, 0)
      local reminder, chosen = d.reminder, d.chosen
      local icon
      local key = "procable_reminder_" .. reminder.key
      local iconID = chosen.buff.nameIDs[1]
      -- ownOnly: only your own cast of the buff counts (a Paladin's aura: another Paladin's on you doesn't).
      local filter = reminder.ownOnly and "HELPFUL|PLAYER" or "HELPFUL"
      local warnKey, pulseKey = key .. "_warn", key .. "_pulse"
      local item = { reminder = reminder }
      if d.warn > 0 then
        local warning = P.Auras.NewContainer("player", holder)
        if warning then
          -- The last seconds pulse (2026-11-28, the author: class buffs lasting over 4 minutes; `short` reminders
          -- such as Ice Barrier never do). Two of the game's countdowns in the countdown's place: the normal one
          -- down to the pulse's start, the pulsing one below; the game picks which shows from the real time left.
          -- A new buff given to them (yours or someone else's) closes the place at once (Renewed).
          local pulse = (not reminder.short) and math.min(PulseSeconds(), d.warn) or 0
          local texture = P.SpellIcon(iconID) or 134400
          local opts = { anchorTo = { spot, "TOPRIGHT" }, onAssigned = function() R.Renewed(item) end }
          if d.warn > pulse then
            opts.from = pulse
            P.Auras.AddCountdownSlot(warning, warnKey, filter, d.ids, holder, size, d.warn, texture,
              YELLOW[1], YELLOW[2], YELLOW[3], opts)
          end
          if pulse > 0 then
            P.Auras.AddCountdownSlot(warning, pulseKey, filter, d.ids, holder, size, pulse, texture,
              YELLOW[1], YELLOW[2], YELLOW[3], { anchorTo = opts.anchorTo, onAssigned = opts.onAssigned,
              pulse = true })
          end
          built[#built + 1] = { container = warning }
        end
      end
      local container, clip = P.Auras.AddMissingIcon("player", holder, key,
        filter, d.ids, size, margin, function(c) icon = DrawIcon(c, holder, iconID) end)
      built[#built + 1] = { container = container, clip = clip }
      -- The next item hangs from the clip's left edge: half a gap further left, and down to the holder's top.
      local edge = clip and { clip, "TOPLEFT", -margin, -margin } or { holder, "TOPLEFT", -spacing, 0 }
      -- Everything after `edge` is also for the debug companion (where each part really is).
      item.shown, item.anchor, item.spot, item.edge, item.frame = shown, anchor, spot, edge, holder
      item.choice, item.entries, item.ids, item.warn = chosen.choice, d.entries, d.ids, d.warn
      item.container, item.clip, item.icon, item.warnKeys = container, clip, icon, { warnKey, pulseKey }
      item.debugKey = reminder.key .. (chosen.choice and (":" .. chosen.choice) or "")
      slots[#slots + 1] = item
    end
  end
  R.Scan(true)
end

-- The class's own items, before the reminders (from its Build, out of combat): { anchor, edge, active(fighting) },
-- and onActive(on) for an item shown by its own frame's opacity (the seal), told on every update.
function R.SetOwnItems(items)
  ownItems = items or {}
  R.Update()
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
  -- Each reminder's buff end time (for its countdown's place, R.Update): the latest of the matching buffs on you.
  local expires = {}
  for i = 1, 40 do
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
    if not ok or aura == nil then break end
    local id = aura.spellId
    if not P.IsSecret(id) then
      if AT_CAMPFIRE[id] then near = true end
      local ends = aura.expirationTime
      if type(ends) == "number" and not P.IsSecret(ends) and ends > 0 then
        for _, slot in ipairs(slots) do
          if slot.warn > 0 and slot.ids[id] and (expires[slot] == nil or ends > expires[slot]) then
            expires[slot] = ends
          end
        end
      end
      for _, slot in ipairs(slots) do
        for _, entry in ipairs(slot.entries) do
          if entry.choice and entry.ids[id] and IsYou(aura.sourceUnit)
            and learned[slot.reminder.key] ~= entry.choice then
            learned[slot.reminder.key] = entry.choice
            changed = true
          end
        end
      end
    end
  end
  for _, slot in ipairs(slots) do slot.expires = expires[slot] end
  R.ScheduleWindows()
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

-- In a dungeon or raid: read on entering the world and on zone changes (it doesn't change mid-fight), so a fight
-- never needs it. nil until known.
local inInstance
local function ReadInstance()
  if not IsInInstance then return end
  local ok, inside, kind = pcall(IsInInstance)
  if not ok or P.IsSecret(inside) or P.IsSecret(kind) then return end
  inInstance = inside == true and (kind == "party" or kind == "raid")
end

function R.InInstance()
  return inInstance
end

-- When a reminder may show: its `when` (a function returning "combat", "outside", "out" or "always"), else
-- "combat" for `combat` reminders and "outside" for the others.
--   combat   in combat (and `afterCombat` seconds after it)
--   outside  in and out of combat, but not in rest areas out of combat
--   out      out of combat only
--   always   in and out of combat, rest areas too
local function When(reminder)
  if reminder.when then return reminder.when() end
  local combatOnly = reminder.combat
  if type(combatOnly) == "function" then combatOnly = combatOnly() end
  return combatOnly and "combat" or "outside"
end

-- Which items show (our own frames' opacity: fine in combat), and the row's chain through the ones that do (see
-- R.Build). The buffs themselves are left to the game.
function R.Update()
  if not list then return end
  local area = P.areas.situational
  if area and (not rowStart or rowStart[1] ~= area) then rowStart = { area, "TOPRIGHT", 0, 0 } end
  local at = area and rowStart
  for _, item in ipairs(ownItems) do
    if at then Moved(pcall(Place, item.anchor, at)) end
    local active = item.active(fighting)
    if item.onActive then item.onActive(active) end  -- an item that shows by its own frame's opacity (the seal)
    if active then at = item.edge end
  end
  local resting = P:Get("reminders.hideResting") and Resting()
  for _, slot in ipairs(slots) do
    local reminder = slot.reminder
    local show, hiddenBy = true, nil
    local when = When(reminder)
    if when == "combat" then
      if not InCombatWindow(reminder) then show, hiddenBy = false, "not in combat" end
    elseif when == "out" then
      if fighting then show, hiddenBy = false, "in combat" end
    elseif when == "outside" and resting and not fighting then
      -- Combat beats rest areas and campfires (a world boss pulled into Stormwind, a tiger dragged to your
      -- campfire): in a fight every reminder counts.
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
    slot.shown:SetAlpha(show and 1 or 0)
    -- The countdown's place: one slot wide from the start of the buff's last seconds to its end (the end time read
    -- out of combat; closed early when the buff is renewed, R.Renewed).
    local now = GetTime()
    local open = slot.expires ~= nil and now >= slot.expires - slot.warn and now < slot.expires
    if slot.open ~= open then
      slot.open = open
      Moved(pcall(function()
        slot.frame:ClearAllPoints()
        if open then
          slot.frame:SetPoint("TOPRIGHT", slot.spot, "TOPLEFT", 0, 0)
        else
          slot.frame:SetPoint("TOPRIGHT", slot.anchor, "TOPRIGHT", 0, 0)
        end
      end))
    end
    if at then Moved(pcall(Place, slot.anchor, at)) end
    if show then at = slot.edge end
  end
end

-- When the buffs end and their last seconds start (out of combat, from ScanYourBuffs): a timer for each, so the
-- countdowns' places open and close on time, also in combat.
local windowTimers = {}
function R.ScheduleWindows()
  for _, timer in ipairs(windowTimers) do timer:Cancel() end
  wipe(windowTimers)
  local now = GetTime()
  for _, slot in ipairs(slots) do
    if slot.expires then
      for _, at in ipairs({ slot.expires - slot.warn, slot.expires }) do
        if at > now then windowTimers[#windowTimers + 1] = C_Timer.NewTimer(at - now + 0.05, R.Update) end
      end
    end
  end
end

-- The game gave a reminder's countdown a new buff (yours or someone else's, also in combat): its place closes at
-- once; the new end time is read after the fight.
function R.Renewed(item)
  if item.expires == nil then return end
  item.expires = nil
  P:Debug("renewed", { what = item.debugKey, combat = P.InCombat() or nil })
  R.Update()
  -- Out of combat the new end time is readable right away (once the game has updated your buffs).
  if not P.InCombat() then C_Timer.After(0, function() R.Scan(true) end) end
end

-- The square of a reminder's icon, for a module's own widget in the same place; and the choices you know (in the
-- list's order).
function R.SlotFrame(key)
  for _, slot in ipairs(slots) do
    if slot.reminder.key == key then return slot.frame end
  end
end

function R.KnownChoices(key)
  return knownChoices[key] or {}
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
  -- Entering the world or a new zone: whether it's a dungeon or raid (for rules like Inner Fire's in dungeons).
  P:On("PLAYER_ENTERING_WORLD", function()
    ReadInstance()
    R.Update()
  end)
  P:On("ZONE_CHANGED_NEW_AREA", function()
    ReadInstance()
    R.Update()
  end)
  P:On("PLAYER_UPDATE_RESTING", R.Update)
  P:On("UPDATE_SHAPESHIFT_FORM", R.Update)
  -- Conditions about the fight (a Hunter's aspect: only with an enemy to fight; combat reminders).
  P:On("PLAYER_TARGET_CHANGED", R.Update)
  P:On("PLAYER_REGEN_DISABLED", function()
    fighting, refusedThisFight = true, false
    R.Update()
  end)
  P:On("PLAYER_REGEN_ENABLED", function()
    fighting, fightEnded = false, GetTime()
    R.Scan(true)  -- your buffs are readable again: their end times (a buff renewed in the fight)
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
  local moved = near ~= campfire
  campfire = near
  if changed then
    R.Build()  -- a new choice: its icon (Build ends here again, with nothing new to learn)
  elseif moved or force then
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

-- Procable: the Situational row, shared by every class: the class's items in the player's own order (the
-- Situational editor, Editor.lua): buffs shown while they're up (Divine Shield, Frenzied Regeneration, a HoT),
-- missing-buff reminders (an important buff that isn't on you shows as its icon alone, no border or background),
-- or both; plus a class's own items (the Paladin's seal), built by its module.
--
-- How, also in combat (where the game hides your buffs from addons): every item is part of a chain of anchors the
-- game's layout resolves (see "THE SITUATIONAL ROW" below). A "missing" item holds a Blizzard "missing icon"
-- (P.Auras.AddMissingIcon): the game itself hides the icon while the buff is up, from any caster, the group
-- version counting (Prayer of Fortitude, Gift of the Wild). A "while up" item is a Blizzard row icon
-- (P.Auras.AddRowIcon) the game sizes to its one icon. Nothing reads the buff.
-- Blizzard matches buffs only by spell ID, so an item counts the IDs Procable knows for its names: your
-- spellbook, the written ranks, and every rank seen on you out of combat from any caster (P.Spells learns them;
-- a new one rebuilds after the fight). A rank never seen and not written shows the reminder although the buff is up,
-- until Procable has seen it once out of combat, and in a battleground the game may hide buffs out of combat too
-- (its PvPMatch restriction). So a buff others can cast on you (Mark of the Wild, Fortitude) needs every rank
-- written in its nameIDs / alsoNameIDs, not only rank 1.
-- Rebuff warning (missing items): before the buff runs out, from a set time before its end (seconds, 0 = off),
-- the item shows its icon with a yellow countdown (Blizzard countdown slot, like the seal's: the game decides
-- when, from the real buff, also in combat).
-- Whether an item shows at all is our own frame's opacity, which may change in combat: the item is on and in the
-- list, you know the spell (missing items; checked when building), its "when" holds (in combat, after a fight,
-- outside rest areas, ...), its forms (Druid, Priest) and its condition hold.
--
-- A class registers its CATALOGUE (R.Register): every item it offers, the default ones (default = true) in the
-- default order. An entry: { key, nameIDs = {...}, alsoNameIDs = {...} (other buffs that count), show = "missing"
-- (default) or "up" (the default look), default = true (in the default list), special = true (logic beyond "this
-- buff": marked in the editor), own = true (built by the class module: R.SetOwnItem), enabledPath (an older
-- setting that switches it), warn = seconds (the rebuff warning's default), defaultWhen / defaultDelay (when it
-- shows unless the player says otherwise; nil: the Situational area's), formsDefault = { form = true } (the forms
-- it shows in by default; nil: all), condition = function() return true/false, or nil when it can't tell (then the
-- last answer stays) end, when = a function returning "combat", "outside", "out" or "always" (the item's own
-- rules, e.g. Inner Fire's; with afterCombat = seconds it stays after a fight), or instead of nameIDs /
-- alsoNameIDs: choices = { { key, nameIDs, alsoNameIDs }, ... } (one of several buffs: see Chosen), and
-- anyChoice = true when any choice being up counts; short = true for a buff of 4 minutes or less (Ice Barrier):
-- its rebuff countdown never pulses; ownOnly = true: only your own cast counts (a Paladin's aura); upAnyone =
-- true: "while up" counts anyone's cast (otherwise yours only); settingsHint: where its other settings are;
-- knownByID = true: known spells are also looked up by ID (KnowsBuff); instanceOnly = true: offers "only in
-- dungeons and raids", on by default. `default` may be a function(entry). Items every class has: SHARED.
-- Settings per item: classes.<CLASS>.reminders.<key>.enabled, show, warn, when, delay, forms.<form>, scale, alphaUp,
-- alphaMissing ("default" or nil: the Situational area's); the list: classes.<CLASS>.situational.order.

local _, P = ...

local R = {}
P.Reminders = R

local catalogue, byKey, classFile
local slots = {}      -- the built generic items, in the row's order (see R.Build)
local row = {}        -- the whole row in order: { own = key } or { slot = item }
-- Each generic item's frames (new on every build, see R.Build): shown (its opacity), anchor (where the row puts
-- it), spot (its countdown's place), holder (its missing icon's square).
local built = {}      -- containers and clips of the current build (hidden on the next)
local lastCondition = {}  -- item key -> the condition's last known answer
local knownChoices = {}   -- item key -> { choice key, ... } you know, in the list's order
local ownItems = {}       -- key -> the class's own built item (R.SetOwnItem)
local signature
-- The rebuff countdown's last seconds pulse: the Shared page's setting (reminderPulse: on, 25 s by default).
local function PulseSeconds()
  if not P:Get("reminderPulse.enabled") then return 0 end
  return P:Get("reminderPulse.seconds") or 25
end
local YELLOW = { 1, 0.82, 0 }

---------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------

-- An item can share another's settings (settingKey).
local function ItemPath(class, entry)
  return "classes." .. class .. ".reminders." .. (entry.settingKey or entry.key) .. "."
end
R.ItemPath = ItemPath

local function Setting(class, entry, field)
  return P:Get(ItemPath(class, entry) .. field)
end

function R.Enabled(class, entry)
  local value
  if entry.enabledPath then value = P:Get(entry.enabledPath) else value = Setting(class, entry, "enabled") end
  return value == nil or value == true
end

function R.SetEnabled(class, entry, on)
  if entry.enabledPath then P:Set(entry.enabledPath, on) else P:Set(ItemPath(class, entry) .. "enabled", on) end
end

-- "up" (while it's up), "missing" (when it's missing) or "both". Items with choices are always "missing".
function R.ShowMode(class, entry)
  if entry.own or entry.choices then return entry.show or "missing" end
  local value = Setting(class, entry, "show")
  if value == "up" or value == "missing" or value == "both" then return value end
  return entry.show or "missing"
end

-- Seconds before the buff ends that the rebuff warning starts (0: off; missing items only).
function R.Warn(class, entry)
  local value = Setting(class, entry, "warn")
  if value == nil then value = entry.warn or 0 end
  return value
end

-- The Situational area's own opacity, "when" and delay (the defaults for items set to "Default"). Its "when" is
-- "outside" unless the older "Hide in rest areas" switch was turned off.
function R.AreaAlpha()
  return P:Get("areas.situational.alpha") or 1
end

function R.AreaWhen()
  local value = P:Get("areas.situational.when")
  if value == nil or value == "outside" then
    return P:Get("reminders.hideResting") == false and "always" or "outside"
  end
  return value
end

function R.AreaDelay()
  return P:Get("areas.situational.delay") or 45
end

-- An item's opacity for one look ("Up" or "Missing"): its own, or the area's.
function R.Alpha(class, entry, look)
  local value = Setting(class, entry, "alpha" .. look)
  if type(value) ~= "number" then return R.AreaAlpha() end
  return value
end

-- An item's scale (1: the icon size of every area), and its icon's size with it.
function R.Scale(class, entry)
  return Setting(class, entry, "scale") or 1
end

function R.IconSize(class, entry)
  return math.floor(P:Get("iconSize") * R.Scale(class, entry) + 0.5)
end

-- When an item shows ("combat", "delay", "outside", "out", "field", "always") and, for "delay", how many seconds
-- after a fight. The item's own rules (`when` function, e.g. Inner Fire) come first.
local function When(class, entry)
  if entry.when then
    local value = entry.when()
    if value == "combat" and entry.afterCombat then return "delay", entry.afterCombat end
    return value
  end
  local value = Setting(class, entry, "when")
  if value == nil then value = entry.defaultWhen or "default" end
  local delay
  if value == "default" then
    value = R.AreaWhen()
    delay = R.AreaDelay()
  end
  if value == "delay" then
    if delay == nil then
      delay = Setting(class, entry, "delay")
      if delay == nil then delay = entry.defaultDelay end
      if type(delay) ~= "number" then delay = R.AreaDelay() end
    end
    return value, delay
  end
  return value
end
R.When = When

-- Whether an item shows in dungeons and raids only, on top of its "when" (only items that offer it, on by default).
function R.InstanceOnly(class, entry)
  return entry.instanceOnly == true and Setting(class, entry, "instanceOnly") ~= false
end

-- Whether the class has forms an item can be limited to (Druid, Priest).
function R.Forms(class)
  return P.Shield and P.Shield.OfferedForms(class) or {}
end

function R.FormOn(class, entry, form)
  local value = Setting(class, entry, "forms." .. form)
  if value == nil then value = entry.formsDefault == nil or entry.formsDefault[form] == true end
  return value == true
end

-- Whether an item may show in the current form: true / false, or nil when the form isn't known.
local function FormAllows(entry)
  if #R.Forms(classFile) == 0 then return true end
  local form = P.Shield.CurrentForm()
  if form == nil then return nil end
  return R.FormOn(classFile, entry, form)
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------

local function OrderPath(class)
  return "classes." .. class .. ".situational.order"
end

-- The item keys in the player's order (the class's default list until the player changes it).
function R.Order()
  if not catalogue then return {} end
  local saved = P:Get(OrderPath(classFile))
  local out, seen = {}, {}
  if type(saved) == "table" then
    for _, key in ipairs(saved) do
      if byKey[key] and not seen[key] then
        out[#out + 1] = key
        seen[key] = true
      end
    end
  else
    for _, entry in ipairs(catalogue) do
      local default = entry.default
      if type(default) == "function" then default = default(entry) end
      if default then out[#out + 1] = entry.key end
    end
  end
  return out
end

function R.SetOrder(keys)
  local copy = {}
  for _, key in ipairs(keys) do copy[#copy + 1] = key end
  P:Set(OrderPath(classFile), copy)
  P:BuildClass()
end

function R.Remove(key)
  local keys = R.Order()
  for i, k in ipairs(keys) do
    if k == key then table.remove(keys, i) break end
  end
  R.SetOrder(keys)
end

-- Adds an item at the end of the list (the lowest priority), switched on.
function R.Add(key)
  if not byKey[key] then return end
  local keys = R.Order()
  for _, k in ipairs(keys) do if k == key then return end end
  keys[#keys + 1] = key
  R.SetEnabled(classFile, byKey[key], true)
  R.SetOrder(keys)
end

-- Moves an item to position `index` (1 = the highest priority, nearest your character).
function R.Move(key, index)
  local keys, from = R.Order(), nil
  for i, k in ipairs(keys) do if k == key then from = i end end
  if not from then return end
  table.remove(keys, from)
  index = math.max(1, math.min(#keys + 1, index))
  table.insert(keys, index, key)
  R.SetOrder(keys)
end

-- The class's bar back to its defaults: the default list in its order, and every item's settings (the items'
-- older on / off settings too). Learned choices (the last blessing seen on you) stay: they're learned, not set.
function R.ResetAll()
  P:Reset("classes." .. classFile .. ".situational")
  P:Reset("classes." .. classFile .. ".reminders")
  for _, entry in ipairs(catalogue or {}) do
    if entry.enabledPath then P:Reset(entry.enabledPath) end
  end
  P:BuildClass()
end

function R.Entry(key)
  return byKey and byKey[key]
end

function R.Catalogue()
  return catalogue or {}
end

function R.Class()
  return classFile
end

---------------------------------------------------------------------------
-- Names, IDs and choices
---------------------------------------------------------------------------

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

-- Whether you know a buff's spell: in your spellbook by name, or, for an item with knownByID, any of its IDs (a
-- profession's spells may not be listed in the spellbook's class pages).
local function KnowsBuff(entry, buff, name)
  if name and P.Spells.Knows(name) then return true end
  if entry.knownByID then
    for _, id in ipairs(buff.nameIDs) do
      if P.Spells.KnowsID(id) then return true end
    end
  end
  return false
end

-- Whether you can cast an item (any of its choices, or any of its names).
function R.Knows(entry)
  if entry.known then return entry.known() end
  for _, buff in ipairs(entry.choices or { entry }) do
    local name = P.Spells.Name(buff.nameIDs, true)
    if KnowsBuff(entry, buff, name) then return true end
    for _, id in ipairs(buff.alsoNameIDs or {}) do
      local also = P.Spells.Name({ id }, true)
      if also and P.Spells.Knows(also) then return true end
    end
  end
  return false
end

-- An item's name and icon for the editor.
function R.Label(entry)
  if entry.label then return type(entry.label) == "function" and entry.label() or entry.label end
  local buff = entry.choices and entry.choices[1] or entry
  return P.Spells.Name(buff.nameIDs, true) or P.SpellName(buff.nameIDs[1]) or entry.key
end

function R.Icon(entry)
  if entry.icon then return entry.icon() end
  for _, s in ipairs(slots) do
    if s.reminder == entry and s.iconID then return P.SpellIcon(s.iconID) or 134400 end
  end
  local buff = entry.choices and entry.choices[1] or entry
  -- Not built (e.g. in the Add list): the first choice you know.
  for _, choice in ipairs(entry.choices or {}) do
    if KnowsBuff(entry, choice, P.Spells.Name(choice.nameIDs, true)) then
      buff = choice
      break
    end
  end
  return P.SpellIcon(buff.nameIDs[1]) or 134400
end

-- Choices: an item for one of several buffs (a Paladin's blessings, a Mage's armors), where the player's
-- preference isn't known. The item shows the chosen one's icon: the last one of yours seen on you (out of combat,
-- saved per character: a blessing cast on someone else doesn't count, so a Wisdom cast on a Mage doesn't make the
-- reminder want Wisdom over the Might on you; a /reload keeps it), or before any, the first in the list you know
-- (Blessing of Kings). A new choice rebuilds the item (out of combat, where choices are learned).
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

local function DrawIcon(clip, holder, spellID, alpha)
  local icon = clip:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(holder)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon:SetTexture(P.SpellIcon(spellID) or 134400)
  icon:SetAlpha(alpha)
  return icon
end

-- THE SITUATIONAL ROW (like the target row, in the opposite direction): it starts at the area's right edge, next
-- to your character, and grows left in the list's order, collapsing: only what shows takes a place. The game
-- decides in combat whether a buff is up and Procable can't read it, so the row is a chain the game's own layout
-- resolves: each item hangs by its top right corner from the previous item's left edge, and an item that shows
-- nothing has no width:
--   * a "missing" item's icon: the clip around it (P.Auras.AddMissingIcon) has the icon's width plus the gap
--     while the buff is missing and none while it's up (its margin is half the gap, so the edges meet exactly);
--   * its rebuff countdown (the buff is up then): the game draws it in the item's countdown place, Procable's own
--     frame (one slot) at the item's start; from the start of the buff's last seconds to its end the missing icon's
--     square hangs left of it (so the place takes room), otherwise at the item's start (the place takes none; no
--     frame of no width). The game won't tell the layout when a buff's last seconds start, so Procable times it from
--     the buff's end time, read out of combat (a buff running out is a buff that's there). The place closes at once
--     when the game gives the countdown a new buff (yours or someone else's, R.Renewed), else after the fight.
--     Nothing hangs from the game's countdown text: the game locks it, and a frame hung from it became "forbidden"
--     in combat;
--   * a "while up" item (Divine Shield): P.Auras.AddRowIcon, a container the game sizes to its one icon (1 x 1
--     when empty, so the next item hangs 1 to the right of its left edge);
--   * "both": the row icon, and the missing icon's square hung from the row icon's left edge: one of the two has
--     the room (the buff is either up or not);
--   * a class's own item (the seal): its module's frames and rules (R.SetOwnItem).
-- What Procable hides itself (an item's "when", forms, conditions, the seal out of combat) is taken out of the
-- chain by re-hanging the next item (our own frames, R.Update; also in combat). Its opacity is a separate plain
-- frame per item (`shown`) that nothing of the game's hangs from, so hiding always works in combat.
-- Each built item: { anchor = our frame the row moves, edge = { region, point, x, y }: where the next item hangs,
-- size = its icon's }. Icons may differ in size (each item's own scale): each takes its own width, and their middles
-- line up. An item hangs by its top corner from the top of the one before it, so it's moved up by half of how much
-- bigger it is; this holds whatever shows, since an item showing nothing keeps its top.

local placedAt = setmetatable({}, { __mode = "k" })  -- frame -> where it hangs now (only moved on a change)
local placedUp = setmetatable({}, { __mode = "k" })  -- frame -> how far it's moved up from there
local rowStart  -- the row's start: the area's top right corner
local function Place(frame, at, up)
  if placedAt[frame] == at and placedUp[frame] == up then return end
  frame:ClearAllPoints()
  frame:SetPoint("TOPRIGHT", at[1], at[2], at[3] or 0, (at[4] or 0) + up)
  placedAt[frame], placedUp[frame] = at, up
end

-- Moving the row's frames in combat isn't confirmed to be allowed (they hang from the game's sized displays): a
-- refusal is caught, and the debug companion told once per fight.
local refusedThisFight = false
local function Moved(ok, err)
  if ok or refusedThisFight then return end
  refusedThisFight = true
  P:Debug("rowMoveRefused", { error = tostring(err):sub(1, 200), combat = P.InCombat() or nil })
end

-- Out of combat (from the class module's Build): one item per list entry that's on (and, for missing items,
-- known). Blizzard's displays are only rebuilt when something they depend on changed.
local BuildReminders
function R.Build()
  local start = P:Now()
  BuildReminders()
  P:BuildPart("reminders", start)  -- its share of the build, for the debug companion
end

-- What a generic item needs: its look, IDs and the choice shown.
local function Prepare(entry)
  local mode = R.ShowMode(classFile, entry)
  local entries = {}
  for _, buff in ipairs(entry.choices or { entry }) do
    local name, ids = Resolve(buff)
    -- Missing items need a buff you can cast, or an item that says itself when it's yours to have (`known`: a
    -- food's buff); a "while up" item shows the buff whoever cast it.
    if name and next(ids) and (mode == "up" or KnowsBuff(entry, buff, name) or (entry.known and entry.known())) then
      entries[#entries + 1] = { buff = buff, choice = entry.choices and buff.key or nil, ids = ids }
    end
  end
  if #entries == 0 then
    knownChoices[entry.key] = nil
    return nil
  end
  local known = {}
  for _, e in ipairs(entries) do known[#known + 1] = e.choice end
  knownChoices[entry.key] = known
  local chosen = Chosen(entry, entries)
  -- anyChoice: the item is about any of the choices being up (a Hunter's combat aspects), not just the chosen
  -- one; the chosen one only decides the icon.
  local ids = chosen.ids
  if entry.anyChoice and #entries > 1 then
    ids = {}
    for _, e in ipairs(entries) do
      for id in pairs(e.ids) do ids[id] = true end
    end
  end
  local warn = mode == "missing" and R.Warn(classFile, entry) or 0
  return { reminder = entry, entries = entries, chosen = chosen, ids = ids, warn = warn, mode = mode,
    size = R.IconSize(classFile, entry),
    alphaUp = R.Alpha(classFile, entry, "Up"), alphaMissing = R.Alpha(classFile, entry, "Missing") }
end

-- Builds one generic item's frames (see THE SITUATIONAL ROW).
local function BuildItem(d, spacing)
  local area = P.areas.situational
  local size = d.size
  local margin = spacing / 2
  -- shown: the item's opacity (what Procable hides itself), a plain frame over the area that nothing of the
  -- game's hangs from, so it can always be changed in combat (a frame hung from the game's countdown text
  -- becomes "forbidden" in combat). Everything else of the item is inside it.
  local shown = CreateFrame("Frame", nil, area)
  shown:SetAllPoints(area)
  -- Frames anchored to the game's sized displays opt out of untrusted layout scripts (see AddMissingIcon).
  local anchor = CreateFrame("Frame", nil, shown, "DisableUntrustedLayoutScriptsTemplate")
  anchor:SetSize(1, 1)
  local reminder, chosen = d.reminder, d.chosen
  local key = "procable_reminder_" .. reminder.key
  local iconID = chosen.buff.nameIDs[1]
  local item = { reminder = reminder, mode = d.mode, iconID = iconID, size = size }
  local edge, holder, spot, container, clip, icon, upContainer
  -- A "while up" part: the game's row icon, yours only unless the item counts anyone's.
  if d.mode == "up" or d.mode == "both" then
    local filter = reminder.upAnyone and "HELPFUL" or "HELPFUL|PLAYER"
    upContainer = P.Auras.AddRowIcon("player", anchor, key .. "_up", filter, d.ids, size, spacing, d.alphaUp)
    built[#built + 1] = { container = upContainer }
    edge = upContainer and { upContainer, "TOPLEFT", 1, 0 } or { anchor, "TOPLEFT", -size - spacing, 0 }
  end
  if d.mode == "missing" or d.mode == "both" then
    -- The countdown's place: always one slot (icon and gap) at the item's start. The missing icon's square hangs
    -- from the item's start while the place is closed and from the place's left edge while it's open (the buff's
    -- last seconds, R.Update). Never a frame of no width: the game gives such a frame, and everything hung from
    -- it, no position at all, so nothing shows (no missing icons unless a countdown runs). "Both" items have no
    -- countdown: their row icon shows the seconds left.
    local start = edge or { anchor, "TOPRIGHT", 0, 0 }
    spot = CreateFrame("Frame", nil, shown, "DisableUntrustedLayoutScriptsTemplate")
    spot:SetSize(size + spacing, size)
    spot:SetPoint("TOPRIGHT", start[1], start[2], start[3], start[4])
    holder = CreateFrame("Frame", nil, shown, "DisableUntrustedLayoutScriptsTemplate")
    holder:SetSize(size, size)
    holder:SetPoint("TOPRIGHT", start[1], start[2], start[3], start[4])
    -- ownOnly: only your own cast of the buff counts (a Paladin's aura: another Paladin's on you doesn't).
    local filter = reminder.ownOnly and "HELPFUL|PLAYER" or "HELPFUL"
    local warnKey, pulseKey = key .. "_warn", key .. "_pulse"
    if d.warn > 0 then
      local warning = P.Auras.NewContainer("player", holder)
      if warning then
        -- The last seconds pulse (class buffs lasting over 4 minutes; `short` reminders such as Ice Barrier
        -- never do). Two of the game's countdowns in the countdown's place: the normal one down to the pulse's
        -- start, the pulsing one below; the game picks which shows from the real time left. A new buff given to
        -- them (yours or someone else's) closes the place at once (Renewed).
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
    container, clip = P.Auras.AddMissingIcon("player", holder, key, filter, d.ids, size, margin,
      function(c) icon = DrawIcon(c, holder, iconID, d.alphaMissing) end)
    built[#built + 1] = { container = container, clip = clip }
    -- The next item hangs from the clip's left edge: half a gap further left, and down to the holder's top.
    edge = clip and { clip, "TOPLEFT", -margin, -margin } or { holder, "TOPLEFT", -spacing, 0 }
    item.start = start
    item.warnKeys = { warnKey, pulseKey }
  end
  -- Everything after `edge` is also for the debug companion (where each part really is).
  item.shown, item.anchor, item.spot, item.edge, item.frame = shown, anchor, spot, edge, holder or anchor
  item.choice, item.entries, item.ids, item.warn = chosen.choice, d.entries, d.ids, d.warn
  item.container, item.clip, item.icon, item.upContainer = container, clip, icon, upContainer
  item.debugKey = reminder.key .. (chosen.choice and (":" .. chosen.choice) or "")
  return item
end

BuildReminders = function()
  if not catalogue or P.InCombat() then return end
  local size, spacing = P:Get("iconSize"), P:Get("rowSpacing")
  -- The swipe setting too: "while up" icons get theirs when built.
  local due, parts = {}, { tostring(size), tostring(spacing), tostring(PulseSeconds()), tostring(P:Get("swipe")) }
  local width = 0  -- every item's icon and gap
  for _, key in ipairs(R.Order()) do
    local entry = byKey[key]
    if R.Enabled(classFile, entry) then
      if entry.own then
        due[#due + 1] = { own = key }
        width = width + R.IconSize(classFile, entry) + spacing
        parts[#parts + 1] = "own:" .. key
      else
        local d = Prepare(entry)
        if d then
          due[#due + 1] = d
          width = width + d.size + spacing
          local id = entry.key .. (d.chosen.choice and (":" .. d.chosen.choice) or "")
          P:Track("reminders", entry.key, d.ids)
          parts[#parts + 1] = table.concat({ id, P.Spells.Signature(d.ids), d.warn, d.mode,
            tostring(d.alphaUp), tostring(d.alphaMissing), d.size }, "/")
        end
      end
    end
  end
  -- The Situational area is as wide as its items (Layout.lua, in normal slots: a bigger icon counts for more).
  P:SetSituationalSlots(width / (size + spacing))
  local new = table.concat(parts, ";")
  if new ~= signature then
    signature = new
    -- The previous build's displays go, also if the game won't hide one of them: each item's own plain frame (its
    -- opacity) hides everything in it (otherwise a previous build's display the game won't hide, e.g. a rebuff
    -- countdown, can stay on screen whatever the buff does; frames aren't reused).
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
    wipe(row)
    local count = 0
    for _, d in ipairs(due) do if not d.own then count = count + 1 end end
    P:Debug("remindersRebuilt", { reminders = count })
    for _, d in ipairs(due) do
      if d.own then
        row[#row + 1] = { own = d.own }
      else
        local item = BuildItem(d, spacing)
        slots[#slots + 1] = item
        row[#row + 1] = { slot = item }
      end
    end
  end
  R.Scan(true)
end

-- A class's own item (from its Build, out of combat): { anchor, edge, size, active(fighting) }, and onActive(on) for
-- an item shown by its own frame's opacity (the seal), told on every update. nil: none (the item is off).
function R.SetOwnItem(key, item)
  ownItems[key] = item
  R.Update()
end

-- At a campfire (really at it, not just nearby): Forever's "Welcoming Campfire" buff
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
  local seen = {}  -- items whose choice this scan has settled
  -- Each item's buff end time (for its countdown's place, R.Update): the latest of the matching buffs on you.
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
      -- The first choice (in the list's order) this buff belongs to, once per item and scan: a buff that
      -- matched two choices would otherwise be learned as each in turn, a "new" choice every scan, and every
      -- new choice rebuilds and scans again (a Warlock's Demon Armor did: a stack overflow).
      for _, slot in ipairs(slots) do
        if not seen[slot] then
          for _, entry in ipairs(slot.entries) do
            if entry.choice and entry.ids[id] and IsYou(aura.sourceUnit) then
              seen[slot] = true
              if learned[slot.reminder.key] ~= entry.choice then
                learned[slot.reminder.key] = entry.choice
                changed = true
              end
              break
            end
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

-- In a fight: our own flag from the fight events (InCombatLockdown isn't true yet while PLAYER_REGEN_DISABLED
-- runs), and when the last fight ended.
local fighting, fightEnded = false, nil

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

-- Whether a "when" allows showing now, and why not (for the debug companion).
--   combat   in combat
--   delay    in combat and `delay` seconds after it
--   outside  in and out of combat, but not in rest areas out of combat (combat beats rest areas and campfires: a
--            world boss pulled into Stormwind, a tiger dragged to your campfire)
--   out      out of combat only
--   field    out of combat only, and not in rest areas
--   always   in and out of combat, rest areas too
local function WhenAllows(when, delay, resting)
  if when == "combat" then
    if not fighting then return false, "not in combat" end
  elseif when == "delay" then
    if not fighting and not (fightEnded ~= nil and GetTime() - fightEnded < (delay or 0)) then
      return false, "not in combat"
    end
  elseif when == "out" then
    if fighting then return false, "in combat" end
  elseif when == "field" then
    if fighting then return false, "in combat" end
    if resting then return false, "rest area" end
  elseif when == "outside" then
    if resting and not fighting then return false, "rest area" end
  end
  return true
end

-- Edit mode: while the layout is unlocked the row shows a preview of every item in the list instead (Procable's
-- own textures, out of combat only, like unlocking).
local preview
local function UpdatePreview()
  local area = P.areas.situational
  if not area then return end
  local on = P.unlocked and catalogue ~= nil
  if not on then
    if preview then preview:Hide() end
    return
  end
  if not preview then
    preview = CreateFrame("Frame", nil, area)
    preview:SetAllPoints(area)
    preview.icons = {}
  end
  preview:SetFrameLevel(area:GetFrameLevel() + 20)
  for _, tex in ipairs(preview.icons) do tex:Hide() end
  local spacing = P:Get("rowSpacing")
  local n, x = 0, 0
  for _, key in ipairs(R.Order()) do
    local entry = byKey[key]
    if R.Enabled(classFile, entry) then
      n = n + 1
      local tex = preview.icons[n]
      if not tex then
        tex = preview:CreateTexture(nil, "ARTWORK")
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        preview.icons[n] = tex
      end
      tex:ClearAllPoints()
      local size = R.IconSize(classFile, entry)
      tex:SetSize(size, size)
      tex:SetPoint("TOPRIGHT", area, "TOPRIGHT", -x, (size - P:Get("iconSize")) / 2)
      x = x + size + spacing
      tex:SetTexture(R.Icon(entry))
      local look = entry.previewAlpha and entry.previewAlpha()
      if look == nil then
        look = R.Alpha(classFile, entry, R.ShowMode(classFile, entry) == "missing" and "Missing" or "Up")
      end
      tex:SetAlpha(look)
      tex:Show()
    end
  end
  preview:Show()
end
R.UpdatePreview = UpdatePreview

-- Which items show (our own frames' opacity: fine in combat), and the row's chain through the ones that do (see
-- R.Build). The buffs themselves are left to the game.
function R.Update()
  if not catalogue then return end
  local area = P.areas.situational
  if area and (not rowStart or rowStart[1] ~= area) then rowStart = { area, "TOPRIGHT", 0, 0 } end
  local at = area and rowStart
  local above = P:Get("iconSize")  -- the size of the item `at` belongs to (the area's height at the row's start)
  local editing = P.unlocked and true or false
  local resting = Resting()
  for _, place in ipairs(row) do
    if place.own then
      local item = ownItems[place.own]
      if item then
        if at then Moved(pcall(Place, item.anchor, at, (item.size - above) / 2)) end
        local active = item.active(fighting) and not editing
        if item.onActive then item.onActive(active) end  -- an item that shows by its own frame's opacity (the seal)
        if active then at, above = item.edge, item.size end
      end
    else
      local slot = place.slot
      local reminder = slot.reminder
      local when, delay = When(classFile, reminder)
      local show, hiddenBy = WhenAllows(when, delay, resting)
      if show and R.InstanceOnly(classFile, reminder) and not inInstance then
        show, hiddenBy = false, "not in a dungeon or raid"
      end
      -- hiddenBy: why the item is hidden, for the debug companion ("rest area", "not in combat", "condition", ...).
      slot.hiddenBy = hiddenBy
      local answer = FormAllows(reminder)
      if answer ~= nil and reminder.condition then
        local c = reminder.condition()
        if c == nil then answer = nil else answer = answer and c end
      end
      if answer ~= nil then lastCondition[reminder.key] = answer end
      if lastCondition[reminder.key] == false then
        show = false
        slot.hiddenBy = slot.hiddenBy or "condition"
      end
      if editing then
        show = false
        slot.hiddenBy = slot.hiddenBy or "editing"
      end
      slot.shown:SetAlpha(show and 1 or 0)
      -- The countdown's place: one slot wide from the start of the buff's last seconds to its end (the end time
      -- read out of combat; closed early when the buff is renewed, R.Renewed).
      if slot.warn > 0 then
        local now = GetTime()
        local open = slot.expires ~= nil and now >= slot.expires - slot.warn and now < slot.expires
        if slot.open ~= open then
          slot.open = open
          Moved(pcall(function()
            slot.frame:ClearAllPoints()
            if open then
              slot.frame:SetPoint("TOPRIGHT", slot.spot, "TOPLEFT", 0, 0)
            else
              local s = slot.start
              slot.frame:SetPoint("TOPRIGHT", s[1], s[2], s[3], s[4])
            end
          end))
        end
      end
      if at then Moved(pcall(Place, slot.anchor, at, (slot.size - above) / 2)) end
      if show then at, above = slot.edge, slot.size end
    end
  end
  UpdatePreview()
end

-- The opacities changed (an item's, or the area's: its items' default). Procable's own icons change now; the
-- game's "while up" icons get theirs when built, so a new area opacity rebuilds (a moment later: this also runs
-- from inside a build, through the layout).
local lastAreaAlpha
function R.ApplyAlpha()
  for _, slot in ipairs(slots) do
    if slot.icon then slot.icon:SetAlpha(R.Alpha(classFile, slot.reminder, "Missing")) end
  end
  local module = P.ClassModule and P:ClassModule()
  if module and module.ApplyMissingAlpha then module:ApplyMissingAlpha() end
  if module and module.UpdateOverlap then module:UpdateOverlap() end
  UpdatePreview()
  local alpha = R.AreaAlpha()
  if lastAreaAlpha ~= nil and alpha ~= lastAreaAlpha and catalogue then
    C_Timer.After(0, function() P:BuildClass() end)
  end
  lastAreaAlpha = alpha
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

-- The game gave an item's countdown a new buff (yours or someone else's, also in combat): its place closes at
-- once; the new end time is read after the fight.
function R.Renewed(item)
  if item.expires == nil then return end
  item.expires = nil
  P:Debug("renewed", { what = item.debugKey, combat = P.InCombat() or nil })
  R.Update()
  -- Out of combat the new end time is readable right away (once the game has updated your buffs).
  if not P.InCombat() then C_Timer.After(0, function() R.Scan(true) end) end
end

-- The square of an item's icon, for a module's own widget in the same place; and the choices you know (in the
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

-- Whether items on the area's "outside rest areas" are hidden here now (out of combat, resting).
function R.HiddenByRest()
  return R.AreaWhen() == "outside" and not fighting and Resting()
end

-- For the debug companion: the built items (see R.Build), and whether you're at a campfire.
function R.DebugSlots()
  return slots
end

function R.AtCampfire()
  return campfire
end

-- Every class's items, after the class's own (so by default last, farthest from your character). IDs from the game
-- client's tables (wago.tools, product wowf).
local FIND_MINERALS, FIND_HERBS = { 2580, 8388 }, { 2383, 8387 }
local SHARED = {
  -- No tracking on: any tracking counts, since only one runs at a time (the spells' tooltips; a tracking spell is a
  -- buff on you without an end). The icon is the last one of yours seen on you, before any the first you know. In
  -- the default list for a Hunter, a miner and a herbalist who know a tracking spell; others may add it.
  { key = "tracking", warn = 0, anyChoice = true, knownByID = true, defaultWhen = "field",
    settingsHint = "Any tracking counts; the icon is the last one you used.",
    label = function() return "Tracking" end,
    default = function(entry)
      if classFile == "HUNTER" then return R.Knows(entry) end
      return R.Knows({ choices = { { nameIDs = FIND_MINERALS }, { nameIDs = FIND_HERBS } }, knownByID = true })
    end,
    choices = {
      { key = "trackBeasts", nameIDs = { 1494 } },
      { key = "findMinerals", nameIDs = FIND_MINERALS },
      { key = "findHerbs", nameIDs = FIND_HERBS },
      { key = "trackHumanoids", nameIDs = { 19883, 5225 } },
      { key = "trackUndead", nameIDs = { 19884 } },
      { key = "trackHidden", nameIDs = { 19885 } },
      { key = "trackElementals", nameIDs = { 19880 } },
      { key = "trackDemons", nameIDs = { 19878 } },
      { key = "trackGiants", nameIDs = { 19882 } },
      { key = "trackDragonkin", nameIDs = { 19879 } },
      { key = "senseUndead", nameIDs = { 5502 } },
      { key = "senseDemons", nameIDs = { 5500 } },
      { key = "findTreasure", nameIDs = { 2481 } },
      { key = "findFish", nameIDs = { 43308 } },
    } },
  -- No food buff: every "Well Fed" (nearly all last 15 minutes). Anyone can eat, so it's offered to everyone. In
  -- dungeons and raids only by default: out in the world so short a buff would be missing most of the time.
  { key = "wellFed", warn = 120, defaultWhen = "field", instanceOnly = true, known = function() return true end,
    nameIDs = { 1249519, 19705, 19706, 19708, 19709, 19710, 19711, 24799, 24870, 25694, 25941, 1225778, 1225779,
      1225780, 1225782, 1248406, 1248420, 1248421, 1248422, 1248688, 1249520, 1249521, 1249523, 1249907, 1249926,
      1249927, 1283082, 1294007, 1302064, 1319310 } },
}

-- Called by a class module once, at login, with its catalogue (see the top of this file).
function R.Register(class, entries)
  classFile, catalogue, byKey = class, {}, {}
  for _, list in ipairs({ entries, SHARED }) do
    for _, entry in ipairs(list) do
      catalogue[#catalogue + 1] = entry
      byKey[entry.key] = entry
    end
  end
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
  -- Conditions about the fight (a Hunter's aspect: only with an enemy to fight).
  P:On("PLAYER_TARGET_CHANGED", R.Update)
  P:On("PLAYER_REGEN_DISABLED", function()
    fighting, refusedThisFight = true, false
    R.Update()
  end)
  P:On("PLAYER_REGEN_ENABLED", function()
    fighting, fightEnded = false, GetTime()
    R.Scan(true)  -- your buffs are readable again: their end times (a buff renewed in the fight)
    -- Hide each item again when its time after the fight is up (unless a new fight started).
    local ended, delays = fightEnded, {}
    for _, slot in ipairs(slots) do
      local when, delay = When(classFile, slot.reminder)
      if when == "delay" and delay and not delays[delay] then
        delays[delay] = true
        C_Timer.After(delay + 0.05, function()
          if fightEnded == ended and not fighting then R.Update() end
        end)
      end
    end
  end)
  -- Campfires count as rest areas, and choices are learned from your buffs: both readable out of combat only.
  P:OnUnit("UNIT_AURA", "player", function() R.Scan(false) end)
end

-- Reads your buffs (out of combat) and updates the items when something changed, or always with `force` (after
-- a build: the buffs were already on you).
local rescanning = false
function R.Scan(force)
  if P.InCombat() then
    if force then R.Update() end
    return
  end
  local near, changed = ScanYourBuffs()
  local moved = near ~= campfire
  campfire = near
  -- A new choice: its icon. Build ends here again with nothing new to learn; should it ever learn again on the
  -- way (a choice that can't settle), it doesn't build a second time (no loop).
  if changed and not rescanning then
    rescanning = true
    local ok, err = pcall(R.Build)
    rescanning = false
    if not ok then error(err, 0) end
  elseif moved or force or changed then
    R.Update()
  end
end

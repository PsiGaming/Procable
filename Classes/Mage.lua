-- Procable: Mage. INCOMPLETE: reminders and crowd control only, so far; no target row, procs or
-- arcs yet (planned: DESIGN.md §9).
--
-- REMINDERS (P.Reminders): Arcane Intellect missing (Arcane Brilliance counts), no armor on
-- (any of the three clears it; the icon is the last armor of yours seen on you, saved per character, Mage Armor
-- before any; Frost Armor, Ice Armor and Mage Armor are Forever's three, 30 minutes), Ice Barrier missing (a Frost
-- talent, so only Frost Mages have it; 60 s).
-- CROWD CONTROL (CrowdControl.lua): Polymorph, Frost Nova, Frostbite, Impact; slows: Frostbolt, Cone of Cold,
-- Chilled (Blizzard, with Improved Blizzard), Blast Wave.
-- IDs: the game client's tables (wago.tools, product wowf): every rank in the Mage's skill lines.

local _, P = ...

-- THE SITUATIONAL ROW's items (P.Reminders), the default list first, in priority order (right to left): Ice
-- Barrier (Frost only: the talent; others don't have it, so it's skipped), your armor, then Arcane Intellect. Then
-- what the player may add (the Situational editor), from the game client's tables (plan/tools/wago/selfbuffs.py).
local REMINDERS = {
  -- In combat only by default (a 60 s buff); rest areas don't matter.
  { key = "iceBarrier", default = true, nameIDs = { 11426, 13031, 13032, 13033 }, warn = 0, defaultWhen = "combat",
    short = true },
  { key = "armor", default = true, special = true, warn = 90, anyChoice = true,
    settingsHint = "Any armor counts; the icon is the last of yours seen on you.",
    label = function() return "Armor" end, choices = {
    { key = "mageArmor", nameIDs = { 6117, 22782, 22783 } },
    { key = "iceArmor", nameIDs = { 7302, 7320, 10219, 10220 } },
    { key = "frostArmor", nameIDs = { 168, 7300, 7301 } },
  } },
  -- Every rank, then the ranked copies from other sources: another Mage's counts too (see Reminders.lua).
  { key = "arcaneIntellect", default = true, nameIDs = { 1459, 1460, 1461, 10156, 10157, 16876, 364161 },
    alsoNameIDs = { 23028 }, warn = 180 },
  { key = "manaShield", show = "up", nameIDs = { 1463 } },
  { key = "fireWard", show = "up", nameIDs = { 543 } },
  { key = "frostWard", show = "up", nameIDs = { 6143 } },
  { key = "arcanePower", show = "up", nameIDs = { 12042 } },
  { key = "presenceOfMind", show = "up", nameIDs = { 12043 } },
  { key = "combustion", show = "up", nameIDs = { 11129 } },
  { key = "clearcasting", show = "up", nameIDs = { 12536 }, known = function() return P.Spells.KnowsID(11213) end },
  { key = "iceBlock", show = "up", nameIDs = { 11958 } },
  { key = "slowFall", show = "up", nameIDs = { 130 } },
}

local M = {}
-- MageProcs does the Mage's job: while it's loaded on this character Procable is off here, unless the Mage page's
-- "Enable Procable while MageProcs is active" is on (Core.lua, companions).
M.companion = "MageProcs"

function M:Build()
  P.Reminders.Build()
end

function M:OptionsPage(L)
  L:Text("Incomplete: a first Mage setup with reminders and crowd control. Procs, target debuffs and arcs come "
    .. "later.", "GameFontDisableSmall")
  P.Editor.Options(L)
end

function M:Init()
  P.Reminders.Register("MAGE", REMINDERS)
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Mage (incomplete)"
P:RegisterClass("MAGE", M)
if P.classFile == "MAGE" then M:Init() end

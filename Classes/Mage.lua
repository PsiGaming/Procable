-- Procable: Mage. INCOMPLETE (started 2026-11-27): reminders and crowd control only, so far; no target row, procs or
-- arcs yet (planned: DESIGN.md §9).
--
-- REMINDERS (P.Reminders), the author's list: Arcane Intellect missing (Arcane Brilliance counts), no armor on
-- (any of the three clears it; the icon is the last armor of yours seen on you, saved per character, Mage Armor
-- before any; Frost Armor, Ice Armor and Mage Armor are Forever's three, 30 minutes), Ice Barrier missing (a Frost
-- talent, so only Frost Mages have it; 60 s).
-- CROWD CONTROL (CrowdControl.lua): Polymorph, Frost Nova, Frostbite, Impact; slows: Frostbolt, Cone of Cold,
-- Chilled (Blizzard, with Improved Blizzard), Blast Wave.
-- IDs: the game client's tables (wago.tools, product wowf, 2026-11-27): every rank in the Mage's skill lines.

local _, P = ...

-- In priority order (the Situational row, right to left; the author, 2026-11-28): Ice Barrier (Frost only: the
-- talent; others don't have it, so it's skipped), your armor, then Arcane Intellect.
local REMINDERS = {
  -- In combat only, never outside (the author, 2026-11-28: a 60 s buff); rest areas don't matter.
  { key = "iceBarrier", nameIDs = { 11426, 13031, 13032, 13033 }, warn = 0, combat = true, short = true },
  { key = "armor", warn = 90, anyChoice = true, choices = {
    { key = "mageArmor", nameIDs = { 6117, 22782, 22783 } },
    { key = "iceArmor", nameIDs = { 7302, 7320, 10219, 10220 } },
    { key = "frostArmor", nameIDs = { 168, 7300, 7301 } },
  } },
  { key = "arcaneIntellect", nameIDs = { 1459, 1460, 1461, 10156, 10157 }, alsoNameIDs = { 23028 }, warn = 180 },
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
  L:Heading("Reminders")
  P.Reminders.Options(L, "MAGE", REMINDERS, {
    arcaneIntellect = (P.SpellName(1459) or "Arcane Intellect") .. " missing",
    armor = "Armor missing (any counts; shows the last of yours on you, " .. (P.SpellName(6117) or "Mage Armor") .. " to start)",
    iceBarrier = (P.SpellName(11426) or "Ice Barrier") .. " missing (Frost; in combat only)",
  })
end

function M:Init()
  P.Reminders.Register("MAGE", REMINDERS)
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Mage (incomplete)"
P:RegisterClass("MAGE", M)
if P.classFile == "MAGE" then M:Init() end

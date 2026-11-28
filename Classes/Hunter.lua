-- Procable: Hunter (basic support, 2026-11-27).
--
-- TARGET AREA (P.Target): one row that keeps its order and closes up, in the author's priority order: Hunter's Mark
-- (any Hunter's by default: one Mark helps everyone, like Curse of the Elements), Serpent Sting, Viper Sting.
-- Concussive Shot is a slow: it's in the Slows area (CrowdControl.lua).
-- Name IDs (checked in Forever's database, bindonforever.com, 2026-11-27: Forever kept these Vanilla IDs):
-- Hunter's Mark 1130 (ranks 14323/14324/14325), Serpent Sting 1978, Viper Sting 3034.
-- Not here: Summon Hawk (Forever's new Beast Mastery talent). Wowhead's Forever data shows no aura on the target
-- for any of its spells (1293241: damage, a missile, server-side scripts; 1312637: summons a Hawk for 18 s;
-- 1312639: a script), so it's a summon and a cooldown, not a target debuff (DESIGN.md §9).

local _, P = ...

local SPELLS = {
  huntersMark = { nameIDs = { 1130, 14323, 14324, 14325 }, anyone = true },
  serpentSting = { nameIDs = { 1978 } },
  viperSting = { nameIDs = { 3034 } },
}
local ORDER = { "huntersMark", "serpentSting", "viperSting" }
local LAYOUT = { row = ORDER }

local M = {}

function M:Build()
  P.Target.Build(self, "HUNTER", SPELLS, LAYOUT)
end

function M:OptionsPage(L)
  L:Heading("Target")
  L:Text("A row in this order that closes up. Yours only, unless \"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "HUNTER", SPELLS, ORDER)
  P.Shield.Options(L, "HUNTER")
end

function M:Init()
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Hunter"
P:RegisterClass("HUNTER", M)
if P.classFile == "HUNTER" then M:Init() end

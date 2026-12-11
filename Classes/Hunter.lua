-- Procable: Hunter (basic support).
--
-- TARGET AREA (P.Target): one row that keeps its order and closes up, in priority order: Hunter's Mark
-- (any Hunter's by default: one Mark helps everyone, like Curse of the Elements), Serpent Sting, Viper Sting.
-- Concussive Shot is a slow: it's in the Slows area (CrowdControl.lua). Reminder: no combat aspect (below).
-- Name IDs (checked in Forever's database, bindonforever.com: Forever kept these Vanilla IDs):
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

-- REMINDER (P.Reminders): no combat aspect up. Korcraft's Huntard (AspectAlert.lua, MIT; ideas only)
-- worked out the rules: Cheetah and Pack are travel aspects and don't count; only warn with something to fight.
-- Huntard has to guess in combat (aura reads fail there; it falls back to your casts and can't see a cancel);
-- Procable's reminder is the game's own display, which also sees an aspect dropped mid-fight.
-- Forever's aspects (the game client's tables, wago.tools wowf): Hawk, Monkey, Wild, Beast (Forever's
-- new ranks 1299445-1299447), Cheetah, Pack. Viper and Falcon are in the tables too, but Season of Discovery IDs:
-- Huntard says Forever has no Aspect of the Viper.
-- The icon: the last combat aspect seen on you (saved per character), Hawk before any (choices); any combat aspect
-- clears it.
-- Then what the player may add (the Situational editor), from the game client's tables
-- (plan/tools/wago/selfbuffs.py).
local REMINDERS = {
  { key = "aspect", default = true, special = true, warn = 0, anyChoice = true,
    settingsHint = "Shows in combat or with an enemy targeted; Cheetah and Pack don't count.",
    label = function() return "Combat aspect" end, choices = {
    { key = "hawk", nameIDs = { 13165, 14318, 14319, 14320, 14321, 14322, 25296 } },
    { key = "monkey", nameIDs = { 13163 } },
    { key = "wild", nameIDs = { 20043, 20190 } },
    { key = "beast", nameIDs = { 13161, 1299445, 1299446, 1299447 } },
  },
    -- In combat, or with a living enemy targeted (Huntard's rule); nil when the game hides the answer.
    condition = function()
      local okC, fighting = pcall(UnitAffectingCombat, "player")
      if okC and fighting == true then return true end
      local okA, attackable = pcall(UnitCanAttack, "player", "target")
      if not okA or P.IsSecret(attackable) then return nil end
      if not attackable then return false end
      local okD, dead = pcall(UnitIsDead, "target")
      if not okD or P.IsSecret(dead) then return nil end
      return not dead
    end },
  { key = "rapidFire", show = "up", nameIDs = { 3045 } },
  { key = "deterrence", show = "up", nameIDs = { 19263 } },
}

local M = {}
-- Huntard does the Hunter's job: while it's loaded on this character Procable is off here, unless the Hunter page's
-- "Enable Procable while Huntard is active" is on (Core.lua, companions).
M.companion = "Huntard"

function M:Build()
  P.Target.Build(self, "HUNTER", SPELLS, LAYOUT)
  P.Reminders.Build()
end

function M:OptionsPage(L)
  P.Editor.Options(L)
  L:Heading("Target")
  L:Text("A row in this order that closes up. Yours only, unless \"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "HUNTER", SPELLS, ORDER)
end

function M:Init()
  P.Reminders.Register("HUNTER", REMINDERS)
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Hunter"
P:RegisterClass("HUNTER", M)
if P.classFile == "HUNTER" then M:Init() end

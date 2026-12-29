-- Procable: Druid.
--
-- TARGET AREA (P.Target), in priority order: one row that keeps its order and closes up (no
-- fixed places leaving gaps): Faerie Fire (anyone's by default like Curse of the Elements; Forever has no Faerie
-- Fire (Feral)), Demoralizing Roar or a Warrior's Demoralizing Shout (a very important debuff,
-- higher priority than Lacerate; one square, see SPELLS), Lacerate, Rip (when both are up, both show),
-- Rake, Moonfire, Insect Swarm.
-- Faerie Fire and a Warrior's Sunder Armor: in original Vanilla they stack (different effects), so Faerie Fire is
-- tracked on its own; not confirmed for Forever.
-- SITUATIONAL AREA (P.Reminders, by default): Frenzied Regeneration while it's up, Mark of the Wild missing (Gift
-- of the Wild counts), Thorns missing in Bear, Cat and Moonkin Form.
-- Name IDs: the Lacerate list, Rip 1079 and Frenzied Regeneration 22842 are from a TellMeWhen Druid profile
-- (Forever IDs); a Warrior's Lacerate in that list never gets in, because your own spells' IDs come only from your
-- spellbook and your own casts (P.Spells). Faerie Fire 770/778/9749/9907, Rake 1822, Moonfire 8921, Insect Swarm
-- 5570, Demoralizing Roar 99 are original Vanilla's, not yet confirmed for Forever. The Situational items' IDs are
-- from the game client's tables (wago.tools, product wowf).

local _, P = ...

local SPELLS = {
  faerieFire = { nameIDs = { 770, 778, 9749, 9907 }, anyone = true },
  lacerate = { nameIDs = { 5422, 24118, 24119, 24120, 414644, 414647, 415760, 468843, 1235826, 1235827, 1299332,
    1328616, 1328617 } },
  rip = { nameIDs = { 1079 } },
  rake = { nameIDs = { 1822 } },
  moonfire = { nameIDs = { 8921 } },
  insectSwarm = { nameIDs = { 5570 } },
  -- Demoralizing Roar and a Warrior's Demoralizing Shout don't stack (original Vanilla: WoWWiki; Forever made them
  -- identical at level 60: Blizzard's class deep dive, datamined 204 attack power each), so a target needs only one.
  -- Both anyone's, side by side at the start of the row: a target only carries one, so they share one square (if
  -- Forever let them stack after all, both would show, which would be right too). Ranks: original Vanilla's;
  -- 1735 (Roar) and 1160/11556 (Shout) confirmed on Forever by Icy Veins' and bindonforever's Forever databases.
  demoralizingRoar = { nameIDs = { 99, 1735, 9490, 9747, 9898 }, anyone = true },
  demoralizingShout = { nameIDs = { 1160, 6190, 11554, 11555, 11556 }, anyone = true },
}
local LAYOUT = {
  row = { "faerieFire", "demoralizingRoar", "demoralizingShout", "lacerate", "rip", "rake", "moonfire",
    "insectSwarm" },
}
local ORDER = { "faerieFire", "demoralizingRoar", "demoralizingShout", "lacerate", "rip", "rake",
  "moonfire", "insectSwarm" }

-- THE SITUATIONAL ROW's items (P.Reminders), the default list first in its order. Every item can be limited to
-- forms (the shield's forms, P.Shield: no form, Bear, Cat, Moonkin; Travel / Aquatic keep the form before them):
-- Thorns shows in Bear, Cat and Moonkin by default. warn: the rebuff warning's default, seconds before the buff
-- ends. Then what the player may add (the Situational editor), from the game client's tables
-- (plan/tools/wago/selfbuffs.py); "while up" ones are yours only unless upAnyone (Innervate from another Druid).
local REMINDERS = {
  { key = "frenziedRegeneration", show = "up", default = true, nameIDs = { 22842 },
    enabledPath = "classes.DRUID.frenziedRegeneration.enabled" },
  -- Every rank is written, not only rank 1: another Druid's may be one you don't have (see Reminders.lua). Ranks 1-7,
  -- then the same buff from other sources (rank 6 and 7 copies in the game client's tables).
  { key = "markOfTheWild", default = true, nameIDs = { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 16878, 24752,
    364163, 1291335, 1310503 }, alsoNameIDs = { 21849, 21850 }, warn = 180 },
  { key = "thorns", default = true, nameIDs = { 467, 782, 1075, 8914, 9756, 9910, 16877 }, warn = 90,
    formsDefault = { bear = true, cat = true, moonkin = true } },
  -- Procs. Omen of Clarity is a passive; the buff it gives is Clearcasting. Eclipse is a talent whose buff has the
  -- same name. Neither buff is in the spellbook, so whether you have them is asked of the passive and the talent.
  { key = "omenOfClarity", show = "up", nameIDs = { 16870 }, known = function() return P.Spells.KnowsID(16864) end,
    label = function() return P.SpellName(16864) or "Omen of Clarity" end },
  { key = "eclipse", show = "up", nameIDs = { 408255 }, known = function() return P.Spells.KnowsID(408248) end },
  { key = "regrowth", show = "up", nameIDs = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 } },
  { key = "rejuvenation", show = "up", nameIDs = { 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841,
    25299 } },
  { key = "barkskin", show = "up", nameIDs = { 22812 } },
  { key = "dash", show = "up", nameIDs = { 1850 } },
  { key = "naturesGrasp", show = "up", nameIDs = { 16689 } },
  { key = "innervate", show = "up", nameIDs = { 29166 }, upAnyone = true },
  { key = "tigersFury", show = "up", nameIDs = { 5217 } },
  { key = "enrage", show = "up", nameIDs = { 5229 } },
  { key = "naturesSwiftness", show = "up", nameIDs = { 17116 } },
  { key = "abolishPoison", show = "up", nameIDs = { 2893 } },
}

local M = {}

function M:Build()
  P.Target.Build(self, "DRUID", SPELLS, LAYOUT)
  P.Reminders.Build()
end

function M:OptionsPage(L)
  P.Editor.Options(L)
  L:Heading("Target")
  L:Text("A row in this order that closes up. Yours only, unless \"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "DRUID", SPELLS, ORDER)
end

function M:Init()
  P.Reminders.Register("DRUID", REMINDERS)
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Druid"
P:RegisterClass("DRUID", M)
if P.classFile == "DRUID" then M:Init() end

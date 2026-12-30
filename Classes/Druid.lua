-- Procable: Druid.
--
-- TARGET AREA (P.Target), in priority order: one row that keeps its order and closes up (no
-- fixed places leaving gaps): Faerie Fire (anyone's by default like Curse of the Elements; Forever has no Faerie
-- Fire (Feral)), Demoralizing Roar or a Warrior's Demoralizing Shout (a very important debuff,
-- higher priority than Lacerate; one square, see SPELLS), Lacerate, Rip (when both are up, both show),
-- Rake, Moonfire, Insect Swarm.
-- Faerie Fire and a Warrior's Sunder Armor: in original Vanilla they stack (different effects), so Faerie Fire is
-- tracked on its own; not confirmed for Forever.
-- RETICLE (P.Reticle): left arc Eclipse's charges and time left (Balance, with the talent).
-- SITUATIONAL AREA (P.Reminders, by default): Frenzied Regeneration, Barkskin and Omen of Clarity's proc while up,
-- Mark of the Wild missing (Gift of the Wild counts), Thorns missing in Bear, Cat and Moonkin Form.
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

-- ECLIPSE (the left arc, P.Reticle.SegmentArc): a Balance talent. Each Wrath gives two charges (stacks of the buff), up
-- to four, for 15 seconds; each Starfire spends one and casts faster. The game client's tables: talent 408248, buff
-- 408255. The arc shows in combat and a while after (its own setting), the empty pieces too.
local ECLIPSE_TALENT, ECLIPSE = 408248, { 408255 }

-- THE SITUATIONAL ROW's items (P.Reminders), the default list first in its order. Every item can be limited to
-- forms (the shield's forms, P.Shield: no form, Bear, Cat, Moonkin; Travel / Aquatic keep the form before them):
-- Thorns shows in Bear, Cat and Moonkin by default. warn: the rebuff warning's default, seconds before the buff
-- ends. Then what the player may add (the Situational editor), from the game client's tables
-- (plan/tools/wago/selfbuffs.py); "while up" ones are yours only unless upAnyone (Innervate from another Druid).
local REMINDERS = {
  { key = "frenziedRegeneration", show = "up", default = true, nameIDs = { 22842 },
    enabledPath = "classes.DRUID.frenziedRegeneration.enabled" },
  { key = "barkskin", show = "up", default = true, nameIDs = { 22812 } },
  -- Omen of Clarity is a passive (16864); the buff its proc gives is Clearcasting. That buff isn't in the spellbook,
  -- so whether you have it is asked of the passive.
  { key = "omenOfClarity", show = "up", default = true, nameIDs = { 16870 },
    known = function() return P.Spells.KnowsID(16864) end,
    label = function() return P.SpellName(16864) or "Omen of Clarity" end },
  -- Every rank is written, not only rank 1: another Druid's may be one you don't have (see Reminders.lua). Ranks 1-7,
  -- then the same buff from other sources (rank 6 and 7 copies in the game client's tables).
  { key = "markOfTheWild", default = true, nameIDs = { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 16878, 24752,
    364163, 1291335, 1310503 }, alsoNameIDs = { 21849, 21850 }, warn = 180 },
  { key = "thorns", default = true, nameIDs = { 467, 782, 1075, 8914, 9756, 9910, 16877 }, warn = 90,
    formsDefault = { bear = true, cat = true, moonkin = true } },
  -- The same Eclipse as the arc's (see ECLIPSE below), as an icon for those who want it.
  { key = "eclipse", show = "up", nameIDs = ECLIPSE, known = function() return P.Spells.KnowsID(ECLIPSE_TALENT) end },
  { key = "regrowth", show = "up", nameIDs = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 } },
  { key = "rejuvenation", show = "up", nameIDs = { 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841,
    25299 } },
  { key = "dash", show = "up", nameIDs = { 1850 } },
  { key = "naturesGrasp", show = "up", nameIDs = { 16689 } },
  { key = "innervate", show = "up", nameIDs = { 29166 }, upAnyone = true },
  { key = "tigersFury", show = "up", nameIDs = { 5217 } },
  { key = "enrage", show = "up", nameIDs = { 5229 } },
  { key = "naturesSwiftness", show = "up", nameIDs = { 17116 } },
  { key = "abolishPoison", show = "up", nameIDs = { 2893 } },
}

local M = {}

local ARC = "classes.DRUID.eclipseReticle"
local fighting, fightEnded = false, nil

-- The arc shows in combat and for the delay after a fight (the holder's opacity: fine in combat).
function M:UpdateEclipse()
  if not self.reticleHolder then return end
  local waiting = fightEnded ~= nil and GetTime() - fightEnded < P:Get(ARC .. ".delay")
  self.reticleHolder:SetAlpha((fighting or waiting) and 1 or 0)
end

function M:BuildReticle()
  -- One by one: P:Get on the whole group would return only what the player changed.
  local arc = {}
  for _, field in ipairs({ "enabled", "color", "alpha", "trackAlpha", "timerArc", "timerColor", "number",
    "numberSeconds" }) do
    arc[field] = P:Get(ARC .. "." .. field)
  end
  local on = arc.enabled and P.Spells.KnowsID(ECLIPSE_TALENT)
  local ids = P.Spells.IDs(P.Spells.Name(ECLIPSE, true), ECLIPSE)
  local signature = table.concat({ tostring(on), P:Get("reticle.gap"), P:Get("reticle.height"), P:Get("reticle.width"),
    table.concat(arc.color, ","), arc.alpha, arc.trackAlpha, tostring(arc.timerArc), table.concat(arc.timerColor, ","),
    tostring(arc.number), arc.numberSeconds, P.Spells.Signature(ids) }, ";")
  if signature == self.reticleSignature then return end
  self.reticleSignature = signature
  P.Reticle.Clear(self)
  if on and next(ids) then
    P:Track("reticle", "eclipse", ids)
    P.Reticle.SegmentArc(self, "procable_druid_eclipse", -1, ids, "HELPFUL|PLAYER", {
      color = arc.color, alpha = arc.alpha, trackAlpha = arc.trackAlpha,
      timerColor = arc.timerArc and arc.timerColor or nil,
      numberColor = arc.number and arc.timerColor or nil,
      numberSeconds = arc.numberSeconds < 15 and arc.numberSeconds or nil,
    })
  end
  self:UpdateEclipse()
end

function M:Build()
  P.Target.Build(self, "DRUID", SPELLS, LAYOUT)
  self:BuildReticle()
  P.Reminders.Build()
end

function M:OptionsPage(L)
  P.Editor.Options(L)
  L:Heading("Target")
  L:Text("A row in this order that closes up. Yours only, unless \"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "DRUID", SPELLS, ORDER)
  L:Heading("Reticle")
  local eclipse = P.SpellName(ECLIPSE[1]) or "Eclipse"
  L:Text(eclipse .. "'s charges as an arc of four pieces left of your character, in combat and a while after. Only "
    .. "with the " .. eclipse .. " talent. Its size and distance are on the Layout page.", "GameFontDisableSmall")
  local function Switch(label, tip, field)
    L:Check(label, tip, function() return P:Get(ARC .. "." .. field) end,
      function(on) P:Set(ARC .. "." .. field, on); P:BuildClass() end)
  end
  Switch(eclipse .. " charges (left arc)", nil, "enabled")
  L:ArcLook(ARC)
  L:Text("Depleted opacity: the empty pieces (0 = not shown).", "GameFontDisableSmall")
  L:Slider("Stays after combat (seconds)", 0, 60, 1, function() return P:Get(ARC .. ".delay") end,
    function(v) P:Set(ARC .. ".delay", v); M:UpdateEclipse() end)
  Switch("Timer arc", "A thin arc on the outer edge that drains with " .. eclipse .. "'s time left.", "timerArc")
  Switch("Countdown number", "The seconds left, below the arc.", "number")
  L:Slider("Number: in the last seconds (15 = always)", 1, 15, 1, function() return P:Get(ARC .. ".numberSeconds") end,
    function(v) P:Set(ARC .. ".numberSeconds", v); P:BuildClass() end)
  L:Color("Timer colour (arc and number)", function() return P:Get(ARC .. ".timerColor") end,
    function(color) P:Set(ARC .. ".timerColor", color); P:BuildClass() end)
end

function M:Init()
  P.Reminders.Register("DRUID", REMINDERS)
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
  P:On("TRAIT_CONFIG_UPDATED", function() P:BuildClass() end)  -- a respec: the Eclipse talent
  P:On("PLAYER_REGEN_DISABLED", function()
    fighting = true
    M:UpdateEclipse()
  end)
  P:On("PLAYER_REGEN_ENABLED", function()
    fighting, fightEnded = false, GetTime()
    M:UpdateEclipse()
    C_Timer.After(P:Get(ARC .. ".delay") + 0.05, function() M:UpdateEclipse() end)
  end)
end

M.title = "Druid"
P:RegisterClass("DRUID", M)
if P.classFile == "DRUID" then M:Init() end

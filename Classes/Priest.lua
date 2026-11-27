-- Procable: Priest.
--
-- TARGET AREA (P.Target): a row of your Shadow Word: Pain, Devouring Plague and Holy Fire (its burn) that keeps its
-- order and closes up. Yours only, unless a spell's "anyone's" setting is on.
-- RETICLE (P.Reticle, 2026-11-26): left arc Inner Fire's charges (the author's count: 20, unconfirmed for Forever; a
-- setting), drained by the game itself (Blizzard's stack bar); right arc Power Word: Shield's remaining absorb,
-- yours or another Priest's.
-- REMINDERS (P.Reminders): Power Word: Fortitude missing (Prayer of Fortitude counts), Inner Fire missing.
-- Name IDs: Shadow Word: Pain 589, Devouring Plague 2944, Holy Fire 14914, Inner Fire 588, Power Word: Shield 17/
-- 592/600/3747/6065/6066/10898/10899/10900/10901, Power Word: Fortitude 1243, Prayer of Fortitude 21562 are original
-- Vanilla's, not yet confirmed for Forever (MageProcs' notes say Forever keeps Classic's rank IDs for Mage spells,
-- which makes these likely).

local _, P = ...

local SPELLS = {
  shadowWordPain = { nameIDs = { 589 } },
  devouringPlague = { nameIDs = { 2944 } },
  holyFire = { nameIDs = { 14914 } },
}
local LAYOUT = { row = { "shadowWordPain", "devouringPlague", "holyFire" } }
local ORDER = { "shadowWordPain", "devouringPlague", "holyFire" }

local INNER_FIRE = { 588 }
-- Every rank: another Priest's shield on you may be a rank you don't have.
local POWER_WORD_SHIELD = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }
local REMINDERS = {
  -- warn: the rebuff warning's default, seconds before the buff ends.
  { key = "fortitude", nameIDs = { 1243 }, alsoNameIDs = { 21562 }, warn = 180 },
  { key = "innerFire", nameIDs = INNER_FIRE, warn = 90 },
}
local GOLD = { 1, 0.82, 0.25 }
local SHIELD_BLUE = { 0.6, 0.85, 1 }

local M = {}

function M:BuildReticle()
  local fireName = P.Spells.Name(INNER_FIRE)
  local fireIDs = P.Spells.IDs(fireName)
  local shieldName = P.Spells.Name(POWER_WORD_SHIELD, true)
  local shieldIDs = P.Spells.IDs(shieldName, POWER_WORD_SHIELD)
  local fireOn = P:Get("classes.PRIEST.innerFireReticle.enabled")
  local shieldOn = P:Get("classes.PRIEST.shieldReticle.enabled")
  local signature = table.concat({ tostring(fireOn), tostring(shieldOn),
    tostring(P:Get("classes.PRIEST.innerFireReticle.maxCharges")), tostring(P:Get("reticle.gap")),
    tostring(P:Get("reticle.height")), tostring(P:Get("reticle.width")), tostring(P:Get("reticle.alpha")),
    P.Spells.Signature(fireIDs), P.Spells.Signature(shieldIDs) }, ";")
  if signature == self.reticleSignature then return end
  self.reticleSignature = signature
  P.Reticle.Clear(self)
  if fireOn and next(fireIDs) then
    P.Reticle.StackArc(self, "procable_priest_innerfire", -1, fireIDs, "HELPFUL|PLAYER",
      P:Get("classes.PRIEST.innerFireReticle.maxCharges"), GOLD)
  end
  if shieldOn and shieldName and next(shieldIDs) then
    P.Reticle.AbsorbArc(self, "procable_priest_shield", 1, shieldIDs, "HELPFUL", SHIELD_BLUE, { [shieldName] = true })
  end
end

function M:Build()
  P.Target.Build(self, "PRIEST", SPELLS, LAYOUT)
  self:BuildReticle()
  P.Reminders.Build()
end

function M:OptionsPage(L)
  L:Heading("Target")
  L:Text("A row of your damage-over-time spells that keeps its order and closes up. Yours only, unless "
    .. "\"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "PRIEST", SPELLS, ORDER)
  L:Heading("Reticle")
  L:Text("Arcs beside your character that drain as the buff runs down. Their size and distance are on the Layout "
    .. "page.", "GameFontDisableSmall")
  L:Check((P.SpellName(588) or "Inner Fire") .. " charges (left arc)", nil,
    function() return P:Get("classes.PRIEST.innerFireReticle.enabled") end,
    function(on) P:Set("classes.PRIEST.innerFireReticle.enabled", on); P:BuildClass() end)
  L:Slider("Charges when cast", 1, 40, 1, function() return P:Get("classes.PRIEST.innerFireReticle.maxCharges") end,
    function(v) P:Set("classes.PRIEST.innerFireReticle.maxCharges", v); P:BuildClass() end)
  L:Check((P.SpellName(17) or "Power Word: Shield") .. " (right arc)", "Yours or another Priest's.",
    function() return P:Get("classes.PRIEST.shieldReticle.enabled") end,
    function(on) P:Set("classes.PRIEST.shieldReticle.enabled", on); P:BuildClass() end)
  L:Heading("Reminders")
  P.Reminders.Options(L, "PRIEST", REMINDERS, {
    fortitude = (P.SpellName(1243) or "Power Word: Fortitude") .. " missing",
    innerFire = (P.SpellName(588) or "Inner Fire") .. " missing",
  })
end

function M:Init()
  P.Reminders.Register("PRIEST", REMINDERS)
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Priest"
P:RegisterClass("PRIEST", M)
if P.classFile == "PRIEST" then M:Init() end

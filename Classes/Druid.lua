-- Procable: Druid.
--
-- TARGET AREA (P.Target), in the author's order: one row that keeps its order and closes up (decided 2026-11-27: no
-- fixed places leaving gaps): Faerie Fire (anyone's by default like Curse of the Elements; Forever has no Faerie
-- Fire (Feral), per the author), Demoralizing Roar or a Warrior's Demoralizing Shout ("a very important debuff",
-- higher priority than Lacerate, decided 2026-11-27; one square, see SPELLS), Lacerate, Rip (when both are up, both show),
-- Rake, Moonfire, Insect Swarm.
-- Faerie Fire and a Warrior's Sunder Armor: in original Vanilla they stack (different effects), so Faerie Fire is
-- tracked on its own; not confirmed for Forever.
-- SITUATIONAL AREA: Frenzied Regeneration while it's up. REMINDERS (P.Reminders): Mark of the Wild missing (Gift of
-- the Wild counts), Thorns missing while in Bear Form (per the author: Bear is form 1).
-- Name IDs: the Lacerate list, Rip 1079 and Frenzied Regeneration 22842 are from the author's TellMeWhen Druid profile
-- (Forever IDs); a Warrior's Lacerate in that list never gets in, because your own spells' IDs come only from your
-- spellbook and your own casts (P.Spells). Faerie Fire 770/778/9749/9907, Rake 1822, Moonfire 8921, Insect Swarm
-- 5570, Demoralizing Roar 99, Mark of the Wild 1126, Gift of the Wild 21849, Thorns 467 are original Vanilla's, not
-- yet confirmed for Forever.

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

local FRENZIED_REGENERATION = { 22842 }
local THORNS_FORMS = "classes.DRUID.reminders.thorns.forms."
local REMINDERS = {
  -- warn: the rebuff warning's default, seconds before the buff ends (the author's choice: Thorns about 1.5 minutes).
  { key = "markOfTheWild", nameIDs = { 1126 }, alsoNameIDs = { 21849 }, warn = 180 },
  -- Thorns in the forms you tick (2026-11-28, the author; Bear, Cat and Moonkin by default, Data.lua): the same forms as
  -- the shield's (P.Shield: no form, Bear, Cat, Moonkin; Travel / Aquatic keep the form before them).
  { key = "thorns", nameIDs = { 467 }, warn = 90, condition = function()
    local form = P.Shield.CurrentForm()
    if form == nil then return nil end  -- unknown: Reminders keeps the last answer
    return P:Get(THORNS_FORMS .. form) == true
  end },
}

local M = {}

function M:Build()
  P.Target.Build(self, "DRUID", SPELLS, LAYOUT)

  local size = P:Get("iconSize")
  local name = P.Spells.Name(FRENZIED_REGENERATION)
  local ids = P.Spells.IDs(name)
  local enabled = P:Get("classes.DRUID.frenziedRegeneration.enabled")
  local spacing = P:Get("rowSpacing")
  local signature = table.concat({ tostring(size), tostring(spacing), tostring(enabled), tostring(P:Get("swipe")),
    P.Spells.Signature(ids) }, ";")
  if signature ~= self.selfSignature then
    self.selfSignature = signature
    P.Auras.Clear(self.selfContainer)
    self.selfContainer = nil
    if enabled and next(ids) then
      -- The Situational row's first item (P.Reminders: the row), a place only while it's up.
      local area = P.areas.situational
      self.selfHolder = self.selfHolder or CreateFrame("Frame", nil, area, "DisableUntrustedLayoutScriptsTemplate")
      self.selfHolder:SetSize(1, 1)
      self.selfContainer = P.Auras.AddRowIcon("player", self.selfHolder, "procable_druid_frenzied", "HELPFUL|PLAYER",
        ids, size, spacing)
    end
  end
  P.Reminders.Build()
  local items = {}
  if self.selfContainer then
    items[1] = { anchor = self.selfHolder, edge = { self.selfContainer, "TOPLEFT", 1, 0 },
      active = function() return true end }
  end
  P.Reminders.SetOwnItems(items)
end

function M:OptionsPage(L)
  L:Heading("Target")
  L:Text("A row in this order that closes up. Yours only, unless \"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "DRUID", SPELLS, ORDER)
  L:Heading("Situational")
  L:Check(P.SpellName(FRENZIED_REGENERATION[1]) or "Frenzied Regeneration", nil,
    function() return P:Get("classes.DRUID.frenziedRegeneration.enabled") end,
    function(on) P:Set("classes.DRUID.frenziedRegeneration.enabled", on); P:BuildClass() end)
  L:Heading("Reminders")
  P.Reminders.Options(L, "DRUID", REMINDERS, {
    markOfTheWild = (P.SpellName(1126) or "Mark of the Wild") .. " missing",
    thorns = (P.SpellName(467) or "Thorns") .. " missing",
  })
  L:Text((P.SpellName(467) or "Thorns") .. " missing shows in these forms (in Travel or Aquatic Form: as in the form "
    .. "you came from):", "GameFontDisableSmall")
  for _, form in ipairs(P.Shield.OfferedForms("DRUID")) do
    L:Check(form.label, nil, function() return P:Get(THORNS_FORMS .. form.key) == true end,
      function(on) P:Set(THORNS_FORMS .. form.key, on); P.Reminders.Update() end)
  end
end

function M:Init()
  P.Reminders.Register("DRUID", REMINDERS, 1)  -- Frenzied Regeneration has the first slot
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Druid"
P:RegisterClass("DRUID", M)
if P.classFile == "DRUID" then M:Init() end

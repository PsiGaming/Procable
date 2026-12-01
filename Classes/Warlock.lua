-- Procable: Warlock.
--
-- TARGET AREA (P.Target), in the author's order (2026-11-26), one row that closes up: Curse of the Elements (any
-- Warlock's by default), then your Immolate, Corruption and Bane of Agony (Forever's name for Curse of Agony:
-- ForeverAuras' changelog and Soul Shards Forever's macros). Siphon Life is available but off by default.
-- (Life Tap was in the author's list, but it leaves no buff on Forever (seen in game), so there is nothing to track.)
-- RETICLE (P.Reticle): the shield from your Voidwalker's Sacrifice, as an arc that drains as it absorbs; left of your
-- character by default, or right, or off (2026-11-28, the author); Power Word: Shield's arc takes the other side.
-- REMINDER (P.Reminders): Demon Armor missing (Demon Skin counts, and is what's asked for before Demon Armor).
-- Name IDs: Immolate 348, Corruption 172, Curse of Agony 980, Siphon Life 18265 are from the author's TellMeWhen Warlock
-- profile (Forever IDs). Curse of the Elements: Forever's own IDs (see SPELLS). Demon Armor 706, Demon Skin 687/696
-- and Sacrifice 7812 seen on the author's Warlock (PsiLab, Procable's learned ranks, 2026-11-27); Sacrifice's other
-- ranks 19438/19440/19441/19442/19443 are original Vanilla's, not yet confirmed for Forever.
-- Still to add: Soul Shards.

local _, P = ...

local SPELLS = {
  -- Every rank, because another Warlock's may be higher than yours. Forever's own IDs (not original Vanilla's
  -- 1490/11721/11722, which Forever doesn't have: the option showed its internal key and it was never tracked,
  -- 2026-11-27): 440892 in the author's Warlock's spellbook (PsiLab), ranks 2-4 from bindonforever.com.
  curseOfTheElements = { nameIDs = { 440892, 1311676, 1311677, 1311680 }, anyone = true },
  immolate = { nameIDs = { 348 } },
  corruption = { nameIDs = { 172 } },
  baneOfAgony = { nameIDs = { 980 } },
  siphonLife = { nameIDs = { 18265 }, enabled = false },
}
-- One row that keeps its order and closes up, Curse of the Elements first (decided 2026-11-27: no fixed place
-- leaving a gap when it's not up).
local LAYOUT = {
  row = { "curseOfTheElements", "immolate", "corruption", "baneOfAgony", "siphonLife" },
}
local ORDER = { "curseOfTheElements", "immolate", "corruption", "baneOfAgony", "siphonLife" }

-- The Voidwalker's spell: not in your spellbook (it's your pet's), so its written ranks count.
local SACRIFICE = { 7812, 19438, 19440, 19441, 19442, 19443 }

local DEMON_ARMOR, DEMON_SKIN = 706, 687
local REMINDERS = {
  -- warn: the rebuff warning's default, seconds before the buff ends (the author's choice: Demon Armor about 3 minutes).
  { key = "demonArmor", nameIDs = { DEMON_ARMOR }, alsoNameIDs = { DEMON_SKIN }, warn = 180 },
  { key = "demonSkin", settingKey = "demonArmor", nameIDs = { DEMON_SKIN }, alsoNameIDs = { DEMON_ARMOR }, warn = 180,
    condition = function() return not P.Spells.Knows(P.SpellName(DEMON_ARMOR)) end },
}

local M = {}

-- The Sacrifice arc's side: -1 left, 1 right, or nil when it's off (Shield.lua puts Power Word: Shield opposite).
function M:SacrificeSide()
  if not P:Get("classes.WARLOCK.sacrificeReticle.enabled") then return nil end
  return P:Get("classes.WARLOCK.sacrificeReticle.side") == "right" and 1 or -1
end

function M:BuildReticle()
  local name = P.Spells.Name(SACRIFICE)
  local ids = P.Spells.IDs(name, SACRIFICE)
  local side = self:SacrificeSide()
  local color, alpha = P:Get("classes.WARLOCK.sacrificeReticle.color"), P:Get("classes.WARLOCK.sacrificeReticle.alpha")
  local trackAlpha = P:Get("classes.WARLOCK.sacrificeReticle.trackAlpha")
  local signature = table.concat({ tostring(side), tostring(P:Get("reticle.gap")), tostring(P:Get("reticle.height")),
    tostring(P:Get("reticle.width")), table.concat(color, ","), tostring(alpha), tostring(trackAlpha),
    P.Spells.Signature(ids) }, ";")
  if signature == self.reticleSignature then return end
  self.reticleSignature = signature
  P.Reticle.Clear(self)
  if side and name and next(ids) then
    P.Reticle.AbsorbArc(self, "procable_warlock_sacrifice", side, ids, "HELPFUL|PLAYER", color, alpha, trackAlpha)
  end
end

function M:Build()
  P.Target.Build(self, "WARLOCK", SPELLS, LAYOUT)
  self:BuildReticle()
  P.Reminders.Build()
end

function M:OptionsPage(L)
  L:Heading("Target")
  L:Text("A row in this order that closes up: Curse of the Elements, then your damage-over-time spells. Yours "
    .. "only, unless \"From others\" is on.", "GameFontDisableSmall")
  P.Target.Options(L, "WARLOCK", SPELLS, ORDER)
  L:Heading("Reticle")
  -- Left or right, never both; neither ticked switches it off (2026-11-28, the author). Power Word: Shield's arc
  -- (Shared page) takes the other side.
  local sacrifice = P.SpellName(SACRIFICE[1]) or "Sacrifice"
  local tip = "Your Voidwalker's " .. sacrifice .. " shield as an arc beside your character that drains as it "
    .. "absorbs. Left or right (untick both to switch it off); Power Word: Shield's arc goes on the other side."
  for _, choice in ipairs({ { side = "left", label = "left arc" }, { side = "right", label = "right arc" } }) do
    L:Check(sacrifice .. " shield (" .. choice.label .. ")", tip,
      function()
        return P:Get("classes.WARLOCK.sacrificeReticle.enabled") == true
          and (P:Get("classes.WARLOCK.sacrificeReticle.side") or "left") == choice.side
      end,
      function(on)
        if on then
          P:Set("classes.WARLOCK.sacrificeReticle.side", choice.side)
          P:Set("classes.WARLOCK.sacrificeReticle.enabled", true)
        else
          P:Set("classes.WARLOCK.sacrificeReticle.enabled", false)
        end
        P:BuildClass()
      end)
  end
  L:ArcLook("classes.WARLOCK.sacrificeReticle")  L:Heading("Reminders")
  P.Reminders.Options(L, "WARLOCK", { REMINDERS[1] },
    { demonArmor = (P.SpellName(DEMON_ARMOR) or "Demon Armor") .. " missing" })
  L:Text("Coming next: Soul Shards.", "GameFontDisableSmall")
end

function M:Init()
  P.Reminders.Register("WARLOCK", REMINDERS)
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Warlock"
P:RegisterClass("WARLOCK", M)
if P.classFile == "WARLOCK" then M:Init() end

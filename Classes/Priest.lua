-- Procable: Priest.
--
-- TARGET AREA (P.Target): a row of your Shadow Word: Pain, Devouring Plague, Vampiric Embrace, Shadow Weaving (its
-- stacks) and Holy Fire (its burn) that keeps its order and closes up. Yours only, unless a spell's "anyone's"
-- setting is on.
-- RETICLE (P.Reticle): left arc Inner Fire's charges (20: Forever's tables' ProcCharges for every rank, wago.tools
-- wowf; a setting), drained by the game itself (Blizzard's stack bar); its colour and opacity are settings. Right arc:
-- Power Word: Shield, every class's now (Shield.lua).
-- REMINDERS (P.Reminders): Power Word: Fortitude missing (Prayer of Fortitude counts), Inner Fire missing,
-- Shadowform missing (Shadow), Divine Spirit missing (Prayer of Spirit counts), each only if you know the spell.
-- CROWD CONTROL (CrowdControl.lua): Psychic Scream, Shackle Undead, Mind Control, Chastise, Confounding Flash,
-- Silence; slows: Mind Flay.
-- Name IDs: Shadow Word: Pain 589, Devouring Plague 2944, Holy Fire 14914, Inner Fire 588, Power Word: Shield 17/
-- 592/600/3747/6065/6066/10898/10899/10900/10901, Power Word: Fortitude 1243, Prayer of Fortitude 21562 are original
-- Vanilla's, not yet confirmed for Forever (MageProcs' notes say Forever keeps Classic's rank IDs for Mage spells,
-- which makes these likely).

local _, P = ...

-- Which spells and their order: Method's Forever Shadow Priest guide (rotation and talents pages: keep Shadow Word: Pain and Devouring Plague up, Vampiric Embrace when its healing matters;
-- Shadow Weaving now only boosts your own damage) and Holy Fire for Holy / Discipline (Method's Holy guide names no
-- damage spells). IDs and effects from the game client's tables (wago.tools, product wowf): every one puts its
-- debuff on the target (Apply Aura, enemy target). Shadow Word: Death on Forever is damage only (no aura): nothing to
-- show. Shadow Weaving's debuff (15258, stacking, 15 s) comes from a passive talent (15257) and isn't a spell in your
-- spellbook, so its written ID counts (listIDs); the stack count shows on the icon.
local SPELLS = {
  shadowWordPain = { nameIDs = { 589 } },
  devouringPlague = { nameIDs = { 2944 } },
  vampiricEmbrace = { nameIDs = { 15286 } },
  shadowWeaving = { nameIDs = { 15258 }, listIDs = true, knownID = 15257 },  -- 15257: the talent
  holyFire = { nameIDs = { 14914 } },
}
local ORDER = { "shadowWordPain", "devouringPlague", "vampiricEmbrace", "shadowWeaving", "holyFire" }
local LAYOUT = { row = ORDER }

local INNER_FIRE = { 588 }
-- THE SITUATIONAL ROW's items (P.Reminders), the default list first, in priority order (right to left):
-- Fortitude, Inner Fire, Divine Spirit, then Shadowform (casting Divine Spirit may take you out of Shadowform).
-- Every item can be limited to forms (no form, Shadowform). Then what the player may add (the Situational editor),
-- from the game client's tables (plan/tools/wago/selfbuffs.py; racial buffs only show for those who have them).
local REMINDERS = {
  -- warn: the rebuff warning's default, seconds before the buff ends.
  -- Buffs another Priest may cast on you have every rank written, not only rank 1 (see Reminders.lua), from the game
  -- client's tables (wago.tools, product wowf), ranked copies from other sources included.
  { key = "fortitude", default = true, nameIDs = { 1243, 1244, 1245, 2791, 10937, 10938, 23947, 23948 },
    alsoNameIDs = { 21562, 21564, 450086 }, warn = 180 },
  -- Inner Fire: when it shows is a setting (in combat and 10 s after, or also out of combat outside rest areas), and
  -- in dungeons and raids a rule of its own can replace it (out of combat only by default: mid-pull a healer's mana
  -- goes to heals; or in combat only, or always).
  { key = "innerFire", default = true, special = true, nameIDs = INNER_FIRE, warn = 90, afterCombat = 10,
    settingsHint = "The Inner Fire section on this page: when it shows, and its rules in dungeons and raids.",
    when = function()
      local path = "classes.PRIEST.reminders.innerFire."
      if P.Reminders.InInstance() and P:Get(path .. "dungeonRules") then return P:Get(path .. "dungeonWhen") or "out" end
      return P:Get(path .. "when") == "outside" and "outside" or "combat"
    end },
  -- Discipline talent, 60 minutes on Forever (Method: on everyone with a mana bar); Prayer of Spirit counts.
  { key = "divineSpirit", default = true, nameIDs = { 14752, 14818, 14819, 27841, 16875 },
    alsoNameIDs = { 27681 }, warn = 180 },
  -- Shadow (talent; Method: Shadowform halves your Shadow spells' cost): only Priests who have it (known spell); no
  -- end, so no rebuff warning. In combat and for 10 s after it by default.
  { key = "shadowform", default = true, nameIDs = { 15473 }, warn = 0, defaultWhen = "delay", defaultDelay = 10 },
  { key = "renew", show = "up", nameIDs = { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 } },
  { key = "fade", show = "up", nameIDs = { 586 } },
  { key = "innerFocus", show = "up", nameIDs = { 14751 } },
  { key = "powerInfusion", show = "up", nameIDs = { 10060 }, upAnyone = true },
  { key = "fearWard", nameIDs = { 6346 } },
  { key = "shadowProtection", nameIDs = { 976, 10957, 10958, 16874 }, alsoNameIDs = { 27683 } },
  { key = "shadowguard", nameIDs = { 18137 } },
  { key = "touchOfWeakness", nameIDs = { 2652 } },
  { key = "elunesGrace", show = "up", nameIDs = { 2651 } },
  { key = "feedback", show = "up", nameIDs = { 13896 } },
  { key = "levitate", show = "up", nameIDs = { 1706 } },
}
local M = {}

-- Power Word: Shield's arc is every class's (Shield.lua); the Priest keeps Inner Fire's.
function M:BuildReticle()
  local fireName = P.Spells.Name(INNER_FIRE)
  local fireIDs = P.Spells.IDs(fireName)
  local fireOn = P:Get("classes.PRIEST.innerFireReticle.enabled")
  local color, alpha = P:Get("classes.PRIEST.innerFireReticle.color"), P:Get("classes.PRIEST.innerFireReticle.alpha")
  local trackAlpha = P:Get("classes.PRIEST.innerFireReticle.trackAlpha")
  local signature = table.concat({ tostring(fireOn), tostring(P:Get("classes.PRIEST.innerFireReticle.maxCharges")),
    tostring(P:Get("reticle.gap")), tostring(P:Get("reticle.height")), tostring(P:Get("reticle.width")),
    table.concat(color, ","), tostring(alpha), tostring(trackAlpha), P.Spells.Signature(fireIDs) }, ";")
  if signature == self.reticleSignature then return end
  self.reticleSignature = signature
  P.Reticle.Clear(self)
  if fireOn and next(fireIDs) then
    P.Reticle.StackArc(self, "procable_priest_innerfire", -1, fireIDs, "HELPFUL|PLAYER",
      P:Get("classes.PRIEST.innerFireReticle.maxCharges"), color, alpha, trackAlpha)
  end
end

function M:Build()
  P.Target.Build(self, "PRIEST", SPELLS, LAYOUT)
  self:BuildReticle()
  P.Reminders.Build()
end

function M:OptionsPage(L)
  P.Editor.Options(L)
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
  L:ArcLook("classes.PRIEST.innerFireReticle")
  -- Inner Fire's rules: everywhere, then dungeons and raids on their own (it and its countdown).
  local innerFire = P.SpellName(588) or "Inner Fire"
  local path = "classes.PRIEST.reminders.innerFire."
  L:Heading(innerFire .. ": when it shows")
  L:Choice(innerFire .. " shows", {
    { key = "combat", label = "In combat only" },
    { key = "outside", label = "Outside rest areas" },
  }, function() return P:Get(path .. "when") or "combat" end,
    function(key) P:Set(path .. "when", key); P.Reminders.Update() end)
  L:Text("In combat only: in a fight and 10 seconds after it. Outside rest areas: also out of combat, but not in "
    .. "cities, inns or at a campfire.", "GameFontDisableSmall")
  L:Check("Different rules in dungeons and raids", "In a dungeon or raid, the choice below replaces the one above. "
    .. "Out of combat only by default: mid-pull your mana goes to heals; you're reminded once the pull is over.",
    function() return P:Get(path .. "dungeonRules") == true end,
    function(on) P:Set(path .. "dungeonRules", on); P.Reminders.Update() end)
  local dungeonChoice = L:Choice("In dungeons and raids", {
    { key = "out", label = "Out of combat only" },
    { key = "combat", label = "In combat only" },
    { key = "always", label = "Always" },
  }, function() return P:Get(path .. "dungeonWhen") or "out" end,
    function(key) P:Set(path .. "dungeonWhen", key); P.Reminders.Update() end)
  L:OnRefresh(function()
    if dungeonChoice and dungeonChoice.SetEnabled then dungeonChoice:SetEnabled(P:Get(path .. "dungeonRules") == true) end
  end)
end

function M:Init()
  P.Reminders.Register("PRIEST", REMINDERS)
  P:On("SPELLS_CHANGED", function() P:BuildClass() end)
end

M.title = "Priest"
P:RegisterClass("PRIEST", M)
if P.classFile == "PRIEST" then M:Init() end

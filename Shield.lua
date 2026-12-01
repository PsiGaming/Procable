-- Procable: Power Word: Shield on you, for every class (decided 2026-11-27): an absorb arc (P.Reticle) that drains
-- as the shield soaks damage, from any Priest's shield. Right of your character; on a Warlock opposite the
-- Voidwalker's Sacrifice arc, whose side the Warlock page sets (left by default; 2026-11-28, the author).
--
-- When it shows (the author's design, 2026-11-27):
--   * All on the Shared options page (2026-11-28): "Show it on every class" (on by default), its colour and opacity;
--   * and for your class: Default (follow that), Always on, Always off, or Custom: ticked specs and, for
--     classes with forms (Druid; a Priest's Shadowform), ticked forms; Custom shows the arc when the current spec
--     OR the current form is ticked (the author's choice).
-- Specs are talent trees by position, the one with the most points (P.Spells.SpecIndex). Forms: the game's
-- shapeshift form index (readable in combat) mapped to a form by its spell, the map made out of combat.
-- The game builds the arc out of combat; whether it shows is our own holder's opacity, fine in combat.
-- Known limit (P.Reticle): the game gives one total for all absorbs on you, so with Sacrifice and Power Word:
-- Shield both up the two arcs show the same total.

local _, P = ...

local S = {}
P.Shield = S

-- Every rank: another Priest's shield on you may be a rank you don't have.
local POWER_WORD_SHIELD = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }
local MODES = { "default", "on", "off", "custom" }
local MODE_LABELS = { default = "Default (as above)", on = "Always on", off = "Always off", custom = "Custom" }

-- Talent trees by position (Forever's order: the Paladin's in game, PsiLab 2026-11-23; all five confirmed by the
-- author, 2026-11-27).
local SPECS = {
  PALADIN = { "Holy", "Protection", "Retribution" },
  PRIEST = { "Discipline", "Holy", "Shadow" },
  DRUID = { "Balance", "Feral Combat", "Restoration" },
  WARLOCK = { "Affliction", "Demonology", "Destruction" },
  HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
  MAGE = { "Arcane", "Fire", "Frost" },  -- confirmed by the author ("pretty sure"), 2026-11-28
}
-- Forms by key: the spells that put you in them (every rank or version). "none": no form. `inherit`: not offered
-- (2026-11-28, the author: no point choosing them); in them the arc does what the form you came from says (Bear ->
-- Travel keeps showing it when Bear is ticked). A form Procable doesn't know does the same.
local FORMS = {
  DRUID = {
    { key = "none", label = "No form (caster)" },
    { key = "bear", ids = { 5487, 9634 } },
    { key = "cat", ids = { 768 } },
    { key = "moonkin", ids = { 24858 } },
    { key = "travel", ids = { 783 }, inherit = true },
    { key = "aquatic", ids = { 1066 }, inherit = true },
  },
  PRIEST = {
    { key = "none", label = "No form" },
    { key = "shadowform", ids = { 15473 } },
  },
}

local state = {}  -- the module's reticle state (P.Reticle) and holder
local formByIndex = {}  -- shapeshift form index -> form key, made out of combat

local function Path(classFile, field) return "classes." .. classFile .. ".shield." .. field end

function S.Mode(classFile)
  return P:Get(Path(classFile, "mode")) or "default"
end

local function FormLabel(form)
  if form.label then return form.label end
  return P.SpellName(form.ids[1]) or form.key
end

-- Out of combat: which form each shapeshift index is.
local function MapForms()
  wipe(formByIndex)
  local forms = FORMS[P.classFile]
  if not forms or not GetNumShapeshiftForms then return end
  local byID = {}
  for _, form in ipairs(forms) do
    for _, id in ipairs(form.ids or {}) do byID[id] = form.key end
  end
  for index = 1, GetNumShapeshiftForms() or 0 do
    local ok, _, _, _, spellID = pcall(GetShapeshiftFormInfo, index)
    if ok and type(spellID) == "number" and not P.IsSecret(spellID) then formByIndex[index] = byID[spellID] end
  end
end

local inherited = {}  -- form keys that take the previous form's answer
for _, forms in pairs(FORMS) do
  for _, form in ipairs(forms) do if form.inherit then inherited[form.key] = true end end
end
local lastForm  -- the last form that isn't inherited

local function CurrentForm()
  if not GetShapeshiftForm then return lastForm end
  if next(formByIndex) == nil and not P.InCombat() then MapForms() end  -- asked before the first build
  local ok, index = pcall(GetShapeshiftForm)
  if not ok or P.IsSecret(index) then return lastForm end
  local key = index == 0 and "none" or formByIndex[index]
  if key == nil or inherited[key] then return lastForm end
  lastForm = key
  return key
end

-- Shared with other per-form settings (2026-11-28: the Druid's Thorns reminder): the current form's key ("none",
-- "bear", ...; Travel / Aquatic give the form before them; nil when not known yet), and the forms offered.
S.CurrentForm = CurrentForm

function S.OfferedForms(classFile)
  local out = {}
  for _, form in ipairs(FORMS[classFile] or {}) do
    if not form.inherit then out[#out + 1] = { key = form.key, label = FormLabel(form) } end
  end
  return out
end

-- Whether the arc should show now.
function S.Wanted()
  local classFile = P.classFile
  local mode = S.Mode(classFile)
  if mode == "on" then return true end
  if mode == "off" then return false end
  if mode == "default" then return P:Get("shieldArc.enabled") == true end
  local spec = P.Spells.SpecIndex()
  if spec and P:Get(Path(classFile, "specs." .. spec)) then return true end
  local form = FORMS[classFile] and CurrentForm()
  return form ~= nil and P:Get(Path(classFile, "forms." .. form)) == true
end

-- Whether it can ever show with these settings (no arc is built otherwise).
local function Possible()
  local mode = S.Mode(P.classFile)
  if mode == "off" then return false end
  if mode == "default" then return P:Get("shieldArc.enabled") == true end
  return true
end

function S.Update()
  if state.reticleHolder then state.reticleHolder:SetAlpha(S.Wanted() and 1 or 0) end
end

-- Out of combat (from P:BuildClass).
function S.Build()
  if P.InCombat() then return end
  MapForms()
  local name = P.Spells.Name(POWER_WORD_SHIELD, true)
  local ids = P.Spells.IDs(name, POWER_WORD_SHIELD)
  local color, alpha, trackAlpha = P:Get("shieldArc.color"), P:Get("shieldArc.alpha"), P:Get("shieldArc.trackAlpha")
  -- Right of you; on a Warlock the side opposite the Sacrifice arc (left by default, so this one right), right when
  -- Sacrifice's arc is off (2026-11-28, the author).
  local side = 1
  local module = P:ClassModule()
  if P.classFile == "WARLOCK" and module and module.SacrificeSide then side = -(module:SacrificeSide() or -1) end
  local possible = Possible() and name ~= nil and next(ids) ~= nil
  local signature = table.concat({ tostring(possible), tostring(side), table.concat(color, ","), tostring(alpha),
    tostring(trackAlpha),
    tostring(P:Get("reticle.gap")), tostring(P:Get("reticle.height")), tostring(P:Get("reticle.width")),
    P.Spells.Signature(ids) }, ";")
  if signature ~= state.signature then
    state.signature = signature
    P.Reticle.Clear(state)
    if possible then
      P.Reticle.AbsorbArc(state, "procable_shield_pws", side, ids, "HELPFUL", color, alpha, trackAlpha)
      P:Track("reticle", "powerWordShield", ids)
    end
  end
  S.Update()
end

P:On("UPDATE_SHAPESHIFT_FORM", function() S.Update() end)
P:On("UPDATE_SHAPESHIFT_FORMS", function() if not P.InCombat() then MapForms() end; S.Update() end)
P:On("TRAIT_CONFIG_UPDATED", function() S.Update() end)
P:On("PLAYER_ENTERING_WORLD", function() S.Update() end)

-- The Shared page's section (2026-11-28, the author: the whole setup in one place): the setting every class
-- follows by default, the arc's look, then your class's own choice.
function S.Options(L, classFile)
  L:Heading(P.SpellName(17) or "Power Word: Shield")
  L:Text("An arc beside your character that drains as a Priest's shield on you absorbs damage (right of you; on "
    .. "a Warlock opposite the Sacrifice arc, set on the Warlock page).", "GameFontDisableSmall")
  L:Check("Show it on every class", "What every class does on \"Default\" below.",
    function() return P:Get("shieldArc.enabled") end,
    function(on) P:Set("shieldArc.enabled", on); P:BuildClass() end)
  L:ArcLook("shieldArc")
  local module = P:ClassModule()
  if not (classFile and SPECS[classFile] and module) then return end
  L:Heading("This class: " .. (module.title or classFile))
  local choices = {}
  for _, mode in ipairs(MODES) do choices[#choices + 1] = { key = mode, label = MODE_LABELS[mode] } end
  L:Choice("Show", choices, function() return S.Mode(classFile) end, function(mode)
    P:Set(Path(classFile, "mode"), mode)
    P:BuildClass()
  end)
  L:Text("Custom: shown in a ticked spec or a ticked form.", "GameFontDisableSmall")
  -- Specs left, forms right (2026-11-28, the author: two columns).
  local specs, forms = SPECS[classFile] or {}, {}
  for _, form in ipairs(FORMS[classFile] or {}) do
    if not form.inherit then forms[#forms + 1] = form end
  end
  local FORM_COLUMN = 220
  if #forms > 0 then
    L:ColumnHeads("Spec", "Form", "In a form not listed here (Travel or Aquatic Form) the arc does what the form "
      .. "you came from says.", FORM_COLUMN)
  end
  local boxes = {}
  for row = 1, math.max(#specs, #forms) do
    if specs[row] then
      boxes[#boxes + 1] = L:Check(specs[row], "Your spec: the talent tree with the most points.",
        function() return P:Get(Path(classFile, "specs." .. row)) end,
        function(on) P:Set(Path(classFile, "specs." .. row), on or nil); P:BuildClass() end)
    end
    local form = forms[row]
    if form then
      boxes[#boxes + 1] = L:Check(FormLabel(form), nil,
        function() return P:Get(Path(classFile, "forms." .. form.key)) end,
        function(on) P:Set(Path(classFile, "forms." .. form.key), on or nil); P:BuildClass() end,
        FORM_COLUMN, specs[row] == nil)
    end
  end
  L:OnRefresh(function()
    local custom = S.Mode(classFile) == "custom"
    for _, box in ipairs(boxes) do
      box:SetEnabled(custom)
      box.Text:SetFontObject(custom and "GameFontHighlight" or "GameFontDisable")
    end
  end)
end

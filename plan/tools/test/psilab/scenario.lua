local lab = NS
local function fire(event, ...) for _, f in ipairs(REGISTERED) do if rawget(f, "events")[event] then FIRE(f, "OnEvent", event, ...) end end end
-- viewers with one item each
local item = CreateFrame("Frame"); item.Cooldown = CreateFrame("Cooldown"); item.Bar = CreateFrame("StatusBar")
for _, n in ipairs({ "EssentialCooldownViewer", "BuffIconCooldownViewer" }) do local v = CreateFrame("Frame", n); v.items = { item } end
fire("ADDON_LOADED", "PsiLab")
fire("PLAYER_LOGIN")
RUNTIMERS()
print("errors after login:", #lab.db.errors); for _, e in ipairs(lab.db.errors) do print("  ", e) end
print("modules:", table.concat(lab.moduleOrder, ","))
print("blizzard categories:", SETTINGS, "subcategories:", table.concat(SUBCATS or {}, ","))
-- settings window
local okS, errS = pcall(SlashCmdList.PSILAB, "settings"); print("settings call:", okS, errS)
local w = _G.PsiLabOptions
print("window shown:", w.shown, "entries:", #w.entries, "page1 shown:", w.entries[1].page.shown, "page2 shown:", w.entries[2].page.shown)
-- switch to page 2 via nav button click: find button scripts on nav children: emulate by calling SelectPage through entries
-- (nav buttons are frames whose OnClick was set; find them)
for _, f in ipairs(FRAMES) do if f.kind == "Button" and f.scripts.OnClick and not rawget(f, "template") then f.scripts.OnClick(f) end end
print("after clicking nav buttons, selected:", w.selected)
-- module checkbox toggles
local boxes = 0
for _, f in ipairs(FRAMES) do if f.template == "UICheckButtonTemplate" then boxes = boxes + 1 end end
print("checkboxes built:", boxes, "(3 modules x 2 places)")
-- fight
INCOMBAT = true
fire("PLAYER_REGEN_DISABLED")
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 5782)
fire("UNIT_SPELLCAST_SUCCEEDED", SECRET, "guid", 5782)
fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
item.Cooldown:SetCooldownFromDurationObject({})
item:SetAuraInstanceInfo()
RUNTIMERS()
INCOMBAT = false
fire("PLAYER_REGEN_ENABLED")
SlashCmdList.PSILAB("pro")
local c = lab.modules.Procable.data.characters["Tester - Testrealm"]
local fight = c.fights[1]; print("errors so far:", #lab.db.errors); for _, e in ipairs(lab.db.errors) do print("  ", e) end; for k in pairs(fight) do print("  fight key", k) end
print("fight: casts", fight.casts, "plates added", fight.plateEvents.added, "combatLog reader exists", tostring(fight.combatLog.exists), "combat log (un)registered", CLEU_TOUCHED or 0)
print("probe power secret:", tostring(fight.probe.power.secret), "range secret:", tostring(fight.probe.spellInRange.secret), "instances probed:", #fight.probe.playerAurasByInstance)
print("probe target debuff 1:", type(fight.probe.targetDebuffs.list[1]) == "table" and fight.probe.targetDebuffs.list[1].spellId)
print("viewer calls in combat:", fight.viewerCallsAfter.combat and fight.viewerCallsAfter.combat["Cooldown:SetCooldownFromDurationObject"], fight.viewerCallsAfter.combat and fight.viewerCallsAfter.combat.SetAuraInstanceInfo)
print("profiler PsiLab recent:", fight.profiler.addons.PsiLab.RecentAverageTime.values[1], "PSC:", fight.profiler.addons.PallySealCooldowns.RecentAverageTime.values[1])
print("casts:", #c.casts, "first:", c.casts[1].spellID, c.casts[1].inCombat, "secret units:", lab.modules.Procable.data.secretCastUnits)
print("catalogue TrackedBuff entries:", #c.catalogue.categories.TrackedBuff.entries, "name:", c.catalogue.categories.TrackedBuff.entries[1].name, "known:", tostring(c.catalogue.categories.TrackedBuff.entries[2].info.isKnown))
print("talents:", c.talents.trees[3].name, c.talents.trees[3].points)
print("aura charges:", c.playerAuras.list[1].applications, "slash clashes:", c.slashClashes.SLASH_SOMEPRO1)
print("errors:", #lab.db.errors) for _, e in ipairs(lab.db.errors) do print("  ", e) end

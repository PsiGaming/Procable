# Procable: work log

What was done and released when. Newest first. The current design is in `DESIGN.md`; this file is history.

## 2026-12-30: `0.1-test.24` published (the Druid's Eclipse arc, a new default row)

**Released:** `v0.1-test.24` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.

- **Eclipse as a segmented left arc** with a timer arc and a countdown number (DESIGN.md "Druid"; `R.SegmentArc`, new textures from `make_arcs.py`). Colours from the Eclipse icon (file 236151): its disc's dark turquoise brightened, its rim's silver-blue for the timer.
- **A size per Situational icon** (50-200 %, DESIGN.md §11c), added the same day by publishing test.24 again under the same name (the author: nobody runs it yet).
- **The Druid's default row**: Frenzied Regeneration, Barkskin, Omen of Clarity, Mark of the Wild, Thorns, Tracking.
- Debug companion: no more `layout` entries for "while up" items (Eclipse had filled a third of them).
- **The 2026-12-29 debug file** (test.23): no errors since the update, 0 refused shield arc writes in 146 fights, no refused row moves; Eclipse and Omen of Clarity seen working by the author; Gift of the Wild (both ranks) and rank 7 Mark of the Wild recognized; flights recorded. Not covered: Tracking, the Well Fed reminder, deaths. Some login builds take 70-175 ms, already so before test.23.

## 2026-12-29: `0.1-test.23` published (Tracking, Well Fed, every buff rank, hidden while dead)

**Released:** `v0.1-test.23` (GitHub pre-release; the author named it, there is no test.22). Tested with stubbed WoW functions only; **not yet seen in game** at release.

- **Tracking and Well Fed**: items every class has (DESIGN.md §11 "Items every class has"), the new "when" choice "Out of combat, not in rest areas", "Only in dungeons and raids".
- **Every rank of others' buffs written**: in a battleground another Druid's level 60 Mark of the Wild didn't count, the reminder stayed up all game. Suspected: ranks can't be learned there because buffs are hidden out of combat too. Also Thorns, Fortitude, Divine Spirit, Shadow Protection, Arcane Intellect.
- **Druid**: Omen of Clarity (Clearcasting) and Eclipse in the Add list.
- **The Situational area hides while dead or a ghost**, by opacity (flights too now); the seal's sounds stay silent meanwhile.
- The author: the Situational editor works as intended, no major issues noticed.
- Tests: new scenarios `ranks.lua` (DRUID, PRIEST) and `shared.lua` (every class); `seal.lua` covers death.

## 2026-12-18: `0.1-test.21e` published (Procable's own sounds, the reset asks first)

**Released:** `v0.1-test.21e` (GitHub pre-release; the author's name: "d" skipped). Tested with stubbed WoW functions only; **not yet seen in game** at release.

- **The author's 2026-12-18 session** (game build 71542, was 71346): the seal's default sounds were Blizzard's Ready check / Raid warning, not Glass ping / Double chime: the old defaults were played from Pally Seal Cooldowns' folder only when Procable found it installed, else silently Blizzard's. The author: no run-time dependency on any other addon (only MageProcs / Huntard are looked for, to turn Procable off). Now Procable ships all 32 of Pally Seal Cooldowns v0.1.31's sound files (`Media/Sounds/`, its MIT notice in `LICENSE.md`; identical to v0.1.27's) and its extra Blizzard sounds (each checked in Forever's `SoundKitConstants.lua`); LibSharedMedia's sounds stay as extra choices, never a default (removed in the first upload by mistake: the author uses them; restored, and 21e re-uploaded under the same name on the author's request); "Level up" removed (`LEVELUPSOUND` plays nothing on Forever, confirmed in game by the author); a saved sound no longer on offer shows and plays as Default; long dropdowns scroll (`SetScrollMode`). Test stubs' `SOUNDKIT` matches Forever's file (no `LEVELUPSOUND`).
- **The reset asks first** (the author reset by accident: the double click was too easy): Procable's own dialog, "Reset" / "Cancel" (no other confirmation in Procable to match). `editor.lua` checks Cancel, Reset and closing.
- Confirmed in game by the author: the seal's sounds in every fight of three Scarlet Monastery runs (2026-12-15); a Druid's Regrowth added with its own opacity, and dragging on the bar (2026-12-14).

## 2026-12-14: `0.1-test.21c` published (the seal's "missing" sound follows its display, "Always")

**Released:** `v0.1-test.21c` (GitHub pre-release; the author's name: "b" skipped). Tested with stubbed WoW functions only; **not yet seen in game** at release.

- The author's in-game check: the options' Test button plays the "missing" sound fine, and the 2026-12-14 debug file shows 10 of 17 seals running out after their fight (the target usually dead by then), where that sound stayed silent (combat only). Now it plays whenever the seal is on screen, like the "about to run out" one: in a fight, in the wait after it ("In combat, then a delay"), outside rest areas. The sound setting's label is "Missing" (was "Missing in combat"). `editor.lua` checks the wait after a fight, "in combat only" and a wait shorter than the seal.
- "Track your seal" gains **Always (cities and inns too)** (the author: a way to try the sounds in a city, no fight needed; the seal already understood "always" through "Default"). `editor.lua`: a seal cast in a city on "Always" plays both sounds.
- The Warlock fix confirmed in game (the 2026-12-14b debug file).

## 2026-12-14: `0.1-test.21a` published (Warlock fix, editor changes)

**Released:** `v0.1-test.21a` (GitHub pre-release; the author's name for this fix release). Tested with stubbed WoW functions only; **not yet seen in game** at release.

From the author's test of test.21 (Paladin and Druid fine as is; a Warlock froze) and the 2026-12-14 debug file:
- **Fixed: Warlocks froze the game** (stack overflows, `Data.lua:104` on `UNIT_AURA`, `Auras.lua:29` in the build; a regression of test.21). Its armor item's two choices each counted both armors' IDs, so Demon Armor on you matched both: the buff scan learned it as each choice in turn, every scan a "new" choice, every new choice a rebuild that scanned again. Each choice now has its own IDs (the item counts both together anyway), the scan settles one choice per item, and a rebuild started by a scan never starts another. `editor.lua` reproduces it (WARLOCK, both armors known, Demon Armor on: test.21's code overflowed, the fix doesn't).
- **The seal's "missing" sound**: the debug file shows it played exactly when the seal ran out in combat (7 of 7 with their cast in the log: 30.0 s after it), so the timing is right, yet the author never hears it. Not found from the files (the Pally Seal Cooldowns file "DoubleChime.wav" exists in its v0.1.27 and v0.1.31; Forever has `SOUNDKIT.RAID_WARNING` 8959). Now `sound` entries record which sound, whether the game said it would play it (`PlaySoundFile` / `PlaySound`'s willPlay), and a file the game won't play falls back to Blizzard's sound for the kind (missing: Raid warning; refresh: Ready check).
- **Editor** (the author): "Reset this bar to its defaults" (the list and every item's settings; click twice), right-clicking the same icon again closes its panel, "+" again closes the Add list, special items marked by a gold line under the icon instead of a yellow border.

## 2026-12-11: `0.1-test.21` published (the Situational editor, seal sounds, seal delay the default)

**Released:** `v0.1-test.21` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release. A separate commit before it, "Comment cleanup" (no version): dates and "the author" out of code comments, plan docs no longer pointing at private notes.

- **The Situational editor** (DESIGN.md §11c; the author moved customization ahead of finishing classes): every class's Situational items are one list the player edits on the class page: a bar of 20 px icons (drag to reorder, right-click for the item's settings, "+" adds from the class's list, "Reset to the default list"); per item on / off, show while up / when missing / both, rebuff warning, when it shows (with the after-combat delay), forms (Druid, Priest), opacity; "Default" follows the Situational area's own opacity, "when" and delay (Layout page; "Hide in rest areas" folded into it). Special items marked gold. Edit mode (unlocked) shows previews. The Add lists come from the game client's tables (`plan/tools/wago/selfbuffs.py`; e.g. the Druid's Regrowth, the Mage's Mana Shield).
- **Seal sounds** (from the author's 2026-12-11 debug file: 22 of 31 seal warnings fell after the fight, in the delay window, where the sound was cancelled): the "about to run out" sound now plays whenever the seal is on screen; the "missing" one stays combat-only. Debug: `sound` entries.
- **Paladin: "In combat, then a delay" is the default** for "Track your seal" (2026-12-01, the author, after trying it in test.20). The seal's choices gained "Default" (the area's), its delay and missing opacity default to the area's.
- Before / after: every scenario's output for all six classes was saved first and compared after; every difference explained (new item names: Divine Shield, Frenzied Regeneration, Demon Armor / Skin merged; positions identical in `row.lua`). Two bugs found and fixed on the way (the seal's frame anywhere but first; the swipe setting not rebuilding row icons).
- **A public changelog** (the author): `CHANGELOG.md` (every version since test.04, from the releases' notes; in the zip), and the release notes now carry the two versions before, since WowUp shows the newest release's notes as its changelog (BRIEF.md "Changelog"). Added to test.21 after its first upload (the release replaced under the same name, before the author installed it, at the author's request).
- Tests: new `editor.lua` (any class: list, Add list, panels, move / remove / add / reset, edit mode; DRUID: Regrowth added, moved, "both", forms, when / delay, opacities; PALADIN: the seal moved and removed, its sounds in the delay window); `row.lua`, `debug.lua`, `seal.lua`, `paladin.lua` follow the new structure.

## 2026-11-30: `0.1-test.20` published (major CC slots, seal size and delay, depleted opacity, areas at 80 %)

**Released:** `v0.1-test.20` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.

- **"Depleted opacity"** for every arc (Power Word: Shield, Inner Fire, Sacrifice), beside its colour and opacity: the dark arc behind the colour where the arc has drained. Default 35 %, the earlier fixed value.
- **Every area's default opacity is 80 %** (was 90 %). Only players who never changed an area's opacity see the change.
- **Hard CC: three fixed slots** (primary, secondary, tertiary, right to left) so two different CCs on two enemies no longer cover each other. Each spell has a default slot (the author's primaries: Polymorph, Fear, Freezing Trap, Hammer of Justice, Entangling Roots, Psychic Scream), changeable per spell on the class page (one dropdown per spell: its slot or off, in place of the checkbox). Handing slots out as CCs land ("next free slot") was the author's first idea; it can't work: Procable can't tell in combat when a CC lands or ends. **Silence** moved to the soft CC (Slows) area. Soft CC keeps one slot. DESIGN.md §13.
- **Paladin: "In combat, then a delay"** in "Track your seal" (the author): the seal shows in combat and stays after a fight for "Delay after combat" seconds (45 by default); a seal cast in that time or a new fight restarts the wait. `seal.lua` checks it.
- **Paladin: "Active seal size"** (the author): the seal's own icon while it's up at 25-100 % of its place, centred (default 100 %); with "Active seal opacity" it can be small and faint. The countdown stays full size. `seal.lua` checks it. (The author confirmed test.18's seal dropdown and opacities work in game, 2026-11-30.)
- **The CC areas are labelled "Major CC" and "Minor CC"** (the author; were "Crowd control" / "Slows"): layout boxes, Layout page, class page headings, README. Keys unchanged (`cc` / `slows`), so nothing saved is lost.
- Tests: `cc.lua` prints each slot's spells and spot, and moves / turns off the primary spell from the class page's setting.

## 2026-11-30: `0.1-test.19` published (MageProcs and Huntard detection)

**Released:** `v0.1-test.19` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.

- **Companion addons** (the author): on a Mage with MageProcs loaded, or a Hunter with Huntard, Procable is off on that character: nothing built, every event unregistered, no debug companion, unlocking refused; the options stay open, the class page says why and has "Enable Procable while ... is active" (applies after a reload), the other pages are greyed with a "Go to the <class> page" button. DESIGN.md §9b.
- The per-feature switches the author asked about already exist (each reminder, crowd-control spell, slow, target debuff; the Power Word: Shield arc per class). Procable's Mage has no barrier arc.
- Tests: new scenario `companion.lua` (MAGE, HUNTER; `WITH=1` for the switch on; other classes ignore both addons).

## 2026-11-30: `0.1-test.18` published (Paladin seal options, Situational area hidden on flights)

**Released:** `v0.1-test.18` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.

From the author's test of test.17 (two debug files, 2026-11-29 and -30, no errors; shield arc confirmed working with another player's shields on a Paladin; no refused arc writes in 418 fights):
- **Paladin seal:** "Track your seal" is a dropdown: In combat only (default), Outside rest areas (also out of combat, not in cities, inns or at a campfire), Off. **Active seal opacity** (default 0): your seal's own icon while it's up, so you see which seal is on. **Missing seal opacity**: the no-seal icon's own. The last seconds' countdown stays at full opacity. The seal's place in the Situational row follows the same rule.
- **The Situational area hides on a flight path** (`UnitOnTaxi`, read at the game's control lost / gained events); boats and zeppelins can't be detected.
- Tests: new scenario `seal.lua` (the seal's three settings, the no-seal opacity, flights).

## 2026-11-29: `0.1-test.17` published (shield arc rebuilt, grid on whole pixels, Dominos-style minimap button)

**Released:** `v0.1-test.17` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.

From the author's test of test.16 (debug file 2026-11-29: no errors; login builds 20-33 ms, down from 270-470 ms) and the report that Power Word: Shield's arc still didn't move in combat:
- **Cause**, from Blizzard's Forever source: the game closes every aura button, and everything in it, to addon code while auras are hidden (`DenyTaintedAccessWhenAurasAreSecret`, applied after `initializeFrame`). The arc's bar was made inside the shield's aura button, so every write in combat was refused, silently (`pcall`), since test.09.
- **The arc is now Procable's own bar**, read as SUF reads absorbs (one calculator read, healer "player", on the absorb and health events plus SUF's half-second refresh in fights), **full when a shield lands and draining as it absorbs** (the author rejected a first version scaled against maximum health, SUF's way). Its 100% is the total at a landing: your or your pet's cast of the shield, a shield added out of combat, or any aura added in combat, each together with the total changing within 0.2 s. The new-shield animation hook is gone (it never fired, not even out of combat, in the 2026-11-29 file). Before any landing is seen, the 100% is your maximum health.
- **Shown only while its own shield is on you:** a clip that Blizzard's aura display sizes from that shield (`P.Auras.AddPresentClip`, the reverse of the missing icon's clip).
- **Minimap button** (the author: "exactly how Dominos does it"): left-click locks or unlocks the layout, right-click opens the options (was: left-click options).
- **Alignment grid on the author's 1798 x 1012 laptop**: many horizontal lines still missing (UI scale off on both screens). 2026-11-28's fix placed each line by its centre on a whole pixel, so a one-pixel line had its edges on half pixels and the game's pixel snapping drew it 0 or 2 pixels thick. Now each line is placed by both edges on whole pixels counted from the screen's edge; new scenario `grid.lua`.
- **Tests:** the stubs now refuse writes into aura buttons in combat, as the game does; `audit.lua` sends absorb and health events in its fight and counts such writes (the old arc: 5 on a Priest, 10 on a Warlock; now 0 for all six classes). `v3.lua` rewritten for the new arc.
- **Debug:** `absorbTop` says what showed each landing; fights record `absorbRefused` (writes to the arcs the game refused, and the first message) and `playerAuraAdded` (your aura events in the fight: added auras none / hidden / readable, to see whether "an aura was added" can be told in combat); `absorbSetup` says which arc and whether the calculator exists.

## 2026-11-28: `0.1-test.16` published (lighter crowd control, Inner Fire in dungeons, Paladin options)

**Released:** `v0.1-test.16` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.

From the author's test of test.15 (Druid and Paladin, debug file 2026-11-28: no errors; seal in combat, blessing reminder and its learned icon, Thorns' countdown place all as designed):
- Paladin: **"No aura shows"** dropdown: "In combat only" (default) or "Outside rest areas" (also out of combat, not in cities, inns or at a campfire).
- Paladin: **one generic no-seal icon** for every spec, black and white (Pally Seal Cooldowns' missing-seal icon, `Spell_Holy_SealOfMight` desaturated, also Procable's minimap icon); Holy's seal setting and the per-spec seal choice removed.
- **Crowd control, far fewer buttons** (the author: "MASSIVELY inefficient"; DESIGN.md §2 guidelines 2 and 3 already asked for it): one aura slot (one button) per unit and category instead of an aura group (the game makes 10 buttons for every group up front); a new CC spell changes the displays' lists in place instead of rebuilding all of them; nameplate displays made on demand (15 at login, 5 more at a time out of combat, up to 40). Login, stubs: Paladin 510 → 107 buttons, Warlock 894 → 88. Same practice as ForeverAuras (a slot for any display that draws one aura).
- **Options sliders**: one rebuild when the slider rests (0.3 s after the last change) instead of one per step (about 100 rebuilds in 20 s in test.15's file; each reminder rebuild leaves its old displays behind, hidden).
- **Priest: Inner Fire's rules** (a Priest tester: rebuffing mid-healing costs the mana needed for heals): "Inner Fire shows" in combat only (default) or outside rest areas; "Different rules in dungeons and raids" (on by default) with its own choice there: out of combat only (default), in combat only, or always; the countdown follows it. Reminders now take a general `when` rule ("combat", "outside", "out", "always"). New test scenario `innerfire.lua`.
- **Position sliders** move up to ±100 per push (was ±200); **holding a slider's − / + repeats** (after 0.5 s, 8 steps a second).
- Code comments no longer carry dates or who decided (the author's request); those stay in the plan docs. New comments follow it; older ones are cleaned when their code is touched.
- **Debug**: each build's parts (class widgets, target row, reminders, crowd control, shield) in ms, nameplate displays made (`ccPlates` entries) and the highest nameplate number per fight.

## 2026-11-28: `0.1-test.15` published (Paladin: seal and everything after it back)

**Released:** `v0.1-test.15` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release. From the author's test of test.14 (Warlock and Druid reminders back and growing left; Paladin "totally broken"; debug file 2026-11-28):
- **No seal, no Divine Shield on the Paladin since test.11:** at every login the build stopped with "Frame:SetAllPoints(): Anchoring disallowed as dependent object would inherit forbidden aspects: UntrustedLayoutScriptExecution". The "switch" warning (same aura as another Paladin) hung on the aura reminder's square, which since test.11 is a row frame hanging from the game's displays; the game refuses a plain frame there. The build stopped before the seal and Divine Shield were made. Now the warning frame uses the template the row frames use, its opacity is a plain frame above it, and it's built in its own protected step so it can never stop the seal again. The test stubs now enforce the game's rule (they reproduce the error on test.14's code).
- The Paladin wasn't tested in game between test.08 and test.14, so this went unseen; the stubs didn't know the rule.
- **Every class checked for the same bug:** a code search finds no other plain frame hung from the row's frames; all six classes run through login, a fight (form and target changes, aura events), a rebuild, spells changing and the options window under the new stub rule with no errors.
- **Warlock: Sacrifice's arc left by default** (the author: both shields up showed them on the wrong sides), with "left arc" / "right arc" checkboxes on the Warlock page (one at a time, neither = off); Power Word: Shield's arc takes the other side.

## 2026-11-28: `0.1-test.14` published (missing-buff icons back)

**Released:** `v0.1-test.14` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.
- **No missing-buff icons since test.12** (the author's test of test.13, buffs clicked off; debug files of test.12 and test.13): every part of a reminder had no position (`left=nil`) unless its countdown place was open. The place had no width while closed, and the game gives a frame of no width, and everything hung from it, no position at all, so the missing icon and every reminder after it weren't drawn. The place now always has its full size; while closed, the missing icon hangs from the item's start instead. `row.lua` now counts frames of no width in the row (2 on test.13's code, 0 now).
- Also seen in those files (not fixed yet): loading Procable takes 340-420 ms at login (it was 80-100 ms).

## 2026-11-28: `0.1-test.13` published (stuck rebuff countdown, slower pulse)

**Released:** `v0.1-test.13` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release. From the author's test of test.12 (Druid, debug file 2026-11-28, no errors):
- **Mark of the Wild's rebuff countdown stayed on screen** through buffing, rebuffing, removing and buffing again. Cause not certain (the debug file can't show it): most likely a previous build's countdown the game wouldn't hide, since test.11/12 reused the reminder frames between builds and hung the countdown text outside its button. Now every build makes new frames and hides the old ones through each item's own plain frame (always allowed); the countdown text stays inside the game's button, which itself hangs on the countdown place; the "new buff" signal is on an invisible marker, not the text. Debug: `remindersRebuilt` entries.
- Confirmed in game (test.12): the rebuff countdown's pulse in its last 25 s works. Slowed to half speed (1 s each way), the author's request.

## 2026-11-28: `0.1-test.12` published (the row safe in combat, countdown places, shield watcher fix)

**Released:** `v0.1-test.12` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release. From the author's Druid debug file of test.11 (2026-11-28):
- **214 errors from the shield arc's buff watcher** (test.10): it tested `isFullUpdate`, which the game hides in combat. Hidden details now count as "not known".
- **86 errors from the Situational row in combat** (test.11): each reminder hung from the game's countdown text, which the game locks, so Procable's frames became "forbidden" in combat and reminders couldn't be shown or hidden (Thorns per form, target changes). Now nothing hangs from the game's parts, and each item's opacity is its own plain frame.
- **Countdowns in the row** (the author: a buff running out is a buff that's there): each reminder has a countdown place of Procable's own, opened for the buff's last seconds from its end time (read out of combat, timers), closed at once when the game gives the countdown a new buff (yours or someone else's) or when the fight ends. The test.11 spacer texture is gone.
- The rest of that file: no Power Word: Shield landed on the Druid after test.10 (the shield arc still untested in combat); the game accepted the "new shield" hook; a burst of rebuilds at 17:59 was the author dragging option sliders (each step rebuilds, 13-47 ms).
- Debug: `renewed` (the new-buff signal fired), `rowMoveRefused` (the game refused moving the row in combat), layout entries' countdown place.

## 2026-11-28: `0.1-test.11` published (the Situational row closes up)

**Released:** `v0.1-test.11` (GitHub pre-release). Tested with stubbed WoW functions only (new scenario `row.lua`, which resolves the row's anchors with the widths the game would give); **not yet seen in game** at release.
- **The Situational area is now a row like Target's, mirrored**, as the author had asked on 2026-11-27 (it was put on the plan instead, and test.08-test.10 kept fixed slots, which put icons in odd places with gaps): it starts at the right edge next to the character and grows left in priority order, closing up; only what shows takes a place. The seal keeps its place in combat; Divine Shield / Divine Protection and Frenzied Regeneration take one only while up; reminders only while missing or counting down.
- **Priority orders** (the author): Paladin seal, Divine Shield, blessing, aura; Priest Fortitude, Inner Fire, Divine Spirit, Shadowform (Divine Spirit's cast may drop Shadowform); Mage Ice Barrier (Frost only), armor, Arcane Intellect; Druid Frenzied Regeneration, Mark of the Wild, Thorns.
- How: a chain of anchors the game's layout resolves, also in combat (DESIGN.md §11); one item per reminder showing the chosen choice's icon (a new choice rebuilds it, out of combat); `Media/Blank.tga` (transparent) for the gap inside a countdown's text.

## 2026-11-28: `0.1-test.10` published (seal nearest the character, shield arc in combat)

**Released:** `v0.1-test.10` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release. From the author's test of test.09 (no debug file):
- **The seal moved away from the character:** test.09 grew the Situational area left but kept the seal in its leftmost slot. Now slots fill it right to left: the seal in the slot nearest the character (always), Divine Shield next, then the reminders; the Druid's Frenzied Regeneration nearest too.
- **The Power Word: Shield arc tracked out of combat but froze in combat** (Inner Fire's arc worked). Now read and refreshed as Shadowed Unit Frames does: the game's heal prediction calculator, on absorb and health events, plus a refresh every half second during fights (the events don't always come). A new shield in combat is known when the game assigns it to the arc's button (an invisible animation of ours it plays then). Debug: `absorbSetup` (hook taken, calculator or fallback).

## 2026-11-28: `0.1-test.09` published (fixes from the `0.1-test.08` test)

**Released:** `v0.1-test.09` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release. From the author's test of test.08 (Paladin; debug file and two screenshots, 2026-11-28):
- **Blessing reminder showed with Might on you:** three Blessing of Wisdom casts on another player (11:58) made Wisdom the suggestion, and a `/reload` (12:09) reset it to Kings, each time with Might up. Now any blessing on you clears it (`anyChoice`), and the suggested icon is the last blessing of yours seen on you (out of combat, saved per character); casts no longer count. The Mage's armor works the same way (any armor clears it); the Hunter's aspect icon too.
- **The seal's countdown icon was bigger than its missing icon** (it "shrank" when the seal ran out): an icon in text renders bigger than stated (the game scales it with the font). Its size is now measured (`A.FittedSize`) and its border cropped like the missing icon's; the same for every reminder's rebuff countdown.
- **The Power Word: Shield arc didn't drain** (a Priest's shield on the Paladin): its top was only set by your own or your pet's cast, so another Priest's shield never had one (cause from the code; the debug data had nothing on absorbs). Now the top is the total when a shield lands from anyone: a rise out of combat, a buff added in the same moment in combat.
- **Reminders outside the Situational area** (the Paladin's aura reminder at the middle of the screen): the area was a fixed three-slot box, and every class's slots were placed from its left edge, so a fourth slot fell outside it (Paladin: seal, Divine Shield, blessing, aura; Priest: Fortitude, Inner Fire, Shadowform, Divine Spirit; the rebuff countdowns share those slots). All classes checked: Druid, Mage, Warlock and Hunter use three or fewer. The area is now as wide as the class's slots and grows left from its right edge, so everything is inside it and nothing passes its right edge.
- Every area's opacity defaults to 90 % (was 100 %; the author). Inner Fire's 20 charges confirmed in Forever's tables (still to see whether they show as its stack count).
- Debug companion: `absorbTop` entries, absorb events per fight, the countdown's measured markup size; a buff with no end (an aura) shows "no end" instead of a large negative time left.

## 2026-11-28: `0.1-test.08` published (reminder rules, Paladin auras, Shared and Debug pages, fixes)

**Released:** `v0.1-test.08` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release. Started from the `0.1-test.07.1` debug file (2026-11-28, RESEARCH.md: every reminder slot hidden at the moments the author saw icons; enemy IDs readable in combat; build cost down).

Reminders:
- The rebuff countdown of long class buffs (over 4 minutes) **pulses in its last seconds** (Shared page: on, 5-60 s, 25 by default; never Ice Barrier, seals or buffs that don't end).
- **Combat-only** reminders (the author): Ice Barrier only in combat; Inner Fire and Shadowform in combat and 10 s after; none of them depends on rest areas.
- **Campfires count as rest areas**: "Welcoming Campfire" (within 20 yards of the fire), not "Campfire Nearby" (100 yards, the author's warning; both from the game client's tables). **In combat, rest areas and campfires hide nothing** (the author).
- Druid: Thorns missing **in the forms you tick** (Bear, Cat, Moonkin by default; it was Bear Form only, which is why the author never saw it: they were in Cat Form). Travel / Aquatic keep the form before them.

Paladin:
- **Divine Protection** (498, 5573) was never tracked: the ID list from TellMeWhen held only Divine Shield's four IDs. Added; the option just says "Divine Shield" (like "Demon Armor missing", the author's choice).
- **No aura** reminder, in combat only (your own auras only); its icon is the first free aura in the author's order (Devotion, Retribution, Concentration, Frost, Shadow, Fire).
- **Same aura as another Paladin in your group**: a pulsing "switch" icon with the first free aura, in and out of combat; read out of combat from the auras' sources; debug `paladinAuras` entries to confirm how Forever shows a doubled aura.

Options:
- A new **Shared** page: the reminders' pulse and the whole Power Word: Shield setup (the setting for every class, colour, opacity, your class's Default / Always / Custom); the class pages no longer have it. **Debug** is its own page, the last one, set apart by a line in the list.
- Power Word: Shield for a Druid: specs and forms in two columns; Travel and Aquatic Form no longer offered (in them the arc keeps the previous form's answer).
- Alignment grid: many horizontal lines were missing on the author's laptop (non-standard aspect ratio; fine at 16:9). Cause (most likely): 1-unit lines at offsets between screen pixels round to nothing where a UI unit isn't a whole number of pixels. Fix: lines in whole pixels with Blizzard's `PixelUtil` (at least 1 px), as Dominos' grid does; redrawn when the UI scale or resolution changes.

Debug companion: the `layout` entries say why a reminder's slot is hidden (rest area, not in combat, its condition, not the chosen one), resting and the campfire; nameplate changes only logged during fights (half the unit log was nameplates coming and going out of combat).

Plan: a list of debug checks to remove once their question is answered (DESIGN.md §11b); how ForeverAuras 1.4.18 sets up the Cooldown Manager, and Procable's plan for its own "Procable" layout (DESIGN.md §13); README without a version in "What it shows"; the Mage's talent trees (Arcane / Fire / Frost) confirmed by the author; reference ForeverAuras updated to 1.4.18. After the release: the brief rewritten for the next session (current state, what to track, what's next).

## 2026-11-27: `0.1-test.07.1` published (blessing, aspect and Mage reminders, an incomplete Mage)

**Released:** `v0.1-test.07.1` (GitHub pre-release; a point release after test.07, the author's choice of name). Tested with stubbed WoW functions only (new scenario `choices.lua`); **not yet seen in game** at release.
- Reminders with choices (one of several buffs, the last one cast this session suggested; `anyChoice`: any of them up counts).
- Hunter: no combat aspect reminder (Huntard's rules: Cheetah / Pack don't count, only in combat or with a living enemy targeted).
- Paladin: blessing missing (Kings before any cast; Forever has only Kings, Might, Wisdom and their Greater versions).
- Mage, **incomplete** (`Classes/Mage.lua`): reminders Arcane Intellect, armor (choices), Ice Barrier; crowd control Polymorph (like Freezing Trap), Frost Nova, Frostbite, Impact; slows Frostbolt, Cone of Cold, Chilled (Blizzard), Blast Wave. Crowd control spells can be talent procs (`knownID`) and have their own label.

## 2026-11-27: `0.1-test.07` published (debug data on the reminder icons, Power Word: Shield for every class, colours per arc, no Alerts area)

**Released:** `v0.1-test.07` (GitHub pre-release). Tested with stubbed WoW functions only (new scenario `shield.lua`); **not yet seen in game** at release.
- Debug companion: a `layout` entry with the real screen positions of each reminder's and the seal's parts (slot, "missing" icon and its clip, the countdown's text), taken automatically in the warning window, after the buff ends and when it's missing (Reminders and the Paladin module expose their parts for it): for the author's finding (Paladin, Druid, Warlock, Priest) that the countdown shows larger in one place and the "missing" icon smaller elsewhere, which the code doesn't explain (both are pinned to one slot; Blizzard's layout code sizes the "missing" display down to 1 pixel when the buff is gone). Leading guess, unconfirmed: the countdown's icon is part of a line of text.
- Next, decided: once that's understood, the situational area may become a priority row growing right to left that closes up (emergencies like Divine Shield first, then reminders), possibly in a different design; open: where the seal goes (its countdown can't take part in a closing-up row).
- Power Word: Shield for every class (`Shield.lua`, DESIGN.md §10): General "Show it" (on by default), per class Default / Always on / Always off / Custom (ticked specs or ticked forms); left on a Warlock. The Priest's own shield arc and its checkbox are replaced by it.
- Every arc has its own colour (colour picker) and opacity; defaults: Power Word: Shield light yellow, Inner Fire orange-yellow (was gold), Sacrifice purple; the shared opacity slider on the Layout page is gone. Power Word: Shield was light blue.
- Spec detection shared (`P.Spells.SpecIndex`, moved from the Paladin module); the talent trees' order for all five classes confirmed by the author.
- The Alerts area is gone (its only use): Divine Shield / Divine Protection show in the situational area's second slot, next to the seal, at the normal icon size (was 1.5x in the Alerts area).

## 2026-11-27: `0.1-test.06` published (Priest checked against Forever's guides)

**Released:** `v0.1-test.06` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.
- Priest, from Method's Forever Shadow and Holy guides and the game client's tables (DESIGN.md §9): target row adds Vampiric Embrace and Shadow Weaving (its stacks, only with the talent); reminders add Shadowform and Divine Spirit (Prayer of Spirit counts); crowd control adds Silence. Shadow Word: Death isn't tracked (no aura on Forever); Season of Discovery leftovers in the client's data aren't either.
- Target rows: a spell can require a known spell ID (`knownID`, for passive talents the spellbook doesn't list).

## 2026-11-27: `0.1-test.05` published (lighter crowd control, cleaner debug data, nameplate distance)

**Released:** `v0.1-test.05` (GitHub pre-release). From the first `0.1-test.04` debug file (RESEARCH.md "In-game results from the debug companion"). Tested with stubbed WoW functions only; **not yet seen in game** at release.
- Crowd control: one aura group per unit and category instead of one per spell (the game makes 10 buttons per group up front; a Hunter had about 4,200).
- Debug companion: unit states logged only on real changes (no more 42 empty units at every login); auras each ID once per session; seals and Divine Shield registered (they showed "not tracked"); a `build` entry with the build's time; the nameplate distance setting in the snapshot; the file's real name `Procable_Debug.lua` in the texts; probes for the planned guessed CC countdown and party members' targets (DESIGN.md §13).
- Options: "Nameplate distance (yards)" slider on the General page (the game's `nameplateMaxDistance`, 20-100), with a note that enemies off screen have no nameplate at any distance (found in game the same day).
- Same day: PsiLab 0.1.12 (its Procable module keys characters by first and last name); its test stubs here updated.

## 2026-11-27: `0.1-test.04` published (crowd control, debug companion, Hunter, Curse of the Elements fix, enemy nameplates)

2026-11-27: repository recreated with a clean history; version `0.1-test.04` published, then republished the same day with crowd control, and again with the debug companion and new default places for the CC areas (not yet installed anywhere; same zip name, the author's choice). Tested with stubbed WoW functions only; **not yet seen in game** at release.
- Debug companion `Procable_Debug/` (same zip, loaded on demand, its own saved file; DESIGN.md §11b), "Collect debug data" on the General page.
- Default places: Crowd control mirrors the Target area on the left at scale 1.2, Slows right below at 0.8.
- Crowd control and slows (`CrowdControl.lua`, new areas "Crowd control" and "Slows"; DESIGN.md §13), one display per unit (target, focus, 40 nameplates), rows growing left; Concussive Shot moved from the Hunter's target row to Slows; a once-per-character notice when enemy nameplates are off.
- Characters keyed by first and last name (old entries move over).
- Hunter (basic support): Hunter's Mark (any Hunter's), Serpent Sting, Viper Sting on the target.
- Curse of the Elements: Forever's own IDs (440892, 1311676, 1311677, 1311680); Vanilla's IDs don't exist on Forever, so it was never tracked.
- Options: "Show enemy nameplates" (the game's own setting; in combat the change waits for the fight's end), and the open pages follow game settings changed elsewhere.
- Plan: sources for class setups and crowd control / slows per class from the game client's tables (`RESEARCH.md` §0, `plan/tools/wago/cc.py`).

## 2026-11-27: `0.1-test.03` published (no special places on the target, layout fixes)

**Released:** `v0.1-test.03` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.
- Target: every class's spells are one closing-up row (fixed places left gaps). Druid: Faerie Fire, Demoralizing Roar / Shout, Lacerate, Rip, Rake, Moonfire, Insect Swarm; Warlock: Curse of the Elements first; Paladin: the Judgements, Crusader's first. The special-spot code and `P.GroupByName` removed.
- Faerie Fire (Feral) removed (not on Forever).
- Reminders start in the situational area's first slot (Warlock and Priest had an empty one); the Druid's still follow Frenzied Regeneration (the author's choice). Reminder labels no longer run into the line above; one hint for the rebuff warning.
- Options: Reticles moved to the Layout page; "Track debuff" / "From others (?)" column headers instead of a label per line.
- Spellbook IDs filed under the ID's own name (defensive; the spellbook data showed no mismatch, so not the cause of the Lacerate icon seen when Rip was applied: still open, see `BRIEF.md`).
- PsiLab 0.1.10 file and Procable's saved file analysed (`RESEARCH.md` "To confirm in game", the author's private notes).

## 2026-11-27: `0.1-test.02` published (options and reminder look)

**Released:** `v0.1-test.02` (GitHub pre-release). Tested with stubbed WoW functions only; **not yet seen in game** at release.
- Missing-buff icons: no red border or background (it showed through when faded).
- Options: one line per slider (label left, slider right); position sliders move up to ±200 per push and spring back to the middle on release; the window is resizable and remembers its size.
- Situational area defaults: −100 / −50, scale 1.4 (the author's choice).
- Same day: PsiLab 0.1.10 (its Procable module no longer touches the combat log, which the game blocked after every fight); its test stubs here updated.

## 2026-11-27: `0.1-test.01` published (fixes from the first in-game test)

**Released:** `v0.1-test.01` (GitHub pre-release). Tested with stubbed WoW functions only (`plan/tools/test/`, new `fixes.lua`); **not yet seen in game** at release.
- Findings from `0.1-test.00`, fixed: Judgement no longer ends the seal (Forever fact, in the author's private notes); clock swipe on icons off by default (setting); checkboxes and headings sized and styled like Leatrix Plus; "From others (?)" on each spell's line; target containers refreshed on target change (Lacerate stacks of the previous enemy); reminders shown in combat (missing icon, the game hides it while the buff is up); "Hide in rest areas" (on by default).
- Found comparing with Pally Seal Cooldowns (updated to 0.1.27): Seal of Command's damage effect (20424) restarted the seal timer; fixed.
- Follow-up: the seal's "missing" icon is a game display (a seal clicked off or dispelled in combat shows at once; sounds can't follow, as in Pally Seal Cooldowns); rebuff warnings per reminder (Thorns 90 s, Demon Armor 180 s); "Demon Armor missing" label.
- Same day before the fixes: the repo was deleted and recreated with one clean commit (real character names had been committed in test stubs).
- Reference addons updated: Pally Seal Cooldowns 0.1.27, ForeverAuras 1.4.15.

## 2026-11-26: project start, `0.1-test.00` published

**Released:** `v0.1-test.00` (GitHub pre-release, [PsiGaming/Procable](https://github.com/PsiGaming/Procable), repo created public the same day, MIT). Zip `Procable-0.1-test.00-forever.zip` via `git archive --prefix=Procable/`. Tested with stubbed WoW functions only (`plan/tools/test/`); **not yet seen in game** at release.
Same day: **PsiLab 0.1.9** (new "Procable" module and the new Leatrix-style settings window, the design preview the author asked for).

How the day went (decisions are in `DESIGN.md`):
- The author tried TellMeWhen and ForeverAuras on Forever and found both far too much setup for every alt; decided to build their own. Name chosen from suggestions: **Procable** (Awareness considered: too common a word; Telltale rejected). Short command `/pro`.
- Research: how ForeverAuras (Cooldown Manager hooks, "Set Up CDM"), TellMeWhen, Pally Seal Cooldowns, MageProcs, MiniAuras, Leatrix Plus, Dominos, RangeDisplay, Korcraft's Paltard and Huntard handle Forever's hidden combat data; Blizzard's Forever UI source for the aura container, its formatters, colour curves, flow layout and the Cooldown Manager (`RESEARCH.md`). New reference addons downloaded: TellMeWhen 12.1.5, MageProcs 1.14.0, Leatrix Plus 1.60.38, RangeDisplay 6.3.7, Dominos 12.1.0, SoulSort 1.6.2, Soul Shards Forever 1.17.1; ForeverAuras updated to 1.4.13. Korcraft's Paltard cloned; Huntard updated to 1.1.0 (Freezing Trap countdown).
- The author's TellMeWhen saved settings analysed for default positions, orders and Forever spell IDs; their Pally Seal Cooldowns settings for the seal's threshold, sounds and position.
- Built, in this order: core, data with profiles, layout with anchor/areas/grid, options window, minimap, sounds, Blizzard aura display helpers, Paladin seal and Divine Shield, Warlock and Druid target rows; then spells-by-name (dropping the Warrior's Lacerate), the shared target area with priority spots and "anyone's", missing-buff reminders, the Priest; then rows in a set order (one Blizzard group per spell), the Paladin's Judgement spot, Faerie Fire, Demoralizing Roar/Shout sharing a square, our own arc textures and reticles (Inner Fire, Power Word: Shield, Sacrifice). Life Tap dropped (no buff on Forever). All in `0.1-test.00` because nobody had installed it before it was published.
- Bugs found by the stubbed tests before release: a Warrior's Lacerate IDs kept by a name-match shortcut (fixed: own spells take IDs only from the spellbook and own casts); unnamed IDs each getting a display of their own (fixed: dropped); `GetAddOnInfo` return values read wrongly (fixed).

# Procable changelog

Newest first. Every version is a test build (a GitHub pre-release, installed with WowUp).

## 0.1-test.24 (2026-12-30)

- Restart the game after this update: it adds new texture files, which a `/reload` may not load.
- Situational bar: every icon has its own size, from half to double (right-click it on your class page: "Size"), the Paladin's seal too. The row closes up around smaller and bigger icons, and their middles line up. The area's scale (Layout page) still sizes the whole row.
- Druid: Eclipse as an arc left of your character, with the Eclipse talent (Balance). Four pieces, one per charge: Wrath fills two, Starfire empties one; empty pieces stay faintly visible. A thin arc on the outer edge drains with the time left, and the seconds left show as a number below; switch either off, or change the colours, on the Druid page. It shows in combat and for 15 seconds after (adjustable). Eclipse's icon stays available for the Situational area.
- Druid: the default Situational row is now, from the right: Frenzied Regeneration, Barkskin, Omen of Clarity, Mark of the Wild, Thorns (and Tracking for miners and herbalists). If you've changed your bar it stays as it is; "Reset this bar to its defaults" gives you the new one.

## 0.1-test.23 (2026-12-29)

- New Situational item for every class Procable supports, **Tracking**: reminds you when no tracking is on (Find Minerals, Find Herbs, a Hunter's tracking, Sense Undead, ...). Any tracking counts; the icon is the last one you used. Shows out of combat, not in rest areas. In the row by default for Hunters, miners and herbalists; others with a tracking spell can add it with "+".
- New Situational item for every class Procable supports, **Well Fed**: reminds you when you have no food buff, with a countdown in its last 2 minutes. Out of combat, and only in dungeons and raids unless you untick that. Add it with "+".
- If you've changed your Situational bar, new items don't appear on it by themselves: add them with "+" on your class page.
- Druid: Omen of Clarity (its Clearcasting) and Eclipse can be added to the Situational area with "+", shown while they're up.
- Buffs from other players count at every rank: another Druid's higher Mark of the Wild could leave the "missing" icon up, for example in a battleground. Also for Thorns, Power Word: Fortitude, Divine Spirit, Shadow Protection (Prayer of Shadow Protection counts now too) and Arcane Intellect.
- The Situational area hides while you're dead or a ghost, and the Paladin's seal sounds stay silent then and on flight paths.
- New choice for when an item shows: "Out of combat, not in rest areas".

## 0.1-test.21e (2026-12-18)

- Sounds: Procable now has its own sounds and needs no other addon for them. All 16 sounds from Pally Seal Cooldowns (Glass ping, Double chime, Gentle chime, Bright bell, Holy shimmer, ...), each also in a "Loud" version, come with Procable, plus more of Blizzard's own (Whisper, Soft UI click, and five "Game:" sounds). Defaults: Glass ping when the seal is about to run out, Double chime when it's missing, whether or not Pally Seal Cooldowns is installed (without it, the defaults used to become Blizzard sounds).
- Sounds other addons share (Details!, ...) are still offered as extra choices; the defaults never use them. A shared sound whose addon is gone plays the default instead of nothing.
- Removed "Level up": it played nothing on Forever (that game sound doesn't exist there). A setting that used it plays the default.
- The sound lists scroll when they're long.
- Situational bar: "Reset this bar to its defaults" now asks first, in a window that says what you'll lose ("Reset" or "Cancel"), instead of a second click.

## 0.1-test.21c (2026-12-14)

- Paladin: the seal's "missing" sound now plays whenever the seal is on screen, like the "about to run out" one. With "In combat, then a delay" you now hear it when your seal runs out after you've already killed your target (it used to play only in combat). The setting is now called "Missing".
- Paladin: "Track your seal" has a new choice, "Always (cities and inns too)": the seal and its sounds everywhere, in and out of combat. Handy to try the sounds in a city without a fight.

## 0.1-test.21a (2026-12-14)

- Fixed: on a Warlock, 0.1-test.21 froze the game (stack overflow errors) as soon as your armor's reminder read your buffs.
- Situational bar on your class page: "Reset this bar to its defaults" puts your class's own list back in its order, with every item's settings (click it twice). Right-clicking the same icon again closes its settings, and "+" again closes the Add list. Special items are marked by a gold line under the icon instead of a yellow border.
- Paladin: if the game won't play an addon's sound file for the seal, Procable plays Blizzard's own sound instead (Raid warning for "missing", Ready check for "about to run out"). With "Collect debug data" on, each sound played is recorded, with whether the game played it.

## 0.1-test.21 (2026-12-11)

- **The Situational editor:** your class page has a small bar with the Situational area's items in their order (the rightmost is nearest your character). Drag an icon left or right to change its priority, right-click it for its settings, and "+" adds more from your class's buffs (e.g. a Druid's Regrowth, a Mage's Mana Shield), every rank included. "Reset to the default list" brings back your class's own.
- Per item: on or off; shown while it's up, when it's missing, or both; its rebuff warning; when it shows (in combat only, in combat and then a delay, outside rest areas, out of combat only, always); the forms it shows in (Druid, Priest); its opacity. Anything left on "Default" follows the Situational area's own settings (Layout page, where "Hide in rest areas" now lives as "Its items show").
- Items with extra rules of their own (the seal, blessing, aura, Inner Fire, armors, the Hunter's aspect) have a gold border; their other settings stay on the class page.
- While the layout is unlocked, the Situational area shows a preview of every item.
- Your class's default list gives the same row as before, and your settings carry over.
- Paladin: the seal's "about to run out" sound now plays whenever the seal is on screen, also in the wait after a fight (it used to be cut off when the fight ended). The "missing" sound stays in combat only.
- Paladin: "In combat, then a delay" (45 seconds) is now the seal's default. Players who picked a choice keep it.
- This changelog: `CHANGELOG.md` in the addon's folder, every version since 0.1-test.04. WowUp's changelog shows the newest versions.

## 0.1-test.20 (2026-12-01)

- Major CC: three slots side by side (primary, secondary, tertiary), so two different crowd controls on two enemies (e.g. Repentance on one, Hammer of Justice on another) both show instead of covering each other. Each spell has a slot; change it, or turn the spell off, with its dropdown on your class page.
- The crowd control areas are now called "Major CC" and "Minor CC" (were "Crowd control" and "Slows"). Your positions and settings carry over. Priest: Silence moved to Minor CC.
- Paladin: "Track your seal" has a new choice, "In combat, then a delay": the seal stays after a fight for "Delay after combat" seconds (45 by default); casting a seal in that time, or a new fight, starts the wait again.
- Paladin: "Active seal size" shrinks your seal's own icon while it's up (centred in its place), e.g. 50 % opacity and 50 % size.
- Every arc (Power Word: Shield, Inner Fire, Sacrifice) has a "Depleted opacity": how dark the drained part of the arc is (35 % by default, as before).
- Every area's default opacity is 80 % (was 90 %). Areas you've already set keep your value.

## 0.1-test.19 (2026-11-30)

- Mage with MageProcs, Hunter with Huntard: when that addon is active on the character, Procable turns itself off there (nothing tracked, nothing running), so the two don't overlap. The options stay open: your class page says why and has "Enable Procable while MageProcs is active" (or Huntard) if you want both; it applies after a reload. The other option pages are greyed, with a button to your class page.

## 0.1-test.18 (2026-11-30)

- Paladin: "Track your seal" is now a dropdown: In combat only (default), Outside rest areas (also out of combat, but not in cities, inns or at a campfire), or Off.
- Paladin: "Active seal opacity" shows your seal's own icon while it's up, so you can see which seal is on (0 by default: not shown). "Missing seal opacity" sets the no-seal icon's opacity on its own. The countdown in the seal's last seconds stays at full opacity.
- The Situational area (buff reminders, seal, Divine Shield) hides while you're on a flight path.
- Procable Debug: records when a flight starts and ends.

## 0.1-test.17 (2026-11-29)

- Shield arcs (Power Word: Shield on any class, the Voidwalker's Sacrifice): now work in combat. The arc is full when a shield lands and drains as it absorbs hits; it shows only while its shield is on you. Your own shields are always recognised; another player's shield cast on you mid-fight is recognised when the game reports a new aura.
- Alignment grid: every line is drawn on whole screen pixels, so no lines go missing on screens with unusual resolutions.
- Minimap button: left-click locks or unlocks the layout, right-click opens the options.
- Procable Debug: records each shield landing, any arc updates the game refused, and what your aura events showed in each fight.

## 0.1-test.16 (2026-11-29)

- Faster loading: crowd control uses far fewer of the game's buttons (one per enemy instead of ten), makes nameplate displays only as they're needed, and no longer rebuilds everything when you learn a crowd-control spell. If two of your crowd-control spells from the same area are on one enemy, one of them shows.
- Priest: choose when the Inner Fire reminder shows (in combat only, or also out of combat outside rest areas), with separate rules for dungeons and raids: out of combat only by default (so you're not asked to rebuff mid-pull), in combat only, or always.
- Paladin: choose when the "no aura" reminder shows (in combat only, or outside rest areas). No seal up now shows one black-and-white seal icon for every spec; the Holy seal option is gone.
- Options: sliders apply when you stop dragging; position sliders move up to 100 per push; holding a slider's - or + repeats.
- Procable Debug: records how long each part takes to build and how many nameplate displays were made.

## 0.1-test.15 (2026-11-29)

- Paladin: the seal and Divine Shield work again (an error at login stopped them since test.11).
- Warlock: the Sacrifice shield arc is on the left by default, with Left / Right checkboxes on the Warlock page (untick both to switch it off); Power Word: Shield's arc goes on the other side.

## 0.1-test.14 (2026-11-29)

- Fixed missing-buff reminders not showing (broken since test.12): a buff clicked off or gone now shows its reminder again.

## 0.1-test.13 (2026-11-29)

- Fixed a rebuff countdown that could stay on screen whatever the buff did (buffing, rebuffing, removing it).
- The pulse in a rebuff countdown's last seconds is half as fast.

## 0.1-test.12 (2026-11-28)

- Fixed the Situational row's errors in combat: reminders couldn't be shown or hidden in combat (for example Thorns when changing form).
- Fixed the shield arc's errors in every fight.
- Rebuff countdowns now take their own place in the row while the buff is running out, pushing the rest left; the place closes as soon as the buff is renewed by you or someone else.
- Procable Debug: records whether the row could move in combat and when a renewed buff was noticed.

## 0.1-test.11 (2026-11-28)

- The Situational area now works like the Target row, mirrored: it starts at the right edge next to your character and grows left in priority order, closing up. Only what is showing takes a place; when something goes, everything after it slides right.
- Priority, right to left: Paladin: seal (its place is always kept in combat), Divine Shield, blessing, aura. Priest: Fortitude, Inner Fire, Divine Spirit, Shadowform. Mage: Ice Barrier (Frost), armor, Arcane Intellect. Druid: Frenzied Regeneration, Mark of the Wild, Thorns.
- A rebuff countdown shows in its reminder's own place in the row.

## 0.1-test.10 (2026-11-28)

- Situational area: your most important item is always in the slot nearest your character (a Paladin's seal, a Druid's Frenzied Regeneration), Divine Shield next to it, then the reminders going left. In test.09 the seal had moved to the far left.
- Power Word: Shield arc: now updates in combat too (it froze in combat and only caught up afterwards). It reads the shield the way Shadowed Unit Frames does and refreshes every half second during fights; a shield that lands mid-fight sets its full amount.
- Procable Debug: records how the shield arc reads the shield.

## 0.1-test.09 (2026-11-28)

- Blessing reminder: any blessing on you now clears it (it wanted Wisdom while Might was on you, after you blessed someone else with Wisdom, or Kings after a /reload). Its icon is the last blessing of yours seen on you, kept per character. The Mage's armor reminder works the same way (any armor counts), and the Hunter's aspect icon too.
- Countdown icons (the seal's, every rebuff countdown) are now the same size as the "missing" icon beside them (they came out about 1.5 times bigger).
- Power Word: Shield arc: now drains with a shield from any Priest (before, only your own cast set its full amount).
- The Situational area is now as wide as your class's slots and grows left from its right edge, so every reminder and countdown is inside it (a Paladin's aura reminder and a Priest's fourth reminder used to sit outside, near the middle of the screen).
- Every area now defaults to 90% opacity.
- Procable Debug: records how the shield arc finds its full amount and how many absorb events come per fight; buffs with no end show "no end".

## 0.1-test.08 (2026-11-28)

- Buff reminders: the rebuff countdown of long class buffs (over 4 minutes) pulses in its last 25 seconds (Shared page: on/off and 5-60 seconds). Ice Barrier only reminds in combat; Inner Fire and Shadowform in combat and for 10 seconds after. Reminders also hide at a campfire (when you're at it, not just near it), but always show in combat, also in cities. Thorns: choose the forms it reminds in (Bear, Cat and Moonkin by default).
- Paladin: a "no aura" reminder in combat (it suggests the first aura no other Paladin in your group runs: Devotion, Retribution, Concentration, then the resistances), and a pulsing "switch" icon when your aura is the same as another Paladin's in your group. Divine Protection now shows next to the seal (it never did); the option just says Divine Shield.
- Options: a new Shared page (the reminders' pulse and Power Word: Shield), and Debug is now the last page, set apart. The Druid's Power Word: Shield choices are in two columns; Travel and Aquatic Form are no longer listed (they keep the form you came from).
- The alignment grid no longer loses lines on unusual screen sizes.
- Procable Debug: says why a reminder is hidden and whether you're at a campfire; less noise in the log.

## 0.1-test.07.1 (2026-11-28)

- Paladin: a reminder when your blessing is missing. It suggests the blessing you cast last this session (Greater ones count), Blessing of Kings until you cast one.
- Hunter: a reminder when no combat aspect is on (Hawk, Monkey, Wild or Beast; Cheetah and Pack don't count), only in combat or with an enemy targeted. It shows the last aspect you cast, Hawk until you cast one.
- Mage (incomplete): reminders for Arcane Intellect, your armor (the last one you cast, Mage Armor to start) and Ice Barrier (Frost); crowd control: Polymorph, Frost Nova, Frostbite, Impact; slows: Frostbolt, Cone of Cold, Blizzard's Chilled, Blast Wave.

## 0.1-test.07 (2026-11-28)

- Power Word: Shield on you, for every class: an arc that drains as the shield absorbs (left of your character on a Warlock, right otherwise). On by default (General page); each class page can follow that, always or never show it, or show it only in chosen specs or forms (e.g. only in Bear Form).
- Every arc has its own colour and opacity: Power Word: Shield light yellow, Inner Fire orange-yellow, Sacrifice purple by default.
- Paladin: Divine Shield and Divine Protection now show in the situational area next to the seal; the Alerts area is gone.
- Procable Debug records where the buff reminders' and the seal's icons really are on screen, to find out why the countdown and the "missing" icon show at different places and sizes.

## 0.1-test.06 (2026-11-27)

- Priest, checked against Forever's guides: Vampiric Embrace and Shadow Weaving (its stacks, with the talent) join Shadow Word: Pain, Devouring Plague and Holy Fire on the target; new reminders for Shadowform and Divine Spirit (Prayer of Spirit counts); Silence joins the crowd control.

## 0.1-test.05 (2026-11-27)

- Crowd control: much lighter. One display group per enemy instead of one per spell (the game creates 10 buttons for every group up front), so far fewer frames and a shorter build at login.
- New on the General page: "Nameplate distance (yards)", the game's own nameplate distance. Note: the game gives enemies behind the camera no nameplate at any distance, so their crowd control shows again only once you look at them.
- Procable Debug: a cleaner log (only real changes, each aura once per session), seals and Divine Shield listed as tracked, build times, and checks for a planned estimated countdown when a crowd-controlled enemy leaves view. The saved file is called Procable_Debug.lua.

## 0.1-test.04 (2026-11-27)

New since 0.1-test.03:
- **Crowd control you cast**, in two new areas left of your character (crowd control bigger, slows smaller right below; move them like the others, Layout page):
  - **Crowd control:** what disables or roots the enemy. Paladin Hammer of Justice, Repentance, Turn Undead; Warlock Fear, Howl of Terror, Death Coil, Banish, Seduction; Priest Psychic Scream, Shackle Undead, Mind Control, Chastise, Confounding Flash; Druid Hibernate, Entangling Roots, Bash, Pounce; Hunter Freezing Trap, Scare Beast, Wyvern Sting, Scatter Shot, Intimidation, Counterattack, Entrapment.
  - **Slows:** Hunter Concussive Shot (moved here from the target row), Frost Trap, Wing Clip; Warlock Curse of Exhaustion; Priest Mind Flay.
  - The icon shows while the effect is really up, with its time left, and disappears when it ends, breaks or the enemy dies. More than one effect on an enemy grows to the left. On your target and focus always; on other enemies only with enemy nameplates on. One checkbox per spell on your class page.
- **Procable Debug** (in the same download): tick "Collect debug data" on the General page and it records what helps improve Procable (errors, your casts, what the crowd control displays did, Procable's cost per fight) into its own file, `ProcableDebug.lua` in your SavedVariables. Off by default; not even loaded then.
- **Hunter** (basic support): Hunter's Mark (from any Hunter), Serpent Sting and Viper Sting on the target.
- **Warlock:** Curse of the Elements is now tracked. It never showed before: Forever uses its own spell IDs for it.
- **Options, General page:** "Show enemy nameplates", a switch for the game's own setting (the same as in Options > Nameplates and the V key). A change made in combat waits until the fight ends, and the checkbox follows changes made elsewhere. If they're off, Procable tells you once.
- **Characters with the same first name** no longer share settings (Procable now tells characters apart by first and last name; existing settings move over).

Tested with stubbed WoW functions only; not yet seen in game.


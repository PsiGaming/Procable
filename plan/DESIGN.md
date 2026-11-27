# Procable: design

What Procable is, every design decision so far and how each part works. **Current state only**: what changed when is in `WORKLOG.md`; Forever API findings and their sources are in `RESEARCH.md`; where things stand and how we work is in `BRIEF.md`. Decisions are the author's unless marked otherwise; dates are 2026-11-26 unless stated.

## 1. What it is, and for whom

- **The author's replacement for TellMeWhen on WoW Forever.** The author used TellMeWhen for about 15 years with a setup copied between game versions; on Forever that setup no longer works (the game hides aura data from addons in combat), and rebuilding it in TellMeWhen or ForeverAuras on every character is far too much work. The author plays every class (alts).
- **For the player's own character**: what *their* class can do and when. **Not PvP** (enemy buffs such as a Hunter's Ice Block are out; PvP addons cover that).
- **Priorities:** correct in-combat tracking (procs, buffs, debuffs, alerts at the right moment); **"in-your-face" alerts** for important states (a CC you cast, Divine Shield up).
- **Opinionated, but customizable.** Every class gets ready-made setups that work the moment you log in; users can still move things, add bars, change size, opacity and timers, and switch anything off.
- **The end goal (decided 2026-11-27): TellMeWhen / ForeverAuras-level customization.** The user adjusts a lot themselves: textures, conditions, spell order, per widget. The current fixed areas (Target, Situational, Alerts) and the fixed reticle arcs are the **simple first version**: in the end, areas are user "bars" / widget areas that can be added, deleted, renamed and moved, and reticles are user widgets too (see §13). **The test/prototype builds are for locking down the basic functionality and making sure it works**, not for building all of this yet; but design choices now should not block it (no hard-wiring that would have to be torn out).
- **Order matters**: things appear in a specific, defined order (target rows).
- Audience: the author and friends (one friend plays a Priest). Public repo, GitHub pre-releases, installed with WowUp.

## 2. Principles

- **MIT, written from scratch. Other addons are inspiration only, whatever their licence** (even Public Domain or BSD): read them to understand how things are done, then design our own, better where we can. Never copy code or art. References: `addons/reference/README.md`.
- **No typing spell IDs.** Spells are named in the class modules by "name IDs" (one or a few IDs only used to ask the game for the spell's name); the IDs that are tracked come from the character's spellbook and from what Procable sees (§6).
- **Only what the character can do.** No widget for a spell the character doesn't know (spellbook check). Talents/spec choose defaults (the Paladin's seal).
- **Performance: core guidelines** (performance matters at all times; these are **guidelines, not hard rules**: when something can only be made to work by going against one, do it and say why in the code and to the author; never drop a feature over a guideline):
  1. React to game events; avoid polling (no timers running every frame or several times a second unless there is no event for it, e.g. range).
  2. As few Blizzard displays as needed (one per unit or row, not two); only for units and spells in use.
  3. Watch extra units (enemy nameplates) only when needed, only for the class's own spells; arm them after the player's cast if the game allows changes in combat.
  4. Don't change the player's game settings silently (e.g. nameplate CVars): tell them and offer a switch.
  5. Measure features that run in combat with Blizzard's addon profiler (PsiLab collects it after every fight).
  Counter-example these come from: Huntard 1.1.0's Freezing Trap tracking (two displays per unit on 40 nameplate slots and more, polling, nameplates forced on but invisible through six CVars). Working is not the same as right.
- **Never treat original Vanilla knowledge as Forever fact.** Spell IDs written from memory are marked "original Vanilla's, unconfirmed for Forever" in the code; an unknown ID just leaves its entry empty. Confirm with PsiLab data or Forever sources.

## 3. Architecture (files)

| File | Role |
|---|---|
| `Core.lua` | Namespace (`_G.Procable` for /dump only), events (`P:On`, `P:OnUnit` via `RegisterUnitEvent`), `P:Call` (pcall, each error printed once), combat queue (`P:OutOfCombat(key, fn)`: runs now or after the fight; the game forbids changing Blizzard's displays in combat), class module registry, login, slash commands |
| `Data.lua` | Saved settings, profiles, defaults, `P:Get/Set/Reset(path)`, `P:GetGlobal/SetGlobal` |
| `Sounds.lua` | The sound list and playing a sound |
| `Layout.lua` | Centre anchor, areas, unlocking, grid, snapping, positions, reset |
| `Auras.lua` | Blizzard's aura display: containers, icon slots, countdown slots, ordered icon groups, stack bars; the game's formatters and colour curves |
| `Spells.lua` | Spells by name: IDs from the spellbook and learning; "own" vs "anyone's" |
| `Target.lua` | The target area: one ordered row per class that closes up |
| `Reminders.lua` | Missing-buff reminders |
| `Reticle.lua` | Arcs beside the character: stack arcs and absorb arcs; `Media/ReticleArc{Left,Right}.tga` |
| `Classes/*.lua` | One module per class: what it tracks, in which order, its options page |
| `Options.lua` | The options window and the same pages in Blizzard's Options > AddOns |
| `Minimap.lua` | The minimap button (our own, no library) |

A class module registers with `P:RegisterClass("PALADIN", M)` and has `M:Build()` (out of combat; every rebuild checks a **signature** of what it depends on and does nothing when unchanged, because `SPELLS_CHANGED` fires often and every rebuild creates new Blizzard displays), `M:OptionsPage(L)`, `M:Init()` (events, only on that class), `M.title`.

## 4. Saved data and profiles

- `ProcableDB` (account-wide): `profiles[name]` (**only the overrides**: values the player changed; everything else comes from the defaults in `Data.lua`, so improved defaults in updates reach everyone except where they changed something on purpose), `characters["Name - Realm"]` (`profile`, `learned`: seal ranks and durations, spell ranks), `global` (minimap button, mouse wheel on sliders, locked, grid).
- **"Universal"** always exists and is every character's starting profile: everything in the same place for every class. For a different layout on one alt: **copy Universal for this character** and change the copy. Profiles page: use profile, copy, (reset in Reset).
- **Colours: unset by default** (nil = "the class setup's own colour"); resetting a colour sets it back to nil. (Colour settings themselves aren't built yet; class colours are constants for now.)

## 5. Layout

- **One centre anchor**, at **dead centre** by default, **locked**; moves only after unlocking; **"reset to centre"**. Every area is an offset from it in screen units (UIParent coordinates); WoW measures anchor offsets in the frame's own scale, so offsets are divided by the area's scale when applied.
- **Areas** (defaults from the author's TellMeWhen profiles, rounded: medians +167/+74 and −95/−39, offset × group scale):
  - **Target** +160 / +80, top right of the character: your debuffs on the target.
  - **Situational** −100 / −50, **scale 1.4** (decided 2026-11-27), bottom left: the seal, always-up buffs, reminders.
  - **Alerts** −260 / +60 (Claude's guess, to tune): big in-your-face alerts, **off to the side, never over the character**.
  - **Reticles** sit on the anchor itself (§10).
  To be fine-tuned in game; better defaults may follow.
- **Placing:** drag while unlocked (`/pro unlock`, or the options), sliders, typed numbers, **grid snapping** (Dominos-style: grid on/off and size, snap on/off; the grid is drawn from the screen centre with brighter centre lines), **reset position** per area, "reset positions" for all.
- **Nothing moves in combat**: unlocking is refused, a fight starting locks the layout, changes made in combat wait until it ends.
- Per area: scale and opacity. Global: icon size, row spacing.

## 6. Spells by name (`Spells.lua`)

- `P.Spells.Name(nameIDs, anyone)`: the localized name from the first name ID the client knows.
- `P.Spells.IDs(name, extraIDs)`: the IDs tracked for that name = **the character's spellbook items of that name** + **learned ranks**; `extraIDs` (written IDs of the same name) only count for spells tracked from **anyone** (other casters' ranks) or spells marked `listIDs` (auras that aren't spellbook spells, e.g. Judgement debuffs, whose names no other class uses).
- **Spellbook IDs are filed under the ID's own name** (`C_Spell.GetSpellName(id)`), not the name the spellbook entry shows: an entry can show another spell than its ID (Retail-style spellbook; seen 2026-11-27: Lacerate's icon appeared when Rip was applied, cause still to confirm with the `/run` check in `BRIEF.md`).
- **Why:** a written ID list can hold another class's spell of the same name (the author's TellMeWhen Lacerate list held a Warrior's Lacerate). Own spells never take IDs from written lists.
- **Learning:** the player's own casts of tracked names (also in combat, used after the fight), and out of combat: your buffs, and your debuffs on the target (only those **you** applied, unless the name is tracked from anyone). Saved per character.

## 7. How things are drawn (Blizzard's aura display)

All aura displays are Blizzard's `CustomAuraContainerTemplate` (`Auras.lua`); the game fills them, also in combat; Procable never reads aura data in combat. Built out of combat only. Rules from Blizzard's code: spell-ID matching only for **buffs on friendly units and debuffs on enemies**; filters "HELPFUL|PLAYER" / "HARMFUL|PLAYER" (yours, pets included) or "HELPFUL"/"HARMFUL" (anyone's).

- **Icon slot:** one aura in a fixed place: our icon, seconds left (a game rule formatter, nothing above 60 s), stacks; the game's clock swipe (`SetDurationCooldown`) only with "Clock swipe on icons" on (General page; **off by default**: no clock overlay on any icon; when off no cooldown frame is made at all).
- **Missing icon** (reminders): our icon that the game hides while the aura is up, also in combat, without anything reading the aura: an invisible aura group in a container pinned by its top left corner only (Blizzard sizes it from the group: next to nothing when absent, an icon wide when present), and a clipping frame from the container's right edge to the slot's right edge holding our icon, which closes to zero width when the aura is present. Idea from ForeverAuras' "Aura(s) Missing" (GPLv2, idea only). The clip uses `DisableUntrustedLayoutScriptsTemplate` (required for frames anchored to a container with an aura group). Matching is by spell ID only (Blizzard's candidate filters), so it needs every rank's ID.
- **Countdown slot** (the seal): nothing until the last N seconds, then the aura's icon as inline texture with the seconds below it, in a colour (a rule formatter with breakpoints 0 → "", 0.05 → icon + number, N → ""; a step colour curve on remaining time). The game decides when it shows; Procable never compares the hidden time.
- **Ordered row** (closing up): **one container, one group per spell, in our order** (`layoutIndex`); a group with no aura takes no space (Blizzard's `FlowLayoutMixin:Apply`), so the row **keeps a defined order and closes up**, inside Blizzard's own layout, also in combat. (Blizzard's sorts within one group would order by application order or expiry, never ours.) Setting "Rows close up" (on by default); off = **fixed slots** (every spell keeps its own place, gaps allowed).
- **No special places on the target** (decided 2026-11-27): fixed places stacking several spells left gaps when empty, so every class's target spells are one closing-up row, its most important spell first (Faerie Fire, Curse of the Elements, Judgement of the Crusader). The Druid's Frenzied Regeneration keeps the situational area's first slot (the author's choice, empty when it's not up).
- **Stack bar:** Blizzard's "application bar": a status bar the game sets from 0 to max and to the current stacks (Inner Fire's charges).
- Our own frames (missing-seal icon, reminder icons, holders' opacity) can change in combat; Blizzard's displays can't.

## 8. Target area (`Target.lua`)

A class gives `spells` (key → `nameIDs`, `anyone`, `unit = "player"` for a buff shown in the target order, `listIDs`, `enabled = false` for off by default) and a layout: `row` (ordered, closing up).

- **Yours only by default**; per spell "From others" switch (setting key `anyone`). Defaults to from others too: Curse of the Elements, Faerie Fire, Demoralizing Roar/Shout.
- Options: column headers **"Track debuff"** and **"From others (?)"** (its tooltip explains the column), then per spell a checkbox with its name and, on the same line under "From others", a plain checkbox (one header instead of the same label on every line).
- **Target changes:** every target container is refreshed on `PLAYER_TARGET_CHANGED` (`UpdateAllAuras`). Blizzard's containers don't follow target changes by themselves (see `RESEARCH.md` §1); without this they kept the previous target's auras (Lacerate stacks showing on the next enemy, 2026-11-26).
- Spells the character doesn't know are left out.

## 9. Class setups (current)

Name IDs marked * are original Vanilla's from memory, **unconfirmed for Forever**; IDs from the author's TellMeWhen Forever profiles are Forever IDs.

**Paladin** (`Classes/Paladin.lua`)
- **Seal widget** (the author's old TellMeWhen behaviour, the model; the most important feature):
  - out of combat nothing shows;
  - entering combat with no seal up: the spec's seal icon at full brightness (**Retribution**: Seal of Command if known, else Righteousness; **Protection**: **Seal of Fury** (Forever's tank seal; its 30 s duration is in the author's Pally Seal Cooldowns data); **Holy**: a setting, Wisdom by default, still to confirm);
  - any seal up (whichever): the icon vanishes;
  - last **4 s** (setting, the author's Pally Seal Cooldowns value): the seal's icon again with a **yellow** countdown (Blizzard countdown slot, one per seal);
  - sounds (setting): "about to run out" (default: Pally Seal Cooldowns' Glass ping) and "missing in combat" (default: its Double chime), timed from your own seal casts (one timer, no polling) with durations learned out of combat (default 30 s);
  - **Judgement does not end the seal on Forever** (tested in game; `knowledge/forever-vs-vanilla.md`): it lasts its full 30 s unless another seal replaces it. Pally Seal Cooldowns ignores Judgement too;
  - Seal of Command's damage effect (spell 20424, same name as the seal) is not a seal cast and doesn't restart the timer (Pally Seal Cooldowns skips it the same way);
  - **The "missing" icon is a game display** (missing icon, §7, over every seal rank you have, inside the combat-only holder): a seal clicked off or dispelled in combat shows as missing at once ("kind of important"). Pally Seal Cooldowns does the same with Blizzard's display ("native HELPFUL presence-group geometry clips the missing-seal icon"); its author's tests on Forever (2026-10-12, `docs/development-history.md`) found the combat log unavailable and `UNIT_AURA`'s added and removed aura IDs hidden in combat, so no addon code can see the removal; only Blizzard's display can show it (confirmed in game there for a seal cancelled in combat; enemy dispel not yet tested).
  - **The sounds stay timed from your casts** (the display's state is hidden from addons): after a seal is clicked off or dispelled in combat there's no "missing" sound, and the "about to run out" sound may still play. Same limit in Pally Seal Cooldowns ("No sound is inferred from restricted native visibility").
  - Compared with Pally Seal Cooldowns (v0.1.27, 2026-11-26): same core (timer from your seal casts for sounds, durations learned out of combat, 30 s default, the game's display for what you see); it also polls the seal every 0.5 s, Procable doesn't.
  - Seal name IDs*: Righteousness 20154, Command 20375, Crusader 21082, Justice 20164, Light 20165, Wisdom 20166, Fury 1311649 (from Pally Seal Cooldowns' list); rank IDs from the spellbook and learning.
- **Target**: a row that closes up with the Judgements your judged seals leave, in this order: Judgement of the Crusader*, of Light*, of Wisdom*, of Justice* (`listIDs`; yours by default). The author called these "seals applied to target".
- **Alerts area**: Divine Shield / Divine Protection (642, 659, 1020, 13874 from TellMeWhen) big while up.
- Not wanted: Pally Seal Cooldowns' always-visible current seal.

**Warlock**
- Target, one row in this order that closes up: **Curse of the Elements** (first, anyone's; Forever's IDs 440892/1311676/1311677/1311680: Forever doesn't have Vanilla's 1490, so it was never tracked before), **Immolate** (348), **Corruption** (172), **Bane of Agony** (980; Forever's name for Curse of Agony), Siphon Life (18265, off by default). Life Tap is not tracked (it leaves no buff on Forever, seen in game).
- Right arc: the **Voidwalker's Sacrifice** shield (7812/19438/19440-19443*; pet spell, so written ranks count).
- Reminder: **Demon Armor** missing (Demon Skin counts; Demon Skin asked for before Demon Armor is known) (706/687*).

**Druid**
- Target, one row in this order that closes up: **Faerie Fire** (first, anyone's; 770/778/9749/9907*; Forever has no Faerie Fire (Feral), per the author), **Demoralizing Roar or Demoralizing Shout** (higher priority than Lacerate; anyone's, side by side so they share one square: they don't stack; Roar 99/1735/9490/9747/9898, Shout 1160/6190/11554-11556; 1735 and 1160/11556 confirmed on Forever by Icy Veins' and bindonforever's databases), **Lacerate** (name IDs from TellMeWhen), **Rip** (1079; both show when both are up), **Rake** (1822*), **Moonfire** (8921*), **Insect Swarm** (5570*).
- Faerie Fire and a Warrior's Sunder Armor: they stack in original Vanilla (different effects), so no either/or.
- Situational: **Frenzied Regeneration** (22842) while up.
- Reminders: **Mark of the Wild** missing (Gift of the Wild counts; 1126/21849*), **Thorns** missing **only in Bear Form** (form 1, per the author; 467*).

**Priest** (for a friend of the author)
- Target row: **Shadow Word: Pain** (589*), **Devouring Plague** (2944*; an Undead-only spell in original Vanilla, shown only if known), **Holy Fire** (14914*, its burn). Ask her which matter most (the most important goes first in the row).
- Arcs: **left Inner Fire's charges** (the author's count: 20 charges, unconfirmed for Forever; setting), **right Power Word: Shield** (yours or another Priest's; 17 and its ranks*).
- Reminders: **Power Word: Fortitude** missing (Prayer of Fortitude counts; 1243/21562*), **Inner Fire** missing (588*).

**Hunter** (basic support, 2026-11-27; `Classes/Hunter.lua`)
- Target, one row in the author's priority order that closes up: **Hunter's Mark** (any Hunter's by default; 1130/14323/14324/14325), **Concussive Shot** (5116), **Serpent Sting** (1978), **Viper Sting** (3034). The Vanilla IDs are in Forever's database (bindonforever, 2026-11-27).
- **Summon Hawk** (Forever's new Beast Mastery talent, "a new version of Murder of Crows", the author's "ravens"): **not a target debuff** per Wowhead's Forever data (1293241: physical damage, a missile to 1312639, server-side scripts; 1312637: summons a Hawk NPC for 18 s; 1312639: a script; no Apply Aura anywhere, checked 2026-11-27). Kami-Labs' BM simulation lists it under target debuffs, which is its model of the hawk's 18 s. Track it later as a cooldown / summon timer (the Cooldown Manager catalogue, or 18 s from your cast, which stays readable in combat). In-game check: hover the target's debuffs after summoning.
- Not yet: aspects, pet, traps, cooldowns (Korcraft's Huntard covers aspect/Viper/pet alerts).

**Mage** next (§13). Rogue, Warrior, Shaman later.

## 10. Reticles (`Reticle.lua`)

- Arcs left and right of the character (on the centre anchor) that **drain as the buff runs down**: the chosen look is like MageProcs' "Arc" style (vertical half-reticles), with **our own textures** (`Media/ReticleArc{Left,Right}.tga`, 64×256 white crescents with soft edges and faded ends, drawn by `plan/tools/make_arcs.py`; tinted by the arc's colour). Each arc is a vertical status bar using that texture: the game reveals it from the bottom up, so a full arc drains from the top down. A dark copy of the texture is the track.
- **Generic**: any class module can add arcs in a few lines. **Stack arc** (Blizzard's application bar) for stacks/charges; **absorb arc** for shields: it sits on Blizzard's aura button for the shield (so it only shows while the shield is up) and takes the game's total absorb (`UnitGetTotalAbsorbs`, always a hidden value on Forever) on every `UNIT_ABSORB_AMOUNT_CHANGED`, unread; its top is the first amount after your (or your pet's) cast of the shield. Limits: the game gives **one total for all absorb shields** on you; a shield someone else cast keeps the last top Procable knew.
- Settings (Layout page: they're layout): distance from the character, height, width, opacity. Per class: which arcs are on.
- Planned: **oval** shapes (stretched textures); a **range reticle** (Hunters and others): colour-changing, possibly moving, red in the dead zone, orange in melee, light blue or green in good range, colours configurable with reset (the one feature that needs a throttled timer: there's no range event; only while you have a target). **Shared "Power Word: Shield on you" arc for any class** (a bear tank seeing a Priest's shield): decided to leave it for now.

## 11. Reminders (`Reminders.lua`)

- Important buffs missing on you show as their icon alone (**no border or background**: the red square behind it showed through when faded) in the situational area, from its first slot (after the class's own widget there, if it has one: the Druid's Frenzied Regeneration; `R.Register(class, list, reserved)`); **one fixed slot per reminder** that's on and that you can cast. Known gap: a reminder whose buff is up leaves its slot empty (the game hides the icon; a missing icon can't close up the way Blizzard's rows do).
- **Also in combat** (seen in game: Thorns lost mid-fight showed nothing until the fight ended): each slot is a missing icon (§7), so the game hides it while the buff is up, **from any caster**, group versions counting (`alsoNameIDs`). IDs: spellbook + written ranks + every rank of those names seen on you out of combat from anyone (learned, rebuilt after the fight). A rank never seen and not written shows the reminder although the buff is up, until seen once.
- **Rebuff warning** (before it runs out, customizable): per reminder, seconds before the buff ends (slider 0-600 in steps of 15, 0 = off): from then on the slot shows the buff's icon with a yellow countdown (a Blizzard countdown slot like the seal's: minutes above 60 s, "3m", then seconds). Defaults: Thorns 90 s and Demon Armor 180 s (the author's); Mark of the Wild and Power Word: Fortitude 180 s, Inner Fire 90 s (Claude's picks, to tune).
- Whether a slot shows is our own frame's opacity (fine in combat): the condition (Thorns only in Bear Form; a condition that can't tell, e.g. a hidden value, keeps its last answer) and **"Hide in rest areas"** (General page, **on by default**: no reminders in cities or inns; `IsResting`, `PLAYER_UPDATE_RESTING`). One reminder can share another's on/off setting (`settingKey`).
- Suggestions offered, not decided (Vanilla knowledge, confirm on Forever first): Paladin Righteous Fury while Protection, an aura, your Blessing; Mage Arcane Intellect, an armour; Priest Shadowform while Shadow; Warlock no demon out; Druid Omen of Clarity if talented; later Warrior Battle Shout, Rogue poisons (weapon enchants), Shaman imbues and Lightning Shield, Hunter aspect and pet.

## 11b. Debug companion (`Procable_Debug/`)

- **Long-term data collection instead of PsiLab** (2026-11-27): PsiLab is for a new addon's prototyping phase; Procable's own in-game data comes from its companion addon, the way Questie ships QuestieTrace (ideas only: a separate addon in the same bundle, its own saved data, the main addon works without it).
- **Same repo, same zip** (`plan/tools/build-zip.sh`): a second addon folder `Procable_Debug/` (`## Dependencies: Procable`, `## LoadOnDemand: 1`, `## SavedVariables: ProcableDebugDB`, so its own file `ProcableDebug.lua`). WowUp installs both.
- **Loaded only when "Collect debug data" is on** (General page, global setting `debug.collect`, off by default): Procable calls `C_AddOns.LoadAddOn("Procable_Debug")` at login or when ticked (out of combat). Off after loading: nothing more is recorded. "Clear debug data" empties its file.
- **The hook:** Procable calls `P:Debug(kind, data)` at its interesting points; it does nothing until the companion sets `P.debugSink`. Displays register their tracked ID sets with `P:Track(category, key, ids)` (Target, Reminders, Crowd control, Slows).
- **What it keeps** (each kind capped at 300 entries): `info` (build, versions, class, profile, settings that differ from the defaults, learned IDs, enemy nameplates and Cooldown Manager settings, every tracked ID list), `error` (every error, also repeats), `cast` (your casts: ID, name, which tracked list has it, target, nameplate count), `unit` (each CC display's state changes: shown or not and why, incl. "dead: secret" when the game hides death in combat), `auras` (out of combat: your auras on your target and on you, each with the tracked list that has it or "not tracked"), `fight` (length, nameplates added / removed, Procable's and its own cost from Blizzard's addon profiler).
- **Privacy:** it never records the character's name (a profile copied for one character carries that name); the file stays on the player's computer and is sent by hand; nothing from it goes into the repo.

## 12. Options, commands, sounds

- **Options window** (our shared design): the same pages in our own floating window and in Blizzard's Options > AddOns (General is Procable's entry, the others its subcategories). The floating window looks like Leatrix Plus': flat dark panel, categories on the left, page on the right (scrolling), footer with version and Reload; standard Blizzard controls (checkboxes, buttons, `WowStyle1DropdownTemplate` dropdowns, `ScrollFrameTemplate`). **Checkboxes and headings as in Leatrix Plus** (ours didn't match): 24 px checkboxes (Blizzard's template default is 32), label 20 px from the box's left edge and part of the clickable area, rows 20 px apart; headings in `GameFontNormal`'s own gold, normal case, with our thin line under them. Pages: **General** (layout lock, grid, snap, grid size, icon size, rows close up, clock swipe, reminders in rest areas, **enemy nameplates** (a note that CC on enemies you don't target needs them, and a checkbox for the game's own setting: Blizzard uses a checkbox for it too, there's no standard toggle switch; a change in combat waits for the fight's end; follows changes made elsewhere through `CVAR_UPDATE`), minimap button, mouse wheel on sliders), **Layout** (anchor and each area: position, scale, opacity, reset; then the reticles: distance, height, width, opacity), **the class** (its page from the class module), **Profiles**, **Reset** (positions, this profile; later: undo the Cooldown Manager setup). Every control re-reads its setting when a page is shown and after any change (`P:SyncOptions`).
- **Sliders**: Blizzard's `MinimalSliderWithSteppersTemplate` (− / +) plus a number box (type a value, Enter); the **mouse wheel only works when "Mouse wheel on sliders" is on (off by default)**, so scrolling never changes a setting by accident. **One line per slider** (compact): label on the left (150 px, wraps if long), slider and number box to its right, like the dropdowns.
- **Position sliders** (Horizontal / Vertical on the Layout page; the full-screen range moved far too much per tick): the slider rests in the middle and one push moves the position by up to ±200 from where it was, live; on release the position stays and the slider springs back to the middle for the next push. − / + move by 1. The number box shows and takes the real position; the old limits (±800 / ±500) only clamp it. Scale, opacity and the other sliders keep their whole range.
- **The window is resizable** (grip bottom right) and **remembers its size** (account-wide, `global.optionsWindow`); never narrower than its default 680 (the pages' width), 300 to 1100 high.
- **Commands**: `/procable` and `/pro` (`/pro`, `/pro settings`, `/pro options`: the options window; `/pro unlock`, `/pro lock`, `/pro reset`). More aliases may come later; PsiLab records which addons use `/pro`, `/pr`, `/proc`.
- **Minimap button**: left-click options, drag around the edge, can be switched off.
- **Sounds**: a sound is one of the standard options of an alert. Sources (licences decide): Blizzard's game sounds by kit name or file ID (always there); every sound other installed addons register with **LibSharedMedia** (TellMeWhen's, ForeverAuras'; used only when LibSharedMedia is already loaded, never shipped); **Pally Seal Cooldowns' own sounds played from its folder when it's installed** (its files; never shipped; shipping them would need its author's permission: MIT in its repo, All Rights Reserved on CurseForge). "Default" = the author's Pally Seal Cooldowns sounds when installed, else a Blizzard sound.

## 13. Planned, with the decisions made so far

- **Alerts and conditions on any widget** (TellMeWhen-like, not a copy): several per widget (e.g. at 5 s and at 0), actions: opacity, colour, countdown colour, glow, sound, a side alert. In combat only values the game still shows can drive conditions (our own frames' opacity), plus Blizzard's display tricks for aura state (missing, under N seconds). TellMeWhen's 96 conditions are the inspiration (`RESEARCH.md`).
- **Blizzard's Cooldown Manager setup button** (like ForeverAuras' "Set Up CDM"): puts all the class's spells into the Cooldown Manager (Blizzard's own layout code, applied on reload after asking) and keeps its bars **invisible by opacity** (never hidden through Edit Mode: that taints Blizzard's aura updates); Procable then shows cooldowns, procs and buffs from the viewers' frames (hooking them and passing their timers on). **Reversible** from the Reset page. Catalogue data now in hand (RESEARCH.md item 1: procs, cooldowns and many debuffs per class). Hybrid: Cooldown Manager for your own spells (no IDs at all), Blizzard's aura display for the rest and other units. **Decided 2026-11-27: "we should be tracking as much as we can from the CD Manager since that's Blizzard's intended design"**: the Cooldown Manager is the preferred source wherever it covers something; the button goes in the options window's top right, as in ForeverAuras. ForeverAuras' steps (`CDMSetup.lua`, GPLv2: idea only): read every catalogue entry (`C_CooldownViewer.GetCooldownViewerCategorySet(category, true)`), stage the layout, ask, keep the old layout (`GetLayoutData`) and save the new one (`SetLayoutData`), switch on `cooldownViewerEnabled`, reload.
- **Crowd-control tracking** (built: `CrowdControl.lua`, test.04) for your own CC, modelled on MageProcs' Polymorph timer (RESEARCH.md §0): one Blizzard display per unit that can carry it (target, focus, each of the 40 enemy nameplates), filtered to your class's CC IDs (yours or your pet's), all at one place; the game shows it while the CC is really there and counts the time; no timers deciding what shows. Never other players' CC. **Each unit's display is a row that closes up and grows LEFT from the area's primary spot** (its right edge; the author's choice: usually one CC per target). Known limit: two different CCs on two different enemies at once share the primary spot, so one covers the other. Several effects on one enemy (Frost Trap + Concussive Shot + Wyvern Sting) sit side by side. The game doesn't tell a display that a nameplate moved to another enemy or that the target or focus changed, so Procable refreshes it (`UpdateAllAuras`) on `NAME_PLATE_UNIT_ADDED`, `PLAYER_TARGET_CHANGED`, `PLAYER_FOCUS_CHANGED`; a removed nameplate, or a target / focus that doesn't exist or is dead (`UnitIsDead`, checked on `UNIT_HEALTH`; when the game hides it, the display stays), switches its display off by opacity. **Enemy nameplates must be on** for CC on enemies you don't target (PsiLab: with them off there are no nameplate units at all): Procable says so once per character (chat) and the General page has the switch; it never changes the setting itself. Per class: one checkbox per spell on the class page ("Crowd control", "Slows"). Later: a **red flash if it breaks early**. Korcraft's Huntard 1.1.0 `FreezeTimer.lua` is a working example, not a model (§2 counter-example).
  - **Two categories, each with its own indicator** (decided 2026-11-27):
    1. **Crowd control:** what disables the target or holds it in place: incapacitates (Polymorph, Sap, Blind, Repentance, Hibernate, Shackle Undead, Banish, Freezing Trap, Wyvern Sting, Scatter Shot, Seduction), fears (Fear, Howl of Terror, Psychic Scream, Turn Undead, Scare Beast, Intimidating Shout, Death Coil), stuns (Hammer of Justice, Bash, Pounce, Cheap Shot, Kidney Shot, ...), **roots** (Entangling Roots, Frost Nova, Frostbite, Counterattack, Entrapment, Chastise) and control (Mind Control). Built for the five supported classes: Paladin Hammer of Justice, Repentance, Turn Undead; Warlock Fear, Howl of Terror, Death Coil, Banish, Seduction (Succubus); Priest Psychic Scream, Shackle Undead, Mind Control, Chastise, Confounding Flash; Druid Hibernate, Entangling Roots, Bash, Pounce; Hunter Freezing Trap, Scare Beast, Wyvern Sting, Scatter Shot, Intimidation, Counterattack, Entrapment.
    2. **Secondary CC: slows**, for kiting (aura type 33): Concussive Shot, Frost Trap (its ground effect 13810 puts the slow on enemies inside), Wing Clip, Frostbolt, Cone of Cold, Blast Wave, Blizzard ("Chilled"), Hamstring, Piercing Howl, Frost Shock, Earthbind, Curse of Exhaustion, Mind Flay, Crippling Poison. Built: Hunter Concussive Shot (moved here from the Hunter's target row), Frost Trap, Wing Clip; Warlock Curse of Exhaustion; Priest Mind Flay.
    Rule for new spells: stops the target acting or moving → 1; only slows it → 2.
  - **Decisions (2026-11-27):** each indicator is **its own new area** (movable, own position / scale / opacity on the Layout page, like Target and Situational); **default places mirror the Target area on the left**: Crowd control at −160 / 80, **scale 1.2** (bigger icons), Slows right below it at −134 / 36, **scale 0.8**, their right edges lined up, both growing left; **one icon per CC spell**, however many enemies it holds (shown while at least one still is); enemy nameplates: **Procable tells the player once and offers a switch** to turn them on, never changing the setting itself. Full per-class lists with IDs and durations: RESEARCH.md §0 and `plan/tools/wago/cc.py`.
  - **Mind Control** (worth tracking; a different kind of CC: the Priest controls the enemy and can't control their own character meanwhile). On Forever, per the game's data: up to 60 s, **no cooldown** (only the global cooldown; the author remembers one: to check in game, maybe a talent), and one of its effects puts an aura **on the Priest** (caster target), so it can be followed on the Priest's own buffs (always matchable), not on the controlled enemy (who may count as friendly then, where Blizzard's display can't match debuffs): a display on "player" with `HELPFUL|PLAYER` (whether that aura shows as a buff: to check in game). **Subjugate Demon isn't tracked:** all its effects are on the demon (no caster aura), which turns friendly.
  - **Characters are keyed "First Last"** (`UnitFullName`; Forever has no real realm name), checked again at login; entries under the old "First - <realm>" key move over (two characters with the same first name used to share one).
- **Big alerts / in-your-face states** in the alerts area (Divine Shield done; CC on your target ending, others).
- **Procs** (Mage first): how MageProcs detects them in combat (spells turning instant or free, costs rising with stacks, the game's spell glow, the Cooldown Manager) is the inspiration.
- **Inner Fire's charges and Power Word: Shield** are in; **Ice Barrier, Mana Shield** etc. for the Mage via absorb arcs.
- **Per-character copy of Universal** exists; editing positions per character works through it.
- **Mage** module; later Hunter (range reticle, aspects, pet), Rogue, Warrior, Shaman.
- **Soul Shards** counter for Warlocks.
- **Colour settings** (unset by default, reset to unset).
- **Range reticle**, **oval reticles**, **shared shield arc** (§10).
- **User-defined areas** (the end goal, §1): "bars" / widget areas the user adds, deletes, renames and moves; each holds widgets in the user's order. Target, Situational, Alerts, Crowd control and Slows become the default set of these.
- **Pinning widgets together** (requested 2026-11-27, not now): like Shadowed Unit Frames' anchoring, an area can be pinned to another area's side or corner ("pin to the bottom right of Crowd control") instead of the centre anchor, and each area says which side or corner it grows from. Moving the parent moves the pinned ones. Default CC / Slows would then be "Slows pinned below Crowd control, both growing left" instead of two separate offsets.
- **Reticles as user widgets** (decided 2026-11-27):
  - left and right configurable separately (distance, height, width, opacity, colour);
  - a **"lock symmetry"** setting, **on by default** (today's behaviour: both sides mirror each other);
  - **add more reticles**, each with its own texture;
  - each reticle assigned what it tracks, so e.g. Inner Fire's charges can be moved to the right arc.
- **Per-widget customization** like TellMeWhen / ForeverAuras: textures, conditions, spell order, what each widget tracks.

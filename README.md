# Procable

Your class's buffs, debuffs, procs and alerts in World of Warcraft: Forever, set up for every class out of the box: log in on any character and it already works. Everything can still be moved, resized and switched on or off.

**Test build.** Paladin, Warlock, Druid and Priest have their first ready-made setups, Hunter a basic one and Mage an incomplete one; more classes and features follow.

## What it shows

- **Paladin:** your seal. It shows in combat and for 45 seconds after a fight (casting a seal or a new fight starts the wait again); or in combat only, outside rest areas, or always (a setting). With no seal up, a seal icon shows in black and white. With a seal up it vanishes (or shows your seal's own icon, as faint and small as you like), and comes back with a yellow countdown in its last seconds (4 by default). Optional sounds when the seal is about to run out and when it runs out, whenever the seal is on screen (also in the wait after a fight). Judging doesn't end the seal (it lasts its full 30 seconds on Forever unless you cast another seal). On the target: the Judgements your judged seals leave, in a row that closes up (the Crusader's first). Divine Shield and Divine Protection in the situational area, next to the seal, while they're up. Reminders: no blessing on you (any blessing counts; its icon is the last of yours seen on you, Greater ones count; Blessing of Kings until then), and no aura of yours on, in combat (or also outside rest areas: a setting; it suggests the first aura no other Paladin in your group runs: Devotion, Retribution, Concentration, then the resistances). In a group, a pulsing "switch" icon when your aura is the same as another Paladin's.
- **Warlock:** on the target, in this order: Curse of the Elements (from any Warlock), then your Immolate, Corruption and Bane of Agony. Left arc (or right, or off: the Warlock page): your Voidwalker's Sacrifice shield. Reminder: Demon Armor missing.
- **Druid:** on the target, in this order: Faerie Fire (anyone's), then a row that closes up: Demoralizing Roar (or a Warrior's Demoralizing Shout: they don't stack, so they share a square; anyone's), Lacerate, Rip, Rake, Moonfire and Insect Swarm. Left arc, with the Eclipse talent (Balance): Eclipse's charges as four pieces that fill with Wrath and empty with Starfire, a thin arc on its outer edge draining with the time left, and the seconds left as a number (either can be switched off); in combat and for 15 seconds after. Frenzied Regeneration, Barkskin and Omen of Clarity's proc while they're up. Reminders: Mark of the Wild missing (Gift of the Wild counts), Thorns missing in the forms you choose (Bear, Cat and Moonkin Form by default; not in caster form).
- **Hunter** (basic): on the target, in this order: Hunter's Mark (from any Hunter), Serpent Sting, Viper Sting. Reminder: no combat aspect on (Hawk, Monkey, Wild or Beast; Cheetah and Pack don't count), only in combat or with an enemy targeted; it shows the last aspect you cast (Hawk until you cast one).
- **Mage** (incomplete): reminders for Arcane Intellect (Arcane Brilliance counts), no armor on (any armor counts; its icon is the last of yours seen on you, Mage Armor until then) and Ice Barrier (Frost; in combat only); crowd control: Polymorph, Frost Nova, Frostbite, Impact; slows: Frostbolt, Cone of Cold, Blizzard's Chilled, Blast Wave.
- **Priest:** on the target, in this order: your Shadow Word: Pain, Devouring Plague, Vampiric Embrace, Shadow Weaving (its stacks, with the talent) and Holy Fire. Left arc: Inner Fire's charges; right arc: Power Word: Shield (yours or another Priest's). Reminders: Power Word: Fortitude missing (Prayer of Fortitude counts), Inner Fire missing and Shadowform missing (both in combat and for 10 seconds after), Divine Spirit missing (Prayer of Spirit counts), each only if you know it. Silence joins the minor CC.

**Crowd control you cast** shows in two areas: **Major CC**, what disables or roots the enemy (e.g. Fear, Freezing Trap, Entangling Roots, Repentance, Psychic Scream, Mind Control), and **Minor CC**, your slows (e.g. Concussive Shot, Frost Trap, Curse of Exhaustion, Mind Flay). Major CC has three slots side by side (primary, secondary, tertiary), so two different CCs on two enemies both show; each spell has its slot, which you can change on your class page. The icon shows while the effect is really up, with its time left, and disappears when it ends or breaks. On your target and focus always; on other enemies only with enemy nameplates on (General page, also their distance), and only while they're in view: the game gives an enemy behind the camera no nameplate, so its crowd control shows again when you look at it. On your class page: a slot (or off) per major CC spell, a checkbox per minor CC spell.

**Your Situational area, your way:** your class page has a small bar with the Situational area's items in their order (the rightmost is nearest your character). Drag an icon left or right to change its priority, right-click it for its settings, and "+" adds more from your class's buffs (e.g. a Druid's Regrowth, a Mage's Mana Shield), every rank included. Per item: on or off, shown while it's up, when it's missing or both, its rebuff warning, when it shows (in combat only, in combat and a delay after, outside rest areas, out of combat only, out of combat but not in rest areas, always), the forms it shows in (Druid, Priest), its size and its opacity. Anything left on **Default** follows the Situational area's own setting (Layout page). Items with extra rules of their own (the seal, a blessing, Inner Fire, armors, the Hunter's aspect) have a gold border; their other settings stay on the class page. While the layout is unlocked, the Situational area shows a preview of every item. The area hides on flight paths and while you're dead.

**For every class above:** a reminder when no tracking is on (any tracking counts; out of combat, not in rest areas), in the row by default for Hunters, miners and herbalists; and one for a missing food buff (Well Fed; in dungeons and raids, or everywhere), which you add with "+".

**Procable Debug** comes in the same download: a small companion that collects data to help improve Procable (errors, your casts, what the crowd control displays did, Procable's cost per fight) into its own file, `Procable_Debug.lua` in your SavedVariables. It's only loaded while "Collect debug data" is ticked on the Debug page (the last one in the options); off by default.

Rows on the target keep their order and close up when a spell isn't up (off: every spell keeps its own fixed slot). Arcs ("reticles") sit beside your character and drain as the buff runs down; their size and distance are in the options, and each arc has its own colour and opacity.

**Power Word: Shield on any class:** a Priest's shield on you shows as an arc right of your character (on a Warlock, the side opposite Sacrifice's arc) that drains as it absorbs. On for every class by default; each class can follow that, always or never show it, or show it only in chosen specs or forms (all on the Shared page) (e.g. only in Bear Form).

Debuffs on the target are yours only, unless a spell's "From others" setting is on (Curse of the Elements has it on by default). Only spells your character knows are shown. Missing-buff reminders work in combat too (the game itself hides them while the buff is up), warn you a set time before the buff runs out (a countdown that pulses in its last 25 seconds for buffs lasting over 4 minutes, adjustable on the Shared page; per reminder, e.g. Thorns 1.5 minutes, Demon Armor 3 minutes), and are hidden in rest areas (cities, inns, and while you're at a campfire) by default, but always show in combat; the short buffs' reminders (Ice Barrier, Inner Fire, Shadowform) only show in combat by default. The clock swipe over icons is off by default (General page); the seconds left always show.

## Layout

Everything sits around one centre anchor (dead centre of the screen by default): the **Target** area top right of your character, the **Situational** area bottom left, **Major CC** and **Minor CC** left of your character. `/pro unlock` shows them as boxes you can drag (with a grid to snap to); the options have sliders and number boxes for exact positions and "reset position" for every area. The layout can't be changed in combat.

Profiles: every character starts on **Universal** (the same layout for every class). For a different layout on one character, copy Universal for it in the options and change the copy.

## Commands

- `/pro` or `/procable` (also `/pro settings`, `/pro options`): the options window, also under Options > AddOns > Procable, and on the minimap button (right-click; left-click locks or unlocks the layout)
- `/pro unlock`, `/pro lock`: move the anchor and the areas
- `/pro reset`: positions back to the defaults

## How it works on Forever

In combat Forever hides aura data from addons. Procable shows auras through Blizzard's own aura display, which the game fills in itself (also in combat), and times things from your own casts, which stay visible. It reacts to game events and never polls.

## License

MIT, see `LICENSE`.

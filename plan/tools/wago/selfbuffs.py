# Lists every class's buffs that can be on the caster, from the game client's own tables (wago.tools, product
# wowf): class spells (class skill lines) with an Apply Aura effect on the caster (implicit target 1) or on a
# friendly target (21: castable on yourself, e.g. Regrowth), not passive, with a duration (-1 = until cancelled).
# Grouped by name, every rank's ID; the source for the Situational editor's Add list (Situational.lua CATALOGUE),
# curated by hand against Method's Forever guides (Season of Discovery leftovers stay out: at runtime only spells in
# your spellbook are offered anyway).
# First download into /tmp/wago-check/ (once per build): SpellName, SpellEffect, SpellClassOptions,
# SkillLineAbility, SkillLine, SpellMisc, SpellDuration, each from https://wago.tools/db2/<table>/csv?product=wowf
#   python3 -I plan/tools/wago/selfbuffs.py [Class]
import csv, sys, collections
d = '/tmp/wago-check/'
names = {r['ID']: r['Name_lang'] for r in csv.DictReader(open(d + 'SpellName.csv'))}
SL = {r['ID']: r for r in csv.DictReader(open(d + 'SkillLine.csv'))}
classline = {k for k, r in SL.items() if r['CategoryID'] == '7'}
CLASSBITS = {1: 'Warrior', 2: 'Paladin', 4: 'Hunter', 8: 'Rogue', 16: 'Priest', 64: 'Shaman', 128: 'Mage', 256: 'Warlock', 1024: 'Druid'}
spellclass = {}
for r in csv.DictReader(open(d + 'SkillLineAbility.csv')):
    if r['SkillLine'] in classline:
        mask = int(r['ClassMask'] or 0)
        cls = [n for b, n in CLASSBITS.items() if mask & b] or [SL[r['SkillLine']]['DisplayName_lang']]
        spellclass.setdefault(r['Spell'], set()).update(cls)
setcls = {'3': 'Mage', '4': 'Warrior', '5': 'Warlock', '6': 'Priest', '7': 'Druid', '8': 'Rogue', '9': 'Hunter', '10': 'Paladin', '11': 'Shaman'}
for r in csv.DictReader(open(d + 'SpellClassOptions.csv')):
    if r['SpellID'] in spellclass and r['SpellClassSet'] in setcls:
        spellclass[r['SpellID']] = {setcls[r['SpellClassSet']]}
dur = {r['ID']: int(float(r['Duration'] or 0)) for r in csv.DictReader(open(d + 'SpellDuration.csv'))}
misc = {r['SpellID']: r for r in csv.DictReader(open(d + 'SpellMisc.csv'))}
PASSIVE = 0x40
onself = collections.defaultdict(set)
for r in csv.DictReader(open(d + 'SpellEffect.csv')):
    if r['Effect'] == '6' and r['ImplicitTarget_0'] in ('1', '21'):
        onself[r['SpellID']].add(r['ImplicitTarget_0'])
out = collections.defaultdict(lambda: collections.defaultdict(lambda: {'ids': [], 'dur': set(), 'target': set()}))
for sid, targets in onself.items():
    if sid not in spellclass or sid not in misc:
        continue
    m = misc[sid]
    if int(m['Attributes_0'] or 0) & PASSIVE:
        continue
    seconds = dur.get(m['DurationIndex'], 0)
    if seconds == 0:
        continue
    for cls in spellclass[sid]:
        e = out[cls][names.get(sid, '?')]
        e['ids'].append(int(sid))
        e['dur'].add(seconds // 1000 if seconds > 0 else -1)
        e['target'] |= {'self' if t == '1' else 'ally' for t in targets}
want = sys.argv[1] if len(sys.argv) > 1 else None
for cls in sorted(out):
    if want and cls != want:
        continue
    print('==', cls)
    for name, e in sorted(out[cls].items()):
        ids = sorted(e['ids'])
        print('   %-32s %-10s dur %-12s ids %s' % (name, '/'.join(sorted(e['target'])), sorted(e['dur']), ','.join(map(str, ids))))

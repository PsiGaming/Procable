# Lists every class's crowd control on Forever from the game client's own tables (wago.tools, product wowf):
# class spells (class skill lines) with an Apply Aura effect of a CC type (5 confuse, 7 fear, 12 stun, 26 root,
# 2 possess, 6 charm), their IDs and durations; * = through a triggered spell. Traps and some forms aren't taught
# through skill lines: look those up by name (Freezing Trap is "Freezing Trap" on Forever).
# First download into /tmp/wago-check/ (once per build): SpellName, SpellEffect, SpellClassOptions,
# SkillLineAbility, SkillLine, SpellMisc, SpellDuration, each from https://wago.tools/db2/<table>/csv?product=wowf
#   python3 -I plan/tools/wago/cc.py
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
sdur = {}
for r in csv.DictReader(open(d + 'SpellMisc.csv')):
    sdur[r['SpellID']] = dur.get(r['DurationIndex'], 0)
KIND = {'5': 'confuse', '7': 'fear', '12': 'stun', '26': 'root', '2': 'possess', '6': 'charm'}
cc = collections.defaultdict(lambda: collections.defaultdict(list))
trig = {}
rows = list(csv.DictReader(open(d + 'SpellEffect.csv')))
byspell = collections.defaultdict(list)
for r in rows: byspell[r['SpellID']].append(r)
def kinds(sid, depth=0):
    out = set()
    for r in byspell.get(sid, []):
        if r['Effect'] == '6' and r['EffectAura'] in KIND: out.add(KIND[r['EffectAura']])
        if depth < 2 and r['Effect'] in ('64', '32', '42') and r['EffectTriggerSpell'] not in ('', '0'):
            out |= {k + '*' for k in kinds(r['EffectTriggerSpell'], depth + 1)}
    return out
for sid, cls in spellclass.items():
    k = kinds(sid)
    if k:
        for c in cls:
            cc[c][names.get(sid, sid)].append((sid, sdur.get(sid, 0), '/'.join(sorted(k))))
for c in sorted(cc):
    print('==', c)
    for n, lst in sorted(cc[c].items()):
        ids = ','.join(s for s, _, _ in sorted(lst, key=lambda x: int(x[0])))
        durs = sorted({x[1] // 1000 for x in lst})
        print(f"   {n:30} {lst[0][2]:14} dur {durs} s  ids {ids}")

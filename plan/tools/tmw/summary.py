import sys
from lupa.luajit21 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True)
L.execute(open(sys.argv[1], encoding="utf-8").read())
db = L.globals().TellMeWhenDB
ltype = L.eval("type")
def lst(t):
    if t is None: return []
    return [t[i] for i in range(1, 200) if t[i] is not None]
def conds(c):
    if c is None: return ""
    out = []
    for i in range(1, (c.n or 0) + 1):
        x = c[i]
        if x is None: continue
        s = x.Type or "?"
        if x.Operator: s += x.Operator
        if x.Level is not None: s += str(x.Level)
        if x.Name: s += f"({x.Name})"
        if x.Unit: s += f"[{x.Unit}]"
        out.append(s)
    return " cond:" + ",".join(out) if out else ""
for prof in sys.argv[2:]:
    p = db.profiles[prof]
    print(f"\n### {prof}")
    for gi in range(1, (p.NumGroups or 1) + 1):
        g = (p.Groups or {})[gi] if p.Groups else None
        if g is None: continue
        extra = []
        if g.Enabled is False: extra.append("DISABLED")
        if g.Columns: extra.append(f"cols={g.Columns}")
        if g.Rows: extra.append(f"rows={g.Rows}")
        if g.Conditions: extra.append(conds(g.Conditions).strip())
        print(f"- group {gi} '{g.Name}' {' '.join(extra)}")
        icons = g.Icons
        if icons is None: continue
        for ii in range(1, 50):
            ic = icons[ii]
            if ic is None or not ic.Enabled: continue
            name = str(ic.Name or "")
            if len(name) > 110: name = name[:110] + "…"
            bits = [ic.Type or "?"]
            if ic.Unit: bits.append(ic.Unit)
            if ic.BuffOrDebuff: bits.append(ic.BuffOrDebuff)
            if ic.OnlyMine: bits.append("mine")
            if ic.ShowWhen: bits.append(f"showwhen={ic.ShowWhen}")
            st = ic.States
            if st is not None:
                a = [f"{k}:{st[k].Alpha}" for k in (1, 2, 3, 4) if st[k] is not None and st[k].Alpha is not None]
                if a: bits.append("alpha " + " ".join(a))
            print(f"    {ii}. [{' '.join(bits)}] {name}{conds(ic.Conditions)}")

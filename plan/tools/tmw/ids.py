import sys
from lupa.luajit21 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True)
L.execute(open(sys.argv[1], encoding="utf-8").read())
db = L.globals().TellMeWhenDB
for prof in ("WARLOCK", "DRUID", "PALADIN"):
    p = db.profiles[prof]
    for gi in range(1, (p.NumGroups or 1) + 1):
        g = p.Groups[gi]
        if g is None or g.Icons is None: continue
        for ii in range(1, 20):
            ic = g.Icons[ii]
            if ic is not None and ic.Type == "buffcontainer":
                print(prof, gi, ii, ic.Unit, ic.BuffOrDebuff, "|", ic.Name)

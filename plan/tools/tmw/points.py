import sys
from lupa.luajit21 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True)
L.execute(open(sys.argv[1], encoding="utf-8").read())
db = L.globals().TellMeWhenDB
for prof, p in sorted(db.profiles.items()):
    gs = p.Groups
    if gs is None: continue
    for gi in range(1, (p.NumGroups or 1) + 1):
        g = gs[gi]
        if g is None or g.Enabled is False: continue
        pt = g.Point
        if pt is None: continue
        print(f"{prof:14} g{gi} {str(g.Name or ''):16} point={pt.point} rel={pt.relativePoint} relTo={pt.relativeTo} x={pt.x:.1f} y={pt.y:.1f} scale={g.Scale} cols={g.Columns} rows={g.Rows} spacing={g.SettingsPerView and 'v' or ''}")

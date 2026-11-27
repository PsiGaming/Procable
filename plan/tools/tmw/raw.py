import sys
from lupa.luajit21 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True)
L.execute(open(sys.argv[1], encoding="utf-8").read())
db = L.globals().TellMeWhenDB
def dump(t, ind=0, depth=0, maxd=9):
    if depth > maxd: print(" " * ind + "..."); return
    for k, v in sorted(t.items(), key=lambda kv: str(kv[0])):
        if L.eval("type")(v) == "table":
            print(" " * ind + f"{k}:"); dump(v, ind + 2, depth + 1, maxd)
        else:
            print(" " * ind + f"{k} = {v!r}")
p = db.profiles[sys.argv[2]]
dump(p, maxd=int(sys.argv[3]) if len(sys.argv) > 3 else 9)

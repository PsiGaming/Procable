import sys
from lupa.luajit21 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True)
L.execute(open(sys.argv[1], encoding="utf-8").read())
db = L.globals().TellMeWhenDB
def items(t):
    return [] if t is None else list(t.items())
print("profileKeys:")
for k, v in sorted(items(db.profileKeys)): print("  ", k, "->", v)
print("profiles:", sorted(k for k, _ in items(db.profiles)))

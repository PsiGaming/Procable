# Procable's test runner: loads the addon's files (Procable.toc order) into LuaJIT with stubbed WoW functions
# (stubs.lua), then runs a scenario. Not proof of in-game behaviour; it catches Lua errors and logic slips.
#   uv venv /tmp/luachk && uv pip install --python /tmp/luachk/bin/python lupa
#   /tmp/luachk/bin/python -I plan/tools/test/run.py . plan/tools/test/paladin.lua PALADIN
# Scenarios: row.lua (the Situational row's places as the game would lay them out; PALADIN, PRIEST, MAGE, DRUID),
# paladin.lua (seal, options, dragging, profiles), v3.lua (any class: what gets built, absorb arcs),
# classes.lua (reminders, learning ranks), order.lua (row order), priest.lua, others.lua, fixes.lua (seal and
# Judgement, clock swipe, "From others" column, target changes, reminders in combat and rest areas; PALADIN, DRUID).
import sys, os
from lupa.luajit21 import LuaRuntime
root, scenario, cls = sys.argv[1], sys.argv[2], sys.argv[3]
L = LuaRuntime(unpack_returned_tuples=True)
L.execute("CLASS = '%s'" % cls)
L.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "stubs.lua")).read())
files = [l.strip() for l in open(os.path.join(root, "Procable.toc")) if l.strip() and not l.startswith("#")]
loader = L.eval("function(src, name, ns) local f, e = loadstring(src, name); if not f then error(e) end; return f('Procable', ns) end")
ns = L.eval("NS")
try:
    for f in files:
        loader(open(os.path.join(root, f.replace("\\", "/"))).read(), f, ns)
    L.execute(open(scenario).read())
finally:
    for line in L.eval("OUT").values(): print(line)

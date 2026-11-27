# PsiLab's test runner (kept here because PsiLab's repo has no test folder): loads PsiLab into LuaJIT with
# stubbed WoW functions and runs scenario.lua (login, the settings window, the Procable module in a fight).
#   /tmp/luachk/bin/python -I plan/tools/test/psilab/run.py <path to PsiLab>
import sys, os
from lupa.luajit21 import LuaRuntime
here = os.path.dirname(os.path.abspath(__file__))
root = sys.argv[1]
L = LuaRuntime(unpack_returned_tuples=True)
L.execute(open(os.path.join(here, "stubs.lua")).read())
files = [l.strip() for l in open(os.path.join(root, "PsiLab.toc")) if l.strip() and not l.startswith("#")]
loader = L.eval("function(src, name, ns) local f, e = loadstring(src, name); if not f then error(e) end; return f('PsiLab', ns) end")
ns = L.eval("NS")
for f in files:
    loader(open(os.path.join(root, f.replace("\\", "/"))).read(), f, ns)
try:
    L.execute(open(os.path.join(here, "scenario.lua")).read())
finally:
    for line in L.eval("OUT").values(): print(line)

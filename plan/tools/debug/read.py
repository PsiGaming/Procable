# Reads a Procable_Debug saved file (ProcableDebugDB) with LuaJIT via lupa (the test venv: plan/tools/test/run.py).
#   python -I plan/tools/debug/read.py FILE                  sections and entry counts, the info block's basics
#   python -I plan/tools/debug/read.py FILE kind KIND [N]    the first and last N entries of one kind (error, sound, ...)
#   python -I plan/tools/debug/read.py FILE since "TIME"     what happened from TIME on ("2026-12-14 12"): errors, builds,
#                                                            rebuilds, layout items, fights, casts, sounds
#   python -I plan/tools/debug/read.py FILE seals            Paladin: each seal cast's warning and end against the fights,
#                                                            and each sound played against the casts
# The log keeps the newest entries of each kind (up to 300), so the kinds cover different spans of time.
import sys, collections
from lupa.luajit21 import LuaRuntime

L = LuaRuntime(unpack_returned_tuples=True)
L.execute(open(sys.argv[1]).read())
db = L.eval("ProcableDebugDB")
lua_type = L.eval("type")


def items(kind):
    t = db["log"][kind]
    return [t[i] for i in range(1, len(t) + 1)] if t else []


def dump(t):
    if lua_type(t) != "table":
        return repr(t)
    return "{" + ", ".join(f"{k}={dump(v)}" for k, v in t.items()) + "}"


def fights():
    return [(f["uptime"] - f["seconds"], f["uptime"]) for f in items("fight")]


def summary():
    info = db["info"]
    print("info: procable", info["procable"], "| debug", info["debug"], "| class", info["class"], "| why", info["why"])
    for kind in sorted(db["log"].keys()):
        print(f"  {kind}: {len(items(kind))}")


def kind(name, n=3):
    entries = items(name)
    for e in entries[:n]:
        print(dump(e)[:600])
    if len(entries) > 2 * n:
        print("...")
    for e in entries[max(n, len(entries) - n):]:
        print(dump(e)[:600])


def since(time):
    for k in ["error", "build", "remindersRebuilt", "layout", "fight", "cast", "sound"]:
        new = [e for e in items(k) if str(e["time"]) >= time]
        print(f"== {k}: {len(new)} since {time}")
        if k in ("error", "sound"):
            for e in new:
                print("   ", dump(e)[:300])
        elif k in ("build", "remindersRebuilt"):
            for e in new[:6]:
                print("   ", dump(e)[:240])
        elif k == "layout":
            print("   ", dict(collections.Counter(str(e["what"]) for e in new)))
        elif k == "fight" and new:
            print("    first", new[0]["time"], "last", new[-1]["time"], "seconds", round(sum(e["seconds"] for e in new)))
        elif k == "cast":
            for e in new:
                print("   ", e["time"], e["name"], "combat" if e["combat"] else "", e["tracked"] or "")


def seals(duration=30, warn=4):
    spans = fights()

    def in_fight(t):
        return any(a - 0.5 <= t <= b for a, b in spans)

    casts = [c for c in items("cast") if c["tracked"] and str(c["tracked"]).startswith("seal:")]
    counts = collections.Counter()
    for i, c in enumerate(casts):
        nxt = casts[i + 1]["uptime"] if i + 1 < len(casts) else 1e18
        u = c["uptime"]
        if nxt < u + duration - warn:
            counts["recast before its warning"] += 1
            continue
        counts["warning " + ("in a fight" if in_fight(u + duration - warn) else "after the fight")] += 1
        if nxt >= u + duration:
            counts["ran out " + ("in a fight" if in_fight(u + duration) else "after the fight")] += 1
    print("seal casts in the log:", len(casts), dict(counts))
    starts = [a for a, b in spans]
    cast_times = [c["uptime"] for c in casts]
    for s in items("sound"):
        u = s["uptime"]
        last = max([c for c in cast_times if c <= u], default=None)
        start = min((abs(u - a) for a in starts), default=None)
        print(" ", s["time"], s["what"], "combat" if s["combat"] else "", "| played", s["played"],
              "| %.1f s after a seal cast" % (u - last) if last else "| no cast in the log",
              "| nearest fight start %.1f s" % start if start is not None else "")


mode = sys.argv[2] if len(sys.argv) > 2 else None
if mode is None:
    summary()
elif mode == "kind":
    kind(sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 3)
elif mode == "since":
    since(sys.argv[3])
elif mode == "seals":
    seals()

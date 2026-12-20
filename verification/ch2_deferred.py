"""Conservative chapter bounds for the reviewed pages, using the MOD research snapshot."""
from pathlib import Path
import json
import sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root.parent / "MOD_8.13fix研究"))
import modbase as mod

variables = {74, 167, 168, 169, 185, 230, 249}
switches = {106, 107, 251, 260, 363, 539, 564, 566}
rooms = {402, 403, 404}
local = {"031/2", "033/1", "076/4", "076/5", "401/8"}
candidates = json.loads((root / "verification/logs/mod_ch2_compare.json").read_bytes())["review_unmapped_pages"]
gates = {}
writers = []

def scan(key, ops, prerequisites, event=None):
    for n, op in enumerate(ops):
        code, a = op["code"], op["parameters"]
        targets = []
        if code == 121 and a[2] == 0:
            targets = [f"S{i}" for i in switches if a[0] <= i <= a[1]]
        elif code == 122 and a[2:] != [0, 0, 0]:
            targets = [f"V{i}" for i in variables if a[0] <= i <= a[1]]
        elif code == 123 and event in local and a == ["A", 0]:
            targets = [event + "/A"]
        elif code == 201 and a[0] == 0 and a[1] in rooms:
            targets = [f"M{a[1]}"]
        for target in targets:
            writers.append((target, prerequisites, f"{key}#{n}"))

for i in sorted(map(int, mod.db("MapNames"))):
    for k, event in mod.scene(i)["events"].items():
        prefix = f"{i:03}/{k}"
        for j, page in enumerate(event["pages"], 1):
            key = f"{prefix}/{j}"
            c = page["condition"]
            req = [f"M{i}"] if i in rooms else []
            for s in ("switch1", "switch2"):
                if c[s+"_valid"] and c[s+"_id"] in switches:
                    req.append("S" + str(c[s+"_id"]))
            if c["variable_valid"] and c["variable_value"] > 0:
                v = c["variable_id"]
                if v == 25:
                    req.append(c["variable_value"])
                elif v in variables:
                    req.append(f"V{v}")
            if c["self_switch_valid"] and prefix in local:
                req.append(prefix + "/" + c["self_switch_ch"])
            if key in candidates:
                gates[key] = req
            scan(key, page["list"], req, prefix)

for event in mod.db("CommonEvents"):
    if event:
        scan(f"C{event['id']}", event["list"], [])
for troop in mod.db("Troops"):
    if troop:
        for j, page in enumerate(troop["pages"], 1):
            scan(f"T{troop['id']}/{j}", page["list"], [])

# Treat untracked conditions as open, any nonzero write as sufficient, and
# mutually dependent flags as unavailable until an independent writer exists.
bounds = {target: float("inf") for target, _, _ in writers}
def lower(req):
    return max((r if isinstance(r, int) else bounds[r] for r in req), default=0)

changed = True
while changed:
    changed = False
    for target, req, source in writers:
        if lower(req) < bounds[target]:
            bounds[target] = lower(req)
            changed = True

report = {key: lower(gates[key]) for key in candidates}
notes = (root / "docs/间章与第二章/后续事件页.md").read_text("utf8")
for key, value in report.items():
    print(key, gates[key], value)
    if not 39 < value < float("inf") or f"`{key}`" not in notes:
        sys.exit(f"Review required for {key}")
print(len(report), "deferred pages")

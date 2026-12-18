"""Resolve original automatic pages independently of the port's route list."""
from pathlib import Path
import sys,json
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import mapdata

def active(m,e):
    pages=mapdata(m)["events"][str(e)]["pages"]
    for n,p in reversed(list(enumerate(pages,1))):
        q=p["condition"]
        if any(q[t+"_valid"] and q[t+"_id"] not in switches for t in ["switch1","switch2"]):continue
        if q["variable_valid"] and variables.get(q["variable_id"],0)<q["variable_value"]:continue
        if q["self_switch_valid"]:continue
        return n,p
    return 0,None

def automatic(m):
    result=[]
    for e in mapdata(m)["events"]:
        n,p=active(m,e)
        if p and p["trigger"]==3 and any(c["code"]==101 for c in p["list"]):
            result.append((f"{m:03}/{e}/{n}",p))
    return result

# Follow original unbranched switches, V25 and direct transfers. Combat outcome
# and choice-dependent rewards are covered by the runtime checks.
switches={3,23}
variables={25:3}
m=7
order=[]
for step in range(6):
    if step==3:
        assert not automatic(m) and m==3 and variables[25]==4
        e=mapdata(m)["events"]["19"]
        assert (e["x"],e["y"])==(8,28)
        n,p=active(m,19)
        assert p["trigger"]==1
        key=f"003/19/{n}"
    else:
        [(key,p)]=automatic(m)
    order.append(key)
    for cmd in p["list"]:
        code,v=cmd["code"],cmd["parameters"]
        if code==121:
            for switch in range(v[0],v[1]+1):
                (switches.discard if v[2] else switches.add)(switch)
        if code==122 and v[0]==25:
            assert v==[25,25,1,0,1]
            variables[25]+=1
        if code==201:m=v[1]
assert order==["007/4/1","010/11/1","003/28/1","003/19/1","010/11/3","011/12/1"]
assert variables[25]==6 and not automatic(10)
routes={r[5]:r for r in json.loads(Path("assets/game.json").read_bytes())["route"]}
assert all(k in routes for k in order)
assert [sum(row[0]=="say" for row in routes[k][4]) for k in order]==[45,127,26,20,25,20]
for n in ("7","8"):
    assert mapdata(5)["events"][n]["pages"][0]["list"]==mapdata(5)["events"]["6"]["pages"][0]["list"]
print("MOD town order OK",order)

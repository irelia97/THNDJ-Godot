"""Check exported P1 event semantics against the MOD event lists."""
from pathlib import Path
from collections import Counter
import sys,json
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import mapdata,db

def load(name):
    return json.loads(Path("assets",name+".json").read_bytes())
def raw(key):
    i,e,p=key.split("/")
    return mapdata(int(i))["events"][e]["pages"][int(p)-1]["list"]

game=load("game")
counts=Counter()
for i,r in enumerate(game["route"]):
    expected={j:(x["code"],x["parameters"]) for j,x in enumerate(raw(r[5])) if x["code"] in (106,202,203,204,209,210)}
    ops=[x for rows in r[7].values() for x in rows if x[1] in (106,202,203,204,209,210)]
    assert sorted(expected)==sorted(x[0] for x in ops),r[5]
    for j,c,v,*_ in ops:
        code,params=expected[j]
        assert c==code
        counts[c]+=1
        if c==209:
            target,path=params
            assert not path["repeat"]
            moves=[]
            for step in path["list"]:
                k,q=step["code"],step["parameters"]
                assert k in {*range(5),12,13,14,15,16,17,18,19,29,30,33,34,37,41,42,44}
                if k==41 and q[0]:q=["c"+q[0]+".png",*q[1:]]
                if k==44:q=["route_"+q[0]["name"]+".wav",q[0]["volume"],q[0]["pitch"]]
                if k in (41,44) and q[0]:assert Path("assets",q[0]).is_file()
                moves.append([k,q])
            params=[target,moves,path["skippable"]]
        assert v==params,(r[5],j,v,params)
assert [counts[n] for n in (202,203,204,209,210)]==[6,35,1,355,176]
fog={}
for name in game["maps"]:
    for e in mapdata(int(name))["events"].values():
        for p in e["pages"]:
            for x in p["list"]:
                assert x["code"]!=236
                q=x["parameters"]
                if x["code"]==204 and q[0]==1 and q[1]:
                    fog[name]=["f"+q[1]+".png",*q[2:]]
assert fog==load("map_fog") and sorted(fog)==["25","26","27"]
assert not any(x["code"]==236 for e in db("CommonEvents") if e for x in e["list"])
print("MOD map presentation OK",counts,sorted(fog))

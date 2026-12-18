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

# Match every first-page reward independently of the renderer and build.py.
chest_count=0
gold_total=0
for mid,scene in load("game")["maps"].items():
    actual={box[3]:box for box in scene["chests"]}
    assert len(actual)==len(scene["chests"])
    for eid,event in mapdata(int(mid))["events"].items():
        page=event["pages"][0]
        if "Chest0" not in page["graphic"]["character_name"]:continue
        key=f"{int(mid):03}/{eid}/1"
        rewards=[]
        for command in page["list"]:
            code,args=command["code"],command["parameters"]
            if code==125 and args[:2]==[0,0]:
                rewards.append((125,0,args[2]))
                gold_total+=args[2]
            if code in (126,127,128) and args[1:3]==[0,0]:
                rewards.append((code,args[0],args[3]))
        if not rewards:continue
        box=actual.pop(key)
        assert box[:2]==[event["x"],event["y"]],key
        assert [(r[0],r[1],r[3]) for r in box[4]]==rewards,key
        chest_count+=1
    assert not actual,actual
assert (chest_count,gold_total)==(45,2800)
print("Reward chests OK",chest_count,gold_total)
world=load("world_events")
routes={r[5]:r for r in load("game")["route"]}
for name in ["013/2/1","014/3/1","015/11/1","015/12/1","003/7/1","017/2/1"]:
    ops={op[0]:op[1:3] for block in routes[name][7].values() for op in block}
    for j,row in enumerate(raw(name)):
        if row["code"] in [121,122,123,126]:
            assert ops[j]==[row["code"],row["parameters"]],(name,j)
assert raw("003/7/1")[0]["parameters"]==raw("017/2/1")[2]["parameters"]==[8,114]
assert db("Enemies")[14]["item_id"]==114 and db("Enemies")[14]["treasure_prob"]==100
assert [r[1] for r in routes["017/2/1"][4] if r[0]=="pick"]==[[s.lstrip("←") for s in raw("017/2/1")[17]["parameters"][0]]]
assert raw("015/12/2")[6]["parameters"]==[0,16,9,13,8,0]
stats=Counter()
for group in world["mobs"].values():
    for m in group:
        page=raw(m["key"][3:])
        assert m["erase"]==any(c["code"]==116 for c in page)
        if m["key"]=="Map002/26/1":
            assert m["local"]==[] and m["escape_wait"]==["A",4]
        else:
            assert m["local"]==[c["parameters"][0] for c in page if c["code"]==123]
        assert m["erase"]!=bool(m["local"])
        stats["temporary" if m["erase"] else "permanent"]+=1
assert stats=={"temporary":66,"permanent":10}
for i,count in [(2,3),(12,3),(15,1),(25,3),(26,3),(27,1),(168,3)]:
    eye=world["eyes"][str(i)]
    assert len(eye[3])==count+1
    for j in range(count):
        page=raw(eye[2]+"/"+str(j+1))
        assert page[9]["code"]==314 and page[9]["parameters"]==[0]
        assert page[10]["parameters"]==["ABC"[j],0] and eye[3][j][1]=="ABC"[j]
    assert eye[3][-1][1]==""
print("Field MOD tables OK",stats,"7 recovery devices")

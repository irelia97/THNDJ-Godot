"""Compare the chapter boundary and troop 28 to the supplied MOD."""
from pathlib import Path
import json, sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import db,mapdata

def load(name):
    return json.loads(Path("assets",name+".json").read_bytes())

pages=mapdata(29)["events"]["8"]["pages"]
for page,threshold in zip(pages[:2],(23,24)):
    c=page["condition"]
    assert c["variable_valid"] and c["variable_id"]==25 and c["variable_value"]==threshold
assert pages[0]["trigger"]==3 and pages[1]["trigger"]!=3
source=pages[0]["list"]
route=next(r for r in load("game")["route"] if r[5]=="029/8/1")
assert len(source)==440 and len(route[4])==105
assert source[62]["parameters"]==[28,False,False]
assert route[4][15][0]=="fight" and route[4][15][3]==28
ops={op[0]:op[1:3] for block in route[7].values() for op in block}
for i,row in enumerate(source):
    if row["code"] in (121,122,314,318):
        assert ops[i]==[row["code"],row["parameters"]]
assert [ops[k][1] for k in [221,224,367,370]]==[["award_tp",3,4,3],["talents"],["unlock_assist",0],["assists"]]
assert source[438]["parameters"]==[25,25,1,0,1]
troop=db("Troops")[28]
combat=load("combat")
enemy=combat["groups"]["28"][0]
original=db("Enemies")[troop["members"][0]["enemy_id"]]
for key in ("id","maxhp","maxsp","str","dex","agi","int","atk","pdef","mdef","exp","gold"):
    assert enemy[key]==original[key],key
assert [x["skill_id"] for x in enemy["actions"]]==[305,301]
assert len(troop["pages"])==2
dialogue=load("world_events")["dialogue"]
for i,page in enumerate(troop["pages"]):
    assert combat["troop_pages"]["28"][i]==dict(condition=page["condition"],span=page["span"])
    assert page["condition"]["turn_a"]==(0,3)[i]
    assert len(dialogue[f"28-{i}"])==sum(x["code"]==101 for x in page["list"])==(13,8)[i]
print("MOD lesson OK 440 commands 104 map lines 21 battle lines 2 pages")

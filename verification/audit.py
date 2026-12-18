"""Cross-check exported tables against the selected MOD before Godot starts."""
import sys, json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import db,verify,mod,read

assets=Path("assets")
def load(name):
    return json.loads((assets/(name+".json")).read_bytes())

meta=load("source")
for key,value in verify().items():
    assert meta[key]==value,key
for name,digest in meta["outputs"].items():
    assert mod.digest((assets/name).read_bytes())==digest,name

data=load("combat")
commands=load("commands")
for actor in range(1,6):
    klass=db("Actors")[actor]["class_id"]
    source=db("Classes")[klass]["learnings"]
    rows=[[r["level"],r["skill_id"]] for r in source if r["skill_id"]!=34]
    assert rows==data["heroes"][str(actor)]["learn"],actor
    for _,sid in rows:
        skill=data["skills"][str(sid)]
        for key in ("scope","power","sp_cost","plus_state_set","minus_state_set","animation2_id","common_event_id"):
            assert skill[key]==db("Skills")[sid][key],(sid,key)
for i in (10,16,23,24,25,26,181,182):
    assert commands[f"CommonEvents/{i}"]==[[r["code"],r["indent"],r["parameters"]] for r in db("CommonEvents")[i]["list"]],i
for t in (17,20,27):
    for i,page in enumerate(db("Troops")[t]["pages"]):
        assert data["troop_pages"][str(t)][i]==dict(condition=page["condition"],span=page["span"])
        ops=commands[f"Troops/{t}/{i}"]
        assert len(ops)==len(page["list"])
        for j,c in enumerate(page["list"]):
            if c["code"] in (106,111,121,122,126,333,340,411,412):
                assert ops[j]==[c["code"],c["indent"],c["parameters"]],(t,i,j)
print("Verified",meta["files"],"MOD files,",len(meta["outputs"]),"outputs, 5 learning tables, 8 common events and 13 troop pages")

# Reconstruct reference cell values separately from the exporter.
import struct
anims=db("Animations")
skills=db("Skills")
ids={int(i) for i in data["fx"]}
for table in ("skills","enemy_skills"):
    for key,skill in data[table].items():
        for field in ("animation1_id","animation2_id"):
            aid=skills[int(key)][field]
            assert skill[field]==aid,(table,key,field)
            assert not aid or aid in ids,(table,key,aid)
assert data["burn_fx"]==465 and data["damage_wait"]==10
ids.add(data["burn_fx"])
frames=cues=0
for aid in sorted(ids):
    source=anims[aid]
    sheet,sequence,pos,sounds=data["fx"][str(aid)]
    import struct
    assert data["hues"][str(aid)]==source["animation_hue"]
    assert data["flashes"][str(aid)]==[[q["frame"],q["flash_scope"],q["flash_duration"]*2,q["condition"],*struct.unpack("<4d",bytes.fromhex(q["flash_color"]["raw"]["hex"]))] for q in source["timings"] if q["flash_scope"]]
    assert pos==source["position"] and len(sequence)==source["frame_max"]
    assert (assets/sheet).read_bytes()==read("graphics/animations/"+sheet[1:])
    for step,ref in zip(sequence,source["frames"],strict=True):
        n=ref["cell_max"]
        cells=[]
        for j in range(n):
            raw=bytes.fromhex(ref["cell_data"]["raw"]["hex"])
            cell=[struct.unpack_from("<h",raw,20+2*(j+col*n))[0] for col in range(8)]
            if cell[0]>=0:cells.append(cell)
        assert step==cells,(aid,frames)
        frames+=1
    for sound,ref in zip(sounds,[x for x in source["timings"] if x["se"]["name"]],strict=True):
        se=ref["se"]
        name=sound[1]
        assert sound==[ref["frame"],"fx_"+se["name"]+Path(name).suffix,se["pitch"],se["volume"],ref["condition"]]
        assert (assets/name).read_bytes()==read("audio/se/"+name[3:])
        cues+=1
print("RGSS animations",len(ids),"frames",frames,"sound cues",cues)
for key,sample in json.loads(Path('verification/edge27.json').read_bytes()).items():
    rows=[json.loads(line)[1] for line in (Path("verification")/("edge-"+key+".log")).read_text("utf8").splitlines()]
    for tag,value in sample.items():assert next(x for x in rows if x[0]==tag)==value
    codes=[r[1] for r in rows if r[0]=="command"]
    assert (126 in codes)==(key!="alive") and (340 in codes)==(key!="early")
    if key=="cross":assert codes.index(126)<codes.index(340)

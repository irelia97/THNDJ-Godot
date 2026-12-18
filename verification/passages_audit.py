"""Independent directional audit against MOD tables, without generated edges."""
from pathlib import Path
import sys,struct,json
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import core,db,mapdata

def table(x):
    return [v for v, in struct.iter_unpack("<H",bytes.fromhex(x["raw"]["hex"])[20:])]

export=json.loads(Path("assets/passages.json").read_bytes())
assert set(export)==set(map(str,core))
checks=pages=0
for i in sorted(core):
    m=mapdata(i)
    out=export[str(i)]
    t=db("Tilesets")[m["tileset_id"]]
    priorities,passages,tiles=map(table,(t["priorities"],t["passages"],m["data"]))
    n=m["width"]*m["height"]
    assert len(out["masks"])==n
    for k in range(n):
        for bit in (1,2,4,8):
            blocked=False
            for z in (2,1,0):
                tid=tiles[z*n+k]
                if passages[tid]&bit:
                    blocked=True
                    break
                if priorities[tid]==0:break
            assert blocked==bool(out["masks"][k]&bit),(i,k,bit)
            checks+=1
    for eid,event in m["events"].items():
        cell=str(event["y"]*m["width"]+event["x"])
        key=f"{i:03}/{eid}"
        rows=next(e["pages"] for e in out["cells"][cell] if e["key"]==key)
        for index,(row,p) in enumerate(zip(rows,event["pages"],strict=True),1):
            t=p["graphic"]["tile_id"]
            c=p["condition"]
            assert row["through"]==p["through"] and row["trigger"]==p["trigger"]
            assert row["solid"]==bool(p["graphic"]["character_name"])
            assert row["mask"]==passages[t]&15 and row["ground"]==(priorities[t]==0)
            assert row["local"]==(key+"/"+c["self_switch_ch"] if c["self_switch_valid"] else "")
            assert row["variable"]==(str(c["variable_id"]) if c["variable_valid"] else "")
            assert row["minimum"]==c["variable_value"]
            assert row["flags"]==[str(c[f"switch{j}_id"]) for j in (1,2) if c[f"switch{j}_valid"]]
            assert row["id"]==key+"/"+str(index)
            assert row["graphic"]==[p["graphic"][field] for field in ("character_name","direction","pattern","opacity")]
            if "switches" in row:
                assert row["switches"]==[cmd["parameters"] for cmd in p["list"] if cmd["code"]==121]
            if "transfer" in row:
                assert any(cmd["code"]==201 and cmd["parameters"][1:5]==row["transfer"] for cmd in p["list"])
            if "touch" in row:
                expected=[cmd["parameters"][1]["list"] for cmd in p["list"] if cmd["code"]==209 and cmd["parameters"][0]==-1]
                assert [op[1][1] for op in row["touch"] if op[0]==209]==[[[m["code"],m["parameters"]] for m in moves] for moves in expected]
            pages+=1
print("MOD map tables OK",len(core),checks,pages)

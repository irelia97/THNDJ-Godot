"""Game_Map 021 and Game_Event 026. Preserve event and page order."""
from array import array
import json

def table(obj):
    return array("H",bytes.fromhex(obj["raw"]["hex"])[20:])

def export(raw,tilesets):
    out={}
    for i,m in raw.items():
        t=tilesets[m["tileset_id"]]
        pas,pri,tiles=map(table,(t["passages"],t["priorities"],m["data"]))
        size=m["width"]*m["height"]
        masks=[]
        for k in range(size):
            mask=0
            for tid in reversed(tiles[k::size]):
                mask|=pas[tid]&15
                if pri[tid]==0:break
            masks.append(mask)
        terrain=[]
        kinds={"Water20":1,"Water1":1,"042-Ground02":2,"室江镇草地":2,"Grass1":2,"044-Road01":3,"室江镇通路":3}
        for k in range(size):
            tid=next((x for x in reversed(tiles[k::size]) if x),0)
            name=t["autotile_names"][tid//48-1] if 48<=tid<384 else ""
            grass=t["tileset_name"]=="map01" and tid in (384,385,386,392,393,394)
            terrain.append(2 if grass else kinds.get(name,0))
        cells={}
        boxes=[]
        for eid,e in m["events"].items():
            key=f"{i:03}/{eid}"
            if any("Chest0" in p["graphic"]["character_name"] for p in e["pages"]):
                boxes.append(e["x"]+e["y"]*m["width"])
            pages=[]
            for index,p in enumerate(e["pages"],1):
                c=p["condition"]
                tile=p["graphic"]["tile_id"]
                pages.append(dict(
                    flags=[str(c[x+"_id"]) for x in ("switch1","switch2") if c[x+"_valid"]],
                    variable=str(c["variable_id"]) if c["variable_valid"] else "",
                    minimum=c["variable_value"],
                    local=key+"/"+c["self_switch_ch"] if c["self_switch_valid"] else "",
                    through=p["through"],solid=bool(p["graphic"]["character_name"]),
                    mask=pas[tile]&15,ground=pri[tile]==0,trigger=p["trigger"]))
                row=pages[-1]
                graphic=p["graphic"]
                if graphic["character_name"]=="鱼":
                    row["swim"]=[[a["code"],a["parameters"]] for a in p["move_route"]["list"]]
                    row["speed"]=p["move_speed"]
                row["id"]=key+"/"+str(index)
                row["graphic"]=[graphic[k] for k in ("character_name","direction","pattern","opacity")]
                if p["trigger"] in (1,2):
                    codes={x["code"] for x in p["list"]}
                    for x in p["list"]:
                        if x["code"]==201 and x["parameters"][0]==0:
                            row["transfer"]=x["parameters"][1:5]
                    if "transfer" in row and codes<={0,121,235,201}:
                        row["switches"]=[cmd["parameters"] for cmd in p["list"] if cmd["code"]==121]
                    if codes<={0,121,117,355,101,401,209,210,509}:
                        steps=[]
                        for cmd in p["list"]:
                            b,v=cmd["code"],cmd["parameters"]
                            if b==209 and v[0]==-1:
                                steps.append([b,[-1,[[m["code"],m["parameters"]] for m in v[1]["list"]],v[1]["skippable"]]])
                            if b in (210,117,121):steps.append([b,v])
                            if b==101 and not any(x[0]==101 for x in steps):steps.append([101,[]])
                        row["touch"]=steps
            if len(pages)==2 and not pages[0]["through"] and pages[1]["through"] and pages[1]["local"]==key+"/A":
                commands=[[(c["code"],c["parameters"]) for c in p["list"]] for p in e["pages"]]
                if all([c[0] for c in seq]==[250,123,0] and seq[1][1]==["A",j] for j,seq in enumerate(commands)):
                    for page in pages:page["door"]=key+"/A"
            cells.setdefault(e["y"]*m["width"]+e["x"],[]).append(dict(key=key,pages=pages))
        out[i]=dict(masks=masks,cells=cells,boxes=boxes,terrain=terrain)
    return json.dumps(out,separators=(",",":")).encode()

if __name__=="__main__":
    from src import core,mapdata,db,mod,root,verify
    verify()
    content=export({i:mapdata(i) for i in sorted(core)},db("Tilesets"))
    folder=root/"assets"
    meta=folder/"source.json"
    doc=json.loads(meta.read_bytes())
    (folder/"passages.json").write_bytes(content)
    doc["outputs"]["passages.json"]=mod.digest(content)
    meta.write_text(json.dumps(doc,ensure_ascii=False,indent=2),"utf8")

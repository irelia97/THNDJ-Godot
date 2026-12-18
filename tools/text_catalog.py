"""Sync missing keys only. Run without arguments for a read-only audit."""
from pathlib import Path
import json,sys,re
ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/"text"/"zh_CN"

def unique(pairs):
    result={}
    for k,v in pairs:
        if k in result:raise ValueError(f"duplicate key {k}")
        result[k]=v
    return result

def read(p):
    return json.loads(p.read_text("utf-8-sig"),object_pairs_hook=unique)

def generated():
    load=lambda name:read(ROOT/"assets"/(name+".json"))
    groups={k:{} for k in ("story","choices","speakers","battle","intro","world","skills","recipes","talents")}
    for k,v in load("lines_zh").items():
        kind=k.split("/")[0]
        if kind=="speaker":kind="speakers"
        if (kind=="story" and k.count("/")==5) or (kind=="battle" and k.count("/")==3):
            kind="choices"
        groups[kind][k]=v
    data=load("game")
    for r in data["route"]:groups["world"]["chapter/"+r[5]]=r[1]
    for k,m in data["maps"].items():groups["world"]["map/"+k]=m["name"]
    for k,sk in load("combat")["skills"].items():
        for a in ("name","description"):groups["skills"][f"skill/{k}/{a}"]=sk[a]
    systems=load("systems")
    for r in systems["recipes"]:
        for a in ("name","description"):groups["recipes"][f"recipe/{r['id']}/{a}"]=r[a]
    for i,unit in enumerate(json.loads(Path("assets/lessons.json").read_bytes())["assists"]):
        for k in ("name","desc"):groups["talents"][f"assist/{i}/{k}"]=unit[k]
    for i,t in enumerate(systems["talents"]):
        for j,a in ((0,"type"),(1,"name"),(4,"description")):groups["talents"][f"talent/{i}/{a}"]=t[j]
    goods=groups["items"]={}
    recipes={"Items/"+str(r["id"]) for r in systems["recipes"]}
    for key,label in read(ROOT/"scripts"/"save_catalog.json").items():
        if key in recipes:continue
        goods["goods/"+key+"/name"]=label
    for store in load("town")["stores"].values():
        for r in store:
            key=("Items","Weapons","Armors")[r["kind"]]+"/"+str(r["id"])
            if r.get("description"):goods["goods/"+key+"/description"]=r["description"]
    units=groups["units"]={}
    combat=load("combat")
    for k,a in combat["heroes"].items():units["hero/"+k]=a["name"]
    for party in combat["groups"].values():
        for enemy in party:units["enemy/"+str(enemy["id"])]=enemy["name"]
    for k,a in combat["enemy_skills"].items():units["enemy_skill/"+k]=a["name"]
    titles=groups["titles"]={}
    for n,name,condition in load("titles"):
        titles[f"title/{n}/name"]=name
        titles[f"title/{n}/condition"]=condition
    return groups

def audit(folder,base):
    seen={}
    for p in sorted(folder.glob("*.json")):
        entries=read(p)
        if not isinstance(entries,dict):raise ValueError(str(p))
        for k,v in entries.items():
            if k in seen:raise ValueError(f"{p}: duplicate {k}")
            if not isinstance(v,str):raise ValueError(f"{p}: non-string {k}")
            if k.startswith(("ui/","log/","shop/")) and sorted(re.findall(r"{\w+}",v))!=sorted(re.findall(r"{\w+}",base.get(k,v))):
                raise ValueError(f"{p}: placeholder mismatch {k}")
            seen[k]=v
    return seen

def sync(add=False):
    if add:DEST.mkdir(exist_ok=True,parents=True)
    groups=generated()
    missing=[]
    for group,source in groups.items():
        p=DEST/(group+".json")
        table=read(p) if p.exists() else {}
        if not add:missing.extend(source.keys()-table.keys())
        elif not p.exists() or source.keys()-table.keys():
            # Preserve existing translations, including intentionally edited lines.
            p.write_text(json.dumps({**source,**table},ensure_ascii=False,indent=2)+"\n","utf8")
    if missing:raise ValueError(f"{len(missing)} missing keys, run tools/text_catalog.py --sync")
    base=audit(DEST,{})
    for key in read(ROOT/"config"/"menu_art.json"):
        if key not in base:raise ValueError("missing menu label "+key)
    for script in (ROOT/"scripts").glob("*.gd"):
        for key in re.findall(r'texts[.](?:message|text)\("((?:log|shop)/[a-z_]+)"',script.read_text("utf8")):
            if key not in base:raise ValueError(f"{script}: missing {key}")
    for loc in DEST.parent.iterdir():
        if loc.is_dir() and loc!=DEST:audit(loc,base)
    print("Text catalog OK",len(base),"keys",len(groups),"generated categories")

if __name__=="__main__":sync("--sync" in sys.argv)

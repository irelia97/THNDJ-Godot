"""Compare installed routes with original RGSS events without running the asset builder."""
from pathlib import Path
from functools import cache
from collections import Counter
import json, sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root.parent / "MOD_8.13fix研究"))
import modbase as mod
assets = root / "assets"
data = json.loads((assets / "chapter_two.json").read_bytes())
write = "--sync-derived" in sys.argv
issues = []
counts = Counter()
beds = {}
extra = {}
move_audio = {}
fx = {}
known = json.loads((root/"config/audio.json").read_bytes())["effects"]
def register(group, name):
    key=group+"_"+name
    if name=="014-Inn01":key="rest_me"
    if key in fx:return key
    file=next(p for p in (mod.game/"Audio"/group.upper()).iterdir() if p.stem.lower()==name.lower())
    blob=file.read_bytes()
    if file.suffix.lower()==".mid":
        if key in known:return key
        sys.path.insert(0,str(root/"tools"))
        import os
        os.environ["TH_MOD"]=str(mod.game)
        from chapter_details import render_midi
        blob=render_midi(blob)
    dest=next((p.name for p in assets.glob("*"+(".wav" if file.suffix.lower()==".mid" else file.suffix))
               if p.stat().st_size==len(blob) and p.read_bytes()==blob),None)
    if not dest:
        dest="ch2-"+key+(".wav" if file.suffix.lower()==".mid" else file.suffix.lower())
        if write and not issues:(assets/dest).write_bytes(blob)
    verify((assets/dest).exists() and (assets/dest).read_bytes()==blob,name,"audio source")
    fx[key]=dest
    return key
def verify(ok, *context):
    if not ok:
        issues.append(context)

@cache
def source(mid):
    return mod.normalize(mod.marshal(f"Map{mid:03}"))

for event in ("1","2"):
    for n,name in enumerate(("024-Door01","025-Door02")):
        door=source(30)["events"][event]["pages"][n]["list"][0]
        cue=door["parameters"][0]
        verify(door["code"]==250 and (cue["name"],cue["volume"],cue["pitch"])==(name,80,100),event,n,"home door")
        # Both bedroom dividers are fabric in the HD scene.
        verify((assets/known["curtain_lift"]["file"]).is_file(),event,n,"curtain")
for n in range(3):
    verify(source(36)["events"]["32"]["pages"][n]["list"]==source(2)["events"]["32"]["pages"][n]["list"],n,"recovery scene")

def early_audio(route):
    mid,event,page=map(int,route[5].split("/"))
    ops=source(mid)["events"][str(event)]["pages"][page-1]["list"]
    cues={row[0]:row for block in route[7].values() for row in block if row[1] in (249,250)}
    expected={}
    for n,cmd in enumerate(ops):
        code=cmd["code"]
        if code not in (249,250):continue
        cue=cmd["parameters"][0]
        name=("me_" if code==249 else "se_")+cue["name"]
        expected[n]=[code,[name,cue["volume"],cue["pitch"]]]
        verify(name in known or name in fx,route[5],name,"missing effect")
    verify({n:r[1:3] for n,r in cues.items()}==expected,route[5],"early effects")
    counts["early_effects"]+=len(expected)
    counts["early_pages"]+=1

# Check page selection and directional collision on every installed map in this range.
import struct
def table(obj):
    return [x[0] for x in struct.iter_unpack("<H",bytes.fromhex(obj["raw"]["hex"])[20:])]
base=json.loads((assets/"passages.json").read_bytes())
inter=json.loads((assets/"interlude.json").read_bytes())
for r in json.loads((assets/"game.json").read_bytes())["route"]:
    if r[5] in ("029/8/1","030/4/1"):early_audio(r)
rooms=json.loads((assets/"nao_rooms.json").read_bytes())
floors={i:base[str(i)] for i in [29,30]}
floors.update({32:inter["pages"],36:inter["dpages"],37:inter["tpages"],
               43:inter["dp"],44:inter["rp"],45:inter["sp"]})
for chunk in (data,rooms):
    floors.update({int(i):v for i,v in chunk["floor"].items()})
tilesets=mod.normalize(mod.marshal("Tilesets"))
roaming={}
unmatched=[]
for mid, floor in sorted(floors.items()):
    raw=source(mid)
    counts["floors"]+=1
    size=raw["width"]*raw["height"]
    tiles=table(raw["data"])
    ts=tilesets[raw["tileset_id"]]
    mask,priority=table(ts["passages"]),table(ts["priorities"])
    verify(len(floor["masks"])==size,mid,"grid size")
    for cell in range(size):
        bits=0
        for tile in reversed(tiles[cell::size]):
            bits|=mask[tile]&15
            if priority[tile]==0:break
        verify(bits==floor["masks"][cell],mid,cell,"mask")
    counts["cells"]+=size
    for k,event in raw["events"].items():
        prefix=f"{mid:03}/{k}"
        dest=event["x"]+event["y"]*raw["width"]
        rows=[obj for obj in floor["cells"].get(str(dest),[]) if obj["key"]==prefix]
        verify(len(rows)==1,prefix,"cell")
        if not rows:continue
        pages=rows[0]["pages"]
        verify(len(pages)==len(event["pages"]),prefix,"page count")
        for n,(src,got) in enumerate(zip(event["pages"],pages),1):
            key=f"{prefix}/{n}"
            c=src["condition"]
            flags=[str(c[s+"_id"]) for s in ("switch1","switch2") if c[s+"_valid"]]
            verify(got["trigger"]==src["trigger"] and got["flags"]==flags and got["through"]==src["through"]
                   and got["local"]==(prefix+"/"+c["self_switch_ch"] if c["self_switch_valid"] else "")
                   and got["variable"]==(str(c["variable_id"]) if c["variable_valid"] else "")
                   and got["minimum"]==c["variable_value"],key,"page condition")
            counts["page_conditions"]+=1
            ops={op["code"] for op in src["list"]}
            if key in data["places"] and 301 in ops and src["move_type"]==1:
                assert src["trigger"]==2 and src["move_frequency"]==6 and not src["through"]
                roaming[key]=dict(speed=src["move_speed"],facing=src["graphic"]["direction"]//2-1,encounter=True)
            if str(mid) in data["maps"] and key not in data["places"] and src["trigger"]<=2 and ops & {101,125,126,127,128,201,301,311}:
                if not (c["variable_valid"] and c["variable_id"]==25 and c["variable_value"]>39):
                    unmatched.append(key)
for mid, scene in data["maps"].items():
    orig = source(int(mid))
    verify((scene["w"],scene["h"])==(orig["width"],orig["height"]),mid,"size")
    counts["map_sizes"]+=1

# Compare in source order, including conditions and the destinations of transfers.
codes = {101,102,111,121,122,123,125,126,127,128,129,201,241,242,301,311,314,316,318,411,412,402,404,601,602,603,604}
for mid, _, x, y, seq, key, *_ in data["routes"]:
    _, event, page = map(int,key.split("/"))
    ev = source(mid)["events"][str(event)]
    verify((x,y)==(ev["x"],ev["y"]),key,"event position")
    ops = ev["pages"][page-1]["list"]
    if key=="030/8/1":ops=ops[:178]  # end of the current chapter
    if key=="073/2/1":
        # The monologue is encoded in Ruby continuation lines.
        ops=[dict(o,code=101,parameters=[o["parameters"][0].replace(chr(92),"")])
             if o["code"]==655 and '",0)' not in o["parameters"][0] else o for o in ops]
    counts["pages"]+=1
    trap=any(op["code"]==311 and op["parameters"][0]==0 for op in ops)
    if trap:
        compact=[o for o in ops if o["code"] not in (0,509)]
        verify([x["code"] for x in compact]==[250,209,210,224,311,209],key,"trap order")
        cue=compact[0]["parameters"][0]
        verify((cue["name"],cue["volume"],cue["pitch"])==("a攻击-剑-重-001",100,100),key,"trap sound")
        color,duration=compact[3]["parameters"]
        verify(struct.unpack("<4d",bytes.fromhex(color["raw"]["hex"]))==(255,0,0,155) and duration==10,key,"trap flash")
        counts["trap_sequences"]+=1
    indices=[]
    for j,row in enumerate(seq):
        code={"say":101,"pick":102,"fight":301}.get(row[0],row[0])
        if code in codes:indices.append((j,code))
    original=[(n,o["code"]) for n,o in enumerate(ops) if o["code"] in codes and not (key=="032/1/1" and o["code"]==241)]
    verify([c for _,c in indices]==[c for _,c in original],key,"op order",len(indices),len(original))
    if len(indices)!=len(original):continue
    for (j,c),(n,_) in zip(indices,original):
        row=seq[j]
        v=ops[n]["parameters"]
        if c==101:
            text=v[0]
            for line in ops[n+1:]:
                if line["code"]!=401:break
                text+=line["parameters"][0]
            verify(text==("：".join(row[1][:2]) if row[1][0] else row[1][1]),key,n,"dialogue")
        elif c==301:verify(row[3]==v[0] and row[6]==v[1],key,n,"troop")
        elif c==102:verify(row[1]==v[0],key,n,"choices")
        elif c==402:verify(row[1][1]==v[0],key,n,"option")
        else:verify(row[1]==v,key,n,c,"parameters")
        counts[str(c)]+=1
    # Keep save cursors stable. Attach omitted sound commands before the next retained row.
    pos={j:n for (j,_),(n,_) in zip(indices,original)}
    for j,row in enumerate(seq):
        if isinstance(row[0],int) and row[0] not in codes and len(row)>2:
            if row[2]<len(ops) and ops[row[2]]["code"]==row[0]:pos[j]=row[2]
    covered={row[2] for row in seq if row[0] in (249,250)}
    covered.update(row[0] for group in data["timings"].get(key,{}).values() for row in group if row[1] in (249,250))
    for n,o in enumerate(ops):
        c=o["code"]
        if c==509 and o["parameters"][0]["code"]==44:
            name=o["parameters"][0]["parameters"][0]["name"]
            move_audio[name]=fx[register("se",name)]
            counts["movement_audio"]+=1
        if c in (249,250):
            counts["ME" if c==249 else "SE"]+=1
            if n in covered or trap:continue
            sound=o["parameters"][0]
            effect=register("me" if c==249 else "se",sound["name"])
            j=min((j for j,v in pos.items() if v>n),default=len(seq))
            group=extra.setdefault(key,{}).setdefault(str(j),[])
            if group:
                for m in range(group[-1][0]+1,n):
                    if ops[m]["code"]==106:group.append([m,106,ops[m]["parameters"],[]])
            group.append([n,c,[effect,sound["volume"],sound["pitch"]],[]])
            counts["supplemented"]+=1
        if c not in [245,246,247,248]:continue
        j=min((j for j,v in pos.items() if v>n),default=len(seq))
        beds.setdefault(key,{}).setdefault(str(j),[]).append([c,o["parameters"],n])
        counts["ambient"]+=1

def sync(path,content):
    if write and not issues:path.write_bytes(content)
    verify(path.exists() and path.read_bytes()==content,path.name,"bytes")

files={"BGM/you make my day musicbox ver.mp3":"20.mp3",
       "BGM/08追跡.mp3":"2.mp3","BGS/005-Rain01.ogg":"27.ogg","BGS/014-Fire02.ogg":"28.ogg",
       "BGM/PI10紫陌桑田.mp3":"1.mp3","BGM/前序独白.mp3":"7.mp3",
       "ME/章节.mp3":"chapter.mp3","BGM/空轨SCBGM.mp3":"ch2-contest.mp3",
       "SE/m魔法-圣-重-011.wav":"ch2-mirror.wav","SE/028-Door05.ogg":"se_028-Door05.ogg",
       "BGM/27 Track27.mp3":"9.mp3","BGM/竜の眠る道.mp3":"ch2-desert.mp3",
       "BGS/16 一条美雲 ～真実を盗む大ドロボウ.mp3":"8.mp3","BGS/002-Wind02.ogg":"wind.ogg",
       "BGS/004-Wind04.ogg":"ch2-wind.ogg","SE/a攻击-剑-重-001.wav":"fx_a攻击-剑-重-001.wav"}
for name,file in [("27 Track27.mp3","ch2-secret.mp3"),("第2章战斗.mp3","ch2-battle.mp3")]:
    verify((assets/file).read_bytes()==(mod.game/"Audio/BGM"/name).read_bytes(),file,"early music")
    counts["audio_files"]+=1
for name,(file,pitch) in data["songs"].items():
    files["BGM/"+name+Path(file).suffix]=file
for name,file in files.items():
    verify((mod.game/"Audio"/name).read_bytes()==(assets/file).read_bytes(),file,"audio")
    counts["audio_files"]+=1
troops=mod.normalize(mod.marshal("Troops"))
battle={}
for tid in [*range(29,52),211]:
    cues=[o["parameters"][0] for page in troops[tid]["pages"] for o in page["list"] if o["code"]==241]
    assert len(cues)<=1
    if cues:
        cue=cues[0]
        battle[str(tid)]=[cue["name"],cue["volume"],cue["pitch"]]
        file="ch2-battle.mp3" if tid<35 else data["songs"][cue["name"]][0]
        verify((assets/file).read_bytes()==(mod.game/"Audio/BGM"/(cue["name"]+".mp3")).read_bytes(),tid,"battle track")
    counts["troops"]+=1
assert not mod.normalize(mod.marshal("System"))["battle_bgm"]["name"]
for name,file in [("砕月.mp3","ch2-suika.mp3"),("010-River01.ogg","ch2-river.ogg")]:
    sync(assets/file,(mod.game/"Audio/BGS"/name).read_bytes())
    counts["audio_files"]+=1
for name,r in inter.items():
    if name.endswith("route"):early_audio(r)
sync(assets/"chapter_patrols.json",json.dumps(roaming,indent=1).encode())
sync(assets/"chapter_audio.json",json.dumps(dict(beds=beds,battle=battle,extra=extra,fx=fx,moves=move_audio),ensure_ascii=False,indent=1).encode())
report=dict(counts=counts,issues=issues,random_encounter_pages=list(roaming),review_unmapped_pages=unmatched)
print("Manual review: moving encounters",len(roaming),"unmapped candidates",len(unmatched))
(root/"verification/logs/mod_ch2_compare.json").write_text(json.dumps(report,ensure_ascii=False,indent=1),"utf8")
print(counts,len(issues),issues[:10])
if issues:sys.exit(1)

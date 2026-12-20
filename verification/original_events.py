"""Read original RXDATA without running Ruby. Compare event streams, index all script definitions and emit review queues."""
import collections, csv, json, re, sys, zlib
from pathlib import Path
root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root.parent / "MOD_8.13fix研究"))
import modbase as mod

out = root / "verification/reports/original"
out.mkdir(exist_ok=True, parents=True)
def load(name):
    return json.loads((root/"assets"/(name+".json")).read_bytes())

def table(name, columns):
    f=(out/(name+".csv")).open("w", encoding="utf-8-sig", newline="")
    files.append(f)
    writer=csv.writer(f)
    writer.writerow(columns.split())
    return writer.writerow

files=[]
page=table("events","原版事件页 来源 指令数 指令分布 调用公共事件 内容SHA256")
script=table("scripts","槽位 脚本 行数 字节 SHA256")
method=table("methods","槽位 行号 方法 音效或状态写入")
inline=table("inline","事件页 下标 原版脚本")
diff=table("review","事件页 指令 原版次数 主序列及附加轨次数 原版下标")
# Only the recorded presentation differences are excluded. A different page,
# opcode, count or source index requires review again.
with (root/"verification/event_hd_presentation.csv").open(encoding="utf-8-sig",newline="") as f:
    hd_only=collections.Counter(tuple(row) for row in list(csv.reader(f))[1:])
errors=[]
counts=collections.Counter()
defs=collections.defaultdict(list)
used=collections.Counter()
def verify(ok,*why):
    if not ok:errors.append(why)

def read(key):
    raw=mod.normalize(mod.marshal(key))
    ref=mod.scene(int(key[3:])) if re.fullmatch(r"Map\d+",key) else mod.db(key)
    verify(raw==ref,"原版与研究副本不一致",key)
    return raw

for slot,(_,title,packed) in enumerate(mod.marshal("Scripts")):
    body=zlib.decompress(packed)
    verify(body.decode()==mod.script(slot),"脚本副本",slot)
    lines=body.decode().splitlines()
    counts["scripts"]+=1
    counts["lines"]+=len(lines)
    script([slot,title.decode(),len(lines),len(body),mod.digest(body)])
    starts=[(j,m[1]) for j,t in enumerate(lines) if (m:=re.match(r"^\s*def\s+([^\s(;]+)",t))]
    for i,(n,name) in enumerate(starts):
        end=starts[i+1][0] if i+1<len(starts) else len(lines)
        effects=[str(k+1) for k in range(n,end) if re.search(r'Audio\.|(?:se|me|bgm|bgs)_play|gain_(?:item|gold|weapon|armor)|\$(?:game_switches|game_variables)\[[^]]+\]\s*[-+*/]?=',lines[k].split("#")[0])]
        method([slot,n+1,name," ".join(effects)])
        counts["method_headers"]+=1
        if re.fullmatch(r"command_\d+",name):defs[int(name[8:])].append(f"{slot}:{n+1}")

g,c,i=load("game"),load("chapter_two"),load("interlude")
audio=load("chapter_audio")
installed=set(load("passages")) | set(c["floor"]) | set(load("nao_rooms")["floor"]) | set("32 36 37 43 44 45".split())
early=g["route"]+[v for k,v in i.items() if k.endswith("route")]
routes={r[5]:r for r in early+c["routes"]}
# 017/2/3 has both a chapter-one side route and a revisit implementation.
verify([r[5] for r in early if r[5] in {v[5] for v in c["routes"]}]==["017/2/3"],"路线交集")
reactions={}
transfers={}
sewer=load("sewer_scene")
effects=json.loads((root/"config/audio.json").read_bytes())["effects"]
common={}
aliases={"rest_me":"me_014-Inn01","room_mirror":"se_m魔法-爆气-中-004","ch2_mirror":"se_m魔法-圣-重-011"}
for cue in ("pc-Windows 启动时奏乐","pc-Decision2","pc-m魔法-冥-中-015","pc-s系统-警告-中-006","pc-054-Cannon03","room_mirror","ch2_mirror","event_gain","event_loss"):
    name={"event_gain":"006-System06","event_loss":"005-System05"}.get(cue,aliases.get(cue,cue)[3:])
    src=next(p for p in (mod.game/"Audio/SE").iterdir() if p.stem.lower()==name.lower())
    file={"room_mirror":"fx_"+name+".wav","ch2_mirror":"ch2-mirror.wav","event_gain":"006-System06.ogg","event_loss":"equip_se.ogg"}.get(cue,cue+src.suffix)
    verify(src.read_bytes()==(root/"assets"/file).read_bytes(),cue,"声音内容")
books={**g["book"],**load("nao_rooms")["book"]}

def dialogue(key,ops,lines):
    def plain(value):
        return re.sub(r'\\(?:[.!|><^]|[cC]\[\d+\])','',value).removesuffix('\\t')
    original=[]
    for x in ops:
        if x["code"]==101:original.append(x["parameters"][0])
        if x["code"]==401:original[-1]+=x["parameters"][0]
    if key=="073/2/1":
        # The monologue uses Ruby continuations, checked in mod_ch2_compare.py.
        return
    got=[plain("：".join(t[:2]) if t[0] else t[1]) for t in lines]
    verify(len(original)==len(got),key,"对话条数")
    for n,(a,b) in enumerate(zip(original,got)):
        verify(plain(a)==b,key,n,"正文",a,b)
    counts["dialogue_comparisons"]+=len(got)

line_ids=load("line_ids")
extra_ids={}
chapter_lines={}
commands=load("commands")
seen=set()
checks={121,122,123,125,126,127,128,129,311,314,316,318}
names={"say":101,"pick":102,"fight":301}
def scan(key,ops,group):
    counts[group]+=1
    counts["commands"]+=len(ops)
    seen.add(key)
    codes=collections.Counter(x["code"] for x in ops)
    used.update(codes)
    calls=[str(x["parameters"][0]) for x in ops if x["code"]==117]
    if key in routes:group="剧情序列"
    elif key in commands:group="指令表"
    page([key,group,len(ops),json.dumps(codes)," ".join(calls),mod.digest(json.dumps(ops,sort_keys=True).encode())])
    for n,x in enumerate(ops):
        if x["code"] in (355,655) or x["code"]==111 and x["parameters"][0]==12:
            inline([key,n,json.dumps(x["parameters"],ensure_ascii=False)])
            counts["inline"]+=1
    if key in books and key not in line_ids:
        extra_ids[key]=[n for n,o in enumerate(ops) if o["code"]==101]
    if key in books:
        dialogue(key,ops,books[key])
        counts["book_pages"]+=1
    if key in commands:
        rows=commands[key]
        verify(len(rows)==len(ops),key,"指令数")
        for j,(row,x) in enumerate(zip(rows,ops)):
            if key.startswith("Troops/") and x["code"] in (101,104,108,223,241,250,337,355,401,655):continue
            verify(row[:2]==[x["code"],x["indent"]],key,j,"指令")
            if x["code"] not in (223,231):verify(row[2]==x["parameters"],key,j,"参数")
    if key not in routes:return
    for r in [v for v in early if v[5]==key and v is not routes[key]]+[routes[key]]:
        compare(key,ops,r)

def compare(key,ops,r):
    counts["routes"]+=1
    if key=="030/8/1":ops=ops[:178]
    dialogue(key,ops,[x[1] for x in r[4] if x[0]=="say"])
    by=collections.defaultdict(list)
    for j,x in enumerate(ops):by[x["code"]].append(j)
    rows=[(names.get(x[0],x[0]),x[1]) for x in r[4]]
    for track in [r[7],c["timings"].get(key,{}),audio["extra"].get(key,{})]:
        for group in track.values():
            rows.extend((x[1],x[2]) for x in group)
    # Preserve saved cursor positions. Bind common event 41 to the next retained instruction.
    if r is routes[key] and key in c["places"]:
        for n in by[117]:
            num=ops[n]["parameters"][0]
            verify(num in (1,2,41),key,n,"未审查的公共事件",num)
            if num!=41:continue
            if n<=1:cursor=n
            else:
                prev=max(j for j,t in enumerate(r[4]) if t[0]==209 and t[2]<n)
                cursor=prev+1
                verify(all(x["code"] in (509,210) for x in ops[r[4][prev][2]+1:n]),key,n,"朝向时序")
            common.setdefault(key,[]).append(cursor)
    # Attach missing map reactions only to dialogue within the same branch.
    # Retained 207s and the existing sewer timeline already dispatch their own cues.
    spoken=[j for j,t in enumerate(r[4]) if t[0]=="say"]
    source_lines=by[101]
    if key=="073/2/1":
        source_lines=sorted(source_lines+[j for j in by[655] if '",0)' not in ops[j]["parameters"][0]])
    if key in line_ids:verify(line_ids[key]==source_lines,key,"原文下标")
    else:extra_ids[key]=source_lines
    for idx,n in zip(spoken,source_lines):
        line=r[4][idx][1][1]
        if key not in line_ids:chapter_lines[f"story/{key}/{n}"]=line
    for row in r[4]:
        if row[0]=="pick":
            verify(ops[row[2]]["code"]==102 and [s.removeprefix("←") for s in ops[row[2]]["parameters"][0]]==[s.removeprefix("←") for s in row[1]],key,row[2],"选项")
            for j,v in enumerate(row[1]):
                if key not in line_ids:chapter_lines[f"story/{key}/{row[2]}/{j}"]=v
    verify(len(spoken)==len(source_lines),key,"台词数")
    late=any(r is v for v in c["routes"])
    retained={x[0] for group in r[7].values() for x in group if x[1]==207}
    retained.update(t[2] for t in r[4] if t[0]==207)
    if key=="016/1/1":retained.update(map(int,sewer["commands"]))
    for n in by[207]:
        actor,aid=ops[n]["parameters"]
        if n in retained:continue
        if late and aid==67:
            cursor=next((j for j,t in enumerate(r[4]) if t[0]==209 and n<t[2]<=n+3),None)
            verify(cursor is not None,key,n,"传送动画")
            transfers.setdefault(key,{}).setdefault(str(cursor),[]).append(str(actor or int(key.split("/")[1])))
            counts["transfers"]+=1
            continue
        if not 51<=aid<=64 and aid!=534:continue
        line=next((j for j in source_lines if j>n),None)
        if line is None or any(x["code"] in (102,201,301,402,411,412,404,119,115) for x in ops[n+1:line]):
            counts["unbound_reactions"]+=1
            continue
        idx=spoken[source_lines.index(line)]
        tag=("late/" if late else "early/")+key
        reactions.setdefault(tag,{}).setdefault(str(idx),[]).append([actor or int(key.split("/")[1]),aid])
        counts["reactions"]+=1
    # RGSS move route subcommand 44 plays SE. Editor rows 509 mirror it.
    src_moves=[m["parameters"][0] for n in by[209] for m in ops[n]["parameters"][1]["list"] if m["code"]==44]
    got_moves=[m[1] for x,v in rows if x==209 for m in v[1] if m[0]==44]
    verify(len(src_moves)==len(got_moves),key,"移动路线音效数")
    for a,b in zip(src_moves,got_moves):
        file=audio["moves"].get(b[0],b[0])
        src=next(p for p in (mod.game/"Audio/SE").iterdir() if p.stem==a["name"])
        verify((root/"assets"/file).read_bytes()==src.read_bytes() and b[1:]==[a["volume"],a["pitch"]],key,"移动路线音效",b)
        counts["movement_audio"]+=1
    actual=collections.Counter(x for x,v in rows)
    # Account for derived side tracks without counting editor mirrors a second time.
    tag=("late/" if late else "early/")+key
    actual[207]+=sum(map(len,reactions.get(tag,{}).values()))
    if key=="016/1/1":actual[207]+=len(sewer["commands"])
    if late:
        actual[117]+=len(common.get(key,[]))
        actual[207]+=sum(map(len,transfers.get(key,{}).values()))
        for group in audio["beds"].get(key,{}).values():actual.update(x[0] for x in group)
        if any(ops[n]["parameters"][0]==0 for n in by[311]):
            # Six-command trap checked independently against the original in mod_ch2_compare.
            actual.update([250,210,224])
    for op in sorted(set(actual)|set(by)):
        if op not in (0,401,509,108,408) and actual[op]!=len(by[op]):
            row=(key,str(op),str(len(by[op])),str(actual[op])," ".join(map(str,by[op])))
            if op in {104,203,204,221,222,223,224,225,231,232,234,235} and hd_only[row]:
                hd_only[row]-=1
                counts["hd_presentation_excluded"]+=1
                continue
            diff(row)
            counts["review_groups"]+=1
    expected=[(x["code"],x["parameters"]) for x in ops if x["code"] in checks]
    got=[(x,v) for x,v in rows if x in checks]
    counts["state_ops"]+=len(expected)
    verify(expected==got,key,"状态变更顺序或参数",expected,got)
    for code,prefix in [(249,"me_"),(250,"se_")]:
        source=[ops[n]["parameters"][0] for n in by[code]]
        target=[v for x,v in rows if x==code]
        if code==250 and any(ops[n]["parameters"][0]==0 for n in by[311]):continue # mod_ch2_compare verifies trap handler
        verify(sorted((prefix+a["name"],a["volume"],a["pitch"]) for a in source)==sorted((aliases.get(a[0],a[0].replace("pc-","se_")),a[1],a[2]) for a in target),key,"音效",code,target)
        counts["explicit_audio"]+=len(source)

skills=read("Skills")
icons=load("menu_rules")["skill_icons"]
for ext in (i["combat"],c["combat"]):
    for group in ("skills","enemy_skills"):
        for k in ext.get(group,{}):
            name=skills[int(k)]["icon_name"]
            verify(icons.get(k)=="i"+name+".png" and (root/"assets"/icons[k]).is_file(),k,"技能图标",name)
infos=read("MapInfos")
verify(set(infos)=={str(int(f.stem[3:])) for f in (mod.game/"Data").glob("Map[0-9]*.rxdata")},"地图目录")
for mid in sorted(map(int,infos)):
    data=read(f"Map{mid:03}")
    counts["maps"]+=1
    for eid,ev in data["events"].items():
        for j,p in enumerate(ev["pages"],1):
            scan(f"{mid:03}/{eid}/{j}",p["list"],"installed_pages" if str(mid) in installed else "other_pages")
for x in read("CommonEvents"):
    if x:scan("CommonEvents/"+str(x["id"]),x["list"],"common")
for x in read("Troops"):
    if x:
        for j,p in enumerate(x["pages"]):scan(f'Troops/{x["id"]}/{j}',p["list"],"troop_pages")
verify(not ((set(routes)|set(commands)|set(books))-seen),"找不到原版事件",sorted((set(routes)|set(commands)|set(books))-seen))
opcode=table("opcodes","指令 次数 同名定义位置_按加载顺序")
for k,v in sorted(used.items()):opcode([k,v," ".join(defs[k])])
# Last loaded reward hooks supersede the stock interpreter.
for code in range(125,129):
    verify(defs[code] and defs[code][-1].startswith("147:"),code,"奖励指令覆写",defs[code])
    text=mod.script(147).split("def command_"+str(code),1)[1].split("def command_",1)[0]
    for cue in ("005-System05","006-System06"):
        verify(cue in text,code,cue)
verify(counts["unbound_reactions"]==0,"需要单独安排的表情",counts["unbound_reactions"])
for f in files:f.close()
# A backlog is not approval. Diff against the previous inventory so new omissions cannot hide in it.
baseline=root/"verification/event_review.csv"
def inventory(path):
    with path.open(encoding="utf-8-sig",newline="") as f:
        return collections.Counter(tuple(r) for r in list(csv.reader(f))[1:])
current=inventory(out/"review.csv")
if baseline.exists():
    old=inventory(baseline)
    for row in (current-old):errors.append(("新增或变化的差异",row))
    for row in (old-current):errors.append(("已消失或变化的差异",row))
else:errors.append(("缺少差异清单",))
import struct
animations=read("Animations")
extra={}
for aid in {pair[1] for track in reactions.values() for group in track.values() for pair in group}:
    a=animations[aid]
    name=a["animation_name"]+".png"
    verify((root/"assets"/("a"+name)).read_bytes()==(mod.game/"Graphics/Animations"/name).read_bytes(),aid,"表情图")
    frames=[]
    for frame in a["frames"]:
        size=frame["cell_max"]
        values=struct.unpack_from("<%dh"%(size*8),bytes.fromhex(frame["cell_data"]["raw"]["hex"]),20)
        frames.append([list(values[j::size]) for j in range(size) if values[j]>=0])
    cues=[]
    for t in a["timings"]:
        se=t["se"]
        if not se["name"]:continue
        cue="se_"+se["name"]
        dest=effects[cue]["file"]
        source=next(p for p in (mod.game/"Audio/SE").iterdir() if p.stem==se["name"])
        verify((root/"assets"/dest).read_bytes()==source.read_bytes(),aid,"表情音效")
        cues.append([t["frame"],cue,se["pitch"]/100,se["volume"]/100])
    spec=["a"+name,a["position"],frames,cues]
    if str(aid) in sewer["animations"]:verify(sewer["animations"][str(aid)]==spec,aid,"已有表情")
    else:extra[str(aid)]=spec
reaction_file=root/"assets/story_reactions.json"
obj=dict(tracks=reactions,animations=extra,transfers=transfers)
if "--sync-facing" in sys.argv and not errors:reaction_file.write_text(json.dumps(obj,ensure_ascii=False),"utf8")
verify(reaction_file.exists() and json.loads(reaction_file.read_bytes())==obj,"地图表情和音效")
line_file=root/"assets/chapter_line_ids.json"
if "--sync-facing" in sys.argv and not errors:
    line_file.write_text(json.dumps(extra_ids),"utf8")
if not errors:
    (out/"chapter_lines.json").write_text(json.dumps(chapter_lines,ensure_ascii=False,indent=1),"utf8")
verify(line_file.exists() and json.loads(line_file.read_bytes())==extra_ids,"续章对话索引")
path=root/"assets/party_facing.json"
if "--sync-facing" in sys.argv and not errors:
    path.write_text(json.dumps(common,indent=1),"utf8")
counts["facing_calls"]=sum(map(len,common.values()))
verify(path.exists() and json.loads(path.read_bytes())==common,"随行队员转向表")
(out/"summary.json").write_text(json.dumps(dict(counts=counts,errors=errors),ensure_ascii=False,indent=2),"utf8")
print(counts,len(errors),str(errors[:3])[:500])
if errors:sys.exit(1)

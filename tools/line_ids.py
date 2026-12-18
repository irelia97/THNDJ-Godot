"""Export text independently of saves and gameplay data."""
import json,re
def export(book,route,world,intro,put):
    from src import tab
    styled={}
    targets={}
    color=re.compile(r"\\[cC]\[([0-7])\]")
    for entry in tab("剧情演出总索引"):
        if entry["分组"]!="第一章":continue
        event=entry["位置"][3:]
        k=int(entry["下标"])
        targets[f"story/{event}/{k}"]=entry["气泡"]
        if not color.search(entry["正文"]):continue
        raw=re.sub(r"\\[.!|><^]","",entry["正文"]).replace("\n","")
        body=raw.partition("：")[2] if book[event][k][0] else raw
        styled[f"story/{event}/{k}"]=body
    ids={}
    lines={}
    def speaker(s):
        if s:lines["speaker/"+s]=s
    for event,rows in book.items():
        ids[event]=list(rows)
        for k,row in rows.items():
            speaker(row[0])
            lines[f"story/{event}/{k}"]=row[1].replace(chr(92),"").removesuffix("t")
    for r in route:
        for row in r[4]:
            if row[0]=="pick":
                for i,value in enumerate(row[1]):lines[f"story/{r[5]}/{row[2]}/{i}"]=value
    for scene,rows in world["dialogue"].items():
        for i,row in enumerate(rows):
            key=f"battle/{scene}/{i}"
            if row[0]=="line":
                speaker(row[1])
                if color.search(row[2]):styled[key]=row[2]
                lines[key]=re.sub(r"\\[cC]\[\d+\]","",row[2]).replace(chr(92),"")
            elif row[0]=="pick":
                for j,value in enumerate(row[1]):lines[f"{key}/{j}"]=value
    for i,value in enumerate(intro[1]):lines[f"intro/{i}"]=value
    for key,body in styled.items():
        plain=color.sub("",body).replace(chr(92),"")
        if key.startswith("story/"):plain=plain.removesuffix("t")
        assert plain==lines[key],(key,body,lines[key])
        styled[key]=[plain,[[len(color.sub("",body[:m.start()]).replace(chr(92),"")),int(m[1])] for m in color.finditer(body)]]
    print("Rich dialogue",len(styled),sum(1 for v in styled.values() for _,c in v[1] if c))
    put("line_targets.json",json.dumps(targets).encode())
    put("line_colors.json",json.dumps(styled,ensure_ascii=False).encode())
    put("line_ids.json",json.dumps(ids).encode())
    put("lines_zh.json",json.dumps(lines,ensure_ascii=False,indent=1).encode())

if __name__=="__main__":
    from src import tab,root,mod,verify
    verify()
    out=root/"assets"
    load=lambda name:json.loads((out/name).read_bytes())
    data=load("game.json")
    info=load("source.json")
    book={}
    for r in tab("剧情演出总索引"):
        if r["分组"]=="第一章":book.setdefault(r["位置"][3:],{})[int(r["下标"])]=None
    for event,rows in book.items():
        book[event]=dict(zip(rows,data["book"][event],strict=True))
    def put(name,blob):
        (out/name).write_bytes(blob)
        info["outputs"][name]=mod.digest(blob)
    export(book,data["route"],load("world_events.json"),load("intro.json"),put)
    (out/"source.json").write_text(json.dumps(info,ensure_ascii=False,indent=2),"utf8")

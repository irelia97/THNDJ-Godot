"""MOD 149, 189, 210. Keep the keys used by old local saves."""
from src import *
def export_kamon():
    for a in db("Actors")[1:6]:
        name=a["name"].strip()
        (root/"assets"/("profile_"+name+".png")).write_bytes(read("graphics/battlers/"+name+"_p.png"))
        (root/"assets"/("kamon_"+name+".png")).write_bytes(read("graphics/kamon/"+name+".png"))

def export_icon(r):
    name=r['icon_name']
    src=('graphics/icons/'+name+'.png').lower()
    if not name or src not in paths:return ''
    dst=root/'assets'/('i'+name+'.png')
    if not dst.exists():dst.write_bytes(read(src))
    return dst.name

def export():
    export_kamon()
    import zlib
    meta={}
    for kind,table in enumerate(['Items','Weapons','Armors']):
        for r in db(table):
            if not r or not r['name']:continue
            label=r['name']
            parts=re.split(' +-',label)
            icon=export_icon(r)
            item=dict(name=label,kind=kind,id=r['id'],price=r['price'],sell=r['price']>0 and 's' not in ''.join(parts[1:]),description=r['description'].split('@')[0],occasion=r.get('occasion',3),icon=icon if (root/'assets'/icon).is_file() else '')
            if kind==2:item['gear']={k:r[k] for k in 'kind pdef mdef dex_plus agi_plus int_plus str_plus eva guard_element_set guard_state_set auto_state_id'.split()}
            if label in meta:meta[label]['sell']=False
            else:meta[label]=item
    classes={}
    for i in range(1,6):
        a=db('Actors')[i];c=db('Classes')[a['class_id']]
        classes[i]=dict(title=c['name'],armor=c['armor_set'],weapon=c['weapon_set'],fixed=[a['weapon_fix']]+[a[f'armor{k}_fix'] for k in range(1,5)])
    def source(i):return zlib.decompress(scripts[i][2]).decode()
    prereq={}
    for i in range(244,250):
        for entry in source(i).split('TALENTS["')[1:]:
            head=re.match(r'([^"]+)"\]\["([^"]+)"\]',entry)
            if head:prereq[head[2]]={k:int(v) for k,v in re.findall(r'"([^"]+)"\s*=>\s*(\d+)',entry)}
    prizes={}
    current=None
    for line in source(291).split('=end')[-1].splitlines():
        m=re.search(r'rwd\s*=\s*Rwd.new\("([A-Z_]+)",\s*(\[\d+\]|\d+)(?:,\s*(\d+))?\)',line)
        if m:current=[m[1],int(m[2].strip('[]')),int(m[3] or 1)]
        elif 'Rwd.new(' in line:current=None
        n=re.search(r'TitleReward.new\(\s*(\d+),',line)
        if n and current:
            prizes[n[1]]=current
            current=None
    assert prizes['32']==['ITEM_ID',31,1] and prereq['玩火自焚']['炽热御制']==3
    money={i:int(n) for i,n in re.findall(r'gtr\((\d+)\) if \$game_party.gold >= (\d+)',source(290))}
    # Script 189 uses the later definition of enemy_book_id_set.
    book=source(189)
    excluded=next(i for i,s in enumerate(db("System")["elements"]) if "不加入图鉴" in s)
    extra=json.loads(re.search(r'EX_ENEMIES_LIST\s*=\s*(\[.*?\])',book)[1])
    ids=[r["id"] for r in db("Enemies") if r and r["name"] and struct.unpack_from("<H",bytes.fromhex(r["element_ranks"]["raw"]["hex"]),20+2*excluded)[0]!=1]
    regular=[i for i in ids if i not in extra]
    groups=json.loads((root/"assets/combat.json").read_bytes())["groups"]
    local={int(e["id"]) for group in groups.values() for e in group}
    notes={f"beast/{i}":s.replace(" ","\n") for i,s in re.findall(r'(?m)^\s*CHARA_INFO\[(\d+)\]\s*=\s*"([^"]*)"',book) if int(i) in local}
    skills=db("Skills")
    for group in groups.values():
        for e in group:
            for move in e["actions"]:
                if move["kind"]==1:
                    i=move["skill_id"]
                    notes[f"beast/move/{i}"]=skills[i]["name"]
    for i in range(1,17):notes[f"beast/element/{i}"]=db("System")["elements"][i]
    (root/"text/zh_CN/bestiary.json").write_text(json.dumps(notes,ensure_ascii=False,indent=2),"utf8")
    data=dict(book_order=regular+[i for i in extra if i in ids],book_total=len(regular),goods=meta,classes=classes,elements=db('System')['elements'],prereq=prereq,prizes=prizes,money=money)
    skills=db('Skills')
    combat=json.loads((root/'assets/combat.json').read_bytes())
    ids=[*combat['skills'],*combat['enemy_skills'],'34']
    for chapter in ("interlude","chapter_two"):
        file=root/'assets'/(chapter+'.json')
        if file.exists():
            ext=json.loads(file.read_bytes())['combat']
            for group in ('skills','enemy_skills'):ids.extend(ext.get(group,{}))
    data['skill_icons']={k:export_icon(skills[int(k)]) for k in ids}
    (root/'assets/menu_rules.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),'utf8')
    lines=['模块\t脚本序号\t原名\t方法行号（从1起）']
    for area,ids in [('战斗',[86,87,88,89,103,107,112,113,123,130,131,134,135,196]),('角色',[79,80,81,145,161,188,210,236,239,242,243]),('物资',[78,90,149,151,153,207]),('图鉴与手札',[172,173,174,175,176,189,190,218,286,287,288,289,290,291,293,374]),('系统',[77,82,83,84,85,359,360])]:
        for i in ids:
            rows=zlib.decompress(scripts[i][2]).decode().splitlines()
            methods=[str(n)+' '+s.strip()[4:].split('(')[0] for n,s in enumerate(rows,1) if s.strip().startswith('def ')]
            lines.append('\t'.join([area,str(i),scripts[i][1].decode(),' | '.join(methods)]))
    (root/'verification/reports/P1功能源索引.tsv').write_text('\n'.join(lines),'utf-8-sig')
if __name__=='__main__':export()

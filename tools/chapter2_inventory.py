"""Build a read-only chapter inventory from the pinned MOD. Never evaluate Ruby."""
import collections, csv, hashlib, json, re, sys, zlib
from pathlib import Path
root=Path(__file__).resolve().parents[1]
research=root.parent/'MOD_8.13fix研究'
sys.path.insert(0,str(research))
import modbase as mod
out=root/'docs/间章与第二章/数据'
out.mkdir(parents=True,exist_ok=True)
def emit(name,header,rows):
    with (out/(name+'.csv')).open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.writer(f)
        w.writerow(header.split())
        for row in rows:
            assert len(row)==len(header.split()),row
            w.writerow(["'"+s if isinstance(s,str) and s.startswith(('=','+','-','@')) else s for s in row])
manifest={r['路径']:r['SHA256'] for r in csv.DictReader((research/'MOD文件清单.csv').open(encoding='utf-8-sig'))}
assert len(manifest)==8018
for file,digest in manifest.items():
    assert mod.digest((mod.game/file).read_bytes())==digest,file
def db(name):
    return mod.normalize(mod.marshal(name))
info=db('MapInfos')
sysdata=db('System')
def tree(i):
    return [i]+sum([tree(int(k)) for k,v in info.items() if v['parent_id']==i],[])
chapter=set(tree(34))
zones=sorted(chapter|{29,30,31,32,33,73,76})
assert chapter==set(range(34,73))|{196,197,198}
def group(i):
    if i in (29,30,31,32,33):return '共享枢纽'
    if i in (73,76):return '分线归宿'
    if i>=196:return '跨章回访'
    if i in (67,68,69,70,71):return '梅莉沙漠线'
    if i in (34,35,36):return '章首与荒漠'
    if i<=50:return '直江津'
    if i<=52:return '山洞'
    return '鬼隐之城'
def condition(p):
    c=p['condition']
    a=['S'+str(c[x+'_id']) for x in ('switch1','switch2') if c[x+'_valid']]
    if c['variable_valid']:a.append('V%d≥%d'%(c['variable_id'],c['variable_value']))
    if c['self_switch_valid']:a.append('独立'+c['self_switch_ch'])
    return ' 且 '.join(a) or '无'
def scope(i,p):
    c=p['condition']
    if c['variable_valid'] and c['variable_id']==25 and c['variable_value']>=38:return '后续门槛'
    if i>=196 or any(c[x+'_valid'] and c[x+'_id'] in [186,260] for x in ('switch1','switch2')):return '回访复核'
    return '共享复核' if i not in chapter else '章内候选'
def compact(v):return json.dumps(v,ensure_ascii=False,separators=(',',':'))
def join(v):return '、'.join(map(str,v))
def name(i):return info.get(str(i),{}).get('name','')
def short(v):return str(v).replace('\n',' ').strip()
def commands(p):return [(x['code'],x['parameters']) for x in p['list']]
indents={}
maps=[]; pages=[]; links=[]; choices=[]; changes=[]; cues=[]; ruby=[]; battles=[]; details={}; counts=collections.Counter()
refs=collections.defaultdict(set)
def ref(cat,s,src):
    if s and isinstance(s,str):refs[cat,s].add(src)
def audio(v,where,cat='SE'):
    if isinstance(v,dict):ref('Audio/'+cat,v.get('name'),where)
def route(v,where):
    for cmd in v.get('list',[]):
        a=cmd['parameters']
        if cmd['code']==41:ref('Graphics/Characters',a[0],where)
        if cmd['code']==44:audio(a[0],where)
        if cmd['code']==45:ruby.append([where,'移动路线',short(a[0])])
trans={};troops=db('Troops'); enemies=db('Enemies'); skills=db('Skills'); animations=db('Animations')
ce=db('CommonEvents');tiles=db('Tilesets');actors=db('Actors');classes=db('Classes')
goods={126:db('Items'),127:db('Weapons'),128:db('Armors')}
tids=set();aids=set();sids=set();commons=set()
def scan(where,cs):
    for j,(b,v) in enumerate(cs):
        at=f'{where}#{j}'
        if b==117:commons.add(v[0])
        if b==301:tids.add(v[0])
        if b==207:aids.add(v[1])
        if b==339 and v[2]==1:sids.add(v[3])
        if b==318 and len(v)>2:sids.add(v[2])
        if b==209:route(v[1],at)
        if b==231:ref('Graphics/Pictures',v[1],at)
        if b==222:ref('Graphics/Transitions',v[0],at)
        if b in (241,245,249,250,132,133):audio(v[0],at,{241:'BGM',245:'BGS',249:'ME',250:'SE',132:'BGM',133:'ME'}[b])
        if b in (355,655):
            ruby.append([at,'脚本' if b==355 else '续行',short(v[0])])
            for face in re.findall(r'chat\(\s*-?\d+\s*,\s*"([^"]+)"',v[0]):
                if face!='nil':ref('Graphics/Heads',face,at)
        if b in (125,126,127,128,129,302,605,311,312,313,314,315,316,317,318,319,320,321,322,331,332,333,334,335,336,337,338,339,340,351,352,353,354,117,121,122,123,124):
            label=''
            if b in (121,122):label=sysdata['switches' if b==121 else 'variables'][v[0]]
            if b in goods and goods[b][v[0]]:label=goods[b][v[0]]['name']
            if b==129:label=actors[v[0]]['name']
            if b==117:label=ce[v[0]]['name']
            if b in [302,605] and v[0] in [0,1,2] and goods[126+v[0]][v[1]]:label=goods[126+v[0]][v[1]]['name']
            changes.append([at,b,label,compact(v)])
        if b in (106,201,202,203,204,205,206,207,208,209,210,221,222,223,224,225,231,232,233,234,235,236,241,242,245,246,247,248,249,250,251,301,601,602,603,604) or (b==355 and 'chat(' in str(v)):
            cues.append([at,b,compact(v)])
for i in zones:
    m=db(f'Map{i:03}')
    assert m==mod.scene(i),i
    a=len(pages);start=len(links);bc=len(battles);num=0
    tile=tiles[m['tileset_id']]
    for cat,field in [('Tilesets','tileset_name'),('Panoramas','panorama_name'),('Fogs','fog_name'),('Battlebacks','battleback_name')]:
        ref('Graphics/'+cat,tile[field],f'Map{i:03}')
    for t in tile['autotile_names']:ref('Graphics/Autotiles',t,f'Map{i:03}')
    for channel in ['bgm','bgs']:
        if m['autoplay_'+channel]:audio(m[channel],str(i),channel.upper())
    for f in manifest:
        if f.startswith(f'Graphics/Maps/{i}_'):ref('Graphics/Maps',Path(f).stem,str(i))
    for e,event in m['events'].items():
        for j,p in enumerate(event['pages'],1):
            k=f'{i:03}/{e}/{j}'
            cs=commands(p)
            details[k]=cs
            indents[k]=[row['indent'] for row in p['list']]
            num+=len(cs)
            counts.update(b for b,v in cs)
            q=condition(p)
            tag=scope(i,p)
            xy=f"{event['x']},{event['y']}"
            skin=p['graphic']['character_name']
            ref('Graphics/Characters',skin,k)
            route(p['move_route'],k)
            scan(k,cs)
            text=[v[0] for b,v in cs if b in [101,401,405]]
            pages.append([k,name(i),event['name'],xy,tag,q,['确认','玩家接触','事件接触','自动','并行'][p['trigger']],skin,len(cs),len(text),join(v[0] for b,v in cs if b==301),join(v[1] for b,v in cs if b==201 and v[0]==0),short(''.join(text))[:50]])
            for n,(b,v) in enumerate(cs):
                loc=f'{k}#{n}'
                if b==201:
                    links.append([loc,xy,tag,q,'固定' if not v[0] else '变量',v[1],name(v[1]) if not v[0] else '',v[2],v[3],v[4],v[5]])
                    if not v[0]:trans.setdefault(i,set()).add(v[1])
                if b==301:battles.append([loc,tag,q,v[0],troops[v[0]]['name'],v[1],v[2]])
                if b in [102,103,111,118,119,402,403,601,602,603]:choices.append([loc,tag,q,p['list'][n]['indent'],b,compact(v)])
    maps.append([i,name(i),group(i),info[str(i)]['parent_id'],m['width'],m['height'],m['tileset_id'],tile['tileset_name'],m['bgm']['name'] if m['autoplay_bgm'] else '继承',len(m['events']),len(pages)-a,num,len(links)-start,len(battles)-bc,join(sorted(trans.get(i,[])))])
emit('地图','ID 地图 分区 父图 宽 高 图块ID 图块集 进图音乐 事件 页 指令 传送 战斗 出口',maps)
emit('事件页','定位 地图 事件 坐标 范围 页条件 触发 行走图 指令数 消息行 敌群 传送目标 内容开头',pages)
emit('转场','定位 起点 范围 页条件 类型 目标ID或变量 目标地图 X或变量 Y或变量 方向 淡出参数',links)
emit('分支','定位 范围 页条件 嵌套层 指令 参数',choices)
emit('战斗入口','定位 范围 页条件 敌群ID 敌群名 允许逃走 允许败北',battles)

# Follow direct database links, retaining source paths and distinguishing page triggers.
units=[]; enemyset=set(); tech=[]; linked=[]; done=set(); tdone=set();done_s=set()
for i in (3,4,5,6,7,8,9,10):
    a=actors[i];ref('Graphics/Characters',a['character_name'],f'Actor{i}')
    ref('Graphics/Battlers',a['battler_name'],f'Actor{i}')
    for row in classes[a['class_id']]['learnings']:
        sids.add(row['skill_id'])
        linked.append([f'角色{i}',a['name'],row['skill_id'],'职业学习候选',str(row['level'])])
while commons-done or tids-tdone or sids-done_s:
    for i in sorted(tids-tdone):
        tdone.add(i);t=troops[i]
        for j,p in enumerate(t['pages'],1):
            loc=f'T{i}/{j}'
            scan(loc,commands(p))
            units.append([i,t['name'],join(str(x['enemy_id'])+' '+enemies[x['enemy_id']]['name'] for x in t['members']),j,compact(p['condition']),len(p['list']),join(str(n)+'='+str(b) for n,(b,v) in enumerate(commands(p)) if b in [111,117,121,122,339,340])])
        for x in t['members']:
            n=x['enemy_id']
            if n in enemyset:continue
            enemyset.add(n);en=enemies[n]
            ref('Graphics/Battlers',en['battler_name'],f'敌人{n}')
            aids.update([en['animation1_id'],en['animation2_id']])
            for act in en['actions']:
                if act['kind']==1:
                    sids.add(act['skill_id'])
                    linked.append([f'敌人{n}',en['name'],act['skill_id'],'敌方行动',compact(act)])
    for i in sorted(sids-done_s):
        done_s.add(i)
        if not i:continue
        v=skills[i]
        aids.update((v['animation1_id'],v['animation2_id']))
        ref('Graphics/Icons',v['icon_name'],f'技能{i}')
        audio(v['menu_se'],f'技能{i}')
        if v['common_event_id']:commons.add(v['common_event_id'])
        tech.append([i,v['name'],v['scope'],v['sp_cost'],v['power'],v['animation1_id'],v['animation2_id'],v['common_event_id'],join(v['plus_state_set']),join(v['minus_state_set'])])
    for i in sorted(commons-done):
        done.add(i)
        if i:scan(f'C{i}',commands(ce[i]))
emit('敌群事件','敌群 名称 成员及顺序 页 条件 指令数 关键下标与指令',units)
emit('技能来源','对象 名称 技能ID 来源 等级或条件',linked)
emit('技能','ID 名称 范围 消耗 基础威力 起手动画 目标动画 公共事件 附加状态 移除状态',tech)
emit('公共事件','ID 名称 触发 开关 指令数',[[i,ce[i]['name'],ce[i]['trigger'],ce[i]['switch_id'],len(ce[i]['list'])] for i in sorted(done) if i])
anims=[]
for i in sorted(aids-{0}):
    v=animations[i]
    ref('Graphics/Animations',v['animation_name'],f'动画{i}')
    for t in v['timings']:audio(t['se'],f'动画{i}帧{t["frame"]}')
    anims.append([i,v['name'],v['animation_name'],v['frame_max'],v['position'],join(str(t['frame'])+' '+t['se']['name'] for t in v['timings'])])
emit('动画','ID 名称 图集 帧数 位置 时点与音效',anims)
emit('状态与收支','定位 指令 对象 原始参数',changes)
emit('演出时序','定位 指令 参数',cues)
emit('脚本调用','定位 类型 脚本原文',ruby)
files=collections.defaultdict(list)
for f in manifest:
    if f.startswith(('Graphics/','Audio/')):
        parts=f.split('/')
        files['/'.join(parts[:2]),str(Path('/'.join(parts[2:])).with_suffix('')).lower() if len(parts)>2 else ''].append(f)
assets=[]
for (cat,s),sources in sorted(refs.items()):
    hits=files[cat,s.lower()]
    for f in hits or ['']:
        assets.append([cat,s,f,manifest.get(f,''),len(sources),join(sorted(sources)[:5]),'静态匹配' if len(hits)==1 else '需复核'])
emit('素材依赖','目录 名称 原路径 SHA256 引用处数 示例定位 结果',assets)
scripts=[]
for i,(_,nm,data) in enumerate(mod.marshal('Scripts')):
    src=zlib.decompress(data)
    assert src==(research/'脚本文本'/f'{i:03}.txt').read_bytes()
    for j,line in enumerate(src.decode('utf8','replace').splitlines(),1):
        if re.search(r'直江津|鬼隐之城|鬼城|荒漠|第二章|秘封|星熊勇仪|伊吹萃香|究极魔兽|四十大盗|沙漠之舟|有顶天|吉原旧都|境界石|梅莉|莲子|永江衣玖|比那名居天子|鬼缚阵|鬼神|\$game_variables\[(?:42|5[3-9]|62|67)\]',line):
            scripts.append([i,nm.decode('utf8','replace'),j,short(line)[:160]])
emit('原脚本线索','脚本 名称 行 摘要',scripts)
emit('指令覆盖','编号 地图指令数',sorted(counts.items()))
def require(k,b,v):
    assert (b,v) in details[k],(k,b,v)
for k,mid in [('029/10/2',32),('032/2/1',34),('034/1/1',36),('044/1/3',67),('052/6/1',53),('065/2/1',66),('065/2/2',72),('066/3/2',73),('073/2/1',33),('036/1/3',33)]:
    assert any(b==201 and v[:2]==[0,mid] for b,v in details[k]),k
for k,tid in [('029/8/1',28),('037/1/1',34),('052/2/1',38),('065/2/1',49),('065/2/2',49),('071/7/1',50),('072/1/1',51)]:
    require(k,301,[tid,False,False])
for flag in (53,54):require('052/2/1',121,[flag,flag,0])
for k in ['033/1/2','033/1/3']:
    for x,op in [(16,0),(12,1),(8,1),(1,1),(0,0)]:require(k,111,[1,42,0,x,op])
    require(k,125,[0,0,4000])
# Paths describe selected original branches, not a dynamic interpreter.
progress=[]
prefix=[('030/4/1',368),('029/8/1',438),('036/1/1',408),('037/1/1',584),('044/1/1',348),('045/7/1',149),('045/7/1',618)]
for branch,split,steps,entry,lever,floor,end in [
    ('S54',581,[251,367,494],('053/3/1',125),[118,151],('054/19/1',405),('066/3/1',273)),
    ('S53',634,[541],('053/3/2',111),[109,129],('060/46/2',40),('066/3/2',252))]:
    for choice,j in zip(['拉杆','不拉'],lever):
        score=22
        for k,n in prefix+[('052/2/1',split)]+[('045/25/1',a) for a in steps]+[entry,('059/23/'+entry[0][-1],j),floor,end,('030/8/1',177)]:
            delta=3 if (k,n)==('045/25/1',541) else 1
            assert details[k][n]==(122,[25,25,1,0,delta]),(k,n)
            progress.append([branch,choice,f'{k}#{n}',score,score+delta])
            score+=delta
        assert score==38
emit('进度断点','分线 拉杆选择 定位 V25之前 V25之后',progress)
emit('敌人基表','ID 名称 基础HP 基础SP 经验 金钱 原始行动表 原始数据库记录',[
    [i,enemies[i]['name'],*[enemies[i].get(k,'') for k in ('maxhp','maxsp','exp','gold')],compact(enemies[i]['actions']),compact(enemies[i])] for i in sorted(enemyset)])
result=dict(maps=len(maps),events=sum(m[9] for m in maps),pages=len(pages),commands=sum(counts.values()),messages=sum(r[9] for r in pages),transfers=len(links),battle_calls=len(battles),troops=sorted(tids),enemies=len(enemyset),skills=len(tech),animations=len(anims),common=len(done),assets=len(assets),review=sum(r[-1]=='需复核' for r in assets),scope=dict(collections.Counter(r[4] for r in pages)))
(out/'核验.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),'utf8')
print(result)

# Keep original indices and indentation for cross-checking conditional branches.
records=[[r[:8],[[indents[r[0]][i],b,v] for i,(b,v) in enumerate(details[r[0]])]] for r in sorted(pages,key=lambda r:(r[0]!="029/8/1",list(map(int,r[0].split("/")))))]
for i in sorted(tids):
    t=troops[i]
    for j,p in enumerate(t['pages'],1):
        records.append([[f'T{i}/{j}',t['name'],'敌群事件','','战斗',compact(p['condition']),'',''],[[a['indent'],a['code'],a['parameters']] for a in p['list']]])
for i in sorted(done):
    if i:
        p=ce[i]
        records.append([[f'C{i}',p['name'],'公共事件','','公共',p['switch_id'],p['trigger'],''],[[a['indent'],a['code'],a['parameters']] for a in p['list']]])
html="""<!doctype html><html lang=zh-CN><meta charset=utf-8><meta name=viewport content="width=device-width, initial-scale=1"><title>间章与第二章 · 原版事件检索</title>
<style>*{box-sizing:border-box}body{background:#101926;color:#f6ebd5;margin:0;font:16px/1.65 system-ui}header{padding:18px 3%;background:#1d2e40}b{color:#ffd296}input,select,button{font:inherit;border:1px solid #456078;border-radius:6px;background:#172639;color:inherit;padding:7px}input{width:42%;margin:0 12px}main{display:grid;grid-template-columns:31% 1fr;height:calc(100vh - 107px)}nav,article{padding:16px;overflow:auto}button{width:100%;text-align:left;margin-bottom:5px;cursor:pointer}button:hover,.on{background:#78415b}small{color:#9ecacb}pre{white-space:pre-wrap;overflow-wrap:anywhere;margin:0;padding:4px;font:15px/1.6 monospace}pre:nth-child(odd){background:#192536}pre.hit{background:#674836}h3{margin:0}article{overflow-wrap:anywhere}</style>
<header><b>间章与第二章　/　8.13fix</b><input id=q aria-label=检索 placeholder="事件号、台词、角色或指令参数"><select id=scope aria-label=范围><option value="">所有范围</option></select>　<span id=count></span><br><small>地图 / 事件 / 页　·　T 敌群　·　C 公共事件　｜　行首为从 0 开始的下标和指令码。结果含后期回访，需核对页条件。</small></header>
<main><nav></nav><article></article></main>
<script type=application/json id=db>DATAHERE</script><script>
const $=s=>document.querySelector(s),data=JSON.parse($('#db').textContent),scope=$('#scope'),q=$('#q'),nav=$('nav'),a=$('article');
for(const s of new Set(data.map(r=>r[0][4])))scope.add(new Option(s,s));
const index=data.map(r=>JSON.stringify(r).toLowerCase());
function add(parent,tag,str){let el=document.createElement(tag);el.textContent=str;parent.append(el);return el}
function filter(){
 const term=q.value.trim().toLowerCase();nav.replaceChildren();a.replaceChildren();
 data.forEach(([r,lines],i)=>{
 if((scope.value&&scope.value!==r[4])||!index[i].includes(term))return;
 let btn=add(nav,'button',r.slice(0,3).join('　'));
 btn.onclick=()=>{nav.querySelector('.on')?.classList.remove('on');btn.className='on';a.replaceChildren();add(a,'h3',r.slice(0,4).join('　'));add(a,'small',r.slice(4).join('　·　'));let first;
 lines.forEach(([d,c,p],j)=>{let str=JSON.stringify(p),el=add(a,'pre','#'+String(j).padStart(3,'0')+'  '+c+'   '+'  '.repeat(d)+str);
 if(term&&str.toLowerCase().includes(term)){el.className='hit';first??=el}});
 a.scrollTop=first?Math.max(0,first.offsetTop-a.offsetTop-115):0};
 });
 $('#count').textContent=nav.children.length+' 页';nav.scrollTop=0;if(nav.firstChild)nav.firstChild.click();else add(a,'p','没有匹配页，请调整范围或关键词。')
}
q.oninput=scope.onchange=filter;filter()</script></html>"""
(out.parent/'事件检索.html').write_text(html.replace('DATAHERE',compact(records).replace('<',r'\u003c')),'utf8')


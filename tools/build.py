from src import *
from array import array
from tiles import render
provenance=verify()
missing=set()
out=Path('assets');out.mkdir(exist_ok=True);(out/'.gdignore').touch()
def put(n,b):
 (out/n).write_bytes(b);return n
def pic(folder,n):
 for ext in ['.png','.jpg']:
  key=('graphics/'+folder+'/'+n+ext).lower()
  if key in paths:return put(folder[0]+n+ext,read(key))
 if n:missing.add(folder+'/'+n)
 return ''
for j,s in enumerate(['荒野と森','pi10紫陌','08追跡','sensitive heart - 幽雅','第一章战斗']):
 put(str(j)+'.mp3',read(next(n for n in paths if n.startswith('audio/bgm/'+s))))
for n in ['妹红','辉夜','妖梦','妹红-幻想乡','辉夜-幻想乡（2）']:print(pic('characters',n))
def arr(a):return array('H',bytes.fromhex(a['raw']['hex'])[20:])
ts=db('Tilesets');maps={};raw={}
for r in tab('地图范围'):
 if r['分组']!='第一章':continue
 i=int(r['ID']);m=raw[i]=mapdata(i);w,h=m['width'],m['height'];t=ts[m['tileset_id']];pas,pri,d=arr(t['passages']),arr(t['priorities']),arr(m['data'])
 b=render(t,w,h,d)
 put(str(i)+'.png',b)
 masks=[];tops=[]
 for k in range(w*h):
  mask=0
  for layer in [2,1,0]:
   a=d[layer*w*h+k]
   if not a:continue
   if a>=len(pas):continue
   if layer and pri[a]>0 and a>=384:tops.append([k,pri[a]])
   mask|=pas[a]&15
   if not pri[a]:break
  masks.append(mask)
 edges=[]
 for k,v in enumerate(masks):
  edges.append([q for q,f,g in [(k+w,1,8),(k-w,8,1),(k+1,4,2),(k-1,2,4)] if 0<=q<w*h and abs(q%w-k%w)<=1 and not(v&f or masks[q]&g)])
 unseen={k for k,e in enumerate(edges) if e};zones=[]
 while unseen:
  zone=[unseen.pop()]
  for k in zone:
   for q in edges[k]:
    if q in unseen:unseen.remove(q);zone.append(q)
  zones.append(zone)
 zone=max(zones,key=len,default=[w*h//2])
 maps[i]=dict(w=w,h=h,name=r['名称'],edges=edges,zone=zone,tops=tops,npcs=[])
 if m['tileset_id']==1:
  maps[i]['atlas']=pic('tilesets',t['tileset_name'])
  maps[i]['auto']=['']+[pic('autotiles',n) for n in t['autotile_names']]
  maps[i]['tiles']=[[k,[[a,pri[a]] for a in d[k::w*h] if a]] for k in sorted(set(a[0] for a in tops))]
print([(i,len(a['zone']),len(a['tops'])) for i,a in maps.items()])
from passages import export as export_passages
pages=json.loads(export_passages(raw,ts))
rows=collections.defaultdict(dict)
for r in tab('剧情演出总索引'):
 if r['分组']!='第一章':continue
 s=re.sub(r'\\[cC]\[\d+\]|\\[.!|><^]','',r['正文']).replace('\n','')
 n,sep,s2=s.partition('：')
 head=pic('heads',r['PNG'][:-4]) if r['PNG'] else ''
 rows[r['位置'][3:]][int(r['下标'])]=[n if sep and len(n)<=14 else '',s2 if sep and len(n)<=14 else s,head]
put("chest.ogg",read("audio/se/044-chest01.ogg"))
loot_db={126:db('Items'),127:db('Weapons'),128:db('Armors')}
for i,m in raw.items():
 maps[i]['chests']=[]
 for e,a in m['events'].items():
  p=a['pages'][0];g=p['graphic'];l=f'{i:03}/{e}/1'
  if 'Chest0' in g['character_name']:
   loot=[]
   for c in p['list']:
    code=c['code'];v=c['parameters']
    if code==125 and v[:2]==[0,0]:
     loot.append([125,0,'',v[2]])
    if code in loot_db and v[1:3]==[0,0]:
     loot.append([code,v[0],loot_db[code][v[0]]['name'],v[3]])
   if loot:
    assert any(cmd['code']==123 and cmd['parameters']==['A',0] for cmd in p['list'])
    maps[i]['chests'].append([a['x'],a['y'],pic('characters',g['character_name']),l,loot,g['pattern']])
    continue
  if l=='017/2/1':
   maps[i]['npcs'].append([a['x'],a['y'],pic('characters',g['character_name']),l])
   continue
  if l=='017/4/1':continue
  if l in rows and p['trigger']==0 and g['opacity'] and g['character_name'] and len(rows[l])<25:
   f=pic('characters',g['character_name'])
   if f:maps[i]['npcs'].append([a['x'],a['y'],f,l])
sprites={}
for i,m in maps.items():
 keys={v[3].rsplit("/",1)[0] for v in m["npcs"]}
 for k,events in pages[str(i)]["cells"].items():
  for ev in events:
   if ("door" in ev["pages"][0] or ev["pages"][0]["graphic"][0] in ("鱼","186-Bulletin01")) and ev["key"] not in keys:
    g=ev["pages"][0]["graphic"]
    if g[0]:
     m["npcs"].append([int(k)%m["w"],int(k)//m["w"],pic("characters",g[0]),ev["key"]+"/1"])
     keys.add(ev["key"])
   if ev["key"] in keys:
    for page in ev["pages"]:
     name=page["graphic"][0]
     if name:sprites[name]=pic("characters",name)
put("page_images.json",json.dumps(sprites).encode())
put("passages.json",json.dumps(pages,separators=(",",":")).encode())
intro=[]
for c in mapdata(1)['events']['2']['pages'][0]['list'][20:]:
 b,v=c['code'],c['parameters']
 if b==231:
  v=v.copy();v[1]=pic('pictures',v[1])
  assert v[1]
 if b in [106,231,232,235,241,242,249,250,224]:intro.append([b,v])
lines=mapdata(9)['events']['1']['pages'][0]['list']
body='\n'.join(c['parameters'][0] for c in lines if c['code'] in (355,655))
voice=[x.replace(chr(92),'').removesuffix('f[40]').removesuffix('t') for x in re.findall(r'show_text\("([^"]+)"',body)]
assert len(voice)==2
opening=mapdata(1)['events']['2']['pages'][0]['list']
book=db('CommonEvents')[435]['list']
assert opening[16]['parameters']==opening[296]['parameters'] and opening[296]['code']==118
assert book[20]['parameters']==[711,711,0] and book[24]['parameters']==[711,711,1]
def message(ls,start,end):return ''.join(x['parameters'][0] for x in ls[start:end] if x['code'] in (101,401))
put('choices.json',json.dumps(dict(prompt=[message(opening,6,7),message(opening,7,9)],options=opening[9]['parameters'][0],pages=[message(book,i+1,i+3) for i in (5,9,16)],modes=book[18]['parameters'][0])).encode())
for i,ext in [(21,'.wav'),(25,'.ogg')]:
 put('hero'+ext,read('audio/se/'+book[i]['parameters'][0]['name']+ext))
def setting(i,name):
 return int(re.search(r'^\s*'+name+r'\s*=\s*(\d+)',zlib.decompress(scripts[i][2]).decode(),re.M)[1])
timing={name:setting(154,name) for name in ['MES_SPEED','PERIOD_PAUSE','COMMA_PAUSE','MES_FONT_SIZE']}
timing['fps']=setting(68,'NORMAL_FRAME_RATE')
assert r'\\P[5]' in zlib.decompress(scripts[154][2]).decode()
# RGSS captures include the message window opening/closing; remove event waits.
voice_marks=json.loads(Path("verification/rgss.json").read_bytes())["fresh"]["monologue"]
cues={}
for idx,match in enumerate(re.finditer(r'show_text\("([^"]+)"',body)):
 voice_raw=match[1]
 text=voice[idx]
 frames=0
 points=[]
 for token in re.finditer(r'\\+[。，]|[^\\]',voice_raw[:voice_raw.rfind(chr(92))].rstrip(chr(92))):
  c=token[0][-1]
  points.append(frames)
  frames+=timing['MES_SPEED']+1
  if len(token[0])>1:
   frames+=(1+timing['PERIOD_PAUSE' if c=='。' else 'COMMA_PAUSE'])*(timing['MES_SPEED']+1)
 assert len(points)==len(text)
 fade=0 if voice_raw.endswith('t') else int(re.search(r'f\[(\d+)\]$',voice_raw)[1])
 start,end=[(9,19),(19,28)][idx]
 wait=lines[end-1 if idx==0 else 25]
 assert wait['code']==106
 duration=voice_marks[str(end)]-voice_marks[str(start)]-2*wait['parameters'][0]
 assert 0<points[-1]<duration-fade
 cues[str(start)]=dict(page=idx,points=points,frames=duration,fade=fade)
assert struct.unpack('<4d',bytes.fromhex(lines[31]['parameters'][0]['raw']['hex']))==(-255,-255,-255,0)
put('intro.json',json.dumps([intro,voice,timing,cues]).encode())
put('fade.wav',read('audio/me/淡入.wav'))
for i,n in enumerate(['bgm/幻想郷への道','bgm/前序独白','bgs/16 一条美雲 ～真実を盗む大ドロボウ','bgm/27 Track27','bgm/危机'],6):
 put(str(i)+'.mp3',read('audio/'+n+'.mp3'))
put('21.mp3',read('audio/bgm/轻松的bgm.mp3'))
put('wind.ogg',read('audio/bgs/002-wind02.ogg'))
for num,n in enumerate(['bgm/15 - Steeling the Will to Fight.mp3','bgm/Beleaguer.mp3','bgm/幽幽子剪切版.mp3','bgs/019-People01.ogg','bgs/优雅的盛开，墨染的樱花.mp3'],12):
 put(str(num)+Path(n).suffix,read('audio/'+n))
for num,name in [(19,db('Troops')[28]['pages'][0]['list'][next(j for j,c in enumerate(db('Troops')[28]['pages'][0]['list']) if c['code']==241)]['parameters'][0]['name']),(20,raw[29]['events']['8']['pages'][0]['list'][436]['parameters'][0]['name'])]:
 put(str(num)+'.mp3',read('audio/bgm/'+name.lower()+'.mp3'))
route=[];en=db('Enemies');tr=db('Troops')
def fight(t):
 a=en[tr[t]['members'][0]['enemy_id']]
 f=pic('battlers',a['battler_name']);print(t,a['name'],f)
 bg=next(c['parameters'][0].split('"')[1] for p in tr[t]['pages'] for c in p['list'] if c['code']==355 and 'battleback_name' in c['parameters'][0])
 return ['fight',a['name'],f,t,pic('battlebacks',bg)]
task_source=zlib.decompress(scripts[146][2]).decode().splitlines()
tasks={}
for num,start,stop,var,goal in [(1,131,156,51,1),(2,156,181,51,1),(3,181,206,51,2),(4,206,229,52,1),(5,229,254,51,3),(6,254,279,51,4),(7,279,304,51,5),(9,319,344,51,6)]:
 section=task_source[start:stop]
 text='\n'.join(section)
 assert text.count(f'$game_variables[{var}] >= {goal}')==2
 fields=[re.sub(r'\\+c\[\d+\]','',v) for v in re.findall(r'(?:名称|简介)\s*=\s*"([^"]+)"',text)]
 assert len(fields)==4
 tasks[num]=[[fields[1],fields[3]],[fields[0],fields[2]],[str(var),goal]]
task8=re.findall(r'(?:名称|简介)\s*=\s*"([^"]+)"','\n'.join(task_source[304:320]))
assert '蜂王蜜' in task8[1]
tasks[8]=[[re.sub(r'\\+c\[\d+\]','',x).strip() for x in task8[:2]]]*2
put('first_tasks.json',json.dumps(tasks,ensure_ascii=False).encode())
def node(i,e,p,title,t=0):
 a=raw[i]['events'][str(e)];l=f'{i:03}/{e}/{p}';seq=[];stack=[];cues={};ops={}
 for k,c in enumerate(a['pages'][p-1]['list']):
  b=c['code'];v=c['parameters']
  if l in ('003/7/1','017/2/1') and b==111 and v==[8,114]:stack.append(['honey',1])
  if l=='017/2/1' and b==355 and v[0] in ('$scene = Scene_Task.new','get_task(8)'):
   ops.setdefault(len(seq),[]).append([k,b,v,[x[:] for x in stack],''])
  if b==111 and v[0]==0:stack.append([-v[1],1-v[2]])
  if b==111 and v[0]==1:
   assert v[2]==0 and v[4] in (0,1)
   stack.append(['var',v[1],v[3],v[4],True])
  if b==411:
   if stack[-1][0]=='var':stack[-1][-1]=not stack[-1][-1]
   else:stack[-1][1]=1-stack[-1][1]
  if b==355 and (l in ('002/22/1','010/11/1','029/1/1','030/4/1','029/8/1') or (l.startswith('023/4/') and v[0]=='auto_save')):
   code=v[0]
   op=None
   if l=='029/8/1':
    if k==221:
     assert code=='$game_actors[3].tp +=3' and a['pages'][0]['list'][222]['parameters']==['$game_actors[4].tp +=3']
     op=['award_tp',3,4,3]
    if code=='$scene = Scene_Talents.new':op=['talents']
    if code=='$game_party.get_assist(0)':op=['unlock_assist',0]
    if code=='$scene = Scene_Assists.new':op=['assists']
   shop=re.fullmatch(r'\$game_system.shop_change\((\d+),(\d+),(\d+),(-?\d+)\)',code.strip())
   if shop:op=['shop_change',*map(int,shop.groups())]
   if code.startswith('$game_party.add_cg_gallery_info('):op=['gallery_add',code.split('"')[1]]
   if code=='$scene = Scene_Gallery.new':op=['gallery_open']
   if code=='auto_save':op=['checkpoint']
   if code.startswith('gtr('):op=['chapter_title',int(code[4:-1])]
   if code.startswith('$game_party.modify_cg_gallery_pic('):
    op=['gallery_change',*re.findall(r'"([^"]+)"',a['pages'][p-1]['list'][k+1]['parameters'][0])]
   if op:ops.setdefault(len(seq),[]).append([k,b,op,[x[:] for x in stack],''])
  if l=='029/1/1' and k==845:
   assert v[0]=='$game_party.learn_recipe(' and a['pages'][0]['list'][846]['parameters']==['$game_temp.recipe_list[11])']
   ops.setdefault(len(seq),[]).append([k,b,['learn_recipe',11],[x[:] for x in stack],''])
  if b in (202,203,204,209,210,106):
   value=v
   if b==209:
    assert not v[1]['repeat']
    moves=[]
    for op in v[1]['list']:
     j=op['code'];q=op['parameters']
     if j==41:q=[pic('characters',q[0]) if q[0] else '',*q[1:]]
     if j==44:
      name=q[0]['name']
      q=[put('route_'+name+'.wav',read('audio/se/'+name+'.wav')),q[0]['volume'],q[0]['pitch']]
     moves.append([j,q])
    value=[v[0],moves,v[1]['skippable']]
   ops.setdefault(len(seq),[]).append([k,b,value,[x[:] for x in stack],''])
  if b==412:stack.pop()
  if b==355 and (re.fullmatch(r'get_task\([3-79]\)',v[0]) or
                 (v[0]=='$scene = Scene_Task.new' and l not in ('002/22/1','017/2/1'))):
   ops.setdefault(len(seq),[]).append([k,b,v,[x[:] for x in stack],''])
  if l=="002/22/1" and k in (209,211,213,215):
   assert b==355 and v[0] in ('$scene = Scene_Task.new','get_task(1)','get_task(2)')
   ops.setdefault(len(seq),[]).append([k,b,v,[x[:] for x in stack],''])
  if l=="030/4/1" and b in (231,235):
   image=pic("pictures",v[1]) if b==231 else ""
   assert b==235 or image
   ops.setdefault(len(seq),[]).append([k,355,["scene_image",image],[],""])
  if l=="002/17/1" and b in (231,235):
   if b==231:
    assert v[2:4]==[1,1] and v[9]==2
    v=[v[0],pic("pictures",v[1])]+v[2:]
   ops.setdefault(len(seq),[]).append([k,b,v,[x[:] for x in stack],''])
  if l in ("019/5/1","002/17/1","003/15/1","002/22/1","013/2/1","014/3/1","015/11/1","015/12/1","003/7/1","017/2/1","168/7/1") and b in (123,133,134,322):
   if b==133 and v[0]['name']:put('victory.ogg',read("audio/me/"+v[0]['name']+".ogg"))
   ops.setdefault(len(seq),[]).append([k,b,v,[x[:] for x in stack],''])
  if b in [121,122,125,126,127,128,129,314,316,318] or (l in ("002/17/1","029/1/1","029/6/1","030/4/1") and b==201):
   ops.setdefault(len(seq),[]).append([k,b,v,[x[:] for x in stack],loot_db[b][v[0]]['name'] if b in (126,127,128) else ''])
  if b==102:seq.append(['pick',[x.strip('←') for x in v[0]],k,[x[:] for x in stack]]);stack.append([k,-1])
  if b==402 and stack:stack[-1][1]=v[0]
  if b==404 and stack:stack.pop()
  if b in (241,242,245,246):
   key={'轻松的BGM':21,'15 - Steeling the Will to Fight':12,'Beleaguer':13,'幽幽子剪切版':14,'019-People01':15,'优雅的盛开，墨染的樱花':16,'':-1,'蓬莱传说':5,'PI10紫陌桑田':1,'危机':10,'you make my day musicbox ver':20,'27 Track27':9,'002-Wind02':11,'16 一条美雲 ～真実を盗む大ドロボウ':8}[v[0]['name']] if b in (241,245) else v[0]
   cues.setdefault(len(seq),[]).append([b,key])
  if b==301:seq.append(fight(v[0]))
  if k in rows[l]:seq.append(['say',rows[l][k],[x[:] for x in stack]])
 if t:seq.append(fight(t))
 route.append([i,title,a['x'],a['y'],seq,l,cues,ops])
for line in """2 17 1 林间醒来
3 15 1 旅行商少女
2 22 1 换装上路
3 28 1 失窃的委托
3 19 1 追踪脚印
10 11 1 餐馆初遇
11 12 1 地下追逐
13 2 1 西侧机关
14 3 1 东侧机关
15 12 1 水路密门
16 1 1 神秘的小偷
3 34 1 归还失物
16 1 3 妖梦的决定
5 6 1 镇东的道馆
19 10 2 白玉楼试剑
23 4 1 冥解
19 10 3 师徒
5 9 1 镇东再会
4 10 3 镇长的委托
16 1 5 水路的魔兽
2 33 1 林间讨伐
4 10 5 回报镇长
22 2 1 馆长室
3 36 1 镇中异变
24 4 1 异变
25 1 1 白玉楼幻境
26 2 1 幻境深处
27 14 1 返回道馆
28 4 1 黑衣人
21 2 1 章末
29 1 1 隙间之里
11 23 1 水路归途
29 6 1 返回房间
30 4 1 妹红辉夜部屋
29 8 1 章间教学""".splitlines():
 i,e,p,title,*t=line.split();node(int(i),int(e),int(p),title,*map(int,t))
for i,e,p in [(3,7,1),(17,2,1),(17,2,2),(17,2,3),(15,11,1),(168,7,1)]:node(i,e,p,raw[i]['events'][str(e)]['name'])
node(7,4,1,'杂货店的龙骨')
node(10,11,3,'餐馆的暗道')
node(19,5,1,'初访剑道馆')
gallery={}
for num,title in re.findall(r'@cg_title\["(00[1-5])"\] = "([^"]+)"',zlib.decompress(scripts[218][2]).decode()):
 gallery[num]=[title,pic('pictures',num),pic('pictures',num+'_1') if int(num)<=3 else '']
assert len(gallery)==5 and all(v[1] for v in gallery.values())
put('gallery.json',json.dumps(gallery,ensure_ascii=False).encode())
print([(a[1],len(a[4])) for a in route])
put('game.json',json.dumps(dict(maps=maps,route=route,book={k:list(v.values()) for k,v in sorted(rows.items())}),ensure_ascii=False).encode())
from combat_data import export_combat
from event_data import world_events
optional=world_events(raw,route,fight,pic,put)
export_combat(route+optional,put,pic)
links={};stores={6:[],7:[],8:[],13:[],14:[]}
for i,m in raw.items():
 links[i]=[]
 for e,a in m['events'].items():
  for p in a['pages']:
   if p['trigger']>=3:continue
   for c in p['list']:
    if c['code']!=201:continue
    kind,d,x,y=c['parameters'][:4]
    if {i,d}=={29,30}:continue # chapter transfer requires event interaction
    if kind or d==i or d not in maps:continue
    if any(l[2]==d and l[:2]==[a['x'],a['y']] for l in links[i]):continue
    if i==3 and e=='19' and d==10:continue
    links[i].append([a['x'],a['y'],d,x,y])
def stock(i,kind,k,count):
 a=loot_db[126+kind][k]
 stores[i].append(dict(id=k,name=a['name'],price=a['price'],description=a['description'].split('@')[0],stock=count,kind=kind,scope=a.get('scope',0),cure=a.get('minus_state_set',[]),icon=pic('icons',a['icon_name']),hp=a.get('recover_hp',0),sp=a.get('recover_sp',0),gear={key:a.get(key,[] if key in ('guard_element_set','guard_state_set') else 0) for key in ['guard_state_set','eva','guard_element_set','kind','pdef','mdef','str_plus','int_plus','dex_plus','agi_plus']}))
for s,k,n in re.findall(r'shop_change\(([1234]),0,(\d+),-(\d+)\)',str(raw[3]['events']['15']['pages'][0])):stock({'1':7,'4':8,'3':13,'2':14}[s],0,int(k),int(n))
for c in raw[6]['events']['1']['pages'][0]['list']:
 if c['code'] in [302,605]:stock(6,*c['parameters'],-1)
for i in [6,7,8]:
 a=raw[i]['events']['1']
 maps[i]['vendor']=[a['x'],a['y'],pic('characters',a['pages'][0]['graphic']['character_name'])]
put('town.json',json.dumps(dict(links=links,stores=stores,vendors={i:maps[i]['vendor'] for i in [6,7,8]}),ensure_ascii=False).encode())
print({i:[l[2] for l in v] for i,v in links.items()})
from staging import staging
staging(route,pic,put)
from systems import export
export(put,pic)
import award_assets
award_assets.export(game/"Graphics",read("脚本文本/291-★称号定义.txt").decode("utf8"),out)
# MOD 214: save list, cursor and party medallions. sync_hd processes these before play.
for key,src in {"scene":"Windowskins/Scene_Load","row":"Windowskins/Window_SaveList","cursor":"Windowskins/Window_File","1":"Battlers/藤原 妹红_f","2":"Battlers/蓬莱山 辉夜_f","3":"Battlers/魂魄 妖梦_f"}.items():
 put("save_"+key+".png",read("graphics/"+src+".png"))
from audit import audit
audit()
import command_data
command_data.export(put)
import line_ids
line_ids.export(rows,route,json.loads((out/'world_events.json').read_bytes()),json.loads((out/'intro.json').read_bytes()),put)
import chapter_details
chapter_details.export()
provenance['unresolved']=sorted(missing)
provenance['outputs']={p.name:mod.digest(p.read_bytes()) for p in out.iterdir() if p.is_file() and p.name!='source.json'}
put('source.json',json.dumps(provenance,ensure_ascii=False,indent=2).encode())

import check_resources
check_resources.verify(add=True)

if __name__=="__main__":
    import sync_hd
    sync_hd.sync()

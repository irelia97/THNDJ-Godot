"""Build the V25=24 extension separately from the frozen chapter-one tables."""
from interlude_maps import Path, mapdata, db, read, json, root, assets, hd, include, build_map, table, dialogue, line
desert,land,dpages,dimages=build_map(36,'荒漠',(12,39))
m,scene,pages,images=build_map(32,'传送之间',(15,33))
images.update(dimages)
rows = []
head = ''
for op in m['events']['11']['pages'][0]['list']:
    code,v = op['code'],op['parameters']
    if code==355 and v[0].startswith('chat('):
        face = v[0].split('"')[1]
        head = '' if face=='nil' else 'h'+face+'.png'
        if head:
            include(head,'heads')
    if code==101:
        who,sep,line = v[0].partition('：')
        rows.append([who if sep else '',line if sep else who,head])
    if code==401:
        rows[-1][1]+=v[0]
hall_lines=rows
assert len(hall_lines)==18
script = (root.parent/'MOD_8.13fix研究/脚本文本/207.txt').read_text('utf8')
tables = [db(n) for n in ('Items','Armors','Weapons')]
recipes = []
for num in range(101,110):
    prefix = script.split(f'@recipe_list[{num}] =')[0]
    ids,kinds,counts,out,kind = [json.loads(line.split('#')[0].split('=')[1]) for line in prefix.strip().splitlines()[-5:]]
    item = tables[kind][out]
    icon = 'i'+item['icon_name']+'.png'
    include(icon,'icons')
    needs = [[tables[k][i]['name'],n] for k,i,n in zip(kinds,ids,counts,strict=True)]
    recipes.append(dict(formula=num,id=out,kind=3-kind,name=item['name'],icon=icon,description=item['description'].split('@')[0],needs=needs,stat=0,gain=0,hp=0,sp=0,hpr=0,spr=0))
print([r['name'] for r in recipes],hd.keys())
def script(mid,event):
    return mapdata(mid)['events'][str(event)]['pages'][0]['list']

mirror=[]
for op in script(32,2):
    b,v=op['code'],op['parameters']
    if b==355 and v[0].startswith('chat('):head=dialogue(v[0])
    if b==101:mirror.append(line(v[0],head))
    if b==401:mirror[-1][1]+=v[0]

title=[]
poem={}
for i,op in enumerate(script(34,1)):
    b,v=op['code'],op['parameters']
    if b==231:
        v=list(v)
        v[1]='p'+v[1]+('.jpg' if v[0]==1 else '.png')
        include(v[1],'pictures')
    if b==223:v=[[-255,-255,-255,0],v[1]]
    if b==355 and v[0].startswith('show_text'):
        verse=[]
        poem[str(i)]=verse
    if b==655 and not v[0].startswith('\\'):verse.append(v[0].replace('\\',''))
    title.append([b,op['indent'],v])

import desert_data
combat,mobs,merchant=desert_data.build(assets,include,desert,land)
town,city,tpages,timages=build_map(37,'直江津镇',(28,44))
images.update(timages)
car_reveal={}
contest_reveal={}
def opening(mid,source,roles,event=1):
    cues={}
    origins={}
    for key in roles:
        e=source['events'][key]
        page=e['pages'][0]
        a=page['graphic']
        file='c'+a['character_name']+'.png'
        include(file,'characters')
        origins[key]=[e['x'],e['y'],file,a['direction'],a['pattern'],a['opacity'],page['move_speed'],page['through'],page['direction_fix']]
    seq=[]
    commands={}
    frames={}
    tests=[]
    for i,op in enumerate(script(mid,event)):
        b,v=op['code'],op['parameters']
        if mid==45 and 89<=i<=95:
            if b==231:
                v=v.copy()
                v[1]='p'+v[1]+'.png'
                include(v[1],'pictures')
            if b==222:
                v=['t'+v[0]+'.png',20]
                include(v[0],'transitions')
            if b!=221:contest_reveal.setdefault(str(len(seq)),[]).append([i,b,v,[]])
            continue
        if mid==45 and b==111:
            assert i in (271,443,523)
            if i==443:commands.setdefault(str(len(seq)),[]).append([i,355,['entry_fee'],[],''])
            tests={271:[['floor',0]],443:[['paid',1]],523:[['stone',1]]}[i]
            continue
        if mid==45 and b==411:
            tests=[[tests[0][0],0]]
            continue
        if mid==45 and b==412:
            tests=[]
            continue
        if mid==45 and b in (118,119):continue
        if mid==37 and event==6 and 147<=i<=157:
            if b==231:
                v=v.copy()
                v[1]='p'+v[1]+'.png'
                include(v[1],'pictures')
            car_reveal.setdefault(str(len(seq)),[]).append([i,b,v,[]])
            continue
        if b==355 and v[0].startswith('chat('):
            head=dialogue(v[0])
            speaker=v[0].split('(')[1].split(',')[0]
        elif b==101:
            frames[str(len(seq))]=[speaker,origins if mid==44 or event!=1 else {}]
            seq.append(['say',line(v[0],head),tests])
        elif b==401:seq[-1][1][1]+=v[0]
        elif b==102:
            choice=i
            seq.append(['pick',v[0],choice,tests])
        elif b==402:
            choice=255 if mid==45 and i>=256 else choice
            tests=([[239,2]] if mid==45 and choice==255 else [])+[[choice,v[0]]]
        elif b==404:tests=[]
        elif b==301:
            assert v==[34,False,False]
            seq.append(merchant+[tests])
        elif mid==45 and b in (241,242):
            cues.setdefault(str(len(seq)),[]).append([b,{40:364,602:2,613:360}[i]])
        elif mid==37 and b in (241,242,245,246):
            cue=({241:363 if event==6 else 360,245:8 if i==122 else 361}.get(b,v[0]))
            cues.setdefault(str(len(seq)),[]).append([b,cue])
        elif b in (121,122,125,126,128,133,202,203,209,210,106,249,250,355,207):
            if mid==45 and b==355 and v==['gtr(36)']:v=['chapter_title',36]
            label=db('Items' if b==126 else 'Armors')[v[0]]['name'] if b in (126,128) else ''
            if b==209 and v[0]==0:v=[event,v[1]]
            if b==355 and 'shop_change(' in v[0]:
                v=['shop_change',*map(int,v[0].split('(')[1].split(')')[0].split(','))]
            if b==207 and v[0]==0:v=[event,v[1]]
            if b==209:
                moves=[]
                for x in v[1]['list']:
                    params=x['parameters'].copy()
                    if x['code']==41:
                        params[0]='c'+params[0]+'.png'
                        include(params[0],'characters')
                    moves.append([x['code'],params])
                v=[v[0],moves,True]
            if b in (249,250):v=[('me_' if b==249 else 'se_')+v[0]['name'],v[0]['volume'],v[0]['pitch']]
            commands.setdefault(str(len(seq)),[]).append([i,b,v,tests,label])
        elif b==117:
            assert event==34 and v[0] in (14,15)
            commands.setdefault(str(len(seq)),[]).append([i,209,[-1,[[42,[0 if v[0]==14 else 255]]],True],[],''])
        elif b==201 and event==34:
            assert v==[0,45,15,17,8,0]
        elif b==201:
            assert event==6 and v==[0,44,10,12,4,0]
        else:assert b in (0,104,221,222,223,241,245,509),b
    for row in seq:
        if row[0]=='say':row[1][1]=row[1][1].replace(r'\t','')
    return seq,commands,[{},frames,origins],cues
seq,commands,track,cues=opening(36,desert,['1','2','3','5'])
town_seq,town_cmd,town_track,town_cues=opening(37,town,['1','2'])
for file,path in [('ch2-desert.mp3','bgm/竜の眠る道.mp3'),('ch2-wind.ogg','bgs/004-Wind04.ogg')]:
    (assets/file).write_bytes(read('audio/'+path.lower()))
task=(root.parent/'MOD_8.13fix研究/脚本文本/146.txt').read_text('utf8').split('@tasks_info[10] =')[0].split('@tasks_info[9] =')[-1]
import re
labels=re.findall('名称 = "([^"]+)"',task)
notes=re.findall('简介 = "([^"]+)"',task)
assert len(labels)==len(notes)==2
quest=[[re.sub(r'\\+c\[\d+\]','',x) for x in pair] for pair in zip(labels[::-1],notes[::-1])]+[['51',7]]
print(len(mobs),len(seq),len(town_seq))
for row in seq:
    if row[0]=='say':row[1][1]=row[1][1].replace(r'\t','')
def desert_scenery():
    # Only bare sand, with a clear radius round the opening and event cells.
    import random
    rng=random.Random(81336)
    w,h=land['w'],land['h']
    tiles=table(desert['data'])
    sand={k for k in range(w*h) if list(tiles[k::w*h])==[385,0,0]}
    for k in dpages['cells']:
        for dx in (-1,0,1):
            for dy in (-1,0,1):sand.discard(int(k)+dx+dy*w)
    jitter=random.Random(3624)
    chosen=[]
    occupied=set()
    for y in range(3,h-2,5):
        for x in range(2,w-2,6):
            group=[i+j*w for i in range(x,min(w-2,x+6)) for j in range(y,min(h-1,y+5))
                   if i+j*w in sand and not (9<=i<=17 and 35<=j<=42)]
            if not group or rng.random()<.2:continue
            rng.shuffle(group)
            k=max(group,key=lambda k:sum(k+v not in sand for v in (1,-1,w,-w)))
            if k in occupied:continue
            base=rng.choice([0,0,2,2,3,6,7,7,1])
            scale=rng.uniform(.91,1.64)
            if (k%w-28)**2+(k//w-16)**2<74 or (k%w-60)**2+(k//w-34)**2<80:
                base=rng.choice([0,4,4,5,7])
                scale=1.88 if base==4 else 1.45
            def place(key,idx,size):
                chosen.append([idx,round(key%w+jitter.uniform(.22,.78),2),round(key//w+jitter.uniform(.56,1.08),2),round(size,2)])
                occupied.update(key+i+j*w for i in (-1,0,1) for j in (-1,0,1))
            place(k,base,scale)
            side=rng.choice([-1,1])
            for d in [side+w,-side,2*side]:
                if k+d in sand and rng.random()<.6:place(k+d,rng.choice([1,1,2,7]),rng.uniform(.55,1.07))
    return chosen

task11=(root.parent/'MOD_8.13fix研究/脚本文本/146.txt').read_text('utf8').split('@tasks_info[11] =')[0].split('@tasks_info[10] =')[-1]
pairs=zip(re.findall('名称 = "([^"]+)"',task11)[::-1],re.findall('简介 = "([^"]+)"',task11)[::-1])
quest11=[[re.sub(r'\\+c\[\d+\]','',x) for x in pair] for pair in pairs]+[['51',8]]
assert len(quest11)==3
locals37={}
for number in (3,13,14,15,16,17,19,20,21,22,23,25,26,27,39,40):
    rows=[]
    head=''
    for op in script(37,number):
        b,v=op['code'],op['parameters']
        if b==355 and v[0].startswith('chat('):head=dialogue(v[0])
        elif b==101:rows.append(line(v[0],head))
        elif b==401:rows[-1][1]+=v[0]
        elif b==102:
            assert number==3 and v[0]==['室江镇的鱼']
            rows[-1]=['',rows[-1][0]+'　·　'+v[0][0],'']
    locals37[f'037/{number}/1']=rows
ch=town['events']['48']
assert ch['pages'][0]['list'][0]['parameters']==[32,0,0,2]
city['chests']=[[ch['x'],ch['y'],'c174-Chest01.png','037/48/1',[[126,32,db('Items')[32]['name'],2]],ch['pages'][0]['graphic']['pattern']]]
saloon,dining,dp,di=build_map(43,'直江津镇·餐厅',(5,20))
suite,room,rp,ri=build_map(44,'餐厅套房',(4,16))
images.update(di)
images.update(ri)
car_seq,car_cmd,car_track,car_cues=opening(37,town,['2','10','12'],6)
(assets/'ch2-secret.mp3').write_bytes(read('audio/bgm/27 track27.mp3'))
suite_seq,suite_cmd,suite_track,_=opening(44,suite,['1','2','3'])
for mid,num,page in [(43,2,1),(43,6,1),(43,7,1),(44,1,2),(44,2,1)]:
    text=[]
    head=''
    for op in mapdata(mid)['events'][str(num)]['pages'][page-1]['list']:
        b,v=op['code'],op['parameters']
        if b==355 and v[0].startswith('chat('):head=dialogue(v[0])
        elif b==101:text.append(line(v[0],head))
        elif b==401:text[-1][1]+=v[0]
    locals37[f'{mid:03}/{num}/{page}']=text
from chapter_details import render_midi
(assets/'ch2-contest.mp3').write_bytes(read('audio/bgm/空轨scbgm.mp3'))
(assets/'ch2-cheer.ogg').write_bytes(read('audio/se/059-applause01.ogg'))
(assets/'ch2-fanfare.wav').write_bytes(render_midi(read('audio/me/008-fanfare02.mid')))
north_seq,north_cmd,north_track,_=opening(37,town,['34','2'],34)
plaza,square,sp,si=build_map(45,'直江津镇·北广场',(15,17))
images.update(si)
for k in ('28','29','30'):
    e=plaza['events'][k]
    p=e['pages'][0]
    v=p['list'][0]['parameters']
    include('c177-Chest04.png','characters')
    square['chests'].append([e['x'],e['y'],'c177-Chest04.png',f'045/{k}/1',[[126,v[0],db('Items')[v[0]]['name'],v[3]]],p['graphic']['pattern']])
contest_seq,contest_cmd,contest_track,contest_cues=opening(45,plaza,['7','12'],7)
task12=(root.parent/'MOD_8.13fix研究/脚本文本/146.txt').read_text('utf8').split('@tasks_info[12] =')[0].split('@tasks_info[11] =')[-1]
pairs=zip(re.findall('名称 = "([^"]+)"',task12)[::-1],re.findall('简介 = "([^"]+)"',task12)[::-1])
quest12=[[re.sub(r'\\+c\[\d+\]','',x) for x in pair] for pair in pairs]+[['51',9]]
assert len(quest12)==3
data=dict(square=square,sp=sp,quest12=quest12,north_track=north_track,contest_track=contest_track,contest_reveal=contest_reveal,
          north_route=[37,'前往北广场',31,20,north_seq,'037/34/1',{},north_cmd],
          contest_route=[45,'鬼城挑战赛',11,33,contest_seq,'045/7/1',contest_cues,contest_cmd],
          car_route=[37,'调查汽车',38,21,car_seq,'037/6/1',car_cues,car_cmd],car_track=car_track,car_reveal=car_reveal,dining=dining,dp=dp,room=room,rp=rp,suite_track=suite_track,food=db('Items')[120]['name'],
          suite_route=[44,'餐厅套房',10,11,suite_seq,'044/1/1',{},suite_cmd],locals37=locals37,poster=db('Items')[125]['name'],combat=combat,mobs=mobs,city=city,tpages=tpages,quest11=quest11,town_track=town_track,
          town_route=[37,'直江津镇',24,31,town_seq,'037/1/1',town_cues,town_cmd],oasis=desert_scenery(),scene=scene,pages=pages,images=images,hd=hd,lines=hall_lines,recipes=recipes,land=land,dpages=dpages,
          mirror=mirror,title=title,poem=poem,quest=quest,route=[36,'秘封的鬼隐之城',64,0,seq,'036/1/1',{},commands],track=track)
(assets/'interlude.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),'utf8')
(assets/'ch2-mirror.wav').write_bytes(read('audio/se/m魔法-圣-重-011.wav'))

from runtime_images import finish_import
finish_import()

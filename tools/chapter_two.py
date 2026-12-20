"""Build the remainder of chapter two directly from MOD 8.13fix."""
from src import *
from passages import export, table
from tiles import render
from combat_data import export_combat
from runtime_images import make

assets=root/'assets'
old=json.loads((assets/'combat.json').read_bytes())
hd={}
known=json.loads((root/'hd_ch1/index.json').read_bytes())
known.update(json.loads((assets/'interlude.json').read_bytes())['hd'])
combat={}
def put(name,data):
    if name=='combat.json':
        raw=json.loads(data)
        for k in ('heroes','skills','enemy_skills','fx','flashes','hues','groups','states'):
            combat[k]={i:v for i,v in raw[k].items() if i not in old[k]}
    elif not (assets/name).exists():
        (assets/name).write_bytes(data)
    return name

def pic(folder,name):
    if not name:return ''
    for ext in ('.png','.jpg'):
        path=f'graphics/{folder}/{name}{ext}'.lower()
        if path not in paths:continue
        key=folder[0]+name+ext
        if key not in known and key not in hd:
            file=assets/key
            put(key,read(path))
            if folder in ('heads','characters','battlers','battlebacks'):
                hd[key]=make(file)[1]
        return key
    raise ValueError((folder,name))

tids=[*range(35,52),211]
export_combat([[None]*4+[[['fight',None,None,i] for i in tids]]],put,pic,True)
fights={}
for tid in tids:
    a=combat['groups'][str(tid)][0]
    pages=db('Troops')[tid]['pages']
    bg=next((o['parameters'][0].split('"')[1] for p in pages for o in p['list'] if o['code']==355 and 'battleback_name' in o['parameters'][0]),'遗迹内部')
    fights[tid]=['fight',a['name'],a['img'],tid,pic('battlebacks',bg)]
    if tid in (49,51):
        combat.setdefault('troop_pages',{})[tid]=[dict(condition=p['condition'],span=p['span']) for p in pages]
print('combat ready')


main=set()
for k in '45/31 52/2 45/25 52/6 43/4/4 43/5/4 44/1/3 67/2 69/2 69/2/3 70/2 71/7 53/3 53/3/2 59/23 59/23/2 59/33 59/30 59/32 60/46 60/46/2 54/19 65/2 65/2/2 66/3 66/3/2 66/1 36/1/3 72/1 73/2 33/1/2 33/1/3 30/8 36/39 36/6/2 35/25 51/7 53/9 61/17 64/51 64/51/2 63/4'.split():
    a,b,*c=k.split('/')
    main.add(f'{int(a):03}/{b}/{(c or [1])[0]}')
mids=[33,35,*range(51,74),76,31]
maps={}
images={}
routes=[]
tracks=[]
loot={}
places={}
raw={i:mapdata(i) for i in mids}
floor=json.loads(export(raw,db('Tilesets')))
def char(name):
    if name and name not in images:images[name]=pic('characters',name)
    return images.get(name,'')
outfits={a['id']:char(a['character_name']) for a in db('Actors')[3:11]}
errands=('037/37/1','037/38/1','046/1/1','046/1/3','047/1/1','047/1/3','047/2/2','047/2/3','047/2/4',
         '043/1/1','043/1/2','049/3/1','049/2/1','049/3/3','049/3/4')
revisit=('030/3/2','029/9/3','032/2/2','036/1/4')
forest=('032/1/1','002/34/1')
heaven=('029/16/1','076/1/1','076/2/1','076/3/1')
computers=('030/4/2','030/4/3')
visits=('029/7/1','031/1/1','031/2/1','031/2/2','031/3/1','031/3/2','032/12/1','033/2/1','033/1/4')
# Keep timing commands separate so saved route cursors still identify the same line.
timings={}
def event(mid,key,p,label,e):
    ls=p['list'][:178] if key=='030/8/1' else p['list']
    seq=[]
    frames={}
    face=speaker=''
    choices={}
    pictures=set()
    for n,o in enumerate(ls):
        code,v,d=o['code'],o['parameters'],o['indent']
        if (key in revisit+forest and code in (106,223,249,250)) or (key in ('043/1/1','043/1/2','045/31/1','049/3/1') and (code in (106,223) or (code==249 and key=='045/31/1'))):
            if code==223:
                tone=struct.unpack('<4d',bytes.fromhex(v[0]['raw']['hex']))
                assert tone in ((255,255,255,0),(-255,-255,-238,0),(-255,-255,-255,0),(0,0,0,0))
                v=[*tone,v[1]]
            if code==250:
                cue=v[0]
                assert cue['name']=='m魔法-圣-重-011'
                v=['ch2_mirror',cue['volume'],cue['pitch']]
            if code==249:
                cue=v[0]
                v=['me_'+cue['name'],cue['volume'],cue['pitch']]
            timings.setdefault(key,{}).setdefault(len(seq),[]).append([n,code,v,[]])
        elif code in (231,232,235):
            v=v.copy()
            if code==231:
                v[1]=pic('pictures',v[1])
                pictures.add(v[0])
            if code==235:pictures.discard(v[0])
            seq.append([code,v,n])
        elif code==106 and (pictures or key=='037/35/1'):seq.append([106,v,n])
        elif code==355 and v[0].startswith('$var = [[42,'):
            seq.append([355,['grade'],n])
        elif code==355 and v[0].startswith('chat('):
            who=v[0].split('"')[1]
            face='' if who=='nil' else pic('heads',who)
            speaker=v[0].split('(')[1].split(',')[0]
        elif code==101:
            who,sep,line=v[0].partition('：')
            frames[len(seq)]=[speaker,{}]
            seq.append(['say',[who if sep else '',line if sep else who,face],[]])
        elif code==401:seq[-1][1][1]+=v[0]
        elif code==102:
            choices[d]=n
            seq.append(['pick',v[0],n,[]])
        elif code==301:seq.append(fights[v[0]]+[[],v[1]])
        elif key in computers and code==250:
            cue=v[0]
            seq.append([250,['pc-'+cue['name'],cue['volume'],cue['pitch']],n])
        elif key in computers and code==355 and v[0].startswith('for i in'):
            continue # Pricing is scoped to the computer shop, including resale.
        elif key in computers and code in (353,106,225):seq.append([code,v,n])
        elif key in computers and code==355 and v[0].startswith('$scene = Scene_Barter'):
            assert v[0]+ls[n+1]['parameters'][0]=='$scene = Scene_Barter.new(27,$data_items[132],1)'
            seq.append([355,['soul_barter'],n])
        elif code==250 and key=='032/12/1':
            cue=v[0]
            assert cue['name']=='m魔法-爆气-中-004'
            seq.append([250,['room_mirror',cue['volume'],cue['pitch']],n])
        elif code==224 and key=='032/12/1':
            assert struct.unpack('<4d',bytes.fromhex(v[0]['raw']['hex']))==(255,255,255,255)
            seq.append([224,[v[1]],n])
        elif code==249 and key in errands+visits:
            cue=v[0]
            seq.append([249,['me_'+cue['name'],cue['volume'],cue['pitch']],n])
        elif code==250 and key in errands:
            cue=v[0]
            assert cue['name']=='067-Animal02'
            seq.append([250,['se_'+cue['name'],cue['volume'],cue['pitch']],n])
        elif code==0 and key in revisit+forest:
            seq.append([0,[],n])
        elif code==207 and key in errands+revisit+('037/35/1',):
            seq.append([207,[v[0] or int(key.split('/')[1]),v[1]],n])
        elif code in (118,119) and key in errands+heaven:
            seq.append([code,v,n])
        elif code==355 and v[0]=='$game_party.learn_recipe(':
            assert ls[n+1]['code']==655
            seq.append([code,[v[0]+ls[n+1]['parameters'][0]],n])
        elif code in (111,411,412,402,404,601,602,603,604):
            if code==402:v=[choices[d],v[0]]
            seq.append([code,v,d])
        elif code==655 and key=='073/2/1' and '",0)' not in v[0]:
            seq.append(['say',['',v[0].replace('\\',''),''],[]])
        elif code in (121,122,123,125,126,127,128,129,201,311,314,316,318,355,116,202,209,208,241,242):
            if code in (126,127,128):
                loot[f'{code}/{v[0]}']=db(['Items','Weapons','Armors'][code-126])[v[0]]['name']
            if code==209:
                moves=[[a['code'],a['parameters']] for a in v[1]['list']]
                for c,x in moves:
                    if c==41:x[0]=char(x[0])
                    if c==44:
                        sound=x[0]
                        x[:]=[sound['name'],sound['volume'],sound['pitch']]
                v=[v[0],moves,True]
            if code==241 and key in forest:continue # Map 002 already has the original BGM.
            if code==241:music(v[0])
            seq.append([code,v,n])
    labels={v[0]:i+1 for i,(code,v,*_) in enumerate(seq) if code==118}
    for cmd in seq:
        if cmd[0]==119:cmd[1]=[labels[cmd[1][0]]]
    routes.append([mid,label,e['x'],e['y'],seq,key,{},{}])
    origins={}
    for row in seq:
        if row[0] not in (202,207,209):continue
        role=row[1][0] or int(key.split('/')[1])
        if role<=0:continue
        obj=mapdata(mid)['events'][str(role)]
        page=obj['pages'][2 if key=='029/9/3' else (int(key[-1])-1 if key in computers else 0)]
        a=page['graphic']
        origins[str(role)]=[obj['x'],obj['y'],char(a['character_name']),a['direction'],a['pattern'],a['opacity'],page['move_speed'],page['through'],page['direction_fix']]
    tracks.append([{},frames,origins])
songs={}
def music(row):
    name=row['name']
    if name and name not in songs:
        for ext in ('.ogg','.mp3','.wav'):
            path='audio/bgm/'+name.lower()+ext
            if path in paths:
                songs[name]=[put('c2-'+name+ext,read(path)),row['pitch']/100]
                break
for mid in mids+[36,43,44,45,30]:
    m=mapdata(mid)
    w,h=m['width'],m['height']
    label=db('MapInfos')[str(mid)]['name']
    npcs=[]
    if mid in mids:
        music(m['bgm'])
        t=db('Tilesets')[m['tileset_id']]
        tiles=[0 if 48<=a<384 and not t['autotile_names'][a//48-1] else a for a in table(m['data'])]
        priority=table(t['priorities'])
        mask=floor[str(mid)]['masks']
        edges=[[q for q,a,b in [(k+w,1,8),(k-w,8,1),(k+1,4,2),(k-1,2,4)]
                if 0<=q<w*h and abs(q%w-k%w)<=1 and not (v&a or mask[q]&b)] for k,v in enumerate(mask)]
        tops=[[k,priority[a]] for k in range(w*h) for a in tiles[k+w*h::w*h] if a>=384 and priority[a]]
        scene=dict(w=w,h=h,name=label,edges=edges,zone=[k for k,x in enumerate(edges) if x],tops=tops,chests=[],npcs=npcs,song=m['bgm']['name'])
        scene['sky']=pic('panoramas',t['panorama_name'])
        scene['fog']=[t['fog_'+k] for k in ('name','hue','opacity','blend_type','zoom','sx','sy')]
        for e in m['events'].values():
            for page in e['pages']:
                if page['trigger']!=4:continue
                for op in page['list']:
                    if op['code']==204 and op['parameters'][0]==1:scene['fog']=op['parameters'][1:]
        scene['fog'][0]=pic('fogs',scene['fog'][0])
        maps[mid]=scene
        put(f'{mid}.png',render(t,w,h,tiles))
        if tops:
            upper=[a if i>=w*h and a>=384 and priority[a] else 0 for i,a in enumerate(tiles)]
            scene['foreground']=put(f'front_{mid}.png',render(t,w,h,upper))
    if mid in (31,76):
        for name in [f'{mid}.png',scene.get('foreground')]:
            if name:hd[name]=make(assets/name)[1]
        for k in ('2','3'):
            obj=m['events'][k]
            file=char(obj['pages'][0]['graphic']['character_name'])
            npcs.append([obj['x'],obj['y'],file,f'{mid:03}/{k}/1'])
        continue
    for k,e in m['events'].items():
        file=''
        for j,p in enumerate(e['pages'],1):
            key=f'{mid:03}/{k}/{j}'
            cond=p['condition']
            if cond['variable_valid'] and cond['variable_id']==25 and cond['variable_value']>37:continue
            if mid in mids:
                f=char(p['graphic']['character_name'])
                file=file or f
            codes={o['code'] for o in p['list']}
            if key not in main:
                if mid not in mids or len(p['list'])>24 or p['trigger']>2:continue
                if not codes.intersection([201,125,126,127,128,301,311,121,123]):continue
                if any(o['code']==201 and o['parameters'][1] not in mids+[36] or o['code']==301 and o['parameters'][0] not in tids for o in p['list']):continue
            places[key]=[mid,e['x'],e['y'],p['trigger']]
            event(mid,key,p,label,e)
        if file:npcs.append([e['x'],e['y'],file,f'{mid:03}/{k}/1'])
    print(mid,len(routes))
assert main.issubset(places), main-set(places)
# Append to keep existing story indices stable in saves.
from chapter_details import render_midi
(assets/'ch2-balloon.wav').write_bytes(render_midi(read('audio/me/002-victory02.mid')))
put('se_067-Animal02.ogg',read('audio/se/067-animal02.ogg'))
extra_npcs={}
for sound in ('Windows 启动时奏乐','Decision2','m魔法-冥-中-015'):
    put('pc-'+sound+'.wav',read('audio/se/'+sound+'.wav'))
for filename in ('s系统-警告-中-006.wav','054-Cannon03.ogg'):
    put('pc-'+filename,read('audio/se/'+filename.lower()))
old_city=('029/15/1','073/7/1','073/8/1','073/9/1','073/10/1')
for key in errands+revisit+heaven+forest+visits+computers+old_city+('037/35/1',):
    mid,k,j=map(int,key.split('/'))
    e=mapdata(mid)['events'][str(k)]
    p=e['pages'][j-1]
    places[key]=[mid,e['x'],e['y'],p['trigger']]
    event(mid,key,p,db('MapInfos')[str(mid)]['name'],e)
for mid,k in [(2,34),(2,35),(36,1),(37,37),(37,38),(46,3),(47,2),(43,9),(43,10),(43,11),(49,2),(49,3),(73,8)]:
    e=mapdata(mid)['events'][str(k)]
    file=char(e['pages'][0]['graphic']['character_name'])
    extra_npcs.setdefault(mid,[]).append([e['x'],e['y'],file,f'{mid:03}/{k}/1'])
tasks={}
script=(research/'脚本文本/146.txt').read_text('utf8')
for n in (13,14,15,16,18):
    part=script.split(f'@tasks_info[{n}] =')[0].split(f'@tasks_info[{n-1}] =')[-1]
    pairs=zip(re.findall('名称 = "([^"]+)"',part)[::-1],re.findall('简介 = "([^"]+)"',part)[::-1])
    tasks[n]=[[re.sub(r'\\+c\[\d+\]','',x) for x in pair] for pair in pairs]+[{13:['54',4],14:['55',3],18:['62',2]}.get(n,['51',10])]
    assert len(tasks[n])==3
print(tasks)
battle={}
for tid in tids:
    for p in db('Troops')[tid]['pages']:
        for o in p['list']:
            if o['code']==241:
                song=o['parameters'][0]
                music(song)
                battle[tid]=song['name']
classes={}
for a in db('Actors')[6:11]:
    c=db('Classes')[a['class_id']]
    classes[a['id']]=dict(title=c['name'],armor=c['armor_set'],weapon=c['weapon_set'],fixed=[a['weapon_fix']]+[a[f'armor{k}_fix'] for k in range(1,5)])
    name=a['name'].strip()
    put('profile_'+name+'.png',read('graphics/battlers/'+name+'_p.png'))
    put('kamon_'+name+'.png',read('graphics/kamon/'+name+'.png'))
gallery={}
for num,title in re.findall(r'@cg_title\["(00[6-9]|01[01])"\] = "([^"]+)"',zlib.decompress(scripts[218][2]).decode()):
    gallery[num]=[title,pic('pictures',num),'']
assert len(gallery)==6
def recipe_for(n):
    prefix=(research/'脚本文本/207.txt').read_text('utf8').split(f'@recipe_list[{n}] =')[0]
    ids,kinds,counts,out,kind=[json.loads(line.split('#')[0].split('=')[1]) for line in prefix.strip().splitlines()[-5:]]
    items=db('Items')
    assert not any(kinds) and kind in (0,1)
    a=db('Armors')[out] if kind==1 else items[out]
    if kind==1:
        return dict(formula=n,id=out,name=a['name'],icon=pic('icons',a['icon_name']),description=a['description'].split('@')[0],needs=[[items[i]['name'],q] for i,q in zip(ids,counts,strict=True)],stat=0,gain=0,hp=0,sp=0,hpr=0,spr=0,equipment=True)
    return dict(formula=n,id=out,name=a['name'],icon=pic('icons',a['icon_name']),description=a['description'].split('@')[0],needs=[[items[i]['name'],q] for i,q in zip(ids,counts,strict=True)],stat=a['parameter_type'],gain=a['parameter_points'],hp=a['recover_hp'],sp=a['recover_sp'],hpr=a['recover_hp_rate'],spr=a['recover_sp_rate'])
for route in routes:
    for op in route[4]:
        if op[0]==318 and op[1][1]==0:
            assert str(op[1][2]) in combat['skills'] or str(op[1][2]) in old['skills'], (route[5],op)
data=dict(visit_recipe=recipe_for(25),timings=timings,nao_recipes=[recipe_for(i) for i in range(12,19)],recipe=recipe_for(21),errand_recipes=[recipe_for(19),recipe_for(20)],extra_npcs=extra_npcs,classes=classes,gallery=gallery,battle=battle,maps=maps,floor=floor,images=images,combat=combat,routes=routes,tracks=tracks,places=places,loot=loot,outfits=outfits,hd=hd,songs=songs,tasks=tasks)
from revisit import append_visits
append_visits(data)
(assets/'chapter_two.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf8')


from runtime_images import finish_import
finish_import()

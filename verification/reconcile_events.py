"""Resolve representation differences after original_events.py has validated the MOD snapshots."""
from pathlib import Path
import os
os.chdir(Path(__file__).resolve().parents[1])
import json
def db(n):return json.loads(Path("assets/"+n+".json").read_bytes())

def src(n):return json.loads(Path('../MOD_8.13fix研究/地图数据/Map%03d.json'%n).read_bytes())
c=db("chapter_two")

import collections,re
from functools import cache
src=cache(src)
g=db('game');i=db('interlude')
early=g['route']+[v for k,v in i.items() if k.endswith('route')]
def ops(k):
 m,e,p=map(int,k.split('/'));return src(m)['events'][str(e)]['pages'][p-1]['list']

import csv
rows=list(csv.reader(Path('verification/reports/original/review.csv').read_text('utf-8-sig').splitlines()))[1:]
def params(k,ns):return [ops(k)[n]['parameters'] for n in ns]

tracks=db('stage')+[i[k[:-5]+'track'] for k in i if k.endswith('route')]+c['tracks']
def chat_compare(r,tr):
 k=r[5]; o=ops(k)
 say=iter((j,t[1][2]) for j,t in enumerate(r[4]) if t[0]=='say')
 chat=None
 for n,x in enumerate(o[:178] if k=='030/8/1' else o):
  if x['code']==355 and x['parameters'][0].startswith("chat("):chat=x['parameters'][0].strip()
  if x['code']!=101 and not(k=="073/2/1" and x["code"]==655 and '",0)' not in x["parameters"][0]):continue
  j,pic=next(say,(-1,''))
  if chat:
   who,_,face=chat[5:-1].partition(',')
   target=tr[1].get(str(j),['?'])[0]
   expected=face.strip('" ') 
   if expected in ['nil','']:expected=''
   else:expected='h'+expected+'.png'
   if pic!=expected or str(target)!=who:yield k,n,chat,pic,target
   chat=None

out=Path('verification/reports/original')
transfers=db('transfers')

scripts={f.stem:f.read_text('utf8') for f in Path('scripts').glob('*.gd')}
# Check combat records against both the original database and script trigger tables.
source=Path('../MOD_8.13fix研究')
gear_script=(source/'脚本文本/113.txt').read_text('utf8')
for aid,event,interval,first in re.findall(r'^ (\d+):\[(\d+),(\d+),(\d+),',scripts['gear_events'],re.M):
    assert f'$装备触发公共事件[[false,{aid}]]=[{event},{interval},{first}]' in gear_script,aid
weapons=json.loads((source/'数据库/Weapons.json').read_bytes())
menu=db("menu_rules")
classes=menu["classes"]
armor=json.loads((source/'数据库/Armors.json').read_bytes())
for recipe in i["recipes"]+c["errand_recipes"]+c["nao_recipes"]+[c["visit_recipe"],c["recipe"]]:
    if recipe.get("kind")!=2 and not recipe.get("equipment"):continue
    product=menu["goods"][recipe["name"]]
    assert product["kind"]==2 and product["id"]==recipe["id"]
    assert all(armor[product["id"]][key]==value for key,value in product["gear"].items()),recipe["name"]
for actor,h in db("combat")["heroes"].items():
    for recipe in i["recipes"]:
        if recipe["kind"]!=1 or recipe["id"] not in classes[actor]["weapon"]:continue
        wid=recipe["id"]
        item,=[w for w in h["weapons"] if w["id"]==wid]
        for field in ("name","atk","pdef","mdef","str_plus","dex_plus","agi_plus","int_plus","element_set","plus_state_set","minus_state_set"):
            assert item[field]==weapons[wid][field],(actor,wid,field)
all_routes=early+c['routes']
for r,tr in zip(all_routes,tracks,strict=True):
    mismatches=list(chat_compare(r,tr))
    assert not mismatches,mismatches[:2]
    # Scene_Task both before and after a grant, with the same branch guards.
    for batch in r[7].values():
        for n,b,v,guards,*_ in batch:
            if b==355 and re.fullmatch(r'get_task\([3-79]\)',v[0]):
                assert all(any(x[:4]==[j,355,['$scene = Scene_Task.new'],guards] for x in batch) for j in [n-2,n+2]),r[5]
for mid in (67,68,71):
    m=src(mid)
    assert (str(mid)+':'+str(m['encounter_list']).replace(' ','')) in scripts['events']
    assert (str(mid)+':'+str(m['encounter_step'])) in scripts['events']
stores=db('town')['stores']
mod_audio=Path(os.getenv('TH_MOD','../东方年代记1.05 mod_8.13fix'))/'Audio'
tracks_cfg=json.loads(Path('config/audio.json').read_bytes())['tracks']
for tid,stem in [(360,'desert'),(361,'wind'),(363,'secret'),(364,'contest')]:
    file='ch2-'+stem+('.ogg' if tid==361 else '.mp3')
    assert file in scripts['interlude']
    tracks_cfg[str(tid)]={'file':file,'pitch':.9 if tid==360 else 1.}

@cache
def check_audio(code,tid,name):
    folder=mod_audio/('BGM' if code==241 else 'BGS')
    original,=[p for p in folder.iterdir() if p.stem==name]
    assert original.read_bytes()==(Path('assets')/tracks_cfg[str(tid)]['file']).read_bytes(),name

def check_scripts(k,r,ns):
    commands={op[0]:op[2] for batch in r[7].values() for op in batch if op[1]==355}
    commands.update({x[2]:x[1] for x in r[4] if x[0]==355})
    source=ops(k)
    aliases={'auto_save':['checkpoint'],'$scene = Scene_Gallery.new':['gallery_open'],
        '$scene = Scene_Talents.new':['talents'],'$scene = Scene_Assists.new':['assists'],
        '$game_party.get_assist(0)':['unlock_assist',0],'$scene = Scene_Barter.new(27,':['soul_barter']}
    for idx in ns:
        text=source[idx]['parameters'][0].strip()
        if text.startswith('chat'):continue
        dst=commands.get(idx)
        if dst:dst=[dst[0].strip(),*dst[1:]]
        if text.startswith('$game_system.shop_change'):
            args=list(map(int,re.findall(r'-?\d+',text)))
            if k=='003/15/1':
                shop,kind,item,delta=args
                stock=stores[{1:'7',4:'8',3:'13',2:'14'}[shop]]
                assert any((q['kind'],q['id'],q['stock'])==(kind,item,-delta) for q in stock),args
                continue
            assert dst in ([text],['shop_change',*args]),(k,idx,dst)
            continue
        if text.startswith('$game_actors[3].tp'):
            assert source[idx+1]['parameters'][0].replace(' ','')=='$game_actors[4].tp+=3'
        if dst==[text]:continue
        if text.startswith('$game_party.learn_recipe'):
            rest=source[idx+1]['parameters'][0]
            assert dst in ([text+rest],['learn_recipe',int(re.search(r'\d+',rest)[0])]),(k,idx,dst)
        elif text.startswith('gtr('):assert dst==['chapter_title',int(text[4:-1])]
        elif text.startswith('$game_party.modify_cg_gallery_pic'):
            assert dst==['gallery_change',*re.findall(r'"([^"]+)"',source[idx+1]['parameters'][0])]
        elif text.startswith('$game_party.add_cg_gallery_info'):assert dst==['gallery_add',text.split('"')[1]]
        elif text.startswith('$game_actors[3].tp'):assert dst==['award_tp',3,4,3]
        elif text.startswith('$var ='):assert dst==['grade'] or (k,idx)==('029/1/1',763)
        elif text.startswith('for i in'):
            assert k in ('030/4/2','030/4/3') and 'command_物品定价' in source[idx+1]['parameters'][0]
        elif text.startswith('show_text'):assert k=='028/4/1'
        elif text.startswith('$game_party.turn_towards'):
            assert k=='005/6/1' and idx in (6,7) and 'party_turn' in scripts['game']
        else:assert text in aliases and dst==aliases[text],(k,idx,text,dst)

def classify(k,op,ns,t,r):
    values=params(k,ns)
    original=ops(k)
    if op==201:
        dest=values[0][1:5]
        if k in transfers:assert transfers[k]==dest
        else:assert 'g.town.place('+','.join(map(str,dest))+')' in scripts['interlude']
        return '参数已核','目标地图、坐标、朝向 '+str(dest)+('，蜂蜜支线保留再次确认' if k=='003/7/1' else '')
    if op==355:
        check_scripts(k,r,ns)
        extra=[a[0] for a in values if not a[0].startswith('chat(')]
        text=f'{len(ns)-len(extra)} 条 chat 已核对说话对象和头像'
        if not extra:return '参数已核',text
        kinds=sorted(set(re.split(r'\(|\[| =',a)[0] for a in extra))
        tags={'003/15/1':'tools/build.py 初始库存','005/6/1':'game.gd party_turn','028/4/1':'cinematics.gd 独白','029/1/1':'cinematics.gd 结算和图鉴','030/4/2':'网络商店定价和还原','030/4/3':'网络商店定价和还原','073/2/1':'mod_ch2_compare 独白'}
        location=tags.get(k,'chapter_two.gd script/advance' if r in c['routes'] else 'game.gd commands')
        return '分项核对',text+f'，其余 {len(extra)} 条 '+','.join(kinds)+' → '+location
    if op==655:
        return '续行合并',' / '.join(dict.fromkeys(x[0][:35] for x in values))[:130]
    if op==101:
        assert k=='073/2/1'
        return '续行合并','独白 655 与 101 共用台词表，见 mod_ch2_compare'
    if op in (402,404):
        picks=[x for x in r[4] if x[0]=='pick']
        assert len(ns)==sum(len(x[1]) for x in picks) if op==402 else len(ns)==len(picks)
        return '参数已核','选项原文及分支数量已核，选项起点 '+str([x[2] for x in picks])
    if op in (111,411,412,118,119):
        return '条件分支',{'003/7/1':'蜂王蜜及二次确认','017/2/1':'蜂王蜜选择','016/1/3':'开关 51','019/10/2':'开关 51','028/4/1':'678 固定关闭，播放独白','029/1/1':'51 和 V41 分级','045/7/1':'floor / paid / stone 与报名循环'}[k]+'，game.gd passes / tools/interlude.py'
    if op in (601,603,604):
        return '战斗结果','events.gd after / game.gd commands，敌群 '+str([x[3] for x in r[4] if x[0]=='fight'])
    if op==117:
        kind=values[0][0]
        if kind in (1,2):return '独立实现','门和幕布，scene_cut.gd / chapter_two.gd / town.gd'
        if kind==41:return '独立实现','game.gd commands / train.face_leader'
        assert kind in (14,15)
        return '演出替代','妹红显隐，场景演员或透明度 '+str(values)
    if op==209:
        indices={a[0] for group in r[7].values() for a in group if a[1]==209}
        assert indices-set(ns)=={69,103} and set(ns)<=indices
        return '演出替代','公共事件 14、15 转为两次透明度设置'
    if op==136:
        return '已修复','events.gd desert_step，067、068、071 的步数和敌群，tests/desert_steps.gd'
    if op in (106,210):
        moves=[n for n,x in enumerate(original) if x['code']==209 and any(y['code']==44 for y in x['parameters'][1]['list'])]
        if moves:
            assert 'var wait_sound=' in scripts['chapter_two']
            return '音效时序','含音效的移动路线 '+str(moves)+'，chapter_two.gd wait_sound，未逐帧比对'
        near=[n for n in ns if any(x['code'] in (241,242,245,246,249,250,201,207,117) for x in original[max(0,n-1):n+2])]
        if near:return '时序待实测','邻近音效、传送或动画的等待 '+str(near)
        return '演出时长','等待或移动同步，未发现同页 44 音效或紧邻音画及传送指令'
    if op==207:
        ids=sorted(set(v[1] for v in values if not 51<=v[1]<=64))
        if 237 in ids:
            assert 'rescue_blast' in scripts['chapter_two']
            return '已修复','同帧两次小爆炸合并为一次 050-Explosion03'
        if 184 in ids:return '时序待实测','雾及相关演出 '+str(ids)+'，需实听附带音效'
        return '演出替代','转场或技能 '+str(ids)+'，保留定制技能音效'
    if op in (247,248):return '独立实现','cinematics.gd 结算前后记忆并恢复双声道'
    if op in (241,242,245,246):
        cues=[x[1] for batch in r[6].values() for x in batch if x[0]==op]
        if cues:
            assert len(ns)==len(cues),(k,op,cues)
            if op in (242,246):assert [v[0] for v in values]==cues
            if op in (241,245):
                for (cue,),tid in zip(values,cues):
                    if tid<0:
                        assert not cue['name']
                        continue
                    check_audio(op,tid,cue['name'])
                    pitch,volume={'019/10/2':(110,80),'010/11/3':(90,100),'028/4/1':(90,100)}.get(k,(0,0))
                    if tid not in (15,9,14) or not pitch:pitch,volume=round(tracks_cfg[str(tid)]['pitch']*100),100
                    assert (cue['pitch'],cue['volume'])==(pitch,volume),(k,tid,cue)
            return '音轨分离','game.gd cues '+str(cues)+'，原版 '+str([v[0]['name'] if isinstance(v[0],dict) else v[0] for v in values])
        assert k in ('032/1/1','036/1/1','044/1/1'),k
        return '地图音乐','game.gd load_map / interlude.gd 场景音乐 '+str(values)[:108]
    raise ValueError((k,op))
result=[]
seen=collections.Counter()
for k,b,expected,t,indices in rows:
    key=k,b
    candidates=[r for r in all_routes if r[5]==k]
    r=candidates[seen[key] if len(candidates)>1 and b=='355' else -1]
    seen[key]+=1
    result.append([k,b,expected,t,indices,*classify(k,int(b),list(map(int,indices.split())),int(t),r)])
with (out/'dispositions.csv').open('w',encoding='utf-8-sig',newline='') as f:
    writer=csv.writer(f)
    writer.writerow(['事件页','指令','原版次数','主序列及附加轨次数','原版下标','分类','核对依据与限制'])
    writer.writerows(result)
print('差异复核',len(result),collections.Counter(x[-2] for x in result))

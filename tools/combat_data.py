from src import *
def export_combat(route,put,pic,chapter_two=False):
 A,C,W,R,E,T,S,F,I=[db(n) for n in 'Actors Classes Weapons Armors Enemies Troops Skills Animations Items'.split()]
 def script(i):return zlib.decompress(scripts[i][2]).decode()
 types={int(i):float(n) for i,n in re.findall(r'^WEAPON_TYPES_CLASSES\[(\d+)\]\s*=\s*\[([0-9.]+)',script(153),re.M)}
 spend={int(i) for i in re.findall(r'^SPEND_ALL_SP_SKILL\[(\d+)\]\s*=\s*1\.0',script(131),re.M)}
 speed=int(re.search(r'^\s*speed = (\d+)',script(99),re.M)[1])
 levels={int(i):int(n) for i,n in re.findall(r'^\s*ENEMY_LEVEL\[(\d+)\]\s*=\s*(-?\d+)',script(17),re.M)}
 def bonuses(suffix):
  rows=re.findall(r'^\s*\$特殊状态加成列表'+suffix+r'\[(\d+)\]\s*=\s*\{([^}]+)\}',script(101),re.M)
  assert len(rows)==(7 if suffix else 20)
  return {int(i):{int(k):float(v) for k,v in (x.split("=>") for x in body.split(","))} for i,body in rows}
 hp_bonus={int(i):json.loads(n) for i,n in re.findall(r'^\s*\$状态HP效果\[(\d+)\]\s*=\s*(\[[^\]]+\])',script(132),re.M)}
 assert set(hp_bonus)=={122,168}
 critical={int(i):json.loads(n) for i,n in re.findall(r'^\s*\$状态提升暴击\[(\d+)\]\s*=\s*(\[[^\]]+\])',script(101),re.M)}
 received={int(i):int(n) for i,n in re.findall(r'^\s*\$特殊状态增加收到暴击率列表\[(\d+)\]\s*=\s*(-?\d+)',script(101),re.M)}
 innate={int(i):json.loads(n) for i,n in re.findall(r'^\s*C_角色固有状态\[(-?\d+)\]\s*=\s*(\[[\d, ]+\])',script(133),re.M)}
 counters={int(i):json.loads(n.replace("nil","null")) for i,n in re.findall(r'^\s*COUNTER_STATES\[(\d+)\]\s*=\s*(\[[^\]]+\])',script(194),re.M)}
 fire=db("CommonEvents")[S[34]["common_event_id"]]["list"]
 assert fire[1]["code"]==126 and fire[1]["parameters"][:3]==[71,0,0]
 spark=dict(atk_f=S[34]["atk_f"],occasion=S[34]["occasion"],amount=fire[1]["parameters"][3],cost=S[34]["sp_cost"],name=I[71]["name"])
 def upgrade(s):
  m=re.search(r'\\u\[([^\]]+)\]',s['name'])
  return [int(x) for x in m[1].split(',')] if m else []
 def element(row):
  return list(struct.unpack_from('<30H',bytes.fromhex(row['element_ranks']['raw']['hex']),20))
 def jumps(obj):
  f=F[obj['animation2_id']] if obj.get('animation2_id') else None
  if not f:return 0
  return sum(b>0 and alpha==0 for _,_,b,alpha in (struct.unpack('<4d',bytes.fromhex(q['flash_color']['raw']['hex'])) for q in f['timings']))
 def hits(obj):
  f=F[obj['animation2_id']] if obj.get('animation2_id') else None
  if not f:return [[0,20]]
  seq=[]
  for q in f['timings']:
   r,g,b,alpha=struct.unpack('<4d',bytes.fromhex(q['flash_color']['raw']['hex']))
   if alpha==0:seq.append([q['frame'],int(r)])
  return seq or [[f['frame_max']-5,20]]
 def ranks(row):
  return list(struct.unpack('<%dH'%((len(row['state_ranks']['raw']['hex'])//2-20)//2),bytes.fromhex(row['state_ranks']['raw']['hex'])[20:]))
 states={s['id']:{k:s[k] for k in ('maxhp_rate','maxsp_rate','zero_hp','battle_only','rating','plus_state_set','shock_release_prob','minus_state_set','slip_damage','nonresistance','eva','cant_evade','cant_get_exp','guard_element_set','name','hold_turn','auto_release_prob','str_rate','int_rate','agi_rate','atk_rate','pdef_rate','mdef_rate','hit_rate','dex_rate','restriction')} for s in db('States')[1:] if s}
 for info in states.values():
  parts=re.split(' +-',info['name'])
  info['name']=parts[0]
  info['options']=parts[1] if len(parts)>1 else ''
 enemy_skills={}
 def export_fx(t):
   f=F[t]
   if not f or t in fx:return
   frames=[]
   for frame in f['frames']:
    size=frame['cell_max']
    data=struct.unpack_from('<%dh'%(size*8),bytes.fromhex(frame['cell_data']['raw']['hex']),20) if size else []
    frames.append([data[j::size] for j in range(size) if data[j]>=0])
   sounds=[]
   for q in f['timings']:
    se=q['se']
    if not se['name']:continue
    for suffix in ('.ogg','.wav','.mp3'):
     key='audio/se/'+se['name']+suffix
     if key.lower() in paths:
      sounds.append([q['frame'],put('fx_'+se['name']+suffix,read(key)),se['pitch'],se['volume'],q['condition']])
      break
   flashes[t]=[[q['frame'],q['flash_scope'],q['flash_duration']*2,q['condition'],*struct.unpack('<4d',bytes.fromhex(q['flash_color']['raw']['hex']))] for q in f['timings'] if q['flash_scope']]
   fx[t]=[pic('animations',f['animation_name']),frames,f['position'],sounds]
 heroes={};groups={};skills={};fx={};flashes={}
 damage_wait=int(re.search(r'^\s*@damage_wait = (\d+)',script(99),re.M)[1])
 burn_fx=int(re.search(r'battler\.curse_damage_effect\(battler_sprite\)\s+battler\.animation\.push\(\[(\d+),true\]',script(131))[1])
 export_fx(burn_fx)
 export_fx(374) # Common event 42, state 49 removal
 put("at_ready.ogg",read("audio/se/033-switch02.ogg"))
 def gear(a):
  if a.get("_type")=="RPG::Weapon":
   for key in ("animation1_id","animation2_id"):
    if a[key]:export_fx(a[key])
  mult=next((types[c['id']] for c in C if c and c['id'] in types and a['id'] in c['weapon_set']),1.)
  return dict(hits=hits(a),jumps=jumps(a),guard_state_set=a.get("guard_state_set",[]),plus_state_set=a.get("plus_state_set",[]),minus_state_set=a.get("minus_state_set",[]),mult=mult,id=a['id'],guard_element_set=a.get('guard_element_set',[]),**{k:a.get(k,0) for k in ['eva','element_set','name','atk','pdef','mdef','agi_plus','str_plus','dex_plus','int_plus','animation1_id','animation2_id']})
 # Preserve saved indices and append every equippable weapon produced by MOD 207.
 crafted=[]
 for formula in range(101,110):
  block=script(207).split(f'@recipe_list[{formula}] =')[0].strip().splitlines()
  output,kind=[int(line.split('#')[0].split('=')[1]) for line in block[-2:]]
  if kind==2:crafted.append(output)
 for i in range(1,11 if chapter_two else 6):
  a=A[i];p=struct.unpack_from('<18h',bytes.fromhex(a['parameters']['raw']['hex']),20)
  w=a['weapon_id'];learn=[]
  weapon_ids=[w]+([w+1] if i>2 and w and W[w+1] else [])
  for wid in crafted:
   if wid in C[a['class_id']]['weapon_set'] and wid not in weapon_ids:weapon_ids.append(wid)
  # Event-only skills need battle data but must not enter the level-up list.
  extra=(6,15,35,17,48) if i==1 else ((82,) if chapter_two and i==8 else ())
  for v in C[a['class_id']]['learnings']+[{'skill_id':n,'level':None} for n in extra]:
   n=v['skill_id']
   if n==34:continue
   s=S[n]
   if v['level'] is not None:learn.append([v['level'],n])
   skills[n]={k:s[k] for k in ('common_event_id','occasion','plus_state_set','minus_state_set','hit','variance','eva_f','element_set','atk_f','pdef_f','mdef_f','agi_f','dex_f','scope','power','sp_cost','str_f','int_f','animation2_id','description')}
   skills[n]['name']=s['name'].split(chr(92))[0].strip()
   label=skills[n]['name']
   gate=re.search(r'^\s*when "'+re.escape(label)+r'"\s*return (\[\s*\[.*?\]\])',script(112),re.M)
   if gate:
    rows=json.loads(gate[1].replace('nil','null'))
    if chapter_two and any(len(row)>2 for row in rows):
     skills[n]["requirements"]=rows
    elif n==13 or (chapter_two and rows[0][1] is not None):
     if n==13:assert rows==[[I[371]['name'],1]]
     skills[n]['medium']=rows[0]
     if n==82:
      assert rows==[[I[1]['name'],4]]
      skills[n]['medium_id']=1
    else:
     assert all(flag is None for _,flag in rows)
     skills[n]['blocked_by']=[str(k) for k,_ in rows]
   t=s['animation2_id']
   skills[n]['hits']=[[5, 5], [10, 5], [15, 5], [20, 5], [25, 5], [30, 5], [35, 5], [40, 5], [45, 5]] if n==31 else hits(s)
   if n==15:
    skills[n]['hits']=[[k,8] for k in (3,6,8,11,13)]
    skills[n]['description']='辉夜释放五色弹珠，对全体敌人发动五次金属性攻击，并强制使其眩晕。'
   if n==40:skills[n]['description']='妖梦凝神聚气，提升自身80%生命上限，并且生命值越少爆发出的攻击力越强劲。'
   if n==38:skills[n]['hits']=[[15,10],[18,10],[21,10],[24,10],[27,10],[35,60]]
   skills[n].update(id=n,jumps=jumps(s),upgrade=upgrade(s),all_sp=n in spend)
   skills[n]['animation1_id']=s['animation1_id']
   export_fx(t)
   if s['animation1_id']:export_fx(s['animation1_id'])
  armor=[gear(R[a[f'armor{j}_id']]) for j in range(1,5) if a[f'armor{j}_id']]
  heroes[i]=dict(position=C[a['class_id']]['position'],exp_basis=a['exp_basis'],exp_inflation=a['exp_inflation'],element_ranks=element(C[a['class_id']]),ranks=ranks(C[a['class_id']]),name=a['name'].strip(),base=p[6:12],grow=p[12:18],weapons=[gear(W[wid]) for wid in weapon_ids],armor=armor,learn=learn)
 assert skills[13]['medium']==[I[371]['name'],1]
 assert {k:v['blocked_by'] for k,v in skills.items() if 'blocked_by' in v and (not chapter_two or k in (10,33,41,42))}=={10:['61'],33:['61','21'],41:['61'],42:['58']}
 element_names=db('System')['elements']
 for row in skills.values():
  for tag,field in [('SP伤害','sp_percent'),('HP伤害','hp_percent')]:
   row[field]=sum(float(m[1]) for i in row["element_set"] if (m:=re.match(tag+r'([+-]?[0-9.]+)%',element_names[i])))
 events=db("CommonEvents")
 def aist(t):
  modifiers=[m.groups() for i in S[t]['element_set'] if (m:=re.match(r'^AIST([+-]?[0-9.]+)P([+-]?[0-9.]+)',element_names[i]))]
  return [int(float(x)) for x in modifiers[-1]] if modifiers else []
 def export_skill(t):
  if t in enemy_skills:return
  info=S[t]
  enemy_skills[t]={k:info[k] for k in 'common_event_id occasion element_set variance eva_f name hit scope plus_state_set minus_state_set power atk_f str_f int_f agi_f dex_f pdef_f mdef_f sp_cost'.split()}
  for field in ('animation1_id','animation2_id'):
   enemy_skills[t][field]=info[field]
   if info[field]:export_fx(info[field])
  if element_names.index("全域化") in info['element_set']:enemy_skills[t]["scope"]=8
  for eid in info['element_set']:
   m=re.match(r'^AI(最低|最高)(物防|魔防)(\d+)%',element_names[eid])
   if m:enemy_skills[t]["correction"]=["pdef" if m[2]=="物防" else "mdef",m[1]=="最高",int(m[3])]
  enemy_skills[t].update(aist=aist(t),id=t,jumps=jumps(info),hits=hits(info),upgrade=upgrade(info),all_sp=t in spend)
  if t==310:enemy_skills[t]['hits']=[row[:] for row in skills[38]['hits']]
  if t==315:enemy_skills[t]['hits']=[[k,10] for k in (14,17,20,23,26,29,32,35,39)]
  if t==318:enemy_skills[t]['hits']=[[k,10] for k in (25,27,29,31,33,35,37,39,65,70,75,80,85,90,95,100)]
 if chapter_two:export_skill(1385)
 export_skill(927)
 for cfg in counters.values():
  if len(cfg)>5 and cfg[5]:export_skill(cfg[5])
 for r in route:
  for x in r[4]:
   if x[0]!='fight':continue
   group=[]
   for member in T[x[3]]['members']:
    if member['hidden']:continue
    a=E[member['enemy_id']]
    d={k:a[k] for k in 'name maxhp maxsp atk str int dex agi pdef mdef exp gold animation1_id animation2_id'.split()}
    for key in ('animation1_id','animation2_id'):
     if d[key]:export_fx(d[key])
    d.update(hits=hits(a),jumps=jumps(a),plus_state_set=a.get('plus_state_set',[]),minus_state_set=a.get('minus_state_set',[]),id=a['id'],level=levels.get(a['id'],-1),eva=a['eva'],drop_chance=a['treasure_prob'],drops=[[table[a[key]]['name'],a[key] if key=='item_id' else 0] for key,table in [('item_id',I),('weapon_id',W),('armor_id',R)] if a[key]],actor=False,element_set=[],element_ranks=element(a),drop=I[a['item_id']]['name'] if a['item_id'] and a['treasure_prob']==100 else '',actions=a['actions'],ranks=ranks(a))
    for act in a['actions']:
     act['aist']=aist(act['skill_id']) if act['skill_id'] else []
     if act['kind']!=1:continue
     export_skill(act['skill_id'])
    d.update(img=pic('battlers',a['battler_name']),x=member['x'],y=member['y'])
    group.append(d)
   groups[x[3]]=group
 remedies={}
 for i in [*range(1,9),*range(103,110)]:
  obj=I[i]
  assert obj["hit"]==100 and obj["variance"]==0 and obj["scope"] in [3,4,5] and obj["recover_hp"]>=0 and obj["recover_hp_rate"]>=0
  remedies[i]={k:obj[k] for k in "id name scope animation1_id animation2_id element_set plus_state_set minus_state_set recover_hp recover_sp recover_hp_rate recover_sp_rate".split()}
  remedies[i]["jumps"]=jumps(obj)
  for t in (obj["animation1_id"], obj["animation2_id"]):
   if t and F[t]["animation_name"]:export_fx(t)
 items=[{k:I[i][k] for k in ['name','price','recover_hp','recover_sp']} for i in [1,4]]
 # Run the pinned 105:45-1316 base path. This also handles repeated names,
 # special skill IDs, and the Ruby case statement's default branch.
 import subprocess
 selected={str(i):s["name"] for i,s in {**skills,**enemy_skills}.items()}
 ruby="require 'json'\n"+'\n'.join(script(105).splitlines()[44:1316])+"""
def state?(id);false;end
def weapon_id;0;end
Skill=Struct.new(:name)
$data_skills={}
names=JSON.parse("""+json.dumps(json.dumps(selected,ensure_ascii=False),ensure_ascii=False)+""")
names.each{|k,n|$data_skills[k.to_i]=Skill.new(n)}
JSON.generate(names.keys.map{|k| [k,recite_rtp(k.to_i,true)]}.to_h)
"""
 costs=json.loads(subprocess.check_output(['node','--no-warnings','verification/reference.cjs','--stdout'],input=ruby.encode()))
 for table in [skills,enemy_skills]:
  for i,row in table.items():row['cast']=costs[str(i)]
 troop_pages={i:[dict(condition=p['condition'],span=p['span']) for p in T[i]['pages']] for i in (17,20,27,28)}
 bonus={}
 for i,j in [(17,3),(20,4),(27,6)]:
  ls=T[i]['pages'][j-1]['list']
  assert ls[0]['parameters']==[0,711,0] and ls[1]['code']==126 and ls[1]['parameters'][:3]==[372,0,0]
  bonus[i]=[I[372]['name'],ls[1]['parameters'][3]]
 put('combat.json' ,json.dumps(dict(troop_pages=troop_pages,reflect_magic=next(x['id'] for x in db('States')[1:] if x and x['name']=='境界'),reflect_pierce=element_names.index("反射贯通"),reflect_physical=int(re.search(r'NONMAGIC_REFREX_STATE_ID\s*=\s*(\d+)',script(126))[1]),ignore_evade=db("System")["elements"].index("忽视躲闪"),remedies=remedies,pierce_element=int(re.search(r'^CONTER_PENETRATIVE_ELEMENT = (\d+)',script(194),re.M)[1]),pierce_states=json.loads(re.search(r'^CONTER_PENETRATIVE_STATES = (\[.*?\])',script(194),re.M)[1]),talent_users=json.loads(re.search(r'^TALENT_USERS = (\[.*?\])',script(243),re.M)[1]),talent_actors=[int(re.search(r'^'+key.strip()+r' = (\d+)',script(243),re.M)[1]) for key in re.search(r'^TALENT_ACTORS = \[(.*?)\]',script(243),re.M)[1].split(',')],hp_bonus=hp_bonus,element_bonus=bonuses(""),weak_bonus=bonuses("2"),innate=innate,counters=counters,spark=spark,critical=critical,received=received,speed=speed,bonus=bonus,states=states,enemy_skills=enemy_skills,heroes=heroes,groups=groups,skills=skills,damage_wait=damage_wait,burn_fx=burn_fx,fx=fx,hues={t:F[t]["animation_hue"] for t in fx},flashes=flashes,items=items),ensure_ascii=False).encode())

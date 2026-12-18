"""Audit from original pages, never from the port's selected route list."""
from pathlib import Path
import sys,csv,json,struct,re
from collections import Counter,defaultdict
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from src import core,db,mapdata,infos
def load(n):return json.loads(Path('assets',n+'.json').read_bytes())
routes={r[5]:r for r in load('game')['route']}
vm=load('commands')
cuts=load('scene_cuts')
cinema={key:{row[0]:row for part in parts.values() for row in part} for key,parts in load('cinematics').items()}
links=load('town')['links']
drops=load("transfers")
eyes={v[2] for v in load('world_events')['eyes'].values()}
art=load('stage')
portraits={r[5] for r,s in zip(routes.values(),art) if s[0]}
def tone(v):
 return [*struct.unpack('<4d',bytes.fromhex(v[0]['raw']['hex'])),v[1]]
doors=load('door_transfers')['pages']
pages={};references=defaultdict(set)
def add(key,p,scope,location,coord=None):
 if key in pages:return
 pages[key]=p,scope,location,coord
 for c in p['list']:
  code=c['code'];v=c['parameters']
  if code==117:
   n=v[0];target=f'CommonEvents/{n}'
   references[target].add(key)
   add(target,db("CommonEvents")[n],"公共事件",db("CommonEvents")[n]['name'])
  if code==301:
   n=v[0]
   for j,page in enumerate(db('Troops')[n]['pages'],1):
    add(f"Troop/{n}/{j}",page,"敌群",db("Troops")[n]['name'])
for i in sorted(core|{1}):
 for k,e in mapdata(i)['events'].items():
  for j,p in enumerate(e['pages'],1):
   add(f'{i:03}/{k}/{j}',p,'地图',infos[str(i)]['name'],[e['x'],e['y']])
for n in db('CommonEvents'):
 if n and n['trigger']:add("CommonEvents/"+str(n['id']),n,"全局候选",n["name"])
for key in vm:
 if key.startswith('CommonEvents/'):
  n=int(key.split('/')[1]);add(key,db("CommonEvents")[n],"解释器公共事件",db("CommonEvents")[n]['name'])
names={201:'场所移动',221:'冻结画面',222:'过渡遮罩',223:'画面色调',224:'闪光',225:'震动',231:'显示图片',232:'移动图片',233:'旋转图片',234:'图片色调',235:'消去图片',236:'天气',241:'BGM',242:'BGM淡出',245:'BGS',246:'BGS淡出',249:'ME',203:'镜头',204:'地图背景',117:'公共事件',301:'战斗',351:'菜单',352:'存档',353:'游戏结束',354:'标题'}
primary={201,221,222,223,224,225}
detail=[];index=[];errors=[];counts=Counter()
def short(x):return json.dumps(x,ensure_ascii=False,separators=(',',':'))
def match(key,p,k,b,v,coord):
 if key in vm:
  hit=vm[key][k] if k<len(vm[key]) else None
  if b in primary:
   expected=v
   if b==223 and hit and isinstance(hit[2][0],list):expected=[tone(v)[:4],v[1]]
   if not hit or hit[0]!=b or hit[2]!=expected:
    errors.append((key,k));return '解释器数据不符'
   return '解释器参数一致'
  return '解释器同下标' if hit and hit[0]==b else '解释器指令改写'
 if b==117:
  if v[0] in [1,2] and key in doors:return '门事件数据'
  return '公共事件需复核'
 if b==223 and key in doors and len(doors[key])==4:return "门转场调色时长已接入"
 if b in (201,223) and key in cuts and key not in routes:
  record=next((x for x in cuts[key] if x[1]==k and x[2]==b),None)
  if not record or record[3]!=(tone(v) if b==223 else v):errors.append((key,k))
  if key.rsplit('/',1)[0] in eyes:return '恢复点调色'
  if key.startswith("010/2/"):return '用餐配对转场'
  return '床位休息配对调色'
 if key in routes:
  route=routes[key]
  if b in [201,221,222,223]:
   markers=cuts.get(key,[])
   row=next((m for m in markers if m[1]==k and m[2]==b),None)
   expected=[*struct.unpack('<4d',bytes.fromhex(v[0]['raw']['hex'])),v[1]] if b==223 else v
   if not row or row[3]!=expected:
    errors.append((key,k));return '转场数据不符'
   if b in [221,222]:
    if key in portraits:return '立绘渐变替代'
    if key=='002/17/1' and k in (276,279):
     if b==222 and Path(load('forest_wipe')['mask']).stem!='cine_transitions_'+v[0]:errors.append((key,k))
     return '林间暗层原遮罩过渡'
    if key=='002/17/1':return '开场蒙版替代'
    if key in cinema:
     if b==222:
      mask=cinema[key].get(k)
      if not mask or mask[1]!=222 or Path(mask[2][0]).stem!='cine_transitions_'+v[0]:errors.append((key,k))
     return '图片分组冻结与原遮罩'
    return '无对应遮罩' 
   if b==201:
    if key in ['007/4/1','010/11/1','003/19/1','010/11/3']:return '镇内转场专项'
    if v[0] or v[1] not in core:return '跨范围或变量传送'
    if any(a[0]==k and a[1]==201 and a[2]==v for a in route[7].get(str(row[0]),[])):
     return '直接传送参数一致'
    if drops.get(key)==v[1:4]:return '路线落点一致，朝向另核'
    return '未匹配路线转移'
   if key=='030/4/1' or key=='003/34/1' and row[0]==34:return '中途配对调色'
   if row[0]==len(route[4]):return '末尾调色候选'
   if row[0]==0:return '入场调色候选'
   return '中途调色需复核'
  if b==225 and k in cinema.get(key,{}):return '剧情震动'
  if b in (224,225):return '未还原震动或闪光'
  if b in (231,235) and key=='030/4/1':return '电脑图片指令'
  if b==231 and '立体绘' in v[1] and key in portraits:return '立绘渐变替代'
  return '路线其他演出'
 if b==201 and coord:
  if v[0] or v[1] not in core:return '跨范围或变量传送'
  if key in doors and doors[key][1]==v[1:]:
   if not any(row[:3]==coord+[v[1]] for row in links.get(str(int(key[:3])),[])):return '门表有记录但出口未注册'
   return '门事件与落点匹配'
  if key in ['010/2/1','010/2/2']:return '餐饮分支需复核'
  if coord+v[1:4] in links.get(str(int(key[:3])),[]):return '出口坐标匹配'
  return '无直接出口匹配'
 return '路线表外'
for key,(p,scope,where,coord) in pages.items():
 ls=p['list'];cond=p.get('condition',{})
 flags=[str(cond.get(t+'_id')) for t in ('switch1','switch2') if cond.get(t+'_valid')]
 if cond.get('variable_valid'):flags.append('V%d≥%d'%(cond['variable_id'],cond['variable_value']))
 if cond.get('self_switch_valid'):flags.append('独立'+cond['self_switch_ch'])
 if scope=='全局候选':flags.append('S'+str(p['switch_id']))
 prefix=[scope,key,where,short(coord or []),p.get('trigger',''),','.join(flags)]
 summary=Counter()
 for k,c in enumerate(ls):
  b=c['code'];v=c['parameters']
  if b in (355,655) and re.search(r'Graphics\.(?:transition|freeze|fade)|transfer_player|player_new_map_id|start_(?:tone_change|flash|shake)|\$scene\s*=',str(v)):
   label='脚本转场候选'
  elif b in names:label=names[b]
  else:continue
  result=match(key,p,k,b,v,coord)
  if b in primary:counts[scope,result]+=1
  summary[b]+=1
  review='地图常规候选'
  if scope!='地图':review=scope
  elif key in routes or key in vm:review='已选剧情页'
  elif cond.get('variable_valid') and cond['variable_id']==25 and cond['variable_value']>24:review='V25高于24'
  elif int(key[:3])>=166:review='矿山扩展区'
  elif any(cond.get(t+'_valid') and cond[t+'_id'] in (186,260) for t in ('switch1','switch2')):review='特殊开关页'
  elif int(key[:3]) in (29,30):review='章间共用地图'
  if b==223:params=short(tone(v))
  else:params=short(v)
  detail.append(prefix+[k,b,label,params,result,review,' '.join(str(a['code']) for a in ls[max(0,k-2):k+3])])
 index.append(prefix+[len(ls),sum(summary[b] for b in primary),short(summary),','.join(sorted(references[key]))])
out=Path('verification/reports')
header=['范围','原事件页','场景','坐标','触发','本页条件（优先级另判）']
for fn,cols,rows in [('转场逐项核对',header+['原指令下标','指令','用途','参数（色调解码为RGB偏移、灰度与帧数）','对照结果','页范围','前后指令'],detail),('转场扫描范围',header+['指令总数','核心转场数','相关指令计数','调用来源'],index)]:
 with (out/(fn+'.csv')).open('w',encoding='utf-8-sig',newline='') as f:
  w=csv.writer(f);w.writerow(cols);w.writerows(rows)
with (out/'核心转场核对.csv').open('w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f)
 w.writerow(header+['原指令下标','指令','用途','参数（色调为RGB偏移、灰度、时长）','对照结果','页范围','前后指令'])
 w.writerows(row for row in detail if row[7] in primary)
print("pages",Counter(x[0] for x in index))
print("core",Counter(x[7] for x in detail if x[7] in primary and x[0]=='地图'))
print("map",dict((result,n) for (s,result),n in counts.items() if s=='地图'))
print("other",dict((s,n) for s,n in Counter(x[0] for x in detail if x[7] in primary and x[0]!='地图').items()))
print("rows",len(detail),"errors",errors[:10])
assert not errors

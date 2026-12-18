from src import *
def staging(route,pic,put):
 rows=collections.defaultdict(dict)
 for r in tab('剧情演出总索引'):
  if r['分组']=='第一章':rows[r['位置'][3:]][int(r['下标'])]=r
 scenes=[]
 for step,r in enumerate(route):
  l=r[5];i,e,p=l.split('/');events=mapdata(int(i))['events'];ls=events[e]['pages'][int(p)-1]['list']
  # Resolve variable-gated cast pages before reading graphics and route defaults.
  # Switch-dependent pages remain under the runtime interpreter's control.
  def actor_page(key):
   pages=events[key]['pages']
   if key==e:return pages[int(p)-1]
   cond=events[e]['pages'][int(p)-1]['condition']
   if cond['variable_valid'] and cond['variable_id']==25:
    for page in reversed(pages):
     c=page['condition']
     if c['variable_valid'] and c['variable_id']==25 and c['variable_value']<=cond['variable_value'] and not any(c[t+'_valid'] for t in ('switch1','switch2','self_switch')):
      return page
   return pages[0]
  people={}
  for k in {v['气泡'] for v in rows[l].values()}:
   if k in events:
    a=events[k];g=actor_page(k)['graphic']
    people[k]=[a['x'],a['y'],g['character_name'],g['direction'],g['pattern'],g['opacity']]
  origins={}
  targets={str(c['parameters'][0] or e) for c in ls if c['code'] in [202,209]}
  for key in targets:
   if key not in events:continue
   event=events[key]
   page=actor_page(key)
   g=page['graphic']
   origins[key]=[event['x'],event['y'],pic('characters',g['character_name']) if g['character_name'] else '',g['direction'],g['pattern'],g['opacity'],page['move_speed'],page['through'],page['direction_fix']]
  art={};frames={};idx=0
  for k,c in enumerate(ls):
   code,v=c['code'],c['parameters']
   if code==231 and '立体绘' in v[1]:
    art[idx]=pic('pictures',v[1])
   if code==202 and v[1]==0:
    key=str(v[0] or e)
    if key in people:
     people[key][:2]=v[2:4]
     if v[4]:people[key][3]=v[4]
   if code==209:
    key=str(v[0]) if v[0] else e
    if key in people:
     a=people[key]
     for op in v[1]['list']:
      j=op['code'];q=op['parameters']
      if j in [1,2,3,4]:
       dx,dy=[(0,1),(-1,0),(1,0),(0,-1)][j-1]
       a[0]+=dx;a[1]+=dy;a[3]=j*2
      if 16<=j<=19:a[3]=(j-15)*2
      if j==41:a[2:5]=[q[0],q[2],q[3]]
      if j==42:a[5]=q[0]
   if k in rows[l]:
    speaker=rows[l][k]['气泡']
    cast={}
    for key,a in people.items():
     if a[2] and (a[5] or key==speaker):
      file=pic('characters',a[2])
      if file:cast[key]=[a[0],a[1],file,(a[3]//2-1)*4+a[4]]
    frames[idx]=[speaker,cast]
    idx+=1
   elif code in [102,301]:idx+=1
  scenes.append([art,frames,origins])
 fog={}
 for i in sorted(core):
  for k,event in mapdata(i)['events'].items():
   for page in event['pages']:
    if page['trigger']!=4:continue
    for c in page['list']:
     if c['code']!=204:continue
     v=c['parameters']
     assert v[0]==1 and v[4]==0
     fog[i]=[pic('fogs',v[1]),*v[2:]]
 put("map_fog.json",json.dumps(fog).encode())
 put('stage.json',json.dumps(scenes,ensure_ascii=False).encode())
 pic('pictures','妖梦独白背景')

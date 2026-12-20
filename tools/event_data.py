from src import *
def world_events(raw,route,fight,pic,put):
 encounters={}; switches={};troops=db('Troops')
 for i in (2,11,12,13,14,15,25,26,27,167,168):
  for e,a in raw[i]['events'].items():
   p=a['pages'][0];cond=p['condition']
   for c in p['list']:
    if c['code']!=301 or (not c['parameters'][1] and (i,e) not in [(11,'28'),(15,'9'),(26,'31'),(168,'7')]):continue
    t=c['parameters'][0];g=p['graphic']
    if not g['character_name']:continue
    row=dict(can_escape=c['parameters'][1],trigger=p['trigger'],motion=p['move_type'],frequency=p['move_frequency'],key=f'Map{i:03}/{e}/1',x=a['x'],y=a['y'],img=pic('characters',g['character_name']),fight=fight(t),minimum=cond['variable_value'] if cond['variable_valid'] and cond['variable_id']==25 else 0)
    if any(x['code']==101 for x in p['list']):
     row['script']=row['key'][3:]
     assert any(r[5]==row['script'] for r in route)
    row['erase']=any(x['code']==116 for x in p['list'])
    row['local']=[]
    branch=601
    for x in p['list']:
     if x['code'] in (601,602,603,604):branch=x['code']
     if x['code']!=123 or x['parameters'][1]!=0:continue
     if branch==602:
      wait=a['pages'][1]['list']
      assert wait[0]['code']==106 and wait[1]['code']==123 and wait[1]['parameters']==[x['parameters'][0],1]
      row['escape_wait']=[x['parameters'][0],wait[0]['parameters'][0]/20]
     else:row['local'].append(x['parameters'][0])
    row['score']=sum(x['parameters'][4] for x in p['list'] if x['code']==122 and x['parameters'][:4]==[41,41,1,0])
    if row['img']:encounters.setdefault(i,[]).append(row)
 for i,e in [(13,'2'),(14,'3'),(15,'12')]:
  a=raw[i]['events'][e];g=a['pages'][0]['graphic']
  switches[i]=[a['x'],a['y'],pic('characters',g['character_name']),g['pattern']]
 for name in ['035-Switch04','028-Door05']:put(name+'.ogg',read('Audio/SE/'+name+'.ogg'))
 put('18.mp3',read('Audio/BGM/Varestine Castle.mp3'))
 put('17.mp3',read('Audio/BGM/戦い旋律～プラチナ～.mp3'))
 for number,t in [(22,15),(23,210)]:
  cue=next(c['parameters'][0] for c in troops[t]['pages'][0]['list'] if c['code']==241)
  put(f'{number}.mp3',read('Audio/BGM/'+cue['name']+'.mp3'))
 put('24.mp3',read('Audio/BGS/'+raw[25]['bgs']['name']+'.mp3'))
 intro={}
 for t in (1,2,17,20,27,28):
  for j,p in enumerate(troops[t]['pages']):
   if t>2 and t!=28 and (t,j) not in [(17,1),(20,1),(27,3)]:continue
   track=[];head=''
   for c in p['list']:
    b,v=c['code'],c['parameters']
    if b==355:
     match=re.search(r'chat\([^,]+,\s*"([^"]+)"',v[0])
     head=pic('heads',match[1]) if match and match[1]!='nil' else ''
    if b==101:
     name,sep,txt=v[0].partition('：')
     track.append(['line',name if sep else '',txt if sep else name,head])
     head=''
    if b==401:track[-1][2]+=v[0]
    if b==102:track.append(['pick',[x.lstrip('←') for x in v[0]]])
    if b in [402,404,111,411,412,121,313]:track.append([str(b),v])
   if track:intro[f'{t}-{j}']=track
 eyes={}
 for i,m in raw.items():
  for e,a in m['events'].items():
   if a['pages'][0]['graphic']['character_name']!='恢复装置':continue
   pages=[]
   for p in a['pages']:
    g=p['graphic'];ls=p['list']
    switches_on=[x['parameters'][0] for x in ls if x['code']==123]
    if switches_on:
     assert ls[3]['code']==102 and ls[3]['parameters']==[['是','否'],2] and ls[9]['code']==314 and ls[9]['parameters']==[0]
    pages.append([(g['direction']//2-1)*4+g['pattern'],switches_on[0] if switches_on else ''])
   eyes[i]=[a['x'],a['y'],f'{i:03}/{e}',pages]
 put('world_events.json',json.dumps(dict(eyes=eyes,honey=db("Items")[114]["name"],mobs=encounters,switches=switches,dialogue=intro),ensure_ascii=False).encode())
 print('encounters',sum(map(len,encounters.values())))
 return [[None]*4+[[mob['fight']]] for group in encounters.values() for mob in group]

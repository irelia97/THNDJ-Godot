import ast,re,json
from pathlib import Path
path=Path('verification/manual-win/20261214-211851.log')
frames=[];actions=[];rolls=[]
for l in path.read_text('utf8').splitlines():
 t,k,s=l.split(' ',2);t=int(t)
 v=ast.literal_eval(s.replace('=>',':').replace('true','True').replace('false','False').replace('nil','None'))
 if k=='ACTION':actions.append((t,v))
 if k=='RAND':rolls.append((t,v))
 if k=='FRAME':frames.append((t,*v))
if __name__=='__main__':
 import sys,csv
 sys.path.insert(0,str(Path.cwd().parent))
 from ndj_reader import Reader
 roots=Reader(path.with_name('battlesave.rxdata')).roots()
 party=[]
 for entry in roots[0][:3]:
  a=entry[2]
  party.append([a['@'+k] for k in 'actor_id exp level hp sp'.split()]+[[a['@'+k+'_plus'] for k in 'maxhp maxsp str dex agi int'.split()]])
 kill=next(f for f in frames if f[2][-1][1]==0)
 assert kill[:2]==(477756,9) and frames[-1][1]==10 and frames[-1][2][-1][1]==0
 assert path.read_text('utf8').strip().endswith('END "Scene_Map"')
 assert len(actions)==47 and actions[-1][1][1:6]==[3,0,1,0,2]
 assert all(v[0]==[100] for t,v in rolls[:4])
 clocks=[f for f in frames if f[0]<actions[0][0]]
 casts=[]
 for (t,_,units),(_,_,prev) in zip(frames[1:],frames):
  for j,u in enumerate(units):
   if u[5] and not prev[j][5]:
    at,act=next((n,a) for n,a in reversed(actions) if n<=t and a[1]==u[0])
    assert t==at+1 and act[3]==1
    casts.append([at,j,act[5],prev[j][6],u[5]])
 with path.with_name('actions.csv').open('w',encoding='utf-8-sig',newline='') as out:
  w=csv.writer(out)
  w.writerow('帧 回合 我方 角色ID 位置 类型 基础指令 技能ID 物品ID 目标位置 强制 开始咏唱 黑衣人行动前HP'.split())
  for t,a in actions:
   _,r,p=next(f for f in reversed(frames) if f[0]<=t)
   w.writerow([t,r,*a,any(c[0]==t for c in casts),p[-1][1]])
 post=Reader(path.with_name('Save6.rxdata')).roots()
 assert [roots[4]['@data'][41],post[4]['@data'][41]]==[13,15]
 assert post[4]['@data'][25]==22 and post[10]['@map_id']==29
 def chapter(a):
  party=a[8]
  return dict(gallery=party['@cg_gallery_info'],mods=party['@cg_gallery_modifier'],
              titles={str(n):True for n in party['@has_gotten_ids']},assists=party['@assists'],consumables=[party['@items'].get(k,0) for k in (1,2,4,103)],gold=party['@gold'],items=[party['@items'].get(k,0) for k in (101,7,30,31)]+[party['@armors'].get(80,0)],
              flags={str(k):int(bool(a[3]['@data'][k])) for k in (3,14,18,20,24,28,51,678,711)},
              variables={str(k):a[4]['@data'][k] for k in (25,41,51)})
 outcome=dict(drop=[[100,n] for v,(x,n) in rolls if kill[0]<v<frames[-1][0] and x==[100]],start=chapter(roots),end=chapter(post),position=[post[10]['@map_id'],post[11]['@x'],post[11]['@y'],post[11]['@direction']],kill=kill,settled=frames[-1],before=roots[4]['@data'][41],score=post[4]['@data'][41],
              xp=[a['@exp'] for a in post[7]['@data'][3:6]],reward=post[8]['@items'][372]-roots[8]['@items'][372],timer=post[4]['@data'][30])
 stream=[]
 for (t,a),(end,_) in zip(actions,actions[1:]+[(477846,None)]):
  _,r,pre=next(f for f in reversed(frames) if f[0]<=t)
  _,nr,after=next(f for f in reversed(frames) if f[0]<end)
  tape=[[int(x[0]),n] for v,(x,n) in rolls if v==t and x]
  hits=[p[-1][1] for (j,_,p),(_,_,old) in zip(frames[1:],frames) if t<j<end and p[-1][1]!=old[-1][1]]
  damage=[[i,p[i][1]] for (j,_,p),(_,_,old) in zip(frames[1:],frames) if t<j<end for i in range(3) if p[i][1]<old[i][1]]
  times=[j-t for (j,_,p),(_,_,old) in zip(frames[1:],frames) if t<j<end for i in (range(3) if not a[0] else [3]) if p[i][1]<old[i][1]]
  burn=[j-t for (j,_,p),(_,_,old) in zip(frames[1:],frames) if not a[0] and t<j<end and p[-1][1]<old[-1][1]]
  stream.append(dict(burn=burn,times=times,damage=damage,finish=[[100,n] for v,(x,n) in rolls if t<v<end and x==[100]],hits=hits,frame=t,action=a,pre=pre,after=after,turn=r,next_turn=nr,cast=any(c[0]==t for c in casts),tape=tape))
 path.with_name('stream.json').write_text(json.dumps(stream),encoding='utf8')
 path.with_name('checks.json').write_text(json.dumps(dict(outcome=outcome,party=party,random=[v[1] for _,v in rolls[:4]],clocks=clocks,casts=casts)),encoding='utf8')
 print(len(clocks),len(casts),party)

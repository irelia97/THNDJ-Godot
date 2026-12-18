"""Extract test inputs and independent state assertions from the two RGSS tutorials."""
from pathlib import Path
import ast,json
here=Path(__file__).resolve().parent
import sys
name=sys.argv[1] if len(sys.argv)>1 else 'tutorial'
rows=[]
for line in (here/(name+'.log')).read_text('utf8').splitlines():
 t,k,x=line.split(' ',2)
 rows.append((int(t),k,ast.literal_eval(x.replace('=>',':').replace('true','True').replace('false','False').replace('nil','None'))))
out=[]
for begin,k,meta in rows:
 if k!='BEGIN':continue
 end=next(j for j,c,x in rows if j>begin and c=='END')
 frames=[(j,x) for j,c,x in rows if begin<=j<end and c=='FRAME']
 actions=[(j,x) for j,c,x in rows if begin<=j<end and c=='ACTION']
 stream=[]
 for (t,a),(stop,_) in zip(actions,actions[1:]+[(end,None)]):
  turn,pre=next(x for j,x in reversed(frames) if j<=t)
  tape=[[int(v[0][0]),v[1]] for j,c,v in rows if j==t and c=='RAND' and v[0]]
  hp=[[i,u[1]] for (j,(_,units)),(_,(_,prev)) in zip(frames[1:],frames) if t<j<stop for i,u in enumerate(units) if u[1]<prev[i][1]]
  finish=[[100,v[1]] for j,c,v in rows if t<j<stop and c=='RAND' and v[0]==[100]]
  stream.append(dict(frame=t,turn=turn,pre=pre,action=a,hp=hp,tape=tape,finish=finish))
 print(meta[0],[(s['action'][1:6],len(s['tape']),len(s['hp']),s['finish']) for s in stream])
 initial_rolls=[[v[0][0],v[1]] for j,c,v in rows if (out[-1]['end'] if out else 0)<j<begin and c=='RAND'][:3]
 assert len(initial_rolls)==3 and all(x[0]==100 for x in initial_rolls)
 out.append(dict(id=meta[0],end=end,rolls=initial_rolls,initial=[u[3] for u in frames[0][1][1]],stream=stream,final=frames[-1][1]))
assert [r['id'] for r in out]==[1,2]
(here/(name+'.json')).write_text(json.dumps(out),encoding='utf8')

"""Extract pre-input RGSS observations. Never generate these expectations from Godot."""
import ast,json,re,hashlib
from pathlib import Path
here=Path(__file__).resolve().parent
folder=here.parents[1]/"P0-client"
def read(label):
 raw=(folder/f"probe-{label}.log").read_bytes()
 return raw.decode("utf8").splitlines(),hashlib.sha256(raw).hexdigest()
def frame(lines,cmd):
 return int(next(line for line in lines if ' CMD '+cmd+' ' in line).split()[0])
def capture(lines,troop):
 rows=[ast.literal_eval(line.split(' BATTLE ')[1]) for line in lines if ' BATTLE ['+str(troop)+',' in line]
 assert rows[0][1]==0
 frames=[rows[0][2]]
 for _,turn,units in rows[1:]:
  if any(u[:2]!=v[:2] for u,v in zip(units,frames[0])):break
  if units!=frames[-1]:frames.append(units)
 return frames
if __name__=="__main__":
 data={}
 for name in ['full','fresh','skip']:
  lines,digest=read(name)
  observation={'log_sha256':digest,'clocks':{}}
  for troop in [1,2]:
   if any(' BATTLE ['+str(troop)+', 0' in line for line in lines):
    frames=capture(lines,troop)
    observation['clocks'][str(troop)]=frames
    print(name,troop,len(frames),frames[0],frames[-1])
  observation['monologue']={str(i):frame(lines,'9 1 '+str(i)) for i in [9,19,28] if any(' CMD 9 1 '+str(i)+' ' in line for line in lines)}
  observation['card']=[frame(lines,'2 12 '+str(i)) for i in [1,5,9,17]]
  observation['songs']=[line.split(' BGM ')[1] for line in lines if ' BGM ' in line and line.split(' BGM ')[1].strip()!='100 100']
  observation['book']=any(line.endswith(' BOOK') for line in lines)
  if name=='skip':
   assert any(line.endswith(" TOPMOST true") for line in lines)
   assert lines[-1].endswith(" BOOK COMPLETE")
   tasks=[int(line.split()[0]) for line in lines if '["Scene_Task", 2]' in line]
   assert len(tasks)==2 and tasks[0]<tasks[1]<frame(lines,'2 22 217')
   states=[ast.literal_eval(line.split(" STATE ")[1]) for line in lines if " STATE " in line]
   states=[v for v in states if v[3][2]==3 and v[4]==1]
   assert [row[2][-2:] for row in states]==[[0,0],[1,0],[1,1],[1,0]]
   observation['book_states']=states
   observation['task_frames']=tasks
  data[name]=observation
 (here/'rgss.json').write_text(json.dumps(data,ensure_ascii=False),'utf8')

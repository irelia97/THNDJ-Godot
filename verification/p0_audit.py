"""Validate the opening contract against MOD event locations and the two independent client runs."""
from pathlib import Path
import ast,sys,csv,json,collections
from PIL import Image
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent/"tools"))
from src import mapdata,db,read,paths,root,core
assets=root/'assets'
def load(k):return json.loads((assets/(k+'.json')).read_bytes())
assert not load('source')['unresolved']
assert (assets/'1.mp3').read_bytes()==read('audio/bgm/PI10紫陌桑田.mp3')
assert (assets/'victory.ogg').read_bytes()==read('audio/me/004-Victory04.ogg')
for label in ['fresh','skip']:
 lines=(here/f'client-{label}-route.log').read_text('utf8').splitlines()
 final=ast.literal_eval(next(x.split(' FINAL ')[1] for x in lines if ' FINAL ' in x).replace('true','True').replace('false','False'))
 assert final==[2000,[[3,2,50,820,350],[4,2,50,635,655]],[3,0,2,1,0],label=='fresh',True,False],final
 states=[ast.literal_eval(x.split(' STATE ')[1]) for x in lines if ' STATE ' in x]
 assert [x for x in states if x[3][2]==3 and x[4]==1]==json.loads((here/'book_routes.json').read_bytes())[label]['states']
 assert [x.split(' BGM ')[1] for x in lines if ' BGM ' in x][-1]=='PI10紫陌桑田 100 100'
 with Image.open(here/f'client-{label}-book.png') as im:
  assert im.size==(640,480) and all(hi>lo for lo,hi in im.convert('RGB').getextrema())
routes=load('game')['route'][:3]
assert [r[5] for r in routes]==['002/17/1','003/15/1','002/22/1']
rows=[]
for r in routes:
 key=r[5]
 m,e,p=key.split('/')
 ls=mapdata(int(m))['events'][e]['pages'][int(p)-1]['list']
 ops={op[0]:op for group in r[7].values() for op in group}
 for j,c in enumerate(ls):
  k,v=c['code'],c['parameters']
  where=(key,j,k)
  if k in (121,122,123,125,126,129,133,134,314,316,322):
   assert j in ops and ops[j][1:3]==[k,v],where
   label='事件数值'
  elif k==355:
   s=v[0].strip()
   if s.startswith('chat'):label='对白'
   elif s.startswith('$game_system.shop_change'):label='商店初始化'
   else:
    assert j in ops and ops[j][1]==355,where
    label='任务或自动存档'
  elif k==102:
   assert any(x[0]=='pick' and x[2]==j and len(x[1])==len(v[0]) for x in r[4]),where
   label='选择'
  elif k==301:
   assert any(x[0]=='fight' and x[3]==v[0] for x in r[4]),where
   label='战斗'
  elif k in (0,101,401,402,404,108):label='文本与分支'
  elif k in (201,241,242,245,246):label='转场与音乐'
  elif k in (104,106,203,207,209,210,221,222,223,231,235,249,250,509):label='演出指令，未逐条验收表现'
  else:raise AssertionError(where)
  rows.append([*where,label])
with (here/'p0-commands.csv').open('w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f)
 w.writerow(['事件页','原始下标','指令号','检查范围'])
 w.writerows(rows)
print('P0 source and client checks OK',len(rows),collections.Counter(r[-1] for r in rows))

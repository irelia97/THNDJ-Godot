import json,csv,io,re,collections,struct,hashlib,sys,os,zlib,functools
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]
os.chdir(root)
research=root.parent/'MOD_8.13fix研究'
sys.path.insert(0,str(research))
import modbase as mod
game=mod.game=Path(os.environ['TH_MOD']).resolve(strict=True)
manifest=research/'MOD文件清单.csv'
paths={}
bad=[]
with manifest.open(encoding='utf-8-sig',newline='') as f:
 for r in csv.DictReader(f):
  n=r['路径']; p=game/n
  if not p.is_file() or mod.digest(p.read_bytes())!=r['SHA256']:bad.append(n)
  if n.lower() in paths:raise ValueError(n)
  paths[n.lower()]=p
Path('verification/reports/缺失或变化.json').write_text(json.dumps(bad,ensure_ascii=False,indent=1),'utf8')
if bad or len(paths)!=8018:raise ValueError((len(paths),bad[:10]))
scripts=mod.marshal('Scripts')
for i,(_,name,data) in enumerate(scripts):
 paths[f'脚本文本/{i:03}-{name.decode()}.txt'.lower()]=zlib.decompress(data)
def read(n):
 p=paths[n.lower()]
 return p if isinstance(p,bytes) else p.read_bytes()
@functools.cache
def db(n):return mod.normalize(mod.marshal(n))
def mapdata(i):return db(f'Map{i:03}')
infos=db('MapInfos')
core={9}
while True:
 more={int(k) for k,v in infos.items() if v['parent_id'] in core}-core
 if not more:break
 core.update(more)
core.update([29,30])
def tab(n):
 for i in sorted(core):
  if n=='地图范围':
   yield {'ID':i,'名称':infos[str(i)]['name'],'分组':'第一章'}
   continue
  if n!='剧情演出总索引':raise KeyError(n)
  for e,event in mapdata(i)['events'].items():
   for j,page in enumerate(event['pages'],1):
    if i==30 and (int(e)!=4 or j!=1):continue
    if i==29 and (int(e) not in (1,8) or j!=1):continue
    bubble=png=''
    for k,c in enumerate(page['list']):
     b,v=c['code'],c['parameters']
     if b in (355,655):
      m=re.search(r'chat\(\s*(-?\d+)(?:\s*,\s*"([^"]*)")?',v[0])
      if m:
       bubble=m[1];png=m[2]+'.png' if m[2] and m[2]!='nil' else ''
     if b!=101:continue
     body=v[0]
     for y in page['list'][k+1:]:
      if y['code']!=401:break
      body+=y['parameters'][0]
     yield {'分组':'第一章','位置':f'Map{i:03}/{e}/{j}','下标':k,'正文':body,'气泡':bubble,'PNG':png}
     bubble=png=''
def verify():
 checks=[infos['926']['name'],mapdata(926)['_type'],db('Items')[46]['name'],db('CommonEvents')[435]['name'],len(db('Troops')[27]['pages']),db('States')[451]['name'],mapdata(3)['bgm']['name']]
 if checks!=['准备室','RPG::Map','英雄之书','☆☆☆英雄之书',6,'幽幽子反击','PI10紫陌桑田']:raise ValueError(checks)
 return dict(version='1.05 MOD 8.13fix',source=str(game),manifest_sha256=mod.digest(manifest.read_bytes()),files=8018,checks=checks,maps=sorted(core))
if __name__=='__main__':print(verify())

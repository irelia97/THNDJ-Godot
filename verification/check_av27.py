from pathlib import Path
import json,subprocess,numpy as np
from PIL import Image
base=Path(__file__).resolve().parent
out=base/'av27'
src=base.parents[1]/'P0-fresh-test'
lines=(src/'edge-avfade.log').read_text('utf8').splitlines()
rows=[json.loads(l)[1] for l in lines[max(k for k,l in enumerate(lines) if '"start"' in l):]]
assert rows[-1]=='done'
orig=[r for r in rows if r[0] in ('cells','audio')]
port=list(map(json.loads,(out/'port.log').read_text('utf8').splitlines()))
def compare(tag):
 a=[x for x in orig if x[0]==tag]
 b=[x for x in port if x[0]==tag]
 print(tag,len(a),len(b))
 assert len(a)==len(b)==(641 if tag=='cells' else 78)
 for u,v in zip(a,b):
  assert u[:3]==v[:3],(u,v)
  if tag=='cells':
   assert len(u[3])==len(v[3]) and np.allclose(u[3],v[3],atol=.0001),(u,v)
  else:
   assert v[6] and np.allclose(u[4:],v[4:6],atol=.001) and u[3].split('/')[-1]==Path(v[3]).stem[3:],(u,v)
 return a
frames=compare('cells')
sounds=compare('audio')
stats=[]
for _,i,j,c in frames:
 def rgb(path):
  with Image.open(path) as im:return np.asarray(im.convert('RGB'),dtype=np.int16)
 a=rgb(src/f'save/av-{i}-{j}.png')
 b=rgb(out/f'port-{i}-{j}.png')
 err=np.abs(a-b)
 stats.append((i,j,float(err.mean()),int(err.max()),int(np.count_nonzero(err))))
print('exact',sum(x[3]==0 for x in stats),'MAE',np.mean([x[2] for x in stats]),'worst',sorted(stats,key=lambda x:-x[2])[:4])
(out/'pixels.json').write_text(json.dumps(stats))
pcm=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(out/'port.avi'),'-vn','-ac','1','-ar','48000','-f','f32le','-']),'<f4')
print('seconds',len(pcm)/48000,'peak',abs(pcm).max(),'nonzero',np.count_nonzero(pcm))
assert len(pcm)>=1282*1200 and abs(pcm).max()>.01

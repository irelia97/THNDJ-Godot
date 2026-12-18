import json,subprocess,numpy as np
from scipy.signal import correlate
from pathlib import Path
base=Path(__file__).resolve().parent
out=base/'av27'
def decode(f,rate):
 return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(f),'-vn','-ac','1','-ar',str(rate),'-f','f32le','-']),'<f4')
pcm=decode(out/'port.avi',48000)
cache={}
t=0
rows=[]
for row in map(json.loads,(out/'port.log').read_text('utf8').splitlines()):
 if row[0]=='cells':
  t+=2400
  continue
 _,i,j,key,v,p,_=row
 pair=(key,round(p))
 if pair not in cache:cache[pair]=decode(base.parent/'assets'/key,round(4800000/p))[:7200]
 x=cache[pair]
 start=max(0,t-2400)
 y=pcm[start:t+4800+len(x)]
 z=correlate(y,x,'valid')
 k=np.argmax(z)
 rows.append([i,j,key,int(start+k-t),float(z[k]/(np.linalg.norm(x)*np.linalg.norm(y[k:k+len(x)])+1e-12))])
print('offset',np.percentile([r[3] for r in rows],[0,10,50,90,100]),'score',np.percentile([r[4] for r in rows],[0,10,50,90,100]))
print(sorted(rows,key=lambda r:r[4])[:3])
(out/'audio.json').write_text(json.dumps(rows,ensure_ascii=False),encoding='utf8')

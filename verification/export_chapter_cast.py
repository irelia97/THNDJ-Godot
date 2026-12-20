"""Run from TH813HD with Python, numpy and ffmpeg. Pass the Godot console executable as argument."""
from pathlib import Path
import os,sys,subprocess as sp
root=Path(__file__).resolve().parents[1]
out=root.parent/'outputs'/'三人战斗重制-造型与特效'
out.mkdir(parents=True,exist_ok=True)
if __name__!='__main__':
    raise ImportError('Run this as a script')
if sys.argv[1]!='--reuse':
 for i in range(6):
  for stage,flags in [('cast',['--position','9000,9000','--audio-driver','Dummy','--rendering-method','gl_compatibility']),('audio',['--headless'])]:
   args=[sys.argv[1],*flags,'--script','verification/render_chapter_cast.gd','--quit-after','6000','--']
   if stage=='audio':args.append('--cues')
   with (out.parent/f'{stage}{i}.log').open('wb') as log:
    sp.run(args,cwd=root,env=dict(os.environ,TH_BATCH=str(i),TH_PREVIEW_DIR=str(out)),stdout=log,stderr=sp.STDOUT,check=True)
os.chdir(out)
import json,re,numpy as np,functools,wave
assets=Path('../../TH813HD/assets')
@functools.lru_cache(None)
def sound(file,pitch):
 data=sp.check_output(['ffmpeg','-loglevel','error','-i',str(assets/file),'-ar','48000','-ac','2','-f','f32le','-'])
 a=np.frombuffer(data,dtype='<f4').reshape(-1,2)
 t=np.arange(0,len(a)-1,pitch/100)
 return np.column_stack([np.interp(t,np.arange(len(a)),s) for s in a.T]).astype('float32')
base=0
chapters=[]
parts=[]
events=[]
for i in range(6):
 log=Path('../audio%d.log'%i).read_text(encoding='utf-8-sig')
 assert 'ERROR' not in log
 end=int(re.search(r'FINISHED (\d+)',log)[1])
 keys=re.findall(r'(?m)^CLIP (\d+) (\d+) (\d+) (.+)$',log)
 for t,id,who,title in keys:
  chapters.append((base+int(t),title))
 for line in log.splitlines():
  if line.startswith('CUE '):
   t,file,v,p=json.loads(line[4:])
   events.append((t+base,file,v,p))
 parts.append(end)
 base+=end
print(base,parts,len(chapters),len(events))
assert len(chapters)==60
def stamp(t):
 return f'{t//2400:02}:{t//40%60:02}.{t%40*25:03}'
Path('第一章人形技能目录-招式修订版.txt').write_text('\n'.join(f'{stamp(t)}  {title}' for t,title in chapters),encoding='utf-8-sig')
meta=';FFMETADATA1\ntitle=东方年代记 · 第一章人形角色技能演示\n'
for (t,title),(z,_) in zip(chapters,chapters[1:]+[(base,'')]):
 meta+=f'[CHAPTER]\nTIMEBASE=1/40\nSTART={t}\nEND={z}\ntitle={title}\n'
Path('cast.ffmeta').write_text(meta,encoding='utf8')
mix=np.zeros((base*1200,2),dtype=np.float32)
for t,file,v,p in events:
 s=sound(file,round(p,3))
 z=next(at for at,_ in chapters+[(base,'')] if at>t)
 a=t*1200
 n=min(len(s),z*1200-a)
 wavelet=s[:n]*(v/100)
 k=min(n,3600)
 wavelet[-k:]*=np.linspace(1.,0.,k)[:,None]
 mix[a:a+n]+=wavelet
print('peak',np.abs(mix).max())
with wave.open('cast.wav','wb') as f:
 f.setparams((2,2,48000,0,'NONE','NONE'))
 f.writeframes((np.tanh(mix*.83)*29200).astype('<i2').tobytes())
cmd='ffmpeg -loglevel error -y -f mjpeg -framerate 40 -i pipe:0 -i cast.wav -i cast.ffmeta -map 0:v -map 1:a -map_metadata 2 -map_chapters 2 -c:v libx264 -threads 10 -preset veryfast -crf 15 -pix_fmt yuv420p -c:a aac -b:a 224k -movflags +faststart 第一章人形角色技能演示-招式修订版.mp4'.split()
with sp.Popen(cmd,stdin=sp.PIPE) as proc:
 for i,n in enumerate(parts):
  for j in range(n):
   path=Path(f'cast_{i}/{j:05}.jpg')
   proc.stdin.write(path.read_bytes())
  print(i,n,flush=True)
  def lines(prefix):
   txt=Path(f'../{prefix}{i}.log').read_text(encoding='utf-8-sig')
   assert 'ERROR' not in txt and 'FINISHED' in txt
   return [x for x in txt.splitlines() if x.startswith(('CLIP','FINISHED'))]
  assert lines('cast')==lines('audio')
 proc.stdin.close()
 assert proc.wait()==0

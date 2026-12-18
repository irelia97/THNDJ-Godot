from pathlib import Path
import json,subprocess as sp,time,shutil
base=Path('verification/reports/cuts38')
out=Path('../outputs/技能动作审阅-0.6.38/media')
out.mkdir(parents=True,exist_ok=True)
for i in range(1200):
 for path in sorted(base.glob('*/data.json')):
  if not path.stat().st_size:continue
  d=json.loads(path.read_text('utf8'))
  mp=out/(d['id']+'.mp4')
  if mp.exists():continue
  pos=min(d['frames']-10,int(d['hits'][0])+2 if d['hits'] else d['frames']//2)
  shutil.copyfile(path.parent/f'{pos:04}.jpg',mp.with_suffix('.jpg'))
  sp.run(['ffmpeg','-y','-loglevel','error','-framerate','40','-i',str(path.parent/'%04d.jpg'),'-frames:v',str(d['frames']),'-c:v','libx264','-pix_fmt','yuv420p','-threads','4','-g','16','-preset','veryfast','-crf','16','-movflags','+faststart',str(mp)],check=True)
  print(mp,flush=True)
 if len(list(out.glob("*.mp4")))>=103:break
 time.sleep(1)
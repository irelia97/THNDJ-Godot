import concurrent.futures,json,subprocess,numpy as np,csv
from pathlib import Path
d=json.loads(Path("config/battle_fx.json").read_bytes())
files=sorted({row[1] for f in d.values() for row in f["sounds"]})
def check(name):
    proc=subprocess.run(["ffmpeg","-v","error","-i",str(Path('assets')/name),"-ar","24000","-ac","1","-f","f32le","pipe:1"],capture_output=True,check=True)
    a=np.abs(np.frombuffer(proc.stdout,dtype="<f4"))
    assert a.size and np.isfinite(a).all(),name
    audible=np.flatnonzero(a>.001)
    return name,round(len(a)/24),round(float(a.max()),6),round(audible[0]/24) if audible.size else None
with concurrent.futures.ThreadPoolExecutor(4) as pool:rows=list(pool.map(check,files))
with open('verification/reports/战斗音效064.csv','w',encoding='utf-8-sig',newline='') as f:
    writer=csv.writer(f)
    writer.writerow(['音效','总时长毫秒','绝对峰值','首次超过-60dB毫秒'])
    writer.writerows(rows)
print('Decoded',len(rows),'silent',[r[0] for r in rows if not r[3] and r[3]!=0])
print('Delayed',[r for r in rows if (r[3] or 0)>200][:6])

assert all(r[3] is not None for r in rows)

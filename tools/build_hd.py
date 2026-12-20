"""Offline chapter art pack. Originals are read only. Run from TH813HD."""
from pathlib import Path
import json, cv2 as cv, numpy as np, subprocess, hashlib, os
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
os.chdir(Path(__file__).resolve().parents[1])
cv.setNumThreads(1)
out=Path('hd_ch1')
out.mkdir(exist_ok=True)
(out/'.gdignore').touch()
def read(p):
    return cv.imdecode(np.fromfile(p,dtype=np.uint8),cv.IMREAD_UNCHANGED)
def pixels(im):
    # Scale2x at diagonal boundaries, blend a little cubic shading back in.
    core=im.view(np.dtype('V'+str(im.shape[2]))).reshape(im.shape[:2])
    pad=np.pad(core,1,mode='edge')
    u,l,d,r=pad[:-2,1:-1],pad[1:-1,:-2],pad[2:,1:-1],pad[1:-1,2:]
    allow=(u!=d)&(l!=r)
    dest=np.empty((im.shape[0]*2,im.shape[1]*2),dtype=core.dtype)
    for y,a in enumerate([u,d]):
        for x,b in enumerate([l,r]):
            dest[y::2,x::2]=np.where(allow&(a==b),a,core)
    z=dest.view('uint8').reshape(*dest.shape,im.shape[2])
    return cv.addWeighted(z,.76,cv.resize(im,None,fx=2,fy=2,interpolation=cv.INTER_CUBIC),.24,0)
def upscale(im,n):
    alpha=im.shape[2]==4
    if alpha:
        im=im.copy()
        im[:,:,:3]=cv.multiply(im[:,:,:3],cv.merge([im[:,:,3]]*3),scale=1/255.)
    z=cv.resize(im,None,fx=n,fy=n,interpolation=cv.INTER_CUBIC)
    blur=cv.GaussianBlur(z,(5,5),.9)
    z=cv.addWeighted(z,1.34,blur,-.34,0)
    if alpha:
        a=z[:,:,3]
        for k in range(3):z[:,:,k]=cv.divide(z[:,:,k],a,scale=255.)
        edge=cv.dilate(z[:,:,:3],np.ones((3,3),np.uint8))
        z[a==0,:3]=edge[a==0]
    return z
def make(p):
    name=p.name
    target=out/(p.stem+'.png')
    im=read(p)
    if im.ndim==2:im=cv.cvtColor(im,cv.COLOR_GRAY2BGR)
    h,w=im.shape[:2]
    pixel=(p.stem.isdigit() or name.startswith(('c','tmap','i','a0'))) and not name.startswith('cine_')
    n=4 if name.startswith(('h','i','cine_')) else 2
    if pixel:
        z=pixels(im)
        if n==4:z=pixels(z)
    else:z=upscale(im,n)
    assert z.shape==(h*n,w*n,im.shape[2])
    # Pixel maps and foreground masks stay lossless in the runtime build.
    level=9 if p.stem.isdigit() or p.stem.startswith('front_') else 2
    ok,data=cv.imencode('.png',z,[cv.IMWRITE_PNG_COMPRESSION,level])
    assert ok
    data.tofile(target)
    with Image.open(target) as f:
        assert f.size==(w*n,h*n)
        f.verify()
    return name,[target.name,w,h,n,'pixel' if pixel else 'cubic',hashlib.sha256(p.read_bytes()).hexdigest()]
def video(p):
    target=out/p.name
    title=p.name in json.loads(Path("config/title.json").read_bytes())["videos"].values()
    filters="scale=iw*2:ih*2:flags=lanczos,unsharp=5:5:0.35"
    if title:
        filters="framerate=fps=50:interp_start=0:interp_end=255:scene=8,"+filters
    temp=target.with_suffix(".tmp.ogv")
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(p),'-vf',filters,'-c:v','libtheora','-q:v','9','-c:a','copy',str(temp)],check=True)
    def info(f):
        return json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(f)]))['streams'][0]
    a,b=info(p),info(temp)
    assert all(b[k]==a[k]*2 for k in ['width','height'])
    assert abs(float(a['duration'])-float(b['duration']))<0.05
    if title:assert b["r_frame_rate"]=="50/1"
    temp.replace(target)
    print(p.name,b['width'],b['height'],b['duration'])
    return p.name,[target.name,a['width'],a['height'],2,'video',hashlib.sha256(p.read_bytes()).hexdigest()]
if __name__=='__main__':
    files=sorted(p for p in Path('assets').iterdir() if p.suffix in ('.jpg','.png'))
    with ThreadPoolExecutor(4) as pool:
        videos=[pool.submit(video,p) for p in Path('assets').glob('*.ogv')]
        records={}
        for k,(name,row) in enumerate(pool.map(make,files),1):
            records[name]=row
            if k%50==0:print('image',k)
        for v in videos:
            name,row=v.result()
            records[name]=row
    (out/'index.json').write_text(json.dumps(records,ensure_ascii=False,indent=1),'utf8')
    print('Pack OK',len(records))

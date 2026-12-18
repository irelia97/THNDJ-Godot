"""Build the chapter's animation atlases one RGSS cell at a time."""
from build_hd import out,read,upscale,cv,np,Path,json,hashlib,subprocess
import tempfile
from collections import Counter
runtime=Path('tools/hd_runtime').resolve()
def cells(w,h):
    for y in range(0,h,192):
        for x in range(0,w,192):
            yield x,y,min(192,w-x),min(192,h-y)

def build():
    effects=json.loads(Path('config/battle_fx.json').read_bytes())
    index=out/'index.json'
    rows=json.loads(index.read_bytes())
    files=sorted({f['texture'] for f in effects.values() if f['cell_size']==192 and f['columns']==5})
    pending=[n for n in files if rows[n][6:]!=['isolated-v1']]
    if not pending:return
    with tempfile.TemporaryDirectory(dir=runtime) as tmp:
        src=Path(tmp)/'in'
        dest=Path(tmp)/'out'
        src.mkdir()
        dest.mkdir()
        stats=Counter()
        cache={}
        for name in pending:
            im=read(Path('assets')/name)
            if im.ndim==2:im=cv.cvtColor(im,cv.COLOR_GRAY2BGR)
            for x,y,w,h in cells(*rows[name][1:3]):
                tile=im[y:y+h,x:x+w]
                rgb=tile[:,:,:3].copy()
                if tile.shape[2]==4:
                    empty=tile[:,:,3]==0
                    rgb[empty]=0
                    rgb[empty]=cv.dilate(rgb,np.ones((7,7),np.uint8))[empty]
                stats['tiles']+=1
                if not rgb.any():continue
                key=hashlib.sha256(rgb.tobytes()+str(rgb.shape).encode()).hexdigest()
                cache[name,x,y]=key
                path=src/(key+'.png')
                if not path.exists():
                    assert cv.imwrite(str(path),cv.copyMakeBorder(rgb,0,192-h,0,192-w,cv.BORDER_REPLICATE))
                    stats['unique']+=1
        print('Preparing',len(pending),stats,flush=True)
        subprocess.run([str(runtime/'realesrgan-ncnn-vulkan.exe'),'-i',str(src),'-o',str(dest),'-n','realesr-animevideov3','-s','2','-t','256','-f','png'],cwd=runtime,check=True)
        for name in pending:
            im=read(Path('assets')/name)
            if im.ndim==2:im=cv.cvtColor(im,cv.COLOR_GRAY2BGR)
            target=out/rows[name][0]
            result=np.empty((im.shape[0]*2,im.shape[1]*2,im.shape[2]),np.uint8)
            for x,y,w,h in cells(*rows[name][1:3]):
                block=upscale(im[y:y+h,x:x+w],2)
                key=cache.get((name,x,y))
                if key:
                    detail=read(dest/(key+'.png'))[:2*h,:2*w]
                    block[:,:,:3]=cv.addWeighted(detail,.62,block[:,:,:3],.38,0)
                result[2*y:2*(y+h),2*x:2*(x+w)]=block
            ok,data=cv.imencode('.png',result,[cv.IMWRITE_PNG_COMPRESSION,2])
            assert ok
            data.tofile(target.with_suffix('.new'))
            target.with_suffix('.new').replace(target)
            rows[name][3:5]=[2,'neural']
            rows[name][6:]=['isolated-v1']
        index.write_text(json.dumps(rows,ensure_ascii=False,indent=1),'utf8')
        print('Isolated HD sheets OK',len(pending),stats)
if __name__=='__main__':build()

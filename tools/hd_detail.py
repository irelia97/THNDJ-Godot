"""Optional local detail pass. Use the official Windows NCNN release in tools/hd_runtime."""
import json,subprocess,tempfile,os
from pathlib import Path
import cv2 as cv,numpy as np
from build_hd import out,read
cv.setNumThreads(2)
runtime=Path("tools/hd_runtime").resolve()
index=out/"index.json"
rows=json.loads(index.read_bytes())
with tempfile.TemporaryDirectory(dir=runtime) as tmp:
    path=Path(tmp)
    def desired(n,v):
        if n.startswith('cine_transitions_'):return 0
        if n.startswith(('h','c','i','b')):return 4
        if n.startswith('p'):return 4 if v[1]<=680 else (3 if v[1]<1000 else 2)
        if n.startswith(('menu','ui_')):return 2
        return 4 if max(v[1:3])<=680 else 2
    for scale in [4,3,2]:
        items=[(n,v) for n,v in rows.items() if ('--changed' not in os.sys.argv or n in os.sys.argv[2:]) and v[0].endswith('.png') and v[4]!='svg' and desired(n,v)==scale and v[4]!='video' and (v[4]!='neural' or v[3]!=scale)]
        if not items:continue
        src=path/f'in{scale}'
        dest=path/f'out{scale}'
        src.mkdir()
        dest.mkdir()
        for i,(name,row) in enumerate(items):
            im=read(Path('assets')/name)
            if im.ndim==2:im=cv.cvtColor(im,cv.COLOR_GRAY2BGR)
            if im.shape[2]==4:
                rgb=im[:,:,:3].copy()
                alpha=im[:,:,3]
                rgb[alpha==0]=0
                rgb[alpha==0]=cv.dilate(rgb,np.ones((7,7),np.uint8))[alpha==0]
                im=rgb
            cv.imwrite(str(src/f'{i:04}.png'),im)
        subprocess.run([str(runtime/'realesrgan-ncnn-vulkan.exe'),'-i',str(src),'-o',str(dest),'-n','realesr-animevideov3','-s',str(scale),'-t','256','-f','png'],cwd=runtime,check=True)
        for i,(name,row) in enumerate(items):
            detail=read(dest/f'{i:04}.png')
            assert detail.shape[:2]==(row[2]*scale,row[1]*scale)
            target=out/row[0]
            base=read(target)
            if row[3]!=scale:
                from build_hd import upscale,pixels
                original=read(Path('assets')/name)
                if original.ndim==2:original=cv.cvtColor(original,cv.COLOR_GRAY2BGR)
                base=pixels(pixels(original)) if name.startswith('c') else upscale(original,scale)
            mix=.74 if name.startswith('cine_pictures_') else .88 if name.startswith('h') else .36 if name.startswith(('c','i','ui_')) else .62
            if base.ndim==2:base=cv.cvtColor(base,cv.COLOR_GRAY2BGR)
            base[:,:,:3]=cv.addWeighted(detail,mix,base[:,:,:3],1-mix,0)
            ok,data=cv.imencode('.png',base,[cv.IMWRITE_PNG_COMPRESSION,2])
            assert ok
            data.tofile(target.with_suffix('.new'))
            target.with_suffix('.new').replace(target)
            row[3:5]=[scale,'neural']
        index.write_text(json.dumps(rows,ensure_ascii=False,indent=1),'utf8')
        print('Detail OK',len(items),scale)

"""Verify per-cell alpha isolation against independently upsampled source alpha."""
import sys,json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from hd_effects import cells,read,cv,np
rows=json.loads(Path('hd_ch1/index.json').read_bytes())
fx=json.loads(Path('config/battle_fx.json').read_bytes())
files={f["texture"] for f in fx.values()}
count=alpha_count=empty=0
for name in sorted(files):
    target,w,h,scale,method,sha,layout=rows[name]
    assert (scale,method,layout)==(2,'neural','isolated-v1')
    original=read(Path('assets')/name)
    enhanced=read(Path('hd_ch1')/target)
    # Lossless WebP omits the alpha plane when every pixel is opaque.
    if enhanced.shape[2]==3 and original.shape[2]==4:enhanced=cv.cvtColor(enhanced,cv.COLOR_BGR2BGRA)
    assert enhanced.shape[:2]==(h*scale,w*scale)
    for x,y,tw,th in cells(w,h):
        count+=1
        if original.ndim<3 or original.shape[2]!=4:continue
        alpha_count+=1
        a=original[y:y+th,x:x+tw,3].copy()
        b=enhanced[y*2:(y+th)*2,x*2:(x+tw)*2,3]
        expected=cv.resize(a,(tw*2,th*2),interpolation=cv.INTER_CUBIC)
        expected=cv.addWeighted(expected,1.34,cv.GaussianBlur(expected,(5,5),.9),-.34,0)
        assert cv.absdiff(expected,b).max()<=1,(name,x,y)
        if not a.any():
            assert not b.any(),(name,x,y)
            empty+=1
print('Isolated FX OK',len(files),'sheets',count,'cells',alpha_count,'alpha cells',empty,'empty transparent cells')

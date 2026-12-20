"""Incrementally build and check the chapter HD pack after asset export."""
from build_hd import *

def sync():
    index=out/'index.json'
    rows=json.loads(index.read_bytes()) if index.exists() else {}
    files=[p for p in Path('assets').iterdir() if p.suffix.lower() in ('.png','.jpg','.jpeg','.ogv')]
    # A changed base invalidates every residual derived from it.
    dirty={p.name for p in files if p.name not in rows or not (out/rows[p.name][0]).is_file()
           or rows[p.name][5]!=hashlib.sha256(p.read_bytes()).hexdigest()}
    dirty.update(k for k,v in rows.items() if isinstance(v[-1],dict) and v[-1].get("xor") in dirty)
    changed=[]
    for p in files:
        if p.name not in dirty:continue
        name,row=video(p) if p.suffix.lower()=='.ogv' else make(p)
        rows[name]=row
        changed.append(name)
    if changed:
        index.write_text(json.dumps(rows,ensure_ascii=False,indent=1),'utf8')
        subprocess.run([os.sys.executable,'tools/hd_detail.py','--changed',*changed],check=True)
        rows=json.loads(index.read_bytes())
    import hd_effects
    hd_effects.build()
    rows=json.loads(index.read_bytes())
    for p in files:
        name,w,h,factor,kind,_=rows[p.name][:6]
        if kind=='video':continue
        with Image.open(out/name) as high,Image.open(p) as base:
            assert base.size==(w,h) and high.size==(w*factor,h*factor) and factor>=2,p
            if 'A' in base.getbands() and base.getchannel('A').getextrema()[0]<255 and not isinstance(rows[p.name][-1],dict):assert 'A' in high.getbands(),p
            if p.name.startswith('cine_'):assert factor==4,p
            if p.name.startswith('cine_transitions_'):assert kind=='cubic',p
            if p.name=='cine_string_numS.png':assert w%10==0 and h%5==0
    print('HD verified',len(files),'updated',len(changed))
if __name__=='__main__':sync()

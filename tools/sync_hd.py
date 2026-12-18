"""Incrementally build and check the chapter HD pack after asset export."""
from build_hd import *

def sync():
    index=out/'index.json'
    rows=json.loads(index.read_bytes()) if index.exists() else {}
    files=[p for p in Path('assets').iterdir() if p.suffix.lower() in ('.png','.jpg','.jpeg','.ogv')]
    changed=[]
    for p in files:
        old=rows.get(p.name)
        if old and (out/old[0]).is_file() and old[5]==hashlib.sha256(p.read_bytes()).hexdigest():continue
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
            if 'A' in base.getbands():assert 'A' in high.getbands(),p
            if p.name.startswith('cine_'):assert factor==4,p
            if p.name.startswith('cine_transitions_'):assert kind=='cubic',p
            if p.name=='cine_string_numS.png':assert w%10==0 and h%5==0
    print('HD verified',len(files),'updated',len(changed))
if __name__=='__main__':sync()

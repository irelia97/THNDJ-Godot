"""Build a separate lossless HD folder. Input must be an unpacked build."""
from pathlib import Path
import json, io, shutil, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image

def encode(im):
    buf=io.BytesIO()
    im.save(buf,"WEBP",lossless=True,exact=True,method=4)
    raw=buf.getvalue()
    if Image.open(io.BytesIO(raw)).convert(im.mode).tobytes()==im.tobytes():
        return raw

def build(src,out):
    rows=json.loads((src/"index.json").read_bytes())
    rows.pop("menu11.ogv",None)
    if any(v[0].endswith(".webp") for v in rows.values()):
        raise ValueError("Use an unpacked source folder")
    stems=[Path(k).stem.casefold() for k in rows]
    if len(stems)!=len(set(stems)):raise ValueError("Duplicate asset stem")
    out.mkdir(exist_ok=False,parents=True)
    for name in (".gdignore","zhenkai.png"):
        shutil.copyfile(src/name,out/name)
    bases={}
    delta={}
    for name,row in sorted(rows.items(),key=lambda x:(len(x[0]),x[0])):
        if name.startswith("h") and name.endswith(".png"):
            size=tuple(row[1:4])
            base=bases.setdefault(size,name)
            if base!=name:delta[name]=base
    originals={k:v[0] for k,v in rows.items()}
    def task(name):
        row=rows[name]
        path=src/originals[name]
        row[0]=Path(name).stem+path.suffix
        raw=path.read_bytes()
        if row[4]=="video" or name.startswith("i"):
            (out/row[0]).write_bytes(raw)
            return
        im=Image.open(path)
        if im.mode not in ("RGBA","RGB") or max(im.size)>16383:
            (out/row[0]).write_bytes(raw)
            return
        if name in delta and im.mode=="RGBA":
            base=Image.open(src/originals[delta[name]]).convert("RGBA")
            if base.size==im.size and im.width%2==0:
                diff=Image.fromarray(np.bitwise_xor(np.asarray(im),np.asarray(base)))
                code=encode(diff)
                if code and len(code)<len(raw)*0.55:
                    row.append({"xor":delta[name]})
                    row[0]=Path(name).stem+".webp"
                    (out/row[0]).write_bytes(code)
                    return
        code=encode(im)
        if code and len(code)<len(raw):
            raw=code
            row[0]=Path(name).stem+".webp"
        (out/row[0]).write_bytes(raw)
    with ThreadPoolExecutor(5) as pool:
        for i,_ in enumerate(pool.map(task,rows)):
            if i%100==0:print(i,flush=True)
    (out/"index.json").write_text(json.dumps(rows,ensure_ascii=False,indent=1),"utf8")
    print("Delta portraits",sum(isinstance(r[-1],dict) for r in rows.values()))

if __name__=="__main__":
    build(Path(sys.argv[1]),Path(sys.argv[2]))

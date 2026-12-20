"""Check every exported visual and compare actual game captures at original scale."""
from pathlib import Path
from collections import Counter
from PIL import Image
import os, hashlib, json, subprocess
os.chdir(Path(__file__).resolve().parents[1])
root=Path("hd_ch1")
rows=json.loads((root/"index.json").read_bytes())
files={p.name for p in Path("assets").iterdir() if p.suffix.lower() in {".png",".jpg",".ogv"}}
assert len({r[0].casefold() for r in rows.values()})==len(rows)
assert all(Path(v[0]).stem==Path(k).stem for k,v in rows.items())
assert set(rows)==files,(files-set(rows),set(rows)-files)
totals=[0,0]
for name,row in rows.items():
    target,w,h,factor,kind,digest=row[:6]
    src=Path("assets")/name
    dst=root/target
    assert dst.is_file() and hashlib.sha256(src.read_bytes()).hexdigest()==digest,name
    if kind=="video":
        def probe(path):
            return json.loads(subprocess.check_output(["ffprobe","-v","error","-show_streams","-of","json",str(path)]))["streams"][0]
        before,after=probe(src),probe(dst)
        assert abs(float(before["duration"])-float(after["duration"]))<.05
        assert (after["width"],after["height"])==(w*factor,h*factor)
        continue
    with Image.open(src) as original,Image.open(dst) as result:
        assert original.size==(w,h) and result.size==(w*factor,h*factor),name
        if isinstance(row[-1],dict):
            base=rows[row[-1]["xor"]]
            assert base[1:4]==row[1:4] and not isinstance(base[-1],dict)
        elif original.convert("RGBA").getchannel("A").getextrema()[0]<255:
            assert "A" in result.getbands(),name
        result.load()
    totals[0]+=w*h
    totals[1]+=w*h*factor*factor
assert Image.open(root/"zhenkai.png").size==(4096,4096)
print("HD audit OK",len(rows),totals,Counter((v[3],v[4]) for v in rows.values()))
p=Path("verification/reports")
for name,box in [("conversation",(1792,727,2292,1107)),("forest",(1120,410,1450,741)),("text",(145,1052,825,1162))]:
    out=Image.new("RGB",(2*(box[2]-box[0])+4,box[3]-box[1]),"#efcc99")
    for i,pre in enumerate(["base-",""]):
        im=Image.open(p/(pre+("conversation" if name=="text" else name)+"-1440.png"))
        assert im.size==(2560,1440)
        out.paste(im.crop(box),(i*(box[2]-box[0]+4),0))
    out.save(p/("comparison-"+name+".png"))
print("Native crop pairs OK")

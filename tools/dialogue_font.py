"""Convert the supplied 96px ITF glyphs into a dialogue atlas. Re-run when text changes."""
import json,struct,sys,zipfile,hashlib
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]
with zipfile.ZipFile(sys.argv[1]) as z:
 data=z.read("font.itf")
version,size,count,slots=struct.unpack_from("<HHII",data)
assert (version,size)==(257,96)
table={c:o for c,o in struct.iter_unpack("<II",data[64:64+8*slots]) if c!=0xffffffff}
assert len(table)==count
chars=set(''.join(str(json.loads(p.read_bytes())) for folder in ('assets','text/zh_CN') for p in (root/folder).glob('*.json')))
# Some ambient scenes (e.g. the fruit stall) live directly in GDScript.
chars.update(c for p in (root/'scripts').rglob('*.gd') for c in p.read_text('utf8') if '\u4e00'<=c<='\u9fff')
assert all(ord(c) in table for c in chars)
out=root/'dialogue_font'
out.mkdir(exist_ok=True)
(out/'.gdignore').touch()
alpha=Image.new('L',(2048,2048))
glyphs={}
x=y=2
lo=bytes((i&15)*17 for i in range(256))
hi=bytes((i>>4)*17 for i in range(256))
for c in sorted(chars):
 o=table[ord(c)]
 w,h,top,left,right,kind=struct.unpack_from('<6h',data,o)
 if x+(w+2)//3+3>2048:x=2;y+=36
 assert y+34<=2048
 a,b=(w+2)//3,(h+2)//3
 if w*h:
  raw=data[o+12:o+12+(w*h+1)//2]
  pix=bytearray(len(raw)*2)
  pix[::2]=raw.translate(lo)
  pix[1::2]=raw.translate(hi)
  im=Image.frombytes('L',(w,h),bytes(pix[:w*h]))
  alpha.paste(im.resize((a,b),Image.Resampling.LANCZOS),(x,y))
 # ITF opening marks are right-aligned within the full cell. Rebase
 # their ink before using a compact advance so the next glyph stays clear.
 if kind==4:left=4
 advance=84 if kind==0 else max(16,right+5,left+3*a+4)
 if kind==4:advance=left+3*a+5
 glyphs[c]=[x,y,a,b,left,top,advance]
 x+=a+4
font=Image.new('LA',alpha.size,(255,0))
font.putalpha(alpha)
font.save(out/'zhenkai.png')
(out/'glyphs.json').write_text(json.dumps(glyphs,ensure_ascii=False),'utf8')
print(len(glyphs),y,hashlib.sha256(data).hexdigest())

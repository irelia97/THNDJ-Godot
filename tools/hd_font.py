"""Keep existing advances and UV cells. Rasterize from the original ITF, never the small PNG."""
from pathlib import Path
from PIL import Image
import sys,zipfile,json,struct
root=Path(__file__).resolve().parents[1]
with zipfile.ZipFile(sys.argv[1]) as z:
    data=z.read("font.itf")
version,size,count,slots=struct.unpack_from("<HHII",data)
assert (version,size)==(257,96)
table=dict(struct.iter_unpack("<II",data[64:64+8*slots]))
glyphs=json.loads((root/"dialogue_font/glyphs.json").read_bytes())
atlas=Image.new("L",(4096,4096))
for c,(x,y,a,b,left,top,adv) in glyphs.items():
    if not a or not b:continue
    o=table[ord(c)]
    w,h,t,l,_,kind=struct.unpack_from("<6h",data,o)
    if kind==4:l=4
    assert [a,b,left,top]==[(w+2)//3,(h+2)//3,l,t]
    raw=data[o+12:o+12+(w*h+1)//2]
    pix=bytearray(len(raw)*2)
    pix[::2]=raw.translate(bytes((i&15)*17 for i in range(256)))
    pix[1::2]=raw.translate(bytes((i>>4)*17 for i in range(256)))
    im=Image.frombytes("L",(w,h),bytes(pix[:w*h]))
    atlas.paste(im.resize((a*2,b*2),Image.Resampling.LANCZOS),(x*2,y*2))
font=Image.new("LA",atlas.size,(255,0))
font.putalpha(atlas)
font.save(root/"hd_ch1/zhenkai.png")
print("HD atlas",font.size,len(glyphs))

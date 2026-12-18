A=[[27,28,33,34],[5,28,33,34],[27,6,33,34],[5,6,33,34],[27,28,33,12],[5,28,33,12],[27,6,33,12],[5,6,33,12],[27,28,11,34],[5,28,11,34],[27,6,11,34],[5,6,11,34],[27,28,11,12],[5,28,11,12],[27,6,11,12],[5,6,11,12],[25,26,31,32],[25,6,31,32],[25,26,31,12],[25,6,31,12],[15,16,21,22],[15,16,21,12],[15,16,11,22],[15,16,11,12],[29,30,35,36],[29,30,11,36],[5,30,35,36],[5,30,11,36],[39,40,45,46],[5,40,45,46],[39,6,45,46],[5,6,45,46],[25,30,31,36],[15,16,45,46],[13,14,19,20],[13,14,19,12],[17,18,23,24],[17,18,11,24],[41,42,47,48],[5,42,47,48],[37,38,43,44],[37,6,43,44],[13,18,19,24],[13,14,43,44],[37,42,43,48],[17,18,47,48],[13,18,43,48],[1,2,7,8]]
from src import *
@functools.cache
def sheet(folder,name):
 for ext in ['.png','.jpg','']:
  key=f'graphics/{folder}/{name}{ext}'.lower()
  if key in paths:return Image.open(io.BytesIO(read(key))).convert('RGBA')
 raise FileNotFoundError(key)
def render(t,w,h,data):
 canvas=Image.new('RGBA',(w*32,h*32))
 def crop(im,x,y,s):return im.crop((x*s,y*s,(x+1)*s,(y+1)*s))
 @functools.cache
 def tile(a):
  if a>=384:
   return crop(sheet('tilesets',t['tileset_name']),(a-384)%8,(a-384)//8,32)
  im=sheet('autotiles',t['autotile_names'][a//48-1])
  if im.height==32:return crop(im,0,0,32)
  cell=Image.new('RGBA',(32,32))
  for j,q in enumerate(A[a%48]):
   cell.paste(crop(im,(q-1)%6,(q-1)//6,16),(16*(j%2),16*(j//2)))
  return cell
 for k,a in enumerate(data):
  if a>=48:canvas.alpha_composite(tile(a),(32*(k%w),32*((k//w)%h)))
 buf=io.BytesIO()
 canvas.save(buf,'PNG',compress_level=2)
 return buf.getvalue()

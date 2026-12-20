from src import *
import zlib
b=zlib.decompress(read('graphics/flash/title.swf')[8:])
u=lambda a:int.from_bytes(a,'little')
def tags(d,p=0):
 while p<len(d):
  x=u(d[p:p+2]);p+=2
  n=x&63
  if n==63:n=u(d[p:p+4]);p+=4
  yield x>>6,d[p:p+n]
  p+=n
def skip(d):return ((d[0]>>3)*4+12)//8
a=list(tags(b,skip(b)+4))
if __name__=='__main__':
 print(b[:16],collections.Counter(t for t,d in a))
 for t,d in a:
  if t in [20,21,35,36,90]:print(t,u(d[:2]),len(d),d[2:7].hex())
 print([x for x in paths if '蓬莱传说' in x])
class Bits:
 def __init__(self,d):self.d=d;self.p=0
 def get(self,n,s=False):
  v=0
  for _ in range(n):
   v=v*2+((self.d[self.p//8]>>(7-self.p%8))&1);self.p+=1
  return v-(1<<n) if s and n and v>=1<<(n-1) else v
 def pair(self,scale):
  n=self.get(5);return [round(self.get(n,True)/scale,4) for i in range(2)]
 def mat(self):
  return (self.pair(65536) if self.get(1) else [1,1])+(self.pair(65536) if self.get(1) else [0,0])+self.pair(20)
def frame(ls,n):
 dep={};f=0
 for t,d in ls:
  if t==1:
   f+=1
   if f>=n:break
  if t==28:dep.pop(u(d),None)
  if t in [26,70]:
   k=2 if t==70 else 1
   idx=u(d[k:k+2]);k+=2
   v=dep.setdefault(idx,[0,[1,1,0,0,0,0]])
   if d[0]&2:v[0]=u(d[k:k+2]);k+=2
   if d[0]&4:v[1]=Bits(d[k:]).mat()
 return dep
if __name__=='__main__':
 print(frame(a,71))
 for t,d in a:
  if t==39:print('clip',u(d[:2]),u(d[2:4]),frame(tags(d,4),1))
  if t in [2,22]:
   v=Bits(d[2:]);n=v.get(5);print('shape',u(d[:2]),[v.get(n,True)/20 for i in range(4)],d[2+skip(d[2:]):][:6].hex())
  if t==34:print('btn',u(d[:2]),d[5:45].hex())
def export():
 out=Path('assets')
 (out/'start.wav').write_bytes(read('audio/se/xnse109.wav'))
 (out/'5.mp3').write_bytes(read('audio/bgm/蓬莱传说.mp3'))
 for t,d in a:
  name=out/('menu%d.png'%u(d[:2]))
  if t==21: name.with_suffix('.jpg').write_bytes(d[2:])
  if t==35:
   end=6+u(d[2:6])
   im=Image.open(io.BytesIO(d[6:end])).convert('RGB')
   im.putalpha(Image.frombytes('L',im.size,zlib.decompress(d[end:])))
   im.save(name)
  if t==36:
   size=(u(d[3:5]),u(d[5:7]))
   im=Image.frombytes('RGBA',size,zlib.decompress(d[7:]),'raw','ARGB')
   Image.frombytes('RGBa',size,im.tobytes()).convert('RGBA').save(name)
if __name__=='__main__':export()
def compile_title():
 import subprocess
 out=Path('assets')
 (out/'menu18.jpg').write_bytes(next(d[2:] for t,d in a if t==6))
 for i in [1,2,3]:(out/f'se{i}.ogg').write_bytes(read(f'audio/se/00{i}-system0{i}.ogg'))
 tr=read('脚本文本/291-★称号定义.txt').decode('utf8').split('=end')[-1]
 tr='\n'.join(line for line in tr.splitlines() if not line.lstrip().startswith('#'))
 titles=re.findall(r'TitleReward.new\(\s*(\d+),\s*"([^"]+)",\s*"([^"]*)"',tr)
 (out/'titles.json').write_text(json.dumps([x for x in titles if int(x[0])]),encoding='utf8')
 frames=[];al={}
 for t,d in a:
  if t==1:
   frames.append({k:v[1]+[al.get(k,1)] for k,v in frame(a,len(frames)+1).items()})
  if t not in [26,70]:continue
  k=1+(t==70);dep=u(d[k:k+2]);k+=2+2*bool(d[0]&2)
  if d[0]&4:
   bb=Bits(d[k:]);bb.mat();k+=(bb.p+7)//8
  if d[0]&8:
   bb=Bits(d[k:]);ad=bb.get(1);mul=bb.get(1);n=bb.get(4)
   al[dep]=[bb.get(n,True) for _ in range(4)][3]/256 if mul else 1
 (out/'timeline.json').write_text(json.dumps(frames))
 for t,d in a:
  if t!=39 or u(d[:2])==11:continue
  pack=[x for i,x in tags(d,4) if i==61]
  if not pack:continue
  flv=bytearray(b'FLV\x01\x01\x00\x00\x00\x09'+bytes(4))
  for v in pack:
   tag=bytes([0x14 if v[4]<128 else 0x24,0])+v[4:]
   flv+=b'\x09'+len(tag).to_bytes(3,'big')+(u(v[2:4])*40).to_bytes(3,'big')+bytes(4)+tag+(len(tag)+11).to_bytes(4,'big')
  subprocess.run(['ffmpeg','-v','error','-y','-f','flv','-i','pipe:0','-an','-c:v','libtheora','-q:v','7',str(out/f'menu{u(d[:2])}.ogv')],input=flv,check=True)
if __name__=='__main__':compile_title()

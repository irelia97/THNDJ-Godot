from pathlib import Path
import json, os, subprocess as sp, sys, tempfile, time, shutil, uuid
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT.parent/'outputs'/'技能动作审阅-0.6.38'
LIVE=ROOT.parent/'outputs'/'技能逐条预览'
QUEUE=LIVE/'意见'
QUEUE.mkdir(exist_ok=True,parents=True)
ENGINE='E:/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe'
entries=json.JSONDecoder().raw_decode((BASE/'开始审阅.html').read_text('utf8').split('const data=',1)[1])[0]
catalog={x['id']:x for x in entries}
def read(p):return json.loads(p.read_text('utf8'))
def save(p,obj):
 tmp=p.with_suffix('.'+uuid.uuid4().hex+'.tmp')
 tmp.write_text(json.dumps(obj,ensure_ascii=False,indent=2),'utf8')
 tmp.replace(p)
def jobs():return [read(p) for p in sorted(QUEUE.glob('*.json'))]
def record(ids):
 assert ids and all(k in catalog for k in ids)
 with tempfile.TemporaryDirectory(dir=LIVE) as tmp:
  log=Path(tmp)/'capture.log'
  sp.run([ENGINE,'--path','.', '--windowed','--position','9000,9000','--audio-driver','Dummy','--quit-after','19000','--log-file',str(log),'--script','verification/render_one.gd','--',*ids],env=dict(os.environ,TH_PREVIEW_DIR=tmp),creationflags=sp.CREATE_NO_WINDOW,cwd=ROOT,timeout=90+60*len(ids),check=True)
  result=log.read_text('utf8')
  if 'Review OK' not in result or 'ERROR:' in result:raise RuntimeError(result[:2500])
  for k in ids:
   path=Path(tmp)/k
   d=read(path/'data.json')
   assert d['id']==k and d['frames']>0
   mp=path/'video.mp4'
   sp.run(['ffmpeg','-loglevel','error','-framerate','40','-i',str(path/'%04d.jpg'),'-frames:v',str(d['frames']),'-c:v','libx264','-pix_fmt','yuv420p','-threads','4','-g','16','-preset','veryfast','-crf','16','-movflags','+faststart',str(mp)],check=True)
   frames=int(sp.check_output(['ffprobe','-v','error','-show_entries','stream=nb_frames','-of','csv=p=0',str(mp)]))
   assert frames==d['frames']
   yield k,d,mp
def baseline():
 ids=[x['id'] for x in entries if x['type'] in ['moon','sakura','void'] or x['skill']==300]
 folder=LIVE/'base'
 folder.mkdir(exist_ok=True)
 ids=[k for k in ids if not (folder/(k+'.mp4')).exists()]
 for i in range(0,len(ids),5):
  for k,d,mp in record(ids[i:i+5]):
   assert all(d[key]==catalog[k][key] for key in ('frames','hits','prep'))
   mp.replace(folder/(k+'.mp4'))
   print(k,flush=True)
if __name__=='__main__' and sys.argv[1]=='baseline':baseline()
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import re,threading
from urllib.parse import urlsplit
HOST='127.0.0.1:8138'
lock=threading.Lock()
def submit(obj):
 k=obj['id']
 entry=catalog[k]
 frame=obj['frame']
 note=obj['note'].strip()
 if not note or len(note)>5000 or type(frame)!=int or not 0<=frame<100000:raise ValueError
 with lock:
  for x in jobs():
   if x['id']==k and x['state'] in ['已提交','修改中']:return x,409
  uid=time.strftime('%Y%m%d-%H%M%S-')+uuid.uuid4().hex[:8]
  x=dict(uid=uid,id=k,who=entry['who'],skill=entry['name'],frame=frame,note=note,state='已提交')
  save(QUEUE/(uid+'.json'),x)
  return x,201
def page():
 s=(ROOT/'verification/review38.html').read_text('utf8')
 for x in entries:
  if x['skill']==300:
   x.update(effect='灵体充能',move='光圈随施法者配色，环绕并吸收进体内，最后短暂亮起。',params='充能期间保持原地站姿')
 s=s.replace('__DATA__',json.dumps(entries,ensure_ascii=False)).replace('技能动作审阅','技能逐条预览').replace('0.6.38','本机预览').replace('ch1-motion-review-38','skill-live-v1')
 s=s.replace('<button id=wide>', '<button id=compare disabled>对比上版</button><button id=wide>')
 s=s.replace('审阅意见','本次修改').replace('<textarea id=note','<textarea maxlength=5000 id=note')
 s=s.replace('<small class=push id=msg></small>', '<small id=msg></small><button class=push id=send>提交这条意见</button></div><div class="row" style="margin-top:10px"><span id=hint></span></div><div id=history>')
 s=s.replace('if(!x)return;current=x;', 'if(!x)return;current=x;')
 s=s.replace('意见请导出备份。' ,'提交后回聊天提醒我。处理完成时本页自动换片。')
 s=s.replace('<progress id=progress>', '<small id=connection>连接中</small><progress id=progress>')
 s=s.replace('stats();draw();select(data[0]);update()', (ROOT/'verification/live.js').read_text('utf8'))
 s=s.replace('current=x;v.pause();v.poster=\'media/\'+x.id+\'.jpg\';v.src=\'media/\'+x.id+\'.mp4\';', 'current=x;localStorage.lastClip=x.id;loadClip(x);')
 s=s.replace('</style>',"""#send{background:#f6d99f;color:#261b13;font-weight:bold}#hint{font-size:13px;color:#9de5d7}#history{white-space:pre-wrap;overflow-wrap:anywhere;font-size:13px;color:#bdc4d7}#history details{padding-top:9px}#history summary{cursor:pointer;color:#ffd79a}.stage{max-height:48vh}.panel{padding:12px}article{padding-top:12px}.grid{margin:10px 0}#note{min-height:65px}#compare.on{color:#92f2d8}</style>""")
 return s.encode()
class Handler(BaseHTTPRequestHandler):
 def log_message(self,*args):pass
 def reply(self,data,typ='application/json',code=200):
  if not isinstance(data,bytes):data=json.dumps(data,ensure_ascii=False).encode()
  self.send_response(code)
  self.send_header('Content-Type',typ+'; charset=UTF-8')
  self.send_header('Content-Length',str(len(data)))
  self.send_header('Cache-Control','no-store')
  self.send_header('X-Frame-Options','DENY')
  self.end_headers()
  self.wfile.write(data)
 def do_POST(self):
  if self.path!='/submit' or self.headers.get('Host')!=HOST or self.headers.get('Origin')!='http://'+HOST or self.headers.get_content_type()!='application/json':return self.send_error(403)
  try:
   n=int(self.headers.get('Content-Length','0'))
   if not 0<n<=32768:raise ValueError
   obj,code=submit(json.loads(self.rfile.read(n)))
  except (ValueError,AttributeError,KeyError,TypeError):return self.send_error(400)
  self.reply(obj,code=code)
 def do_GET(self):
  if self.headers.get('Host')!=HOST:return self.send_error(403)
  path=urlsplit(self.path).path
  if path=='/':return self.reply(page(),'text/html')
  if path=='/jobs':return self.reply(jobs())
  match=re.fullmatch(r'/(media|versions)/([0-9a-f-]+)\.mp4',path)
  if not match:return self.send_error(404)
  folder,k=match.groups()
  if folder=='media':
   if k not in catalog:return self.send_error(404)
   mp=LIVE/'base'/(k+'.mp4')
   if not mp.exists():mp=BASE/'media'/(k+'.mp4')
  else:mp=LIVE/'versions'/(k+'.mp4')
  if not mp.is_file():return self.send_error(404)
  size=mp.stat().st_size
  r=re.fullmatch(r'bytes=(\d+)-(\d*)',self.headers.get('Range',''))
  start,end=(int(r[1]),min(size-1,int(r[2] or size-1))) if r else (0,size-1)
  if start>end:return self.send_error(416)
  self.send_response(206 if r else 200)
  if r:self.send_header('Content-Range',f'bytes {start}-{end}/{size}')
  self.send_header('Accept-Ranges','bytes')
  self.send_header('Content-Type','video/mp4')
  self.send_header('Content-Length',str(end-start+1))
  self.end_headers()
  with mp.open('rb') as f:
   f.seek(start)
   left=end-start+1
   try:
    while left:
     block=f.read(min(65536,left))
     if not block:break
     self.wfile.write(block)
     left-=len(block)
   except (ConnectionError,OSError):pass
if __name__=='__main__':
 cmd=sys.argv[1]
 if cmd=='serve':ThreadingHTTPServer(('127.0.0.1',8138),Handler).serve_forever()
 elif cmd=='pending':
  for x in jobs():
   if x['state']!='已更新':print(json.dumps(x,ensure_ascii=False))
 elif cmd in ['start','publish','retry']:
  x=next(j for j in jobs() if j['uid']==sys.argv[2])
  if x['state']=='已更新':raise SystemExit('Already published')
  if cmd=='publish':
   for k,d,mpath in record([x['id']]):
    assert d['frames']>max(d['hits'],default=0)
    (LIVE/'versions').mkdir(exist_ok=True)
    mpath.replace(LIVE/'versions'/(x['uid']+'.mp4'))
    x.update(state='已更新',change=sys.argv[3],frames=d['frames'],hits=d['hits'],prep=d['prep'])
  else:x['state']='修改中' if cmd=='start' else '已提交'
  save(QUEUE/(x['uid']+'.json'),x)

from pathlib import Path
import sys
sys.path.insert(0,"verification/.wgc")
from windows_capture import WindowsCapture
import subprocess,time,win32gui as w,win32process as p,win32ui,ctypes
from PIL import Image
d=Path('../P0-fresh-test').resolve()
(d/'edge.mode').write_text('avb')
log=d/'edge-avb.log'
offset=log.stat().st_size if log.exists() else 0
proc=subprocess.Popen([str(d/'Edge27.exe')],cwd=d)
out=Path('verification/av27')
out.mkdir(exist_ok=True)
h=None
while proc.poll() is None:
 time.sleep(.005)
 if not h:
  a=[]
  w.EnumWindows(lambda x,_:a.append(x) if p.GetWindowThreadProcessId(x)[1]==proc.pid and w.IsWindowVisible(x) and w.GetClientRect(x)[2]>=640 else None,None)
  if not a:continue
  h=a[0]
  w.SetWindowPos(h,-1,0,0,0,0,19)
  c=WindowsCapture(window_hwnd=h,cursor_capture=False)
  latest=None
  @c.event
  def on_frame_arrived(frame,control):
   global latest
   latest=frame.frame_buffer.copy()
  @c.event
  def on_closed():pass
  handle=c.start_free_threaded()
 if not log.exists():continue
 with log.open('rb') as f:
  f.seek(offset)
  for line in f:
   if b'"snap"' not in line:continue
   i=int(line.split(b',')[-1].split(b']')[0])
   assert p.GetWindowThreadProcessId(h)[1]==proc.pid
   time.sleep(.055)
   if latest is None:continue
   im=Image.fromarray(latest[:,:,2::-1])
   print(i,im.size,im.getpixel((100,100)),flush=True)
   im.save(out/f'orig-{i}.png')
  offset=f.tell()
if h:handle.stop()

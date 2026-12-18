import json
from pathlib import Path
from playwright.sync_api import sync_playwright
import subprocess as sp,sys,urllib.request as req
out=Path('../outputs/技能逐条预览')
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless=True)
 pg=b.new_page(viewport={'width':1440,'height':900});pg.set_default_timeout(4500);pg.on('pageerror',lambda e:print(e))
 url='http://127.0.0.1:8138/'
 pg.goto(url)
 print(pg.inner_text('#total'))
 pg.click('#s3-17-325');pg.wait_for_function('v.readyState>=2')
 pg.click('#hits button');pg.wait_for_timeout(200)
 pg.fill('#note','本机视频回传测试 8138')
 pg.click('#send')
 pg.wait_for_function("document.querySelector('#hint').innerText.includes('已保存')")
 row=next(r for r in json.load(req.urlopen(url+'jobs')) if r['note']=='本机视频回传测试 8138')
 print(row,flush=True)
 uid=row['uid']
 try:
  sp.run([sys.executable,'-X','utf8','verification/live.py','start',uid],check=True)
  pg.wait_for_function("document.querySelector('#hint').innerText.includes('修改中')")
  sp.run([sys.executable,'-X','utf8','verification/live.py','publish',uid,'本机录制测试'],check=True)
  pg.wait_for_function("v.readyState>=2 && v.currentSrc.includes('versions/') && !v.paused",timeout=8000)
  pg.click('#hits button');pg.wait_for_timeout(200);t=pg.evaluate("v.currentTime")
  for _ in range(2):
   pg.click('#compare');pg.wait_for_function("v.readyState>=2 && !v.seeking");assert abs(pg.evaluate('v.currentTime')-t)<.03
   print(pg.evaluate('[v.currentSrc,v.currentTime]'))
  pg.screenshot(path='verification/reports/liveqa.png')
 finally:
  b.close()
  for f in [out/'意见'/(uid+'.json'),out/'versions'/(uid+'.mp4')]:
   if f.exists():f.unlink()
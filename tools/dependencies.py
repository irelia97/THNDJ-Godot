"""Inventory command sites without executing Ruby or loading native libraries."""
from src import *
def pages():
 for i in sorted(core|{1,29,30,31,32,33}):
  for e,event in mapdata(i)['events'].items():
   for j,page in enumerate(event['pages'],1):
    yield f'{i:03}/{e}/{j}',page['list']
 for i,c in enumerate(db('CommonEvents')):
  if c:yield f'CommonEvents/{i}',c['list']
 for i,t in enumerate(db('Troops')):
  if t:
   for j,page in enumerate(t['pages'],1):yield f'Troops/{i}/{j}',page['list']
with open('verification/reports/事件指令位置.csv','w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f);w.writerow(['位置','指令下标','编号','缩进','参数'])
 for key,commands in pages():
  for pos,c in enumerate(commands):
   w.writerow([key,pos,c['code'],c['indent'],json.dumps(c['parameters'],ensure_ascii=False,separators=(',',':'))])
with open('verification/reports/脚本依赖.csv','w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f);w.writerow(['脚本','行号','引用候选'])
 for n in paths:
  if not n.startswith(('脚本文本/','scripts/')):continue
  raw=read(n)
  try:s=raw.decode('utf8')
  except UnicodeDecodeError:s=raw.decode('gb18030','replace')
  for j,line in enumerate(s.splitlines(),1):
   if re.search(r'Win32API|\.dll|\.swf|flash|\b(?:load|require)\b',line,re.I):w.writerow([n,j,line.strip()])

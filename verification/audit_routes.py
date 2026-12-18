from pathlib import Path
import json
import sys,os
sys.path.insert(0,str(Path("../MOD_8.13fix研究").resolve()))
import modbase as m
m.game=Path(os.environ.get("TH_MOD","../东方年代记1.05 mod_8.13fix"))
def event(a,i,p):return m.normalize(m.marshal("Map%03d"%a))["events"][str(i)]["pages"][p-1]["list"]

r=json.load(open("assets/game.json",encoding="utf8"))["route"]
tr=json.load(open("assets/transfers.json",encoding="utf8"))
import csv
rows=[]
for i,t in enumerate(r):
 a,b,c=map(int,t[5].split('/'));page=m.normalize(m.marshal('Map%03d'%a))['events'][str(b)]['pages'][c-1];ls=page['list']
 ops={int(x[0]):(ix,x) for ix,xx in t[7].items() for x in xx}

 routes=steps=0
 transfers=[]
 for j,c in enumerate(ls):
  code=c['code'];args=c["parameters"]
  if code==201:
   assert args[0]==0
   transfers.append(str(j)+" → "+str(args[1:5]))
   if j in ops:assert ops[j][1][1:3]==[201,args]
   else:assert tr[t[5]]==args[1:5]
  if code in [202,203,209,210]:
   ix,x=ops[j]
   assert code==x[1],(i,j)
   if code!=209:
    assert args==x[2],(i,j,args,x[2])
    continue
   routes+=1
   who,path=args
   actor,moves,skip=x[2]
   assert actor==who and bool(path["skippable"])==skip and len(path["list"])==len(moves)
   for a,b in zip(path["list"],moves):
    assert a["code"]==b[0]
    if b[0] not in [41,44]:assert a["parameters"]==b[1]
    if who==-1 and 1<=b[0]<=14:steps+=1
 rows.append([i,t[5],t[1],["确认","玩家接触","事件接触","自动执行","并行"][page["trigger"]],routes,steps," / ".join(transfers) or "无"])
with open("verification/reports/第一章走位与转场核对.csv","w",encoding="utf-8-sig",newline="") as out:
 w=csv.writer(out);w.writerow(["序号","MOD 事件页","场景","触发方式","移动路线数","玩家移动指令数","201 指令序号 → 地图、X、Y、朝向"]);w.writerows(rows)
print(len(rows),sum(x[3]=="自动执行" for x in rows),sum(x[4] for x in rows),sum(x[5] for x in rows))
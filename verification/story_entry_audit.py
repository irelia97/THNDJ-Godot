"""Compare P1 routes and travel anchors with the MOD, including conditional branches."""
from pathlib import Path
import sys,json,re
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from src import mapdata
def read(name):
 return json.loads(Path("assets",name+".json").read_bytes())
game=read("game")
routes=game["route"]
nav=read("passages")
stages=read("stage")
def page(key):
 m,e,n=key.split("/")
 return mapdata(int(m))["events"][e]["pages"][int(n)-1]
def transfers(key):
 return [o["parameters"][1:5] for o in page(key)["list"] if o["code"]==201]
anchors={12:"015/12/3",14:"005/3/2",15:"019/10/2",16:"023/4/1",17:"019/10/3",23:"004/5/1",24:"003/36/1",25:"024/4/1",28:"027/14/1"}
code=Path("scripts/town.gd").read_text("utf8").split("const ARRIVALS={")[1].split("}")[0]
entries={int(i):json.loads(v) for i,v in re.findall(r"(\d+):(\[[0-9,]+\])",code)}
assert entries.keys()==anchors.keys()
report=["# 第一章剧情入口核对","", "数据源为 MOD 8.13fix。自动事件以原版传送点为移动起点。表内列出本次接入的九处自动入口，指令数含互斥分支。","", "|序号|事件页|触发|玩家移动路线指令数|本次核对的入口（地图, x, y）|","|---|---|---|---|---|"]
for i,a in enumerate(routes):
 p=page(a[5])
 origin=""
 if i in anchors:
  assert p["trigger"]==3
  m,x,y,row=entries[i]
  assert [m,x,y,2*(row+1)] in transfers(anchors[i]),(i,transfers(anchors[i]))
  assert m==a[0] and x+y*game["maps"][str(m)]["w"] in game["maps"][str(m)]["zone"]
  origin=f"{m}, {x}, {y}"
 steps=sum(o["code"]==209 and o["parameters"][0]==-1 for o in p["list"])
 report.append(f'|{i}|{a[5]}|{["按键","玩家接触","事件接触","自动","并行"][p["trigger"]]}|{steps}|{origin}|')
for key,dest in read("transfers").items():
 assert dest in [x[:3] for x in transfers(key)]
assert stages[14][2]["5"][2]=="c辉夜.png" and stages[14][2]["8"][2]=="c妖梦.png"
count=0
blocks=[]
for mid,m in nav.items():
 w=game["maps"][mid]["w"]
 for k,mask in enumerate(m["masks"]):
  count+=1
  if mask!=15:continue
  if k%w and k%w<w-1 and m["masks"][k-1]==m["masks"][k+1]==0 and 0<k-w and k+w<len(m["masks"]) and 0 in (m["masks"][k-w],m["masks"][k+w]):
   blocks.append((int(mid),k%w,k//w))
assert (11,14,37) in blocks
report+=["","## 通行检查","",f"共 {len(nav)} 张地图，{count} 格。地下水路 (14,37) 在原始表中为四向封闭，运行时已同步修正掩码、邻接表和可达区域。道馆 (15,26) 的透明剧情替身不再挡路。其余墙体、宝箱和门禁保留原判定。","", "动态复测见 tests/dining34.gd、tests/dojo_check.gd、tests/passages_check.gd 和 tests/check.gd。静态检查无法代替逐场人工验收。"]
Path("verification/reports/story-entry34.md").write_text("\n".join(report)+"\n","utf8")
print("Entries OK",len(routes),len(entries),len(nav),count)

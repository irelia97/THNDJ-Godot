extends RefCounted

# MOD 113: equipment id -> common event, interval, first battle turn, visible effect.
const PERIODIC={
 80:[511,5,1,"获得精神集中、稳固"],
 84:[512,5,1,"已有梦违境界延长 5 回合"],
 85:[513,4,1,"行动条 +50%（时停除外）","莲子"],
 86:[125,7,1,"物防 +25%（7 回合）"],
 92:[92,8,2,"红莲"],
 99:[65,8,1,"随机七耀境界"],
 100:[68,9,1,"速度增强"],
 103:[74,1,1,"体力 +500、灵力 +300"],
 119:[76,6,1,"酒醉"],
 120:[70,5,1,"魔御增强，衣玖另获神速"],
 121:[91,7,1,"行动条 +100%（时停除外）"],
 123:[93,8,1,"魔法增强"],
 138:[92,7,1,"红莲"]
}

static func hint(id):
 var row=PERIODIC.get(int(id))
 if row==null:return ""
 var cycle="每次行动后" if row[1]==1 else "每%d回合行动后"%row[1]
 if row[1]>1:cycle=("首回合起，" if row[2]==1 else "第%d回合起，"%row[2])+cycle
 return ("仅%s佩戴时，"%row[4] if row.size()>4 else "")+cycle+row[3]

static func after_action(b,u):
 if not u.actor or u.hp<=0 or b.ai.restriction(u)>=4:return
 for id in u.get("gear_events",[]):
  var row=PERIODIC[int(id)]
  var turn=int(b.state.round_no)
  if turn<row[2]:continue
  var due=1+int((turn-row[2])/row[1])
  var key=str(int(id))
  if not u.has("gear_triggered"):u.gear_triggered={}
  if u.gear_triggered.get(key,0)>=due:continue
  u.gear_triggered[key]=due
  match row[0]:
   511:
    b.ai.add_state(u,28)
    b.ai.add_state(u,221)
   512:
    if u.effects.has("173"):u.effects["173"]+=5
   513:
    if u.id==8 and not u.effects.has("135"):u.at+=.5*b.state.maxat
   125:b.ai.add_state(u,13)
   92:b.ai.add_state(u,29)
   65:
    var roll=1+b.F.draw(7,b.ai.tape)
    b.state.variables["150"]=roll
    b.ai.add_state(u,28+roll)
   68:b.ai.add_state(u,17)
   74:
    u.hp=mini(u.maxhp,u.hp+500)
    u.sp=mini(u.maxsp,u.sp+300)
   76:b.ai.add_state(u,120)
   70:
    b.ai.add_state(u,15)
    if u.id==7:b.ai.add_state(u,54)
   91:
    if not u.effects.has("135"):u.at+=b.state.maxat
   93:b.ai.add_state(u,12)

extends SceneTree
const F=preload("res://scripts/formula.gd")
func _initialize():
 var oracle=JSON.parse_string(FileAccess.get_file_as_string("res://verification/reference.json"))
 var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat.json"))
 var curve=F.exp_list(50,50,99)
 var failures=0
 var misses=0
 var crits=0
 for i in range(1,100):
  if curve[i]!=oracle[0][i-1] or F.level(curve[i],curve)!=i:failures+=1
 for n in oracle[1].size():
  var v=oracle[1][n]
  var x=v[0]
  var actor=n%2==0
  var a={"actor":actor,"id":n%5+1,"level":x[0],"atk":x[1],"str":x[2],"dex":x[3],"agi":x[4],"int":x[5],"mult":2.8,"weapon_id":x[15],"talents":{"炽热御制":x[13],"护体溶解":x[14]},"can_use_talent":true,"effects":{},"eva":x[16]}
  var e={"actor":not actor,"pdef":x[6],"mdef":x[7]}
  var s={"power":x[8],"atk_f":x[9],"pdef_f":100,"mdef_f":50,"str_f":40,"dex_f":10,"agi_f":35,"int_f":75,"sp_cost":100,"all_sp":true,"upgrade":[[],[53,80,50],[-15,35,25]][int(x[18])]}
  for key in x[19]:a.effects[str(int(key))]=0
  e.effects={}
  e.element_ranks=[3,3,3,3,3,3,3,3,3,2,3,2,3,2,3,3,3,3]
  s.element_set=x[20]
  var actual=[F.normal(a,e,a.level,x[10]),F.skill(a,e,s,a.level,x[11],x[10],db),F.cost(s,actor,a.level,x[11],x[11]*3),F.critical_rate(a),F.evade(a,x[17]),F.xp_award(a.level,x[12],133)]
  for j in actual.size():
   if abs(actual[j]-v[1][j])>1e-9:
    failures+=1
    if failures<=5:print("case ",n," field ",j," actual ",actual[j]," expected ",v[1][j])
  a.effects={}
  for key in x[21]+x[23]:a.effects[str(int(key))]=0
  for key in x[22]+x[24]:e.effects[str(int(key))]=0
  a.hp=x[25]
  a.maxhp=1000
  e.level=x[12]
  e.agi=x[4]
  e.eva=x[16]
  e.guard=x[26]==1
  s.hit=x[27]
  s.variance=x[28]
  s.eva_f=x[17]
  a.element_set=[]
  s.id=x[30]
  a.talents.merge({"熔岩之怒":x[31],"愤怒爆焰":x[31],"不朽灭罪":x[31],"潮汐法力":x[32],"星辰坠落":x[33],"星空专注":x[32],"幻想光波":x[33]})
  for key in x[34]:a.effects[str(int(key))]=x[35]
  for j in 2:
   var ref=v[2][j]
   var result={}
   var tape=ref[0].duplicate()
   var roll=F.resolve(a,e,null if j==0 else s,actual[j],db,result,tape)
   e.hp=10000
   e.maxhp=10000
   e.sp=290
   e.maxsp=500
   var amount=0
   if roll!=null:
    amount=F.apply_damage(e,F.hp_factor(a,F.portion(roll,x[29]),db),0)
   else:misses+=1
   if result.has("critical"):crits+=1
   if not tape.is_empty() or (roll!=null)!=ref[1] or result.has("critical")!=ref[2] or (roll!=null and abs(roll-ref[3])>1e-9) or amount!=ref[4][0] or e.sp!=ref[4][1]:
    failures+=1
    if failures<=5:print("replay ",n," ",j," got ",[roll,result,amount,e.sp]," expected ",ref)
 for row in oracle[2]:
  var group=row[0].map(func(pair):return {"hp":int(pair[0]),"maxhp":int(pair[1])})
  var tape=row[2].duplicate()
  var parts=F.distribute(group,row[1],tape)
  if not tape.is_empty():failures+=1
  for i in parts.size():
   if abs(parts[i]-row[3][i])>1e-9:failures+=1
 for row in oracle[3]:
  var x=row[0]
  var u={"hp":x[0],"sp":x[1],"maxhp":x[2],"maxsp":x[3],"level":x[4]}
  var rest=F.after_battle(u,u)
  if rest[0]!=row[1][0] or rest[1]!=row[1][1]:failures+=1
 for row in oracle[4]:
  var x=row[0]
  var user={"effects":{},"level":x[3],"atk":x[4]}
  var target={"effects":{},"maxhp":x[5],"maxsp":500,"guard":x[7]}
  for id in x[1]:user.effects[str(int(id))]=0
  for id in x[2]:target.effects[str(int(id))]=0
  var values=F.remedy(user,target,db.remedies[str(int(x[0]))],x[6])
  if values[0]!=row[1][0] or values[1]!=row[1][1]:failures+=1
 for x in oracle[5]:
  if F.food_gain(x[0],x[1],x[2])!=x[3]:failures+=1
 for x in oracle[6]:
  var unit={"actor":x[0],"id":x[1],"dex":x[2],"hp":x[3]}
  if F.counter_ready(unit,x[4],x[5])!=x[6] or F.refreshed_at(x[7],8000)!=x[8]:failures+=1
 var ai=preload("res://scripts/enemy.gd").new()
 ai.db=db
 var templates={}
 for group in db.groups.values():
  for unit in group:templates[str(int(unit.id))]=unit
 for x in oracle[7]:
  var mob=templates[x[0]].duplicate(true)
  mob.hp=x[1]
  mob.maxhp=100
  mob.sp=x[2]
  mob.performed={}
  mob.effects={"2":1} if x[3]==4 else ({"5":1} if x[3]==1 else {})
  var flags={}
  for action in mob.actions:flags[str(int(action.condition_switch_id))]=int(x[4])
  for trial in x[7]:
   var tape=trial[0].duplicate()
   var choice=ai.choose(mob,int(x[6]),x[5],0,flags,tape)
   var got=[] if choice==null else [choice.kind,choice.basic,choice.skill_id]
   var expected={}
   for pair in trial[2]:expected[str(int(pair[0]))]=int(pair[1])
   if not tape.is_empty() or got!=trial[1] or mob.performed!=expected:
    failures+=1
    if failures<5:print("AI ",x[0]," ",got," expected ",trial[1]," ",mob.performed," ",expected)
 for row in oracle[8]:
  var x=row[0]
  var user={"actor":true,"level":10,"atk":x[1],"hp":x[2],"maxhp":5000,"maxsp":500,"str":x[3],"int":x[4],"agi":x[5],"dex":x[6],"effects":{"122":1} if x[11] else {}}
  var ranks=[]
  ranks.resize(30)
  ranks.fill(3)
  var target={"effects":{},"element_ranks":ranks,"pdef":x[7],"mdef":x[8],"sp":x[9],"maxsp":500}
  var damage=preload("res://scripts/special.gd").adjust(user,target,db.skills[str(int(x[0]))],x[10],db,0)
  if int(damage)!=row[1][0] or target.sp!=row[1][1]:
   failures+=1
   if failures<4:print("Special ",x," ",damage," ",target.sp," expected ",row[1])
 for row in oracle[9]:
  var x=row[0]
  var u={"limits":[x[0],x[1]],"maxhp":x[0],"maxsp":x[1],"hp":x[2],"sp":x[3],"effects":{},"raw":{},"can_use_talent":true,"talents":{"生存法则":x[5],"符力掌握":x[6]}}
  u.effects[str(int(x[4]))]=1
  ai.recalc(u)
  var result=[u.maxhp,u.maxsp,u.hp,u.sp]
  for i in 4:
   if result[i]!=row[1][i]:
    failures+=1
    if failures<4:print("Limit ",x," ",result," expected ",row[1])
 print("HP/SP limits ",oracle[9].size())
 print("Special damage ",oracle[8].size())
 print("Counter and AT ",oracle[6].size()," AI choices ",oracle[7].size()*3)
 print("Remedies ",oracle[4].size()," food ",oracle[5].size())
 print("Soul link ",oracle[2].size()," recovery ",oracle[3].size())
 print("Replays ",oracle[1].size()*2," misses ",misses," critical ",crits)
 print("CRuby vs Godot: ",oracle[1].size()*6," values + 99 levels, differences=",failures)
 quit(int(failures>0))

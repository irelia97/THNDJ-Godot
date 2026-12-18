extends RefCounted
# JSON numbers load as floats. Array membership is type sensitive.
static func has_id(values,id):
 return values.has(int(id)) or values.has(float(id))

# RPG Maker XP uses floor division for signed integers.
static func div_floor(a,b):
 assert(b>0)
 var n=int(a)
 var d=int(b)
 return n/d-int(n<0 and n%d!=0)

# 143:52-65, 145:76-104
static func exp_list(basis,inflation,cap):
 var xp=[0,0]
 var exponent=2.4+inflation/100.0
 for i in range(2,cap+1):
  xp.append(xp[-1]+int(basis*pow(i+3,exponent)/pow(5,exponent)))
 return xp

static func level(xp,curve):
 return curve.bsearch(clampi(xp,0,9999999),false)-1

# 253:237, 254:12, 259:37, 261:24
static func defenses(a,e):
 var p=0.
 var m=0.
 if a.get("actor",false) and (a.get("can_use_talent",false) or a.get("is_talent_actor",false)):
  p-=.1*a.talents.get("炽热御制",0)
  m-=.1*a.talents.get("护体溶解",0)
  if a.weapon_id==154:
   p-=.5
   m-=.5
 return [roundi(e.pdef*(1+p)),roundi(e.mdef*(1+m))]

# 134:65-106. Negative thresholds test story progress, not level.
static func upgrade(s,actor,lv,progress,column):
 var u=s.upgrade
 if u.is_empty():return 0
 var by_level=actor and u[0]>=0
 if (lv if by_level else progress)<abs(u[0]):return 0
 return int(u[column]) if column<u.size() else 0

static func cost(s,actor,lv,progress,sp):
 var amount=int(s.sp_cost)+upgrade(s,actor,lv,progress,2)
 if s.get("all_sp",false):amount=maxi(amount,roundi(sp))
 return amount

# 101:673-702, 753. Factor is the resolved attribute percentage.
static func skill(a,e,s,lv,progress,factor,db):
 var power=int(s.power)+upgrade(s,a.get("actor",true),lv,progress,1)
 # RGSS 115:20-35 clones the skill before 134:65 applies the upgrade again.
 if e.has("combo"):
  if e.combo>0:power*=1.+div_floor(e.combo,2)*.01
  power+=upgrade(s,a.get("actor",true),lv,progress,1)
 power+=div_floor(abs(a.atk)*s.atk_f,100)*signi(power)
 if power>0:
  var defense=defenses(a,e)
  power-=div_floor(defense[0]*s.pdef_f,200)
  power-=div_floor(defense[1]*s.mdef_f,200)
  power=max(power,4)
 var rate=20
 for k in ["str","dex","agi","int"]:rate+=div_floor(a[k]*s[k+"_f"],100)
 # 101:700-753, 103:1089-1100
 var raw=(div_floor(power*rate,20) if typeof(power)==TYPE_INT else power*rate/20.)*int(factor)
 var ids=[]
 for id in s.element_set:
  if id>8:break
  ids.append(str(int(id)))
 if ids.is_empty():ids.append("0")
 var best=null
 for key in db.element_bonus:
  if not a.effects.has(key):continue
  for id in ids:
   if db.element_bonus[key].has(id):
    var val=raw*db.element_bonus[key][id]
    if best==null or abs(val)>abs(best):best=val
 if best!=null:raw=best
 var bonus=0
 for key in db.weak_bonus:
  if not a.effects.has(key):continue
  for id in db.weak_bonus[key]:
   if element_rate(e,int(id),db.states)>100:bonus+=db.weak_bonus[key][id]-1
 raw*=1+bonus
 return div_floor(raw,100) if typeof(raw)==TYPE_INT else raw/100.

# 101:446-474
static func normal(a,e,lv,factor):
 var defense=defenses(a,e)
 var atk=a.atk
 if a.actor:
  var correction=maxf(0.,4.699e-6*pow(lv,3)-.0002431*pow(lv,2)+.008369*lv+.9918-1)
  atk=roundi(atk*(a.mult+correction))
 var w=.0 if e.actor else .5
 var power=maxf(4,atk-(defense[0]+defense[1]*w)/(1.+w)/2.)
 var stat=1.5*(a.str+a.int*.5)/1.5 if a.actor else a.str
 return div_floor(int(power*(20+stat)/20.)*factor,100)

# 012:12-82, 015:127, 016:607, 253, 254, 259.
static func element_rate(e,id,states):
 var value=[0,200,150,100,50,0,-100][int(e.element_ranks[id])]
 for key in e.effects:
  var st=int(key)
  if (st==22 and id==1) or (st==158 and id>=1 and id<=7):value=200
  if (st==23 and id==5) or (st==36 and id==4) or (st>=231 and st<=237 and id==st-230):value=-100
 if id==5 and e.effects.has("149"):value=maxi(100,value)
 if id==1 and e.effects.has("100"):value=-100
 if id==13 and e.effects.has("98"):value=200
 for guards in e.get("armor_guards",[]):
  if has_id(guards,id):value=div_floor(value,2)
 for key in e.effects:
  if has_id(states[key].guard_element_set,id):value=div_floor(value,2)
 return value

# 119:28-64
static func elements(e,ids,states):
 if e.effects.has("239") and not ids.any(func(i):return i>=1 and i<=8):return -100
 var result=100.
 var absorb=false
 for id in ids:
  if id>17:continue
  var rate=element_rate(e,int(id),states)
  absorb=absorb or rate<0
  result*=rate/100.
 return int(-abs(result) if absorb else result)

static func max_at(actors,followers,speed):
 var total=0
 for unit in actors+followers:total+=int(unit.agi)
 return div_floor(total*speed,actors.size())

# 101:298-323, 373-398
static func critical_rate(a,combo=0):
 var rate=20*pow(a.dex/4000.,.8)
 if a.actor:
  if a.level>30:rate-=1.1*.1*(a.level-30)
 else:rate/=6.
 rate=maxf(0.,rate*.1-combo*.08)*100+5
 if a.actor and int(a.id) not in [1,2,3,4]:rate+=5
 return rate

static func evade(e,eva_f):
 var base=e.eva*(eva_f/100.)/2.
 var extra=e.agi/25./(1 if e.actor else 4)
 if e.actor:
  var remain=93-base
  extra=maxi(0,roundi(remain*pow(atan((e.agi-750)/570.118)/3.14159+.5,1.677))) if remain>0 else 0
 return minf(base+extra,93)+(10 if e.effects.has("54") else 0)

# 132: exp_deteriorated
static func xp_award(lv,enemy_lv,xp):
 if lv>=enemy_lv+25:return roundi(minf(1,xp))
 if lv>enemy_lv:xp*=1-.04*(lv-enemy_lv)
 return roundi(xp)

static func accuracy_value(a,states):
 var accuracy=92.
 for key in a.effects:
  var st=states[key]
  var rate=st.hit_rate
  if "b" in st.options and a.effects[key]>=0:rate=(rate-100)*(a.effects[key]+1)+100
  accuracy*=rate/100.
 accuracy=roundi(accuracy)
 return accuracy

static func skill_accuracy(a,s,accuracy):
 var hit=s.hit+a.dex/50.
 if a.actor and (a.get("can_use_talent",false) or a.get("is_talent_actor",false)):
  if int(s.get("id",0)) in [2,12]:hit+=25*a.talents.get("不朽灭罪",0)
  hit+=5*a.talents.get("星空专注",0)+9*a.talents.get("幻想光波",0)+a.effects.get("173",0)
 return hit*(accuracy/92.)

static func hit_rate(a,e,s,damage,states):
 var accuracy=accuracy_value(a,states)
 if damage<0 or e.effects.keys().any(func(k):return states[k].cant_evade):return 100.
 if s==null:return accuracy
 var target=e.duplicate()
 for key in e.effects:
  var st=states[key]
  target.eva+=st.eva*(e.effects[key]+1 if "b" in st.options and e.effects[key]>=0 else 1)
 return maxf(0.,skill_accuracy(a,s,accuracy)-evade(target,s.eva_f))

static func critical(a,e,s,db):
 var rate=critical_rate(a,a.get("bowl_combo",0))
 var mult=1.5+a.dex*.002
 if a.actor and (a.get("can_use_talent",false) or a.get("is_talent_actor",false)):
  var elements=a.element_set if s==null else s.element_set
  if has_id(elements,1):
   rate+=5*a.talents.get("熔岩之怒",0)
   mult+=.1*a.talents.get("愤怒爆焰",0)
  rate+=2*a.talents.get("潮汐法力",0)
  rate+=2*a.effects["91"] if a.effects.has("91") else a.effects.get("90",0)
  if s!=null and s.get("id",0)==20 and a.effects.has("92"):
   rate+=a.star_bonus if a.get("star_bonus",0)>0 else 25
  rate+=a.effects.get("173",0)
  mult+=.1*a.effects.get("230",0)
 for key in db.critical:
  if a.effects.has(key):
   rate+=db.critical[key][0]
   mult+=db.critical[key][1]
 if a.effects.has("21"):rate=100
 rate=maxf(0,rate)
 if s==null and a.actor and int(a.id) not in [1,2,3,4]:rate+=5
 for key in db.received:
  if e.effects.has(key):rate=maxf(0,rate+db.received[key])
 if e.effects.has("999"):rate=0
 mult=maxf(1.5,mult-a.get("bowl_combo",0)*.8)
 return [rate,mult]

# Replay captures exact Ruby rand bounds as well as draws.
static func draw(bound,tape):
 if tape==null:return randi_range(0,bound-1)
 assert(not tape.is_empty(),"Missing roll for "+str(bound))
 var pair=tape.pop_front()
 assert(pair[0]==bound and pair[1]>=0 and pair[1]<bound,str([pair,bound]))
 return int(pair[1])

static func resolve(a,e,s,base,db,result,tape=null):
 var hit=hit_rate(a,e,s,base,db.states)
 if has_id((a if s==null else s).element_set,db.ignore_evade):hit=100
 if draw(100,tape)>hit and not a.effects.has("28"):return null
 var damage=base
 if damage>0:
  if a.actor!=e.actor:
   var crit=critical(a,e,s,db)
   if draw(100,tape)<crit[0]:
    # 253:206-229 and 257:152-167, only draw on a successful critical.
    if a.actor and s!=null and a.get("can_use_talent",false) and has_id(s.element_set,6):
     var chance=10*a.talents.get("星辰坠落",0)
     if chance>0 and draw(100,tape)<chance:crit[1]*=2
    if not e.actor:crit[1]=maxf(1.5,crit[1]-e.level*.01)
    if e.get("weapon_id",0)==157:crit[1]=-2
    result.critical=crit[1]
    damage*=crit[1]
  if e.guard:damage/=2
 var variance=15 if s==null else int(s.variance)
 if variance>0 and damage!=0:
  var amp=max(1,abs(damage)*variance/100)
  damage+=draw(int(amp+1),tape)+draw(int(amp+1),tape)-amp
 return damage

static func portion(damage,weight):
 if typeof(damage)==TYPE_INT:return div_floor(damage*int(weight),20)
 return damage*weight/20.

# 120:590-608. First active state in script order wins.
static func hp_factor(a,damage,db):
 if damage<=0:return damage
 for key in db.hp_bonus:
  if not a.effects.has(key):continue
  var f=db.hp_bonus[key]
  var ratio=float(a.hp)/a.maxhp
  var bonus=ratio/.2*(f[0]-f[1])+f[1] if ratio<.2 else (ratio-1)*(f[0]-1)/(.2-1)+1
  return roundi(damage*bonus)
 return damage

static func apply_damage(target,damage,floor_hp):
 # 101:1241 converts after special modifiers, before mana shields.
 damage=int(damage)
 if damage>0:
  if target.effects.has("20"):target.sp=min(target.maxsp,target.sp+min(damage,target.sp))
  for key in ["37","43"]:
   if target.effects.has(key):
    var drain=min(target.sp,damage)
    target.sp-=drain
    damage-=drain
 target.hp=clampi(target.hp-damage,floor_hp,target.maxhp)
 return damage

# 132:292-307,348-360. 125:49-50 and 011:314-315 round the assigned values.
static func after_battle(actor,updated):
 if updated.level>actor.level:return [updated.maxhp,updated.maxsp]
 if actor.hp<=0:return [0,actor.sp]
 var percent=.5+.5*updated.level
 return [roundi(minf(updated.maxhp,actor.hp+updated.maxhp*percent/100)),roundi(minf(updated.maxsp,actor.sp+updated.maxsp*percent/100))]

# 101:177-237. The target is last and receives the rounding remainder.
static func distribute(group,damage,tape=null):
 var parts=[]
 var total=0
 for u in group:
  var weight=int(u.hp if damage>=0 else u.maxhp-u.hp)
  parts.append(weight)
  total+=weight
 var remaining=damage
 for i in group.size():
  parts[i]=floori(damage*parts[i]/float(total)) if total>0 else 0
  remaining-=parts[i]
 parts[-1]+=remaining
 if total>0 and damage>=0 and parts[-1]>=group[-1].hp:
  for i in group.size()-1:
   if draw(100,tape)>50:
    parts[-1]+=parts[i]
    parts[i]=0
 return parts

static func can_link(source,skill):
 return source.get("jumps",0)==0 and (skill==null or int(skill.scope) in [1,3,5,7,9,10,11])

static func pierces(a,source,db):
 return has_id(source.element_set,db.pierce_element) or db.pierce_states.any(func(id):return a.effects.has(str(int(id))))

static func polarity(a,e,value):
 if e.effects.has("199"):
  if a.effects.has("200") and e.effects.has("201"):return value
  if a.effects.has("201") and e.effects.has("200"):return value
  return abs(value)
 return value

# 101:1026-1091, for the 100%-hit, zero-variance remedies in combat_data.
static func remedy(user,target,obj,factor):
 var hp=div_floor((div_floor(target.maxhp*obj.recover_hp_rate,100)+obj.recover_hp)*factor,100)
 var sp=div_floor((div_floor(target.maxsp*obj.recover_sp_rate,100)+obj.recover_sp)*factor,100)
 if hp<0 and target.guard:hp=div_floor(hp,2)
 if user.effects.has("195"):
  hp=int(hp*maxf(1.,(1 if hp>0 else div_floor(user.level,2))*user.atk/100.))
  sp=int(sp*maxf(1.,user.atk/100.))
 return [-polarity(user,target,-hp),sp]

# 306:28-37, 101:1209-1213. Count includes the item being consumed.
static func food_gain(points,count,cycle):
 var percent=maxi(1,100-10*maxi(0,count-10-cycle))
 return maxi(1,roundi(1.*points*percent/100))

# 126:17-21,32-98. The caster replaces all reflected targets once.
static func reflected_targets(user,targets,skill,db):
 var magic=skill!=null and skill.int_f>skill.str_f
 if magic and has_id(skill.element_set,db.reflect_pierce):return targets
 var key=str(int(db.reflect_magic if magic else db.reflect_physical))
 var resolved=targets.duplicate()
 for unit in targets:
  if not unit.effects.has(key):continue
  var i=resolved.find_custom(func(u):return is_same(u,unit))
  if i>=0:resolved.remove_at(i)
  if not resolved.any(func(u):return is_same(u,user)):resolved.append(user)
 return resolved

static func counter_ready(unit,rate,roll):
 if unit.actor and unit.id==5:rate+=div_floor(unit.dex,50)
 return roll<rate and unit.hp>0

static func refreshed_at(at,maximum):
 return clampf(at-maximum,0,maximum)

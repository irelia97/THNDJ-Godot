extends RefCounted
const F=preload("res://scripts/formula.gd")

# Common events 19 and 42. Command 338 bypasses defenses and hit rolls.
static func detonate(b):
 var s=b.state
 if b.alive(s.foes).is_empty():return
 var level=int(s.variables.get("98",1))
 var true_form=false
 for u in s.team:
  if u.id==4 and not s.variables.has("98"):level=u.level
  if u.id==3:true_form=u.effects.has("100")
 var tier=clampi(int(level/10)-3,0,3)
 var damage=(tier+1)*50000+F.draw(50001,b.ai.tape)
 if true_form:damage*=s.team.size()
 damage*=maxi(1,int(s.variables.get("9",0)))
 s.variables["137"]=damage
 var at=b.next_tick()
 var sound=true
 for i in s.foes.size():
  var foe=s.foes[i]
  if foe.hp<=0:continue
  var old=foe.hp
  foe.hp=maxi(0,old-damage)
  b.queue_track(374,at,b.unit_fx_anchor(374,foe),true,sound,foe)
  sound=false
  b.events.append([i,at/40.,damage,foe.hp,old,0])
  b.hit_applied.emit(foe,foe.hp,0)
  b.knocked_out(foe)
 b.resolve_revivals()

# 120:500-514,650-663,692-698,714-734. The second base-power calculation
# uses unmodified defenses, not the talent-adjusted base in script 101.
static func adjust(user,target,skill,damage,db,progress):
 if skill==null:return damage
 var id=int(skill.id)
 if id==2 or id==35:
  var power=int(skill.power)+F.upgrade(skill,user.actor,user.level,progress,1)
  if id==2 and (damage<0 or not db.hp_bonus.keys().any(func(k):return user.effects.has(k))):
   var base=power+F.div_floor(user.atk*skill.atk_f,100)
   if base>0:base=maxi(0,base-F.div_floor(target.pdef*skill.pdef_f,200)-F.div_floor(target.mdef*skill.mdef_f,200))
   var rate=20
   for k in ["str","dex","agi","int"]:rate+=F.div_floor(user[k]*skill[k+"_f"],100)
   damage+=int((user.maxhp-user.hp)/float(user.maxhp)*F.div_floor(base*rate,20))
   damage*=F.div_floor(F.element_rate(target,21,db.states),100)
  if id==35:
   damage+=F.div_floor(user.maxsp*power,100)
   damage*=F.div_floor(F.element_rate(target,29,db.states),100)
 if skill.get("sp_percent",0)!=0:
  var spent=mini(target.sp,roundi(damage*float(skill.sp_percent)/100.))
  target.sp=clampi(target.sp-spent,0,target.maxsp)
  damage=roundi(damage*float(skill.hp_percent)/100.)
 if id==23 and user.can_use_talent:
  damage=roundi(damage*(1+dragon_bonus(user,false)))
 return damage

static func dragon_bonus(u,cast):
 if u.effects.has("465"):return u.effects["465"]*(-.05 if cast else .1)
 return u.effects.get("464",0)*(-.02 if cast else .05)

static func after(b,u,skill,targets,counts,critical):
 var s=b.state
 var slot=s.team.find_custom(func(unit):return is_same(unit,u))
 if slot<0:return
 match int(skill.common_event_id):
  43:
   if u.talents.get("灭罪极意伤",0)<=0:b.ai.add_state(u,50,true)
   elif not targets.is_empty() and targets[0].effects.has("22"):b.ai.add_state(u,127,true)
  130:
   var lv=u.talents.get("纳米灵能",0)
   if lv==1 or lv==2:b.ai.add_state(u,100+lv)
  495:
   s.variables["91"]=s.variables.get("91",0)+1
   if u.can_use_talent and not u.effects.has("464") and not u.effects.has("465"):
    var lv=u.talents.get("龙颈之玉",0)
    if lv>0:b.ai.add_state(u,464 if lv==1 else 465)
   var best=0
   for i in mini(8,s.foes.size()):
    var foe=s.foes[i]
    var j=targets.find_custom(func(t):return is_same(t,foe))
    best=maxi(best,4 if foe.hp<=0 else (counts[j] if j>=0 else 0))
   for key in ["464","465"]:
    if not u.effects.has(key):continue
    u.effects[key]=mini(10 if key=="464" else 20,u.effects[key]+best)
    if u.effects[key]>=10 and not F.has_id(u.skills,15):u.skills.append(15)
  498:
   for key in ["465","464"]:
    if not u.effects.has(key):continue
    u.effects[key]-=10
    if u.effects[key]<10:u.skills=u.skills.filter(func(n):return n!=15)
    if u.effects[key]==0:b.ai.remove_state(u,key)
  23:
   b.common(23,slot)
   var lv=u.talents.get("佛御石钵",0)
   var combo=int(u.get("bowl_combo",0))
   var cap=9999+(1+F.div_floor(u.level-50,10) if u.level>=50 else 0)
   u.bowl_combo=0
   if critical and u.can_use_talent and lv>0 and combo<cap and randi_range(0,99)<50*lv and u.sp>=b.cost(skill,u) and (b.ai.restriction(u)!=1 or skill.atk_f!=0):
    u.bowl_combo=combo+1
    var target=s.foes.find_custom(func(t):return is_same(t,targets[0]))
    if target>=0 and targets[0].hp>0:s.forced.append({"slot":slot,"skill":25,"enemy":target,"script":true})
  10,24,25,26,181,182:b.common(int(skill.common_event_id),slot)
  51:
   if u.talents.get("不屈信念",0)<=0:u.sp=0
  113:
   if u.talents.get("不朽的蓬莱人",0)>0:b.ai.add_state(u,61)
  64:
   if u.weapon_id==60:u.at+=s.maxat
   else:b.ai.add_state(u,61)

# Common events 237/238. Repeated polarity forces overload against that slot.
static func polarity_event(b,u,target,event):
 var mark=200 if event==237 else 201
 var opposite=401-mark
 if not is_same(target,u):
  if target.effects.has(str(mark)):
   var roster=b.state.team+b.state.foes
   var group=b.state.foes if u.actor else b.state.team
   var slot=roster.find_custom(func(m):return is_same(m,u))
   var index=group.find_custom(func(m):return is_same(m,target))
   if slot>=0 and index>=0:b.state.forced.append({"slot":slot,"enemy":index,"skill":927,"script":true})
  elif not target.effects.has(str(opposite)):b.ai.add_state(target,mark)
 b.ai.remove_state(u,str(mark+2))
 b.ai.add_state(u,opposite+2)

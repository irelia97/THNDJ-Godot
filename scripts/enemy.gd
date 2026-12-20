extends RefCounted
const F=preload("res://scripts/formula.gd")
var db
var tape=null
signal bomb_released
signal selected_action(kind,basic,skill,target)
func init_unit(a):
 a.effects={}
 a.combo=0
 a.combo_ticks=0
 for sid in db.innate.get(str(int(a.id)*(1 if a.actor else -1)),[]):a.effects[str(int(sid))]=-2
 a.limits=[a.maxhp,a.maxsp]
 a.raw={}
 for k in ["str","int","agi","dex","atk","pdef","mdef"]:a.raw[k]=a[k]
 a.performed={}
 a.sp=a.maxsp
func state_order(x,y):
 var first=db.states[x]
 var second=db.states[y]
 if first.rating!=second.rating:return first.rating>second.rating
 if first.restriction!=second.restriction:return first.restriction>second.restriction
 return int(x)<int(y)
func recalc(a):
 if a.effects.size()>1:
  var keys=a.effects.keys()
  keys.sort_custom(state_order)
  var sorted={}
  for k in keys:sorted[k]=a.effects[k]
  a.effects=sorted
 # 143, 133 and 113: recompute from base, round only on a limit change.
 if a.has("limits"):
  for i in 2:
   var stat=["hp","sp"][i]
   var key="max"+stat
   var value=a.limits[i]
   for st in a.effects:
    var d=db.states[st]
    var rate=d[key+"_rate"]
    if "b" in d.options and a.effects[st]>=0:rate=(rate-100)*(a.effects[st]+1)+100
    value*=rate/100.
   if a.get("can_use_talent",false) or a.get("is_talent_actor",false):
    value*=1+.15*a.get("talents",{}).get(["生存法则","符力掌握"][i],0)
   var limit=maxi(1-i,roundi(value))
   if a[key]!=limit:
    var low=1 if i==0 and a.hp>0 else 0
    a[stat]=clampi(F.div_floor(a[stat]*limit,maxi(1,a[key])),low,limit)
    a[key]=limit
 for key in a.raw:
  var value=a.raw[key]
  if key=="pdef" and a.actor:value+=F.div_floor(a.str,10)-F.div_floor(a.raw.str,10)
  if key=="mdef" and a.actor:value+=roundi(a.int/5.5)-roundi(a.raw.int/5.5)
  for st in a.effects:
   var d=db.states[st]
   var rate=d[key+"_rate"]
   if "b" in d.options and a.effects[st]>=0 and key!="pdef":rate=(rate-100)*(a.effects[st]+1)+100
   value*=rate/100.
  # 011 calls 253:328-397 on fractional defense. 143 truncates stats first.
  if key in ["pdef","mdef","atk"]:value=roundi(value)
  if key in ["pdef","mdef"] and value>0 and a.effects.has("246"):
   var ratio=a.hp/float(a.maxhp)
   value=roundi(value*(ratio/.2*(2-3.5)+3.5 if ratio<.2 else (ratio-1)/(-.8)+1))
  a[key]=clampi(value,1,99999) if key in ["str","agi","dex","int"] else int(value)
# 099:2774-2820: apply unconditional states immediately; roll the rest now.
func prepare_states(a,ids,self_added):
 var queued=[]
 for id in ids:
  if F.has_id(a.get("protected_states",[]),id):continue
  var key=str(int(id))
  var d=db.states[key]
  if d.nonresistance:
   add_state(a,id,self_added)
  elif not a.effects.has(key) or (a.effects[key]>=0 and a.effects[key]<d.hold_turn):
   if F.draw(100,tape)<[0,100,80,60,40,20,0][a.ranks[int(id)]] or F.has_id(d.guard_element_set,db.ignore_evade):queued.append(id)
 return queued
func remove_state(a,key,battle_end=false):
 if not a.effects.has(key) or a.effects[key]<0:return
 if db.states[key].zero_hp and a.hp==0:a.hp=1
 a.effects.erase(key)
 if key=="22":a.erase("curse_damage")
 if key=="49" and not battle_end:bomb_released.emit()
func remove_related(a,id):
 for other in db.states[str(int(id))].minus_state_set:
  if int(id) in [1,153]:
   if other==136 and a.get("weapon_id",0)==144:continue
   if other>=179 and other<=187 and a.get("weapon_id",0)==163:continue
  if id==27 and other==20 and a.get("can_use_talent",false) and a.talents.get("火鼠皮裘",0)>1:continue
  remove_state(a,str(int(other)))
func add_state(a,id,self_added=false):
 var key=str(int(id))
 var d=db.states[key]
 for existing in a.effects:
  if F.has_id(db.states[existing].minus_state_set,id) and not F.has_id(d.minus_state_set,int(existing)):return
 if d.zero_hp:
  a.hp=0
  return
 var fresh=not a.effects.has(key)
 if fresh and a.has("xufu_states"):a.xufu_states.erase(key)
 var duration=0 if "a" in d.options else int(d.hold_turn)
 a.effects[key]=duration+(a.effects.get(key,0) if "p" in d.options else 0)
 if fresh:
  for other in d.plus_state_set:
   if other!=id:add_state(a,other)
  if id==53 and a.get("weapon_id",0)==108:add_state(a,223)
  remove_related(a,id)
 if self_added and a.effects.get(key,-1)>=0:
  if not a.has("self_added"):a.self_added={}
  a.self_added[key]=true
 recalc(a)
func shock(a):
 var changed=false
 for key in a.effects.keys():
  if F.draw(100,tape)<db.states[key].shock_release_prob:
   remove_state(a,key)
   changed=true
 if changed:recalc(a)
func reduce_layers(a):
 for key in a.effects.keys():
  if a.effects[key]<0 or "d" not in db.states[key].options:continue
  if a.effects[key]>0:a.effects[key]-=1
  else:a.effects.erase(key)
 recalc(a)
func finish(a):
 if a.effects.keys().any(func(k):return db.states[k].slip_damage):
  var damage=F.div_floor(a.maxhp,20)
  if damage>0:
   var amp=maxi(1,F.div_floor(damage*15,100))
   a.hp=maxi(0,a.hp-damage-randi_range(0,amp)-randi_range(0,amp)+amp)
 for st in a.effects.keys():
  var d=db.states[st]
  if "z" in d.options and a.effects[st]==0:
   a.effects.erase(st)
   continue
  if "s" in d.options or a.effects[st]<0 or a.get("self_added",{}).has(st):continue
  if "a" in d.options:
   if a.effects[st]<d.hold_turn:a.effects[st]+=1
   elif F.draw(100,tape)<d.auto_release_prob and "o " not in d.options:a.effects.erase(st)
  elif a.effects[st]>0:a.effects[st]=max(0,a.effects[st]-1)
  elif F.draw(100,tape)<d.auto_release_prob:remove_state(a,st)
 a.erase("self_added")
 recalc(a)
func tags(a):
 var s=""
 for k in a.effects:s+=db.states[k].name+" "
 return s
func restriction(unit):
 var result=0
 for key in unit.effects:result=maxi(result,db.states[key].restriction)
 return result
func random_target(pool,rolls=null):
 var tickets=[]
 for unit in pool:
  if unit.hp<=0:continue
  for i in (4-int(unit.position) if unit.actor else 1):tickets.append(unit)
 return null if tickets.is_empty() else tickets[F.draw(tickets.size(),rolls)]
# 121/122. Among tied extrema, pick uniformly without formation weights.
func corrected_target(group,skill,original,tape=null):
 if not skill.has("correction"):return original
 var c=skill.correction
 if F.draw(100,tape)>=c[2]:return original
 var active=group.filter(func(u):return u.hp>0)
 if active.is_empty():return original
 var scores=active.map(func(u):return u[c[0]])
 var best=scores.max() if c[1] else scores.min()
 var tied=active.filter(func(u):return u[c[0]]==best)
 return tied[F.draw(tied.size(),tape)]
func choose(mob,round_no,lv,progress=0,flags={},tape=null):
 var limit=restriction(mob)
 if limit>1 or mob.hp<=0:return null
 var best=0
 var valid=[]
 for j in mob.actions.size():
  var a=mob.actions[j]
  if a.condition_level>lv or (a.condition_switch_id>0 and flags.get(str(int(a.condition_switch_id)),0)!=1) or mob.hp*100>mob.maxhp*a.condition_hp:continue
  var rating=int(a.rating)
  if a.kind==1:
   var skill=db.enemy_skills[str(int(a.skill_id))]
   if int(skill.occasion) not in [0,1] or (limit==1 and skill.atk_f==0):continue
   if mob.sp<F.cost(skill,false,mob.level,progress,mob.sp):continue
  var modifier=a.get("aist",[])
  if not modifier.is_empty() and mob.effects.has(str(int(modifier[0]))):rating=int(modifier[1])
  var first=int(a.condition_turn_a)
  var every=int(a.condition_turn_b)
  var due=0
  if first!=0 or every!=1:
   for t in round_no+1:
    if (every==0 and t==first) or (every>0 and t>=maxi(1,first) and (t-first)%every==0):due+=1
   if due<=mob.performed.get(str(j),0):continue
  valid.append([j,due,a,rating])
  best=maxi(best,rating)
 var weights=[]
 for v in valid:
  for n in maxi(0,v[3]-best+3):weights.append(v)
 if weights.is_empty():return null
 var pick=weights[F.draw(weights.size(),tape)]
 if pick[1]:mob.performed[str(pick[0])]=pick[1]
 return pick[2]
func cast_cost(mob,skill,group=[]):
 var rtp=skill.cast
 if mob.actor and mob.can_use_talent and skill.id==23:rtp=maxi(0,roundi(rtp*(1+preload("res://scripts/special.gd").dragon_bonus(mob,true))))
 for pair in [["63",.5],["21",.5],["255",.9],["144",0],["217",.5],["391",.5],["135",0],["427",.75],["177",1.5],["178",2]]:
  if mob.effects.has(pair[0]):rtp*=pair[1]
 for unit in group:
  if not unit.effects.has("124"):continue
  var extra=unit.int-300-unit.level*5
  if unit.hp>0 and extra>0:rtp=roundi(rtp*maxf(.5,(100-extra*1.846/unit.level)/100.))
  break
 return 0 if mob.get("weapon_id",0)==69 else maxf(0,rtp)
func begin_cast(b,unit,skill,action):
 var rtp=cast_cost(unit,skill,b.state.team if unit.actor else b.state.foes)*F.div_floor(b.state.maxat,100)
 if rtp<=0:return false
 unit.casting=action.duplicate()
 unit.rtp=rtp
 unit.rt=0
 return true
func run(b,mob):
 var party=b.alive(b.state.team)
 var target=party[0]
 mob.guard=false
 var action
 if mob.has("casting"):
  action=mob.casting
  var spell=db.enemy_skills[str(int(action.skill_id))]
  var pool=b.state.foes if int(spell.scope) in [3,7,10] else b.state.team
  target=b.alive(pool)[0]
  var slot=int(action.get("target_slot",-1))
  if slot>=0 and slot<pool.size() and pool[slot].hp>0:target=pool[slot]
  elif slot<0:
   for unit in pool:
    if unit.hp>0 and unit.id==action.get("target_id",0):target=unit
  mob.erase("casting")
 else:
  action=choose(mob,int(b.state.round_no),b.state.team.map(func(a):return a.level).max(),b.state.variables.get("25",0),b.state.flags,tape)
  if action!=null:
   var scope=int(db.enemy_skills[str(int(action.skill_id))].scope) if action.kind==1 else 1
   var pool=b.state.foes if scope in [3,7,10] else b.state.team
   target=random_target(pool,tape)
   action=action.duplicate()
   action.target_id=target.id
   action.target_slot=pool.find_custom(func(u):return is_same(u,target))
  if action!=null and action.kind==1:
   var spell=db.enemy_skills[str(int(action.skill_id))]
   selected_action.emit(action.kind,action.basic,action.skill_id,action.target_slot)
   if begin_cast(b,mob,spell,action):
    return b.g.texts.message("log/enemy_cast",{"skill":b.g.texts.text("enemy_skill/%d"%action.skill_id,spell.name)})
 if action==null:return b.g.texts.text("log/idle")
 if action.kind==0:
  selected_action.emit(action.kind,action.basic,action.skill_id,action.target_slot)
  if action.basic==1:
   mob.guard=true
   return b.g.texts.text("log/defend")
  if action.basic!=0:return b.g.texts.text("log/idle")
  var damage=b.sequence(mob,[target],null)[0]
  return b.g.texts.message("log/enemy_attack",{"target":b.g.texts.unit(target),"amount":damage})
 var skill=db.enemy_skills[str(int(action.skill_id))]
 mob.sp=maxi(0,mob.sp-b.cost(skill,mob))
 if action.skill_id==300:
  var fx=int(skill.animation2_id)
  var start=b.next_tick()
  var first=b.tracks.size()
  b.queue_track(fx,start,b.unit_fx_anchor(fx,mob),true,true,mob)
  b.lights.bind(b,first,mob,[mob],skill,start,0,0,[])
  if not b.g.hd.is_empty():b.hit_audio.bind(b,first,b.events.size(),skill,mob)
  b.motion.bind(b,first,b.tracks[first].get("light"))
  b.common(16,0)
  return b.g.texts.text("enemy_skill/%d"%action.skill_id,skill.name)
 var targets=[target]
 match int(skill.scope):
  2:targets=party
  4:targets=b.alive(b.state.foes)
  6:targets=b.state.foes
  7:targets=[mob]
  8:targets=b.alive(b.state.foes)+party
 var total=0
 for amount in b.sequence(mob,targets,skill):total+=amount
 var label=b.g.texts.text("enemy_skill/%d"%action.skill_id,skill.name)
 return b.g.texts.message("log/enemy_skill",{"skill":label,"amount":total}) if total else label

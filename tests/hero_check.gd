extends SceneTree
func _initialize():
 run.call_deferred()
func confirm_intro(g):
 # A title earned during the preceding encounter can still own Enter.
 for i in 60:
  if not g.hud.achievement_visible():break
  g._process(.3)
  g.key(KEY_ENTER)
 assert(not g.hud.achievement_visible())
 g.key(KEY_ENTER)

func run():
 seed(813)
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.muted=true
 g.SAVE="user://hero_test.json"
 var b=g.combat
 for hero in [0,1]:
  b.reset()
  g.town.init_state()
  b.state.flags["711"]=hero
  b.state.xp=20000
  for t in [17,20,27]:
   g.enter({17:15,20:19,27:28}[t])
   if t!=20:g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
   if t==20:
    b.state.variables["25"]=17
    g.load_map(11,5,40)
    var fish=g.events.field.filter(func(o):return o[1].key=="Map011/28/1")
    assert(fish.size()==1)
    g.events.challenge(fish[0])
    assert(not g.events.can_escape())
   else:g.fight()
   var s=b.state
   var e=s.foes[0]
   assert((g.events.scene!="")==bool(hero))
   if hero:confirm_intro(g)
   assert(g.events.scene=="")
   if t==17:
    var a=s.team[0]
    assert(e.effects.has("451")==bool(hero))
    assert(b.counter(a,e,100,50)==0)
    assert((b.counter(a,e,100,49)>0)==bool(hero))
   if t==20:
    assert(not e.effects.has("239"))
    s.round_no=2
    b.hero_turn()
    assert(b.absorbs(e,[])==bool(hero))
    assert(not b.absorbs(e,[8]))
    b.ai.finish(e)
    assert(not b.absorbs(e,[]))
    s.round_no=4
    b.hero_turn()
    assert(b.absorbs(e,[9])==bool(hero))
   if t==27:
    assert(e.effects.has("63")==bool(hero))
    for id in ["330","331","332","333"]:
     var spell=b.db.enemy_skills[id]
     assert(b.ai.cast_cost(e,spell)==spell.cast*(.5 if hero else 1.))
    e.erase("casting")
    e.actions=e.actions.filter(func(x):return x.skill_id==331)
    e.at=s.maxat
    b.ai.run(b,e)
    assert(e.has("casting") and e.at==s.maxat and e.rtp==int(s.maxat/100)*(25 if hero else 50))
    e.rt=e.rtp
    b.ai.run(b,e)
    assert(not e.has("casting"))
   for mob in s.foes:mob.hp=0
   b.complete_action(s.team[0])
   g.events.after()
   assert(g.events.outcome=="victory")
   b.complete_action(s.team[0])
   if t==20:
    g.events.finish()
    assert(s.variables["41"]==1 and s.titles["32"] and s.self_switches["011/28/A"]==1)
    g.load_map(11,5,40)
    assert(not g.events.field.any(func(o):return o[1].key=="Map011/28/1"))
   assert(s.loot.get("托帕碎屑",0)==hero*{17:1,20:2,27:4}[t])
  print("S711=",hero," rewards=",b.state.loot.get("托帕碎屑",0)," states, cast and duplicate check OK")
 for hero in [0,1]:
  for boundary in [false,true]:
   b.reset()
   g.enter(28)
   b.state.flags["711"]=hero
   b.state.xp=20000
   g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
   g.fight()
   if hero:confirm_intro(g)
   var t=b.state
   for actor in t.team:
    actor.hp=actor.maxhp
    actor.effects={}
   g.mode="battle"
   t.round_no=19
   t.flags["1"]=0
   t.moves=b.alive(t.team).size()-1 if boundary else 0
   for mob in t.foes:mob.hp=0
   b.complete_action(t.team[0])
   g.events.after()
   assert(t.round_no==(20 if boundary else 19))
   assert(g.events.outcome==("timeout" if boundary else "victory"))
   assert(t.loot.get("托帕碎屑",0)==hero*2)
   assert(t.flags["24"]==0)
 print("Troop 27 turn boundary model OK")
 var edge=JSON.parse_string(FileAccess.get_file_as_string("res://verification/edge27.json"))
 for case_id in edge:
  var sample=edge[case_id]
  b.reset()
  g.enter(28)
  var t=b.state
  t.flags["711"]=1
  t.flags["1"]=1
  t.variables["41"]=sample.start[1]
  t.loot["托帕碎屑"]=sample.start[2]
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
  b.start()
  t.round_no=19
  t.moves=int(sample.armed[2])
  t.variables["30"]=1
  t.foes[0].hp=sample.before[3]
  g.events.outcome=""
  b.complete_action(t.team[0],true)
  g.events.after()
  var expected=sample.result
  assert(g.events.outcome==("timeout" if expected[1]==1 else "victory"))
  assert(t.round_no==expected[2] and t.variables["30"]==expected[3])
  assert(t.variables["41"]==expected[4] and t.loot["托帕碎屑"]==expected[5])
  assert(bool(t.flags.get("18",0))==expected[6])
  assert(t.get("abort_page",false)==(expected[1]==1))
  print("RGSS edge ",case_id," OK")
 for result in ["timeout","defeat"]:
  b.reset()
  g.enter(28)
  b.state.flags["711"]=1
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
  g.fight()
  if result=="timeout":
   g.mode="battle"
   var s=b.state
   s.flags["1"]=0
   s.round_no=2
   var left=s.variables["30"]
   b.hero_turn()
   assert(s.variables["30"]==left)
   s.flags["1"]=1
   b.hero_turn()
   assert(s.variables["30"]==left-1 and s.flags["25"]==1)
   s.page_marks=JSON.parse_string(JSON.stringify(s.page_marks))
   b.hero_turn()
   assert(s.variables["30"]==left-1)
   s.variables["30"]=0
   s.round_no=3
   b.hero_turn()
   assert(s.variables["30"]==0)
   s.round_no=20
  else:g.mode="lost"
  g.events.after()
  assert(g.events.outcome==result and not b.state.loot.has("托帕碎屑"))
  if result=="timeout":
   assert(b.state.flags["24"]==0 and b.state.flags["18"]==1)
   var prior=b.state.variables["41"]
   g.events.after()
   assert(b.state.variables["41"]==prior)
  g.events.after()
  assert(g.events.outcome==result)
  g.ix=g.seq.find(g.item)+1
  g.commands()
  g.commands()
  assert(b.state.variables.get("41",0)==(1 if result=="timeout" else 0))
  assert(b.state.flags["18"]==0)
 print("Timeout and defeat OK")
 var s=b.state
 var u=s.team[0]
 var v=s.team[1]
 u.effects={"25":1,"152":2}
 u.hp=0
 b.knocked_out(u)
 b.resolve_revivals()
 assert(u.hp==u.maxhp and not u.effects.has("25") and u.effects.has("152"))
 u.hp=0
 b.knocked_out(u)
 b.resolve_revivals()
 assert(u.hp==1 and not u.effects.has("152"))
 u.hp=0
 b.knocked_out(u)
 assert(u.effects.has("1"))
 v.hp=v.maxhp
 v.effects={}
 assert(b.use_remedy(v,u,b.db.remedies["7"]))
 assert(u.hp>0 and not u.effects.has("1"))
 u.effects={"217":1}
 u.hp=u.maxhp
 b.settle(v,u,45,0)
 assert(u.hp==u.maxhp and is_equal_approx(u.effects["217"],.55))
 b.settle(v,u,80,0)
 assert(u.hp==u.maxhp-25 and not u.effects.has("217"))
 for cfg in b.db.counters.values():
  if cfg.size()>5 and cfg[5]!=null:assert(b.db.enemy_skills.has(str(int(cfg[5]))))
 u.effects={"99":1,"51":-2}
 b.ai.reduce_layers(u)
 assert(u.effects["99"]==0)
 b.ai.reduce_layers(u)
 b.ai.remove_state(u,"51")
 assert(not u.effects.has("99") and u.effects.has("51"))
 var pending=[]
 u.effects={"51":1,"169":2}
 b.register_counter(pending,s.foes[0],u,30)
 b.register_counter(pending,s.foes[0],u,40)
 assert(pending.size()==1 and pending[0].damage==70 and pending[0].key=="169")
 var enemy=s.foes[0]
 enemy.effects={}
 enemy.hp=enemy.maxhp
 u.casting={"command":1,"target":0}
 u.rt=17
 u.rtp=240
 var blocked=[]
 b.register_counter(blocked,enemy,u,20)
 assert(blocked.is_empty())
 u.effects={"243":1,"28":1}
 v.effects={"169":1}
 v.erase("casting")
 u.at=123
 s.moves=0
 var reverse=[]
 b.register_counter(reverse,enemy,v,10)
 b.register_counter(reverse,enemy,u,10)
 b.enqueue_counters(enemy,reverse)
 assert(s.forced.size()==2 and s.forced[0].slot==0 and s.forced[1].slot==1)
 s.forced=JSON.parse_string(JSON.stringify(s.forced))
 b.drain_forced()
 assert(s.forced.is_empty() and u.at==123 and u.rt==17 and u.rtp==240 and u.casting.command==1)
 assert(u.effects["243"]==1 and s.moves==2)
 u.erase("casting")
 var magic={"str_f":10,"int_f":20,"element_set":[]}
 v.effects={"161":1}
 enemy.effects={"161":1}
 var reflected=b.F.reflected_targets(u,[v,enemy],magic,b.db)
 assert(reflected.size()==1 and is_same(reflected[0],u))
 magic.element_set=[107.]
 assert(b.F.reflected_targets(u,[v,enemy],magic,b.db).size()==2)
 v.effects={"351":1}
 assert(is_same(b.F.reflected_targets(u,[v],null,b.db)[0],u))
 var fallen=enemy.duplicate(true)
 fallen.hp=0
 fallen.effects={"1":0}
 enemy.effects={"28":1}
 b.sequence(enemy,[fallen],b.db.enemy_skills["321"])
 assert(fallen.hp>0 and not fallen.effects.has("1"))
 print("Forced order, cast resume, reflection and target revival OK")
 assert(b.F.pierces(v,{"element_set":[75.]},b.db))
 assert(not b.F.can_link({"jumps":1},null))
 for m in s.team:
  m.effects={}
  m.hp=m.maxhp
 assert(b.use_remedy(u,u,b.db.remedies["109"]))
 for m in s.team:assert(m.effects.has("10"))
 s.variables["11"]=3
 s.bag[1]=101
 assert(b.gain("罐装黑咖啡",3,4)==1 and s.bag[1]==102)
 assert(b.gain("罐装黑咖啡",-200,4)==-102 and s.bag[1]==0)
 var previous=s.loot.get("口服青霉素",0)
 assert(b.gain("口服青霉素",200)==102-previous)
 s.gold=9999997
 assert(b.gain_gold(10)==2 and s.gold==9999999)
 assert(b.F.after_battle({"level":2,"hp":1,"sp":0},{"level":3,"maxhp":500,"maxsp":400})==[500,400])
 print("Revival, counter queue, food, inventory and level recovery OK")
 for actor_id in ["1","2","3","4","5"]:
  for pair in b.db.heroes[actor_id].learn:
   assert(b.db.skills.has(str(int(pair[1]))))
 v.effects={}
 v.hp=1
 v.sp=0
 v.talents={"纳米灵能":2,"龙颈之玉":2,"佛御石钵":2}
 v.can_use_talent=true
 b.sequence(v,[v],b.db.skills["22"])
 assert(v.hp==1 and v.sp>0 and v.effects.has("102"))
 enemy.hp=1000000
 enemy.maxhp=1000000
 enemy.limits[0]=enemy.maxhp
 enemy.effects={"22":3}
 enemy.element_ranks=enemy.element_ranks.duplicate()
 enemy.element_ranks[1]=3
 u.effects={"28":1}
 u.hp=u.maxhp
 u.sp=0
 var old=enemy.hp
 b.Special.after(b,u,b.db.skills["5"],[enemy],[1],false)
 assert(s.forced.size()==1)
 b.step_forced()
 assert(s.forced[0].skill==6 and enemy.effects.has("22"))
 s.forced=JSON.parse_string(JSON.stringify(s.forced))
 b.step_forced()
 assert(enemy.effects.has("22") and enemy.hp<old)
 b.step_forced()
 assert(s.forced[0].skill==35 and not enemy.effects.has("22"))
 b.drain_forced()
 assert(enemy.hp<old and not enemy.effects.has("22") and u.sp>1 and s.forced.is_empty())
 v.effects={"465":9}
 var spell=b.db.skills["23"]
 b.Special.after(b,v,spell,[enemy],[6],false)
 assert(v.effects["465"]==15 and v.skills.has(15))
 assert(b.ai.cast_cost(v,spell)==roundi(spell.cast*.25))
 b.Special.after(b,v,b.db.skills["15"],[enemy],[1],false)
 assert(v.effects["465"]==5 and not v.skills.has(15))
 v.effects={"21":1,"28":1}
 v.sp=500
 enemy.effects={}
 var previous_count=s.variables.get("92",0)
 b.sequence(v,[enemy],b.db.skills["25"])
 b.drain_forced()
 assert(v.sp==0 and v.bowl_combo==0 and s.variables["92"]==previous_count+3 and s.forced.is_empty())
 print("Skill 22 survival, event 10 follow-up, dragon stacks and bowl chain OK")
 var pool=[{"hp":0,"pdef":1,"mdef":999},{"hp":1,"pdef":30,"mdef":5},{"hp":1,"pdef":70,"mdef":10}]
 assert(is_same(b.ai.corrected_target(pool,b.db.enemy_skills["1048"],pool[2],[[100,49],[1,0]]),pool[1]))
 assert(is_same(b.ai.corrected_target(pool,b.db.enemy_skills["1310"],pool[1],[[100,79],[1,0]]),pool[2]))
 assert(is_same(b.ai.corrected_target(pool,b.db.enemy_skills["1310"],pool[1],[[100,80]]),pool[1]))
 enemy.effects={"202":1}
 u.effects={}
 b.Special.polarity_event(b,enemy,u,237)
 assert(u.effects.has("200") and enemy.effects.has("203") and not enemy.effects.has("202"))
 b.Special.polarity_event(b,enemy,u,237)
 assert(s.forced.size()==1 and s.forced[0].skill==927)
 b.drain_forced()
 assert(s.forced.is_empty())
 print("AI target correction and polarity overload OK")
 for id in [23,24,25,26]:
  var key=str(id+69)
  var prior=s.variables.get(key,0)
  b.common(id,0)
  assert(s.variables[key]==prior+1)
 for foe in s.foes:foe.sp=0
 b.common(16,0)
 for foe in s.foes:assert(foe.sp==mini(9999,foe.maxsp))
 var doll=b.db.skills["13"]
 s.loot.erase(doll.medium[0])
 assert(b.blocked(u,doll)!="")
 b.gain(doll.medium[0],1)
 assert(b.blocked(u,doll)=="")
 u.effects={"61":3}
 for id in ["10","33","41"]:assert(b.blocked(u,b.db.skills[id])!="")
 u.effects={}
 b.ai.recalc(u)
 var base=u.maxhp
 u.hp=base
 b.ai.add_state(u,168)
 assert(u.maxhp==roundi(base*1.8) and u.hp==u.maxhp)
 b.ai.recalc(u)
 assert(u.maxhp==roundi(base*1.8))
 b.ai.remove_state(u,"168")
 b.ai.recalc(u)
 assert(u.maxhp==base and u.hp==base)
 s.ally=1
 v.effects={"1":1}
 v.hp=0
 assert(is_same(b.skill_targets(u,doll,enemy)[0],v))
 assert(not is_same(b.skill_targets(u,b.db.skills["29"],enemy)[0],v))
 assert(not b.skill_targets(u,b.db.skills["10"],enemy).has(v))
 b.sequence(u,[v],doll)
 assert(v.hp>0 and not v.effects.has("1") and v.effects.has("25"))
 assert(not s.has("battle_error"))
 print("Advanced skills, ally scopes, limits and common commands OK")
 var original=b.state
 for slot in 4:
  for index in 8:
   var test={"foes":[],"team":[],"forced":[],"round_no":1,"maxat":1000}
   for i in 4:
    var actor=u.duplicate(true)
    actor.id=i+1
    actor.sp=0
    actor.last_output=1
    actor.talents={"杀意回复":1}
    actor.at=0
    test.team.append(actor)
   for i in 8:
    var mob=enemy.duplicate(true)
    mob.effects={"22":1} if i==index else {}
    test.foes.append(mob)
   b.state=test
   b.common(10,slot)
   b.step_forced()
   var request=test.forced.pop_front()
   assert(request.skill==6 and request.slot==slot and request.enemy==index)
   assert(test.team[2].sp==(1 if index<7 else 0))
   assert(test.foes[index].effects.has("22"))
   test.forced=JSON.parse_string(JSON.stringify(test.forced))
   b.step_forced()
   request=test.forced.pop_front()
   assert(request.skill==35 and request.slot==slot and request.enemy==-2)
   assert(not test.foes[index].effects.has("22"))
   if index==0:test.foes[7].effects["22"]=1
   b.step_forced()
   if index==0:
    assert(test.forced[0].skill==6 and test.forced[0].enemy==7)
   else:assert(test.forced.is_empty())
   assert(test.team[slot].at==(150 if index==6 else 0))
 b.state=original
 print("Event 10 dispatch 32 combinations OK")
 g.music.stop()
 g.bg.stop()
 await create_timer(.35).timeout
 g.queue_free()
 await process_frame
 quit()

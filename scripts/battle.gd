extends RefCounted
const Special=preload("res://scripts/special.gd")
const F=preload("res://scripts/formula.gd")
signal cue_started(id,frame,file,volume,pitch,playing)
var se_volume=70.0
signal victory_before_cleanup
signal turn_ready(unit)
signal hit_applied(unit,hp,tick)
var action_frame=-1
var tracks=[]
var opponents=preload("res://scripts/dojo_opponents.gd").new()
var drawings=preload("res://scripts/action_frames.gd").new()
var motion=preload("res://scripts/spell_motion.gd").new()
var lights=preload("res://scripts/spell_light.gd").new()
var idle=preload("res://scripts/trio_guard.gd").new()
var poses=preload("res://scripts/battle_poses.gd").new()
var stationary=[]
var curves={}
var ai=preload("res://scripts/enemy.gd").new()
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat.json"))
var state={}
var ring=preload("res://scripts/battle_ring.gd").new()
var anim=0
var elapsed=0.
# Skill intervals are ordered by sequence(). Each action owns exactly one title,
# including multi-target casts, original MOD tracks and enemy skills.
const SKILL_DURATION=1.5
const SCORE=preload("res://scripts/score.gd")
func wall_ticks(track,t):
 if track.has("clock"):return SCORE.at(track.clock,t)
 return t*minf(SKILL_DURATION,400./maxf(1.,track.title[1]-track.title[0]))

func presentation_delta(dt):
 var now=elapsed*40.
 var budget=dt*40.
 var extra=0.
 for track in tracks:
  if not track.has("title"):continue
  var span=track.title
  var start=maxf(now,span[0])
  if start>=span[1]:continue
  if start-now>=budget:break
  budget-=start-now
  var offset=wall_ticks(track,start-span[0])
  var limit=wall_ticks(track,span[1]-span[0])
  var spent=minf(budget,limit-offset)
  var to=span[1] if spent>=limit-offset else span[0]+(SCORE.invert(track.clock,offset+spent) if track.has("clock") else (offset+spent)*(span[1]-span[0])/limit)
  extra+=spent-(to-start)
  now=to
  budget-=spent
  if budget<=0.:break
 return dt-extra/40.

func advance_presentation(dt):
 var step=presentation_delta(dt)
 ring.tick(dt,step)
 elapsed+=step
var events=[]
# Rules resolve the queue immediately. UI reads the state before the next
# scheduled change, indexed by the same signed slots as damage numbers.
var pending_views={}
var pending_turns=[]
var revival_hits={}
func view_of(unit):
 var view=unit.duplicate()
 view.effects=unit.effects.duplicate()
 return view

func stage_view(unit,at,before):
 var slot=(state.team if unit.actor else state.foes).find_custom(func(u):return is_same(u,unit))
 if slot<0:return
 var key=-1-slot if unit.actor else slot
 if not pending_views.has(key):pending_views[key]=[]
 pending_views[key].append([at,before,unit])

func shown_unit(i):
 var unit=state.foes[i] if i>=0 else state.team[-1-i]
 if pending_views.has(i):
  for row in pending_views[i]:
   if elapsed<row[0] and is_same(row[2],unit):return row[1]
 return unit

var sheet=0
var g
var book_page=-1
var book_choice=1
func _init():
 ai.bomb_released.connect(queue_bomb)

# 113:299, 891-943. One deferred event per removed state, even on expiry.
func queue_bomb():
 if state.has("forced"):state.forced.append({"bomb":true})

func open_book():
 state.book_flow=g.vm.cursor("CommonEvents/435")
 book_page=-2
 book_tick(0.)
func book_tick(dt):
 if not state.has("book_flow"):return
 var f=state.book_flow
 g.vm.tick(f,state,dt,book_effect)
 if f.done:
  state.erase("book_flow")
  book_page=-1
 elif f.has("prompt"):
  book_page=2 if f.prompt.options.size() else int(state.get("book_seen",0))
 else:book_page=-2
func book_effect(_code,p):
 if g.muted:return
 var se=g.intro.se
 var cues=g.media.audio.hero_cues
 g.media.sound(se,g.content,cues.get(p[0].name,cues.default),p[0].pitch/100.)
func book_input(step,ok):
 var f=state.book_flow
 if not f.has("prompt"):return
 if f.prompt.options.size():book_choice=posmod(book_choice+step,f.prompt.options.size())
 if not ok:return
 if not f.prompt.options.size():state.book_seen=1
 g.vm.answer(f,book_choice)
 book_tick(0.)
var riposte_fx=[]
func reset():
 clear_requested=false
 if g!=null:g.hud.clear_achievements()
 riposte_fx.clear()
 remedy_cue=""
 collapse_queue.clear()
 book_page=-1
 state={"loot":{},"opened":{},"gold":0,"xp":0,"bag":[0,0],"gear":[0,0,0],"owned":[false,false,false],"team":[],"foes":[],"target":0,"who":0,"before":[],"cleared":{}}
# 019:184-218 and 308:829-885.
func item_limit():
 return 99+int(state.get("variables",{}).get("11",0))
func gain(label,n,item_id=0):
 var slot=0 if item_id==1 else (1 if item_id==4 else -1)
 var old=int(state.bag[slot] if slot>=0 else state.loot.get(label,0))
 var value=clampi(old+int(n),0,item_limit())
 if slot>=0:state.bag[slot]=value
 else:state.loot[label]=value
 return value-old
func gain_gold(n):
 var old=state.gold
 state.gold=clampi(old+int(n),0,9999999)
 if n>0:
  state.gold_obtain=state.get("gold_obtain",0)+state.gold-old
  if g!=null and g.kit.b!=null:
   for id in g.kit.rules.money:
    if state.gold>=g.kit.rules.money[id]:g.kit.award(id)
 return state.gold-old
func recover(id):
 if not state.has("vitals"):return
 if id==0:
  for member in members():state.vitals.erase(str(member))
 else:state.vitals.erase(str(id))
func restore_data():
 ai.db=db
 for i in db.items.size():
  var label=db.items[i].name
  if state.loot.has(label):
   gain(label,state.loot[label],1 if i==0 else 4)
   state.loot.erase(label)
 for u in state.team+state.foes:
  if not u.has("limits"):u.limits=[u.maxhp,u.maxsp]
 for actor in state.team:
  actor.element_ranks=db.heroes[str(int(actor.id))].element_ranks
  if not actor.has("gear_events"):
   actor.gear_events=[]
   for name in actor.get("clothes","").split("  ",false):
    var armor_id=int(g.kit.product(name).id)
    if preload("res://scripts/gear_events.gd").PERIODIC.has(armor_id):actor.gear_events.append(armor_id)
  if not actor.has("jumps"):
   var cfg=db.heroes[str(int(actor.id))]
   for w in cfg.weapons:
    if w.id==actor.weapon_id:actor.jumps=w.jumps
 for foe in state.foes:
  for row in db.groups.get(str(int(state.get("troop",0))),[]):
   if row.id==foe.id:
    foe.animation1_id=row.animation1_id
    foe.animation2_id=row.animation2_id
    foe.element_ranks=row.element_ranks
    foe.drops=row.drops.duplicate(true)
    foe.jumps=row.jumps
    break
func curve(id):
 if not curves.has(id):
  var a=db.heroes[str(id)]
  curves[id]=F.exp_list(a.exp_basis,a.exp_inflation,99)
 return curves[id]
func xp_for(id):
 return state.get("actor_xp",{}).get(str(int(id)),state.xp)
func level(index=0):
 var id=members()[index]
 return F.level(xp_for(id),curve(id))
func cost(skill,a):
 return F.cost(skill,a.actor,a.level,state.get("variables",{}).get("25",0),a.sp)
func set_level(id,lv):
 if not state.has("actor_xp"):state.actor_xp={}
 state.actor_xp[str(int(id))]=curve(id)[clampi(lv,1,99)]
func members():
 if state.has("ch2_party"):return state.ch2_party.map(func(id):return int(id))
 # Side dialogue indices are unrelated to recruitment. Keep the caller's roster.
 var main_stage=int(state.side_return[0]) if state.has("side_return") else g.stage
 if main_stage<2:return [1,2]
 # 22 is an optional visit before 016/1/3. Stage 30 removes Youmu via command 129.
 var recruited=(main_stage>=13 and main_stage<=21) or (main_stage>=23 and main_stage<=30)
 return [3,4,5] if recruited and not state.get("youmu_left",false) else [3,4]
# -1 is an empty equipment slot. Null means preview the current loadout.
const UNARMED={"id":0,"name":"","atk":0,"pdef":0,"mdef":0,"str_plus":0,"dex_plus":0,"agi_plus":0,"int_plus":0,
 "jumps":0,"hits":[[3,10]],"mult":1.0,"element_set":[],"plus_state_set":[],"minus_state_set":[]}
func stats(i,overrides=null,weapon_index=null):
 var id=members()[i]
 var a=db.heroes[str(id)]
 var lv=level(i)
 var value=a.base.duplicate()
 var extra=state.get("bonus",{}).get(str(members()[i]),[0,0,0,0,0,0])
 for k in 6:value[k]+=a.grow[k]*lv+extra[k]
 var selected=int(state.gear[i]) if weapon_index==null else int(weapon_index)
 var weapon=UNARMED if selected<0 else a.weapons[selected]
 var defense=0
 var magic=0
 var armor=a.armor.duplicate()
 var names=[]
 var guards=[]
 var protected_states=[]
 var eva=0
 var slots_used=state.get("equip",[{},{},{}])[i] if overrides==null else overrides
 for slot in slots_used:
  var name=slots_used[slot]
  var n=int(slot)
  if n<0 or n>=4:continue
  while armor.size()<=n:armor.append(null)
  if name=="":
   armor[n]=null
   continue
  var r=g.kit.product(name)
  if r.kind==2 and r.gear.kind==n:
   var piece=r.gear.duplicate()
   piece.name=name
   armor[n]=piece
 var gear_events=[]
 for gear in armor+[weapon]:
  if gear==null:continue
  if gear!=weapon:
   names.append(gear.name)
   var armor_id=int(g.kit.product(gear.name).id)
   if preload("res://scripts/gear_events.gd").PERIODIC.has(armor_id):gear_events.append(armor_id)
   guards.append(gear.guard_element_set)
   protected_states.append_array(gear.guard_state_set)
   eva+=gear.eva
  defense+=gear.pdef
  magic+=gear.mdef
  value[3]+=gear.dex_plus
  value[2]+=gear.str_plus
  value[4]+=gear.agi_plus
  value[5]+=gear.int_plus
 var skills=[]
 for s in a.learn:
  if s[0]<=lv:skills.append(int(s[1]))
 var changes=state.get("skill_changes",{}).get(str(id),{})
 for key in changes:
  if changes[key] and int(key) not in skills:skills.append(int(key))
  if not changes[key]:skills.erase(int(key))
 if not changes.is_empty():skills.sort()
 for j in range(2,6):value[j]=clampi(value[j],1,99999)
 defense+=F.div_floor(value[2],10)
 magic+=roundi(value[5]/5.5)
 return {"gear_events":gear_events,"position":a.position,"jumps":weapon.jumps,"hits":weapon.hits,"plus_state_set":weapon.plus_state_set,"minus_state_set":weapon.minus_state_set,"protected_states":protected_states,"actor":true,"id":id,"level":lv,"weapon_id":weapon.id,"talents":state.get("talents",{}).get(str(id),{}),"can_use_talent":F.has_id(db.talent_users,id) and state.get("flags",{}).get("217",0)==0,"is_talent_actor":F.has_id(db.talent_actors,id),"eva":eva,"armor_guards":guards,"element_ranks":a.element_ranks,"element_set":weapon.element_set,"pdef":defense,"mdef":magic,"ranks":a.ranks,"name":a.name,"clothes":"  ".join(names),"maxhp":value[0],"maxsp":value[1],"str":value[2],"agi":value[4],"int":value[5],"atk":weapon.atk,"armor":defense,"weapon":weapon.name,"skills":skills,"hp":value[0],"sp":value[1],"mult":weapon.mult,"dex":value[3],"at":0.,"guard":false}
# Normal-mode retry only. Keep the original encounter, rewards and first attempt.
const RETRY_HP=75
const RETRY_SP=60
func retry_reduction():
 return mini(45,15*(int(state.get("retry_count",0))+1))
func retry_support(troop):
 return troop not in [1,2,16,27,28] and state.get("flags",{}).get("711",0)==0

var clear_requested=false

func try_clear():
 if not clear_requested or g.mode!="battle" or g.events.scene!="" or g.mirror.visible:return
 clear_requested=false
 if state.get("abort_page",false) or alive(state.foes).is_empty():return
 # F1 ends this encounter only. Retire any in-flight presentation before
 # publishing one simultaneous damage frame and the regular victory page.
 g.stop_repeat()
 escaping=false
 state.forced.clear()
 state.erase("resume_tutorial")
 ring.reset(g)
 tracks.clear()
 stationary.clear()
 damage_totals.clear()
 restart_numbers()
 hide_fx()
 for i in state.foes.size():
  var foe=state.foes[i]
  if foe.hp<=0:continue
  var hp=foe.hp
  foe.hp=0
  foe.erase("revive")
  knocked_out(foe)
  foe.erase("revive")
  foe.effects["1"]=db.states["1"].hold_turn
  events.append([i,0.,hp,0,hp])
 victory()
 result_start=maxf(result_start,.52)
 g.test_hint_until=Time.get_ticks_msec()+1200
 g.events.after()

func start():
 clear_requested=false
 g.test_hint_until=0
 if not g.hd.is_empty() and DisplayServer.get_name()!="headless":lights.phoenix.prepare(self)
 escaping=false
 retry_choice=0
 retire_at.clear()
 damage_totals.clear()
 party_hits.clear()
 remedy_cue=""
 collapse_queue.clear()
 result_start=0.
 victory_pending=false
 ring.reset(g)
 state.erase("result_sheet")
 elapsed=0
 riposte_fx.clear()
 g.town.init_state()
 events=[]
 pending_views.clear()
 pending_turns.clear()
 revival_hits.clear()
 tracks.clear()
 stationary.clear()
 anim=0
 pouch=false
 if g.mode=="lost" and state.has("before"):
  state.bag=state.before.duplicate()
  if state.has("before_loot"):state.loot=state.before_loot.duplicate()
 state.before_loot=state.loot.duplicate()
 state.before=state.bag.duplicate()
 state.team=[]
 state.foes=db.groups[str(int(g.item[3]))].duplicate(true)
 ai.db=db
 state.forced=[]
 state.round_no=0
 state.who=0
 state.page_marks={}
 state.abort_page=false
 state.page_reward=""
 state.erase("resume_tutorial")
 state.troop=int(g.item[3])
 # T51 inverts S711 on entry, then the map inverts it back after battle.
 # Restart from the original switch so a retry cannot change the route.
 if state.troop==51:
  if g.mode=="lost" and state.has("before_ghost_711"):
   state.flags["711"]=state.before_ghost_711
  else:state.before_ghost_711=int(state.flags.get("711",0))
 else:state.erase("before_ghost_711")
 for foe in state.foes:g.difficulty.prepare(self,foe)
 if g.mode=="lost" and retry_support(state.troop):
  var percent=100-retry_reduction()
  state.retry_count=int(state.get("retry_count",0))+1
  for foe in state.foes:
   foe.maxhp=maxi(1,ceili(foe.maxhp*percent/100.))
 else:state.erase("retry_count")
 state.moves=0
 state.last_enemy=""
 state.maxat=0
 for i in members().size():
  var a=stats(i)
  a.at=a.agi*F.draw(int(db.speed/2),ai.tape)
  ai.init_unit(a)
  var saved=state.get("vitals",{}).get(str(a.id))
  if saved!=null:
   if saved.size()>2:a.effects.merge(saved[2],true)
   ai.recalc(a)
   a.hp=mini(a.maxhp,saved[0])
   a.sp=mini(a.maxsp,saved[1])
   if a.hp==0:a.effects["1"]=db.states["1"].hold_turn
  ai.recalc(a)
  if g.mode=="lost" and retry_support(state.troop):
   a.effects.erase("1")
   ai.recalc(a)
   a.hp=maxi(a.hp,ceili(a.maxhp*RETRY_HP/100.))
   a.sp=maxi(a.sp,ceili(a.maxsp*RETRY_SP/100.))
  if a.can_use_talent:
   for entry in [["蓬莱之血",80],["贤月科技",83]]:
    var rank=int(a.talents.get(entry[0],0))
    if rank>0:a.effects[str(entry[1]+mini(rank,3)-1)]=-3
  if state.get("flags",{}).get("75",0)==1:
   var slots=state.get("assists",[])
   for slot in mini(slots.size(),members().size()):
    var aid=int(slots[slot])
    if aid<0 or aid>=g.lessons.db.assists.size() or not state.get("unlocked_assists",{}).get(str(aid),false):continue
    var support=g.lessons.db.assists[aid]
    if support.party or i==slot:a.effects[str(int(support.state))]=-4
   ai.recalc(a)
  state.team.append(a)
 state.maxat=F.max_at(state.team,state.get("followers",[]),db.speed)
 for e in state.foes:
  ai.init_unit(e)
  e.hp=e.maxhp
  e.at=e.agi*F.draw(int(db.speed/2),ai.tape)
  e.guard=false
 troop_pages(0)
 state.target=0
 state.erase("ally")
 g.mode="battle"
 g.turn=0
 g.logtext=g.texts.text("log/focus")
func start_clock():
 if state.get("round_no",1)!=0:return
 state.round_no=1
 hero_turn()
 schedule()
func alive(group):
 return group.filter(func(a):return a.hp>0)
func delay(a):
 if a.has("casting"):return maxi(0,ceili((a.rtp-a.rt)/float(a.casting.get("rate",a.agi))))
 return maxi(0,ceili((state.maxat-a.at)/(a.agi*(2. if a.guard else 1.))))
func consume(a):
 a.at=F.refreshed_at(a.at,state.maxat)
# 099:429-505. Read readiness before incrementing each battler.
# A unit below the threshold still gets the tick on which its peer is queued.
func advance_clock(actors,ticks):
 var show_clock=ring.g!=null and (DisplayServer.get_name()!="headless" or "--ring-test" in OS.get_cmdline_user_args())
 var before=ring.snapshot() if show_clock else []
 advance_combo(actors,ticks)
 for b in actors:
  advance_gauge(b,ticks)
 if show_clock:ring.record(before,ticks)
func advance_combo(actors,ticks):
 for b in actors:
  # 109:742-765. Only advance in the idle AT phase.
  if b.get("combo_ticks",0)>0:
   b.combo_ticks=maxi(0,b.combo_ticks-ticks)
   if b.combo_ticks==0:
    b.combo=0
    if not b.get("actor",true):
     party_hits.erase(state.foes.find_custom(func(u):return is_same(u,b)))
func advance_gauge(b,ticks):
  var remaining=delay(b)
  var steps=mini(remaining,ticks)
  if b.has("casting"):
   b.rt+=steps*b.casting.get("rate",b.agi)
   if remaining<ticks:b.rt=b.rtp
  else:b.at+=steps*b.agi*(2 if b.guard else 1)
# RTAB 197, 099 and 087. Cancel allied casts, let the AT clock and
# enemy actions run until every commandable ally is ready.
var escaping=false
func begin_escape():
 if escaping or not g.events.can_escape():return
 g.effect("decision_se")
 escaping=true
 ring.ready_pending=false
 if state.round_no>0:
  restart_numbers()
  tracks.clear()
  stationary.clear()
  for unit in state.team:unit.erase("casting")
  schedule()
  if g.mode!="battle":
   escaping=false
   return
  for unit in state.team:consume(unit)
 sync_escape()

func sync_escape():
 if not escaping or ring.busy() or g.mode!="battle":return
 escaping=false
 remember_party()
 g.effect("escape_se")
 g.events.outcome="escape"
 g.mode="win"
 g.key(KEY_ENTER)

func schedule():
 while true:
  if state.get("resume_tutorial",false) and state.troop in [1,28]:return
  if state.troop==1 and g.events.tutorial_pending():
   state.resume_tutorial=true
   g.events.after()
   return
  if state.get("abort_page",false):return
  if alive(state.team).is_empty():
   g.mode="lost"
   return
  var actors=state.team+alive(state.foes)
  var candidates=actors
  if escaping:
   var able=alive(state.team).filter(func(u):return ai.restriction(u)<2)
   if not able.is_empty() and able.all(func(u):return delay(u)==0):return
   candidates=actors.filter(func(u):return u not in able or delay(u)>0)
  var chosen=candidates[0]
  for b in candidates:
   if delay(b)<delay(chosen):chosen=b
  # 099:429–505. Player commands follow the ready tick. Automatic actions
  # start inside that tick. A KO actor still cycles AT without a command.
  var auto=not chosen.actor or chosen.has("casting") or chosen.hp<=0
  advance_clock(actors,delay(chosen))
  if escaping and not auto and ai.restriction(chosen)<2:continue
  if not auto:advance_clock(actors,1)
  turn_ready.emit(chosen)
  if auto:advance_clock(actors,1)
  if chosen.hp<=0:
   consume(chosen)
   continue
  var restriction=ai.restriction(chosen)
  if restriction>=2:
   chosen.erase("casting")
   if restriction<4:
    var own_side=chosen.actor==(restriction==3)
    var pool=state.team if own_side else state.foes
    var victim=ai.random_target(pool)
    if victim!=null:sequence(chosen,[victim],null)
   consume(chosen)
   finish_unit(chosen)
   count_turn(chosen)
   drain_forced()
   if alive(state.foes).is_empty():
    victory()
    return
   if state.foes[state.target].hp<=0:target(1)
   continue
  var index=state.team.find(chosen)
  if index>=0:
   state.who=index
   chosen.guard=false
   if chosen.has("casting"):
    if chosen.casting.has("pair"):
     if state.team.slice(0,2).all(func(x):return x.hp>0 and x.get("casting",{}).has("pair")):
      release_pair()
      if g.mode!="battle":return
     else:
      chosen.erase("casting")
      consume(chosen)
     continue
    var pending=chosen.casting
    chosen.erase("casting")
    g.sel=int(pending.command)
    state.target=int(pending.target)
    state.ally=int(pending.get("ally",index))
    if state.foes[state.target].hp<=0:target(1)
    act(true)
    if g.mode!="battle":return
    continue
   g.sel=0
   if not ring.last_row.is_empty():ring.push(ring.snapshot())
   ring.ready_pending=true
   return
  var mob=chosen
  var result=ai.run(self,mob)
  if mob.has("casting"):
   state.last_enemy=g.texts.message("log/enemy_action",{"actor":g.texts.unit(mob),"action":result})
   continue
  consume(mob)
  finish_unit(mob)
  state.last_enemy=g.texts.message("log/enemy_action",{"actor":g.texts.unit(mob),"action":result})
  count_turn(mob)
  drain_forced()
  if alive(state.foes).is_empty():
   victory()
   return
  if state.foes[state.target].hp<=0:target(1)
func round_size():
 return alive(state.team+state.foes).filter(func(u):return not u.effects.keys().any(func(k):return db.states[k].restriction==4)).size()
func displayed_turn():
 for row in pending_turns:
  if elapsed<row[0]:return row
 return [elapsed,state.round_no,maxi(0,round_size()-state.moves)]

func count_turn(unit):
 var end=next_tick()/40.
 if end>elapsed:
  var previous_size=0
  for side in [state.team,state.foes]:
   for i in side.size():
    var slot=-1-i if side[i].actor else i
    var u=shown_unit(slot)
    if shown_hp(slot)>0 and not u.effects.keys().any(func(k):return db.states[k].restriction==4):previous_size+=1
  pending_turns.append([end,state.round_no,maxi(0,previous_size-state.moves)])
 # RGSS runs the enemy HP page before the turn page can abort the battle.
 if state.get("troop",0) in [27,51] and not state.get("abort_page",false) and alive(state.foes).is_empty():
  troop_pages(int(state.round_no),true)
 if unit.hp>0 and ai.restriction(unit)<4:state.moves+=1
 var n=round_size()
 if n>0 and state.moves>=n:
  state.moves=int(state.moves)%n
  state.round_no+=1
  hero_turn()
func hero_turn():
 troop_pages(int(state.round_no))

# 086:176-221. Scope 0 runs once per battle, 1 once per round.
func troop_pages(turn,defeat_page=false):
 var key=str(int(state.get("troop",0)))
 var pages=db.troop_pages.get(key,[])
 if not state.has("page_marks"):state.page_marks={}
 for index in pages.size():
  var row=pages[index]
  var c=row.condition
  if bool(c.enemy_valid)!=defeat_page:continue
  var path="Troops/"+key+"/"+str(index)
  # 099:382 and 109:608-617. Entering turn 1 does not clear span-1 flags.
  var mark=-1 if row.span==0 else maxi(1,turn)
  if row.span<=1 and state.page_marks.get(path,-2)==mark:continue
  if c.turn_valid:
   var a=int(c.turn_a)
   var interval=int(c.turn_b)
   if interval==0 and turn!=a:continue
   if interval>0 and (turn<1 or turn<a or turn%interval!=a%interval):continue
  if c.switch_valid and state.flags.get(str(int(c.switch_id)),0)!=1:continue
  if c.enemy_valid:
   if c.enemy_index>=state.foes.size():continue
   var enemy=state.foes[int(c.enemy_index)]
   if enemy.hp*100.0/float(enemy.maxhp)>c.enemy_hp:continue
  if c.actor_valid:
   var i=state.team.find_custom(func(u):return u.id==c.actor_id)
   if i<0 or state.team[i].hp*100.0/state.team[i].maxhp>c.actor_hp:continue
  if row.span<=1:state.page_marks[path]=mark
  if key in ["49","51"]:
   g.second.battle_page(int(key),index)
   continue
  if key=="28":
   if index==1 and not alive(state.foes).is_empty():
    state.resume_tutorial=true
    g.events.show_page("28-1")
   continue
  var f=g.vm.cursor(path)
  f.slot=0
  resume_common(f)
  if state.get("abort_page",false):return

func absorbs(e,elements):
 return e.effects.has("239") and not elements.any(func(x):return x>=1 and x<=8)
func counter(a,e,damage,roll,selected=""):
 if a.actor==e.actor or e.hp<=0 or damage<=0:return 0
 var keys=db.counters.keys()
 keys.reverse()
 for key in keys:
  if selected!="" and selected!=key:continue
  if selected=="" and not e.effects.has(key):continue
  var cfg=db.counters[key]
  if selected=="" and e.has("casting") and cfg.size()>6 and cfg[6]==false:return 0
  if not F.counter_ready(e,cfg[0],roll):return 0
  var mult=cfg[2] if a.actor else cfg[1]+F.div_floor(e.level,2)
  var skill=null
  if cfg.size()>5 and cfg[5]!=null:
   var sid=str(int(cfg[5]))
   if not db.enemy_skills.has(sid):
    push_error("194 counter skill missing: "+sid)
    return 0
   skill=db.enemy_skills[sid]
  # 253:837-846, 099:1759,1997-2025, 194:363-369.
  var saved={}
  for field in ["casting","rt","rtp"]:
   if e.has(field):
    saved[field]=e[field]
    e.erase(field)
  e.at+=state.maxat
  if skill!=null:e.sp=maxi(0,e.sp-cost(skill,e))
  # Play the weapon tracks after the incoming attack, with normal hit events.
  var first=events.size()
  var amount=sequence(e,[a],skill,e.actor,{"damage":damage,"mult":mult})[0]
  if key=="169" and e.actor and int(e.id)==5 and not g.hd.is_empty() and events.size()>first:
   var contact=events[first]
   for i in range(first,events.size()):
    if not events[i][2] is String and events[i][2]>0:
     contact=events[i]
     break
   riposte_fx.append([unit_anchor(e),body_foot(a)-Vector2(0,body_height(a)*.48),contact[1],amount>0])
  consume(e)
  if e.hp>0:e.merge(saved,true)
  count_turn(e)
  if amount:state.last_enemy=g.texts.message("log/counter",{"actor":g.texts.unit(e),"amount":int(amount)})
  return amount
 return 0
# 194:408-445. Use formation slots so equal enemy records stay distinct on save.
func enqueue_counters(attacker,pending):
 if pending.is_empty():return
 var roster=state.team+state.foes
 var target_slot=roster.find_custom(func(u):return is_same(u,attacker))
 assert(target_slot>=0)
 if not state.has("forced"):state.forced=[]
 for i in roster.size():
  for request in pending:
   if is_same(request.unit,roster[i]):
    state.forced.append({"slot":i,"target":target_slot,"key":request.key,"damage":request.damage})
    break
func common(id,slot):
 var f=g.vm.cursor("CommonEvents/"+str(int(id)))
 f.slot=slot
 if id==10:state.forced.append({"slot":slot,"frame":f})
 else:resume_common(f)

func battle_command(code,p,f):
 if code==340:
  state.abort_page=true
  return true
 if code==126:
  if p[0]!=372 or p[1]!=0 or p[2]!=0:return false
  var label=db.bonus[str(int(state.troop))][0]
  var received=gain(label,int(p[3]),372)
  if g!=null:g.event_sound(126,received)
  state.page_reward=g.texts.message("log/bonus",{"item":g.texts.item(label),"count":int(p[3])})
  return true
 if code==339:
  if state.round_no==0:return true
  if p[0]!=1 or p[2]!=1 or p[5]!=1 or p[1]>=state.team.size():return false
  f.pending={"slot":p[1],"skill":p[3],"enemy":p[4]}
  return true
 if code==355:
  var unit=state.team[int(f.slot)]
  if unit.get("last_output",0)>0:unit.at+=F.div_floor(unit.talents.get("杀意回复",0)*15*state.maxat,100)
  return true
 var actors=code<330
 var group=state.team if actors else state.foes
 for i in group.size():
  var unit=group[i]
  if actors and p[0]!=0 and p[0]!=unit.id:continue
  if not actors and p[0]!=-1 and p[0]!=i:continue
  if code in [312,332]:
   if p[2]!=0:return false
   unit.sp=clampi(unit.sp+(p[3] if p[1]==0 else -p[3]),0,unit.maxsp)
  else:
   if p[1]==0:ai.add_state(unit,int(p[2]))
   else:ai.remove_state(unit,str(int(p[2])))
   ai.recalc(unit)
 return true

func resume_common(f):
 g.vm.tick(f,state,0.,battle_command.bind(f))
 # 070:225 and 192:422. Troop interpreter waits suspend AT, not combo expiry.
 while f.key.begins_with("Troops/") and not f.done and f.wait>0.000001:
  if state.round_no>0:advance_combo(state.team+state.foes,roundi(f.wait*40))
  g.vm.tick(f,state,f.wait,battle_command.bind(f))
 if f.error!="":
  state.battle_error=f.error
  push_error(f.error)
 if f.has("pending"):
  state.forced.push_front({"slot":f.slot,"frame":f})
  state.forced.push_front(f.pending)
  f.erase("pending")

func drain_forced():
 while not state.get("forced",[]).is_empty():step_forced()

func step_forced():
 var roster=state.team+state.foes
 var req=state.forced.pop_front()
 if req.has("bomb"):
  Special.detonate(self)
  return
 var unit=roster[int(req.slot)]
 if req.has("frame"):
  resume_common(req.frame)
  return
 if req.has("skill"):
  if unit.hp<=0 or ai.restriction(unit)>=4:return
  var skill=(db.skills if unit.actor else db.enemy_skills)[str(int(req.skill))]
  var opponents=state.foes if unit.actor else state.team
  var target=unit if skill.scope==7 else opponents[int(req.enemy)]
  if target.hp<=0:
   var alternatives=alive(opponents)
   if alternatives.is_empty():return
   target=alternatives[0]
  if req.get("script",false):unit.at+=state.maxat
  else:unit.at=state.maxat
  unit.sp=maxi(0,unit.sp-cost(skill,unit))
  sequence(unit,alive(state.foes) if not unit.actor and skill.scope==4 else [target],skill)
  consume(unit)
  finish_unit(unit)
  count_turn(unit)
  return
 var victim=roster[int(req.target)]
 if victim.hp<=0:
  var valid=alive(state.team if victim.actor else state.foes)
  if valid.is_empty():return
  victim=valid[0]
 counter(victim,unit,req.damage,F.draw(100,ai.tape),req.key)
func normal(a,e):
 return F.normal(a,e,a.level,F.elements(e,a.element_set,db.states))
func skill_base(a,e,s,lv,factor=null):
 if factor==null:factor=F.elements(e,s.element_set,db.states)
 return F.skill(a,e,s,lv,state.get("variables",{}).get("25",0),factor,db)
func portions(base,hits):
 var total=0
 for h in hits:total+=int(F.portion(base,h[1]))
 return total
func selected_scope():
 var a=state.team[int(state.who)]
 if g.sel<=0 or g.sel>a.skills.size():return 0
 return int(db.skills[str(int(a.skills[g.sel-1]))].scope)
func ally_slot(scope,dir=0):
 var slot=int(state.get("ally",state.who))
 for i in state.team.size():
  slot=posmod(slot+dir,state.team.size())
  if scope==5 or state.team[slot].hp>0:return slot
  if dir==0:dir=1
 return int(state.who)
func choose_target(dir):
 var scope=selected_scope()
 if scope in [3,5]:state.ally=ally_slot(scope,dir)
 elif scope in [0,1]:target(dir)
func skill_targets(a,s,e):
 if s!=null:
  match int(s.scope):
   2:return alive(state.foes)
   3,5:return [state.team[ally_slot(int(s.scope))]]
   4:return alive(state.team)
   6:return state.team
   7:return [a]
 return [e]
func blocked(a,s):
 for key in s.get("blocked_by",[]):
  if a.effects.has(key):return "unavailable"
 if s.has("medium") and g.kit.count(s.medium[0])<s.medium[1]:return "missing"
 return ""
func target(dir):
 for j in state.foes.size():
  state.target=posmod(int(state.target)+dir,state.foes.size())
  if state.foes[state.target].hp>0:break
# MOD 106 synthe_spell and 099 action_start. The first component leads.
func combine_casts():
 if state.get("flags",{}).get("22",0)!=1 or state.team.size()<2:return
 var team=state.team
 for i in 2:
  if not team[i].has("casting") or team[i].casting.has("pair"):return
 for pair in g.lessons.db.pairs:
  if team[0].skills[int(team[0].casting.command)-1]!=pair[0] or team[1].skills[int(team[1].casting.command)-1]!=pair[1]:continue
  var spell=db.skills[str(int(pair[2]))]
  for i in 2:
   var u=team[i]
   if u.sp<cost(spell,u) or ai.restriction(u)>0 or blocked(u,spell)!="":return
  var progress=team[0].rt+team[1].rt
  for i in 2:
   var u=team[i]
   u.casting.pair=int(pair[2])
   u.rt=progress
   u.rtp=maxf(1,ai.cast_cost(u,spell,team)*F.div_floor(state.maxat,100))
   u.casting.rate=team[0].agi+team[1].agi
  if not state.has("composites"):state.composites={}
  var name=str(int(pair[2]))
  state.composites[name]=state.composites.get(name,0)+1
  return

func release_pair():
 var lead=state.team[0]
 var other=state.team[1]
 var spell=db.skills[str(int(lead.casting.pair))]
 state.who=0
 state.target=int(lead.casting.target)
 for u in [lead,other]:
  u.erase("casting")
  u.sp=maxi(0,u.sp-cost(spell,u))
 anim=int(spell.animation2_id)
 var total=0
 for value in sequence(lead,alive(state.foes),spell,true):total+=value
 g.logtext=g.texts.message("log/damage",{"actor":g.texts.skill(spell.id,spell.name),"amount":int(total),"hits":g.texts.message("log/hits",{"count":spell.hits.size()})})
 consume(other)
 finish_unit(other)
 complete_action(lead,true)

func knows_spark(a):
 return int(a.id) in [1,3] and a.level>=2

func actions():
 var a=state.team[state.who]
 var names=[g.texts.text("log/attack")]
 for n in a.skills:
  var s=db.skills[str(int(n))]
  names.append(g.texts.skill(n,s.name)+"  "+str(int(cost(s,a))))
 names.append(g.texts.text("log/defend"))
 for i in 2:names.append(g.texts.item(db.items[i].name)+" ×"+str(int(state.bag[i])))
 if knows_spark(a):names.append(g.texts.text("log/spark")+" 100")
 return names
func act(releasing=false):
 if not releasing:
  restart_numbers()
  tracks.clear()
  stationary.clear()
 anim=0
 var a=state.team[state.who]
 var s=null
 var id=g.sel
 var e=state.foes[state.target]
 if id==a.skills.size()+4:
  if not knows_spark(a):return
  if a.sp<db.spark.cost:
   ring.low_sp()
   g.logtext=g.texts.text("log/low_sp")
   return
  if ai.restriction(a)==1 and db.spark.atk_f==0:
   g.logtext=g.texts.text("log/spark_blocked")
   return
  var n=spark_quantity()
  if n<=0:
   g.logtext=g.texts.text("log/spark_full")
   return
  a.sp-=db.spark.cost
  state.loot["小火苗"]=state.loot.get("小火苗",0)+n
  g.effect("craft_se")
  g.logtext=g.texts.message("log/spark_made",{"count":int(n)})
  complete_action(a)
  return
 if id>a.skills.size():
  var pos=id-a.skills.size()-2
  if pos<0:
   a.guard=true
   a.sp=min(a.maxsp,a.sp+F.div_floor(a.maxsp,10 if F.has_id(state.get("assists",[]),49) else 20))
   g.logtext=g.texts.message("log/guard",{"actor":g.texts.unit(a)})
  else:
   if state.bag[pos]<=0:
    g.logtext=g.texts.text("log/empty")
    return
   var obj=db.items[pos]
   present_remedy(a,a,db.remedies["1" if pos==0 else "4"])
   state.bag[pos]-=1
   g.logtext=g.texts.message("log/use",{"actor":g.texts.unit(a),"item":g.texts.item(obj.name)})
 else:
  if id:
   s=db.skills[str(int(a.skills[id-1]))]
   if ai.restriction(a)==1 and s.atk_f==0:
    if releasing:consume(a)
    g.logtext=g.texts.text("log/silence")
    return
   if a.sp<cost(s,a):
    if releasing:consume(a)
    ring.low_sp()
    g.logtext=g.texts.text("log/low_sp")
    return
   var reason=blocked(a,s)
   if reason!="":
    if releasing:consume(a)
    g.logtext=g.texts.message("log/missing",{"item":g.texts.item(s.medium[0])}) if reason=="missing" else g.texts.text("log/unavailable")
    return
   if not releasing and ai.begin_cast(self,a,s,{"command":id,"target":state.target,"ally":state.get("ally",state.who)}):
    combine_casts()
    g.logtext=g.texts.message("log/cast",{"actor":g.texts.unit(a),"skill":g.texts.skill(s.id,s.name)})
    schedule()
    return
   if s.has("medium"):gain(s.medium[0],-int(s.medium[1]),int(s.get("medium_id",0)))
   var cast_at=maxi(next_tick(),ring.arrival_tick())/40.
   if cast_at>elapsed:stage_view(a,cast_at,view_of(a))
   a.sp-=cost(s,a)
   anim=int(s.animation2_id)
  else:
   anim=0
  var total=0
  var targets=skill_targets(a,s,e)
  var totals=sequence(a,targets,s,true)
  for value in totals:total+=value

  g.logtext=g.texts.message("log/damage",{"actor":g.texts.unit(a),"amount":int(total),"hits":g.texts.message("log/hits",{"count":s.hits.size()}) if s!=null else ""})
  g.flash=.36
 complete_action(a,releasing)
# 125:36-135, 222-271. Resolve pending revival after all hit segments.
# Damage is resolved ahead of playback. Gate collapse cues on displayed health.
var collapse_queue=[]
var retire_at={}
# Enemy IDs, independent of troop composition and shared monster textures.
const BOSSES=[1,2,9,12,13,14,16,21,22,23,80,174]
func is_boss(a):
 return not a.actor and int(a.id) in BOSSES

func foe_cast(slot):
 if ring.steps.is_empty():return int(shown_unit(slot).get("casting",{}).get("skill_id",0))
 var row=ring.steps[0][1][state.team.size()+slot]
 return row[6] if row[1] and row[2] else 0

# MOD 099 reduces opacity by six per tick. Start at displayed lethal damage.
const FADE_TICKS=43
func foe_alpha(slot):
 if shown_hp(slot)>0 or is_boss(state.foes[slot]):return 1.
 return clampf((256.-(FADE_TICKS+(elapsed-retire_at.get(slot,-2.))*40.)*6.)/255.,0.,1.)

func foe_visible(slot):
 return foe_alpha(slot)>0.
func sync_collapses():
 var cues=[]
 for i in range(collapse_queue.size()-1,-1,-1):
  var slot=collapse_queue[i]
  if shown_hp(slot)>0:continue
  collapse_queue.remove_at(i)
  var cue="actor_collapse_se" if slot<0 else "enemy_collapse_se"
  if cue not in cues:cues.append(cue)
 # update_fx runs before HUD drawing. Submit the lethal frame before starting audio.
 # Stacked deaths share one sound per type instead of summing identical waveforms.
 if cues.is_empty() or g.muted:return
 if DisplayServer.get_name()=="headless":play_collapses(cues)
 else:RenderingServer.frame_post_draw.connect(play_collapses.bind(cues),CONNECT_ONE_SHOT)

func play_collapses(cues):
 if not is_instance_valid(g) or g.mode not in ["battle","win","lost"]:return
 for cue in cues:g.effect(cue)

func knocked_out(u):
 if u.hp<=0:u.combo=0
 if u.hp>0 or u.has("revive") or u.effects.has("1"):return
 var index=(state.team if u.actor else state.foes).find_custom(func(x):return is_same(u,x))
 if index>=0:
  var slot=-1-index if u.actor else index
  if slot not in collapse_queue:collapse_queue.append(slot)
 u.erase("casting")
 var linked=u.effects.has("19") and state.team.any(func(m):return m.hp>0 and m.can_use_talent and m.talents.get("不朽的蓬莱人",0)>0)
 if u.effects.has("25"):u.revive="25"
 elif u.effects.has("152"):u.revive="152"
 elif linked:u.revive="19"
 else:u.effects["1"]=db.states["1"].hold_turn
 ai.remove_related(u,1)
 if u.actor and not u.has("revive") and u.effects.has("309"):
  # Retaliation inherits the contact time of the hit that downed its owner.
  var views=pending_views.get(-1-index,[])
  var impact=views.back()[0] if not views.is_empty() else elapsed
  for foe in alive(state.foes):
   var before=view_of(foe)
   var ratio=clampf(.05*F.div_floor(u.maxsp,10000),.05,.8)
   foe.hp=maxi(0,roundi(foe.hp-foe.maxhp*ratio))
   if foe.hp<before.hp and impact>=elapsed:
    var target=state.foes.find_custom(func(obj):return is_same(obj,foe))
    stage_view(foe,impact,before)
    events.append([target,impact,before.hp-foe.hp,foe.hp,before.hp])
   knocked_out(foe)
 ai.recalc(u)
func resolve_revivals():
 for u in state.team+state.foes:
  if not u.has("revive"):continue
  u.hp=u.maxhp if u.revive=="25" else maxi(u.hp,1)
  u.effects.erase(u.revive)
  u.effects.erase("1")
  u.erase("revive")
  ai.recalc(u)
  var index=(state.team if u.actor else state.foes).find_custom(func(v):return is_same(v,u))
  if index<0:continue
  var slot=-1-index if u.actor else index
  collapse_queue.erase(slot)
  retire_at.erase(slot)
  for j in range(events.size()-1,-1,-1):
   if events[j][0]!=slot:continue
   if events[j][3]<=0:revival_hits[j]=u.hp
   break
func finish_unit(u):
 # 131:182-201. Burning repeats the damage of the inflicting action.
 if u.hp>0 and u.effects.has("22") and u.has("curse_damage"):
  var old=u.hp
  var before_burn=view_of(u)
  u.hp=maxi(0,u.hp-u.curse_damage)
  var timing=u.get("action_end",[next_tick(),0])
  var at=timing[0]+timing[1]
  var slot=(state.team if u.actor else state.foes).find_custom(func(x):return is_same(x,u))
  if slot>=0:
   stage_view(u,at/40.,before_burn)
   events.append([-1-slot if u.actor else slot,at/40.,old-u.hp,u.hp,old])
   schedule_fades(events.size()-1)
   queue_track(int(db.burn_fx),at,unit_anchor(u),true,false,u)
  if old!=u.hp:hit_applied.emit(u,u.hp,timing[1])
 u.erase("action_end")
 ai.finish(u)
 preload("res://scripts/gear_events.gd").after_action(self,u)
 knocked_out(u)
 resolve_revivals()
func register_counter(pending,a,u,damage):
 if damage<=0 or a.actor==u.actor:return
 var keys=db.counters.keys()
 keys.reverse()
 for key in keys:
  if not u.effects.has(key):continue
  for request in pending:
   if is_same(request.unit,u):
    request.damage+=damage
    request.key=key
    return
  var cfg=db.counters[key]
  if u.has("casting") and cfg.size()>6 and cfg[6]==false:return
  pending.append({"unit":u,"damage":damage,"key":key})
  return
func settle(a,e,value,limit,skill=null):
 var adjusted=Special.adjust(a,e,skill,F.hp_factor(a,value,db),db,state.variables.get("25",0))
 # 120:787 calls 253:70-161 even when the talent multiplier is one.
 if a.get("can_use_talent",false) or e.get("can_use_talent",false) or a.get("is_talent_actor",false) or e.get("is_talent_actor",false):
  if a.get("can_use_talent",false):
   adjusted*=1.+.05*(a.talents.get("葬魂乱舞",0)+a.talents.get("天穹禁法",0))
  adjusted=roundi(adjusted)
 adjusted=F.polarity(a,e,adjusted)
 if not a.actor and e.actor and adjusted>0:
  adjusted=g.difficulty.incoming(state,adjusted)
 # T211's sole member is marked immortal and has only 1 HP.
 if not e.actor and e.id==176 and state.troop==211:limit=1
 var dealt=F.apply_damage(e,adjusted,limit)
 if e.hp>0 and dealt>0 and e.effects.has("217"):
  var pool=100*e.effects["217"]
  var heal=minf(pool,dealt)
  e.hp=mini(e.maxhp,roundi(e.hp+heal))
  e.effects["217"]=maxf(0,pool-heal)/100.
  if e.effects["217"]==0:ai.remove_state(e,"217")
 knocked_out(e)
 return dealt
# 110:316-408. Resolve each hit first, then apply the queue.
func record_spell(a,skill,sample):
 if not state.has("spell_history"):state.spell_history={}
 var key="%d/%d"%[a.id,skill.id]
 var history=state.spell_history.get(key,{"count":0,"recent":[]})
 history.count+=1
 history.recent.push_front(sample)
 if history.recent.size()>10:history.recent.pop_back()
 state.spell_history[key]=history

func sequence(a,targets,skill,display=false,riposte=null):
 var first_number=events.size()
 if skill!=null and int(skill.id)==72 and a.actor and not g.hd.is_empty() and skill.hits.size()==9:
  # Two rolls share the same source frame. Give each its own presentation cue.
  skill=skill.duplicate(true)
  var begin=int(skill.hits[0][0])
  var span=int(skill.hits[-1][0])-begin
  for i in 9:skill.hits[i][0]=begin+roundi(span*i/8.)
 if skill!=null and int(skill.id)==8 and a.actor and int(a.id) in [1,3] and not g.hd.is_empty():
  # Spread the six existing rolls over the burning vortex without editing the DB.
  skill=skill.duplicate(true)
  for i in skill.hits.size():skill.hits[i][0]=8+i*6
 if skill!=null and skill.has("correction") and targets.size()==1:
  targets=[ai.corrected_target(state.foes if a.actor else state.team,skill,targets[0])]
 targets=F.reflected_targets(a,targets,skill,db)
 var source=a if skill==null else skill
 var initial_views=targets.map(view_of)
 # prepare_states may apply non-resistible states during the initial roll.
 var newly_lit=[]
 var action_start=tracks.size()
 if F.has_id(source.plus_state_set,22):
  newly_lit=targets.filter(func(u):return not u.effects.has("22"))
 var sample=[0,0,0,0]
 var queue=[]
 var totals=[]
 totals.resize(targets.size())
 totals.fill(0)
 var counts=totals.duplicate()
 var critical=false
 var disk={}
 if skill!=null and skill.id==23 and a.actor and int(a.id) in [2,4] and not targets.is_empty():
  var bodies=[]
  for unit in targets:
   var height=body_height(unit)
   bodies.append([body_foot(unit)-Vector2(0,height*.48),clampf(height*.34,12.,45.)])
  disk=lights.treasures.disk_plan(bodies,source.hits)
 for h in source.hits:
  for j in targets.size():
   if not disk.is_empty() and j not in disk.contacts[h[0]]:continue
   var e=targets[j]
   var base=normal(a,e) if skill==null else skill_base(a,e,skill,a.level)
   var result={}
   var roll=F.resolve(a,e,skill,base,db,result,ai.tape)
   if skill!=null and skill.id==48 and a.actor and state.team.size()>=2:
    var partner=state.team[1]
    var second=F.resolve(partner,e,skill,skill_base(partner,e,skill,partner.level),db,{},ai.tape)
    if second!=null:roll=second if roll==null else roll+second
   if roll==null:
    if a.actor!=e.actor and (not a.actor or display):queue.append([j,h[0],null])
    continue
   if result.has("critical") and not e.effects.has("99"):critical=true
   var link=e.effects.has("19") and F.can_link(source,skill)
   if link and not e.actor:roll-=abs(roll)/2
   var part=F.portion(roll,h[1])
   if riposte!=null and riposte.damage>0:
    var mult=riposte.mult
    if a.actor and mult!=0:mult+=result.get("critical",0)
    var extra=riposte.damage*mult
    if a.get("weapon_id",0)==64:extra*=2*(1+a.dex*.0004)
    part+=roundi(extra)
    riposte.damage=0
   if skill==null or (skill.atk_f>0 and skill.power+F.upgrade(skill,a.actor,a.level,state.variables.get("25",0),1)!=0):ai.shock(e)
   var additions=ai.prepare_states(e,source.plus_state_set,is_same(e,a))
   if F.has_id(source.element_set,36):e.erase("casting")
   queue.append([j,h[0],part,link and e.actor,additions])
 var lead=0
 var punches=false
 var start_tick=0
 var phase=action_frame if action_frame>=0 else int(g.clock*40.)
 var visual=skill
 if skill==null and a.actor and display:
  for w in db.heroes[str(int(a.id))].weapons:
   if int(w.id)==int(a.weapon_id):
    visual=w
    break
 elif skill==null and not a.actor:
  visual=a
 if visual!=null and visual.has("animation2_id"):
  var source_id=int(visual.get("animation1_id",0))
  var effect_id=int(visual.animation2_id)
  if db.fx.has(str(source_id)):
   lead=maxi(0,2*db.fx[str(source_id)][1].size()-10)+int(visual.get("cast",0)==0)
  if skill!=null and int(skill.id)==317 and not a.actor and not g.hd.is_empty():
   lead+=32 # Hold the invocation 0.8 s longer, including the effect and resolution.
  if skill!=null and int(skill.id)==1 and a.actor and int(a.id) in [1,3] and not g.hd.is_empty():
   lead+=lights.phoenix.EXTRA_FLIGHT
  start_tick=maxi(next_tick(),ring.arrival_tick())
  var first_track=tracks.size()
  if lead>0:queue_track(source_id,start_tick,unit_fx_anchor(source_id,a),true,true,a)
  if db.fx.has(str(effect_id)):
   var full=g.media.battle_fx[str(effect_id)].position==3
   for j in targets.size():
    if full and j>0:break
    var connected=queue.any(func(q):return q[0]==j and q[2]!=null)
    queue_track(effect_id,start_tick+lead,unit_fx_anchor(effect_id,targets[j]),connected,j==0,targets[j])
  if skill!=null and int(skill.id)==48 and a.actor and not g.hd.is_empty():
   # First beat belongs to the phoenix. The next four use First Moon's own sheet.
   var moon_start=start_tick+lead+2*int(skill.hits[1][0]-db.skills["16"].hits[0][0])+(phase+lead)%2
   for j in targets.size():
    queue_track(120,moon_start,unit_fx_anchor(120,targets[j]),queue.any(func(q):return q[0]==j and q[2]!=null),j==0,targets[j])
    if g.media.battle_fx["120"].position==3:break
  if a.actor:
   var slot=state.team.find(a)
   if slot>=0:
    var zoom=party_rect(slot).size.y/(g.party[slot].get_child(1).texture.get_height()/4.)
    for i in range(first_track,tracks.size()):
     var track=tracks[i]
     if not g.hd.is_empty():chapter_art.bind(track,int(a.id),slot,db.fx[track.id][0])
     var limit=ACTOR_CELLS.get(db.fx[track.id][0],0)
     if limit and trial_region(a).has_area():
      track.performer=slot
      track.actor_cells=limit
      if skill!=null and int(skill.id)==2 and int(a.id) in [1,3] and track.id in ["1","2"]:
       # Preserve every MOD cell, including overlapping silhouettes and blank frames.
       track.original_combo=true
       track.combo_target_x=body_foot(targets[0]).x
       if track.id=="2" and int(a.id)==3:
        track.finish_at=track.end_tick-10
        track.end_tick+=12
       track.combo_start=start_tick
       track.actor_zoom=party_rect(slot).size.y/46.
       if track.id=="2":track.pos.y-=14.*track.actor_zoom
      if skill==null and int(a.id) in [1,3] and source.hits.size()==3 and effect_id in [4,106]:
       punches=true
       track.combo_start=start_tick
       if track.id==str(effect_id) and not tracks.slice(first_track,i).any(func(x):return x.has("fists")):
        track.fists=int(source.hits[0][0])*2+(phase+lead)%2
        track.end_tick+=8
        track.contacts=[]
        for hit in source.hits:
         if queue.any(func(q):return q[1]==hit[0] and q[2]!=null):
          track.contacts.append(track.fists+6*int(hit[0]-source.hits[0][0]))
     if skill==null and (track.id==str(source_id) or db.fx[track.id][0]==db.fx.get(str(source_id),[""])[0]):
      track.actor_zoom=zoom
     if skill!=null:continue
     for flash in g.media.battle_fx[track.id].flashes:
      if flash[1]==3:track.end_tick=maxi(track.end_tick,track.at+2*int(flash[0])+int(flash[2]))
  else:
   var animated=false
   for i in range(first_track,tracks.size()):
    var track=tracks[i]
    var sheet=db.fx[track.id][0]
    var cells=40 if sheet.begins_with("a小怪动作") else 10 if sheet in ["a妖梦动作.png","aUUZ动作.png","a道馆门徒动作.png","a拟态门徒动作.png"] else 0
    if sheet=="a黑衣符卡动作.png":cells=8
    if sheet=="a剑道馆弟子攻击.png":cells=20
    if cells:
     animated=true
     track.enemy_cells=cells
     track.attacker=a
     track.departing=track.id==str(source_id)
    if track.unit!=null and track.unit.actor and not track.hit and queue.any(func(q):return q[2]==null and is_same(targets[q[0]],track.unit)):
     track.evaded=true
   if not animated and not g.hd.is_empty() and poses.atlas.enemies.has(a.img):
    var contact=lead+(2*int(source.hits[0][0]) if not source.hits.is_empty() else 6)
    stationary.append([a,start_tick+maxi(6,contact)])
 if skill!=null and tracks.size()>action_start:
  lights.bind(self,action_start,a,targets,skill,start_tick,lead,(phase+lead)%2,queue)
  if not disk.is_empty() and tracks[action_start].has("light"):tracks[action_start].light.disk=disk
  motion.bind(self,action_start,tracks[action_start].get("light"))
 var shocked=[]
 var pending=[]
 var parries={}
 var allow_counter=riposte==null and not F.pierces(a,source,db)
 # Five flower marks prime the finisher. Preserve each roll and status check.
 var soul_cut=not a.actor and skill!=null and int(skill.id)==319
 for entry in queue:
  var j=entry[0]
  var e=targets[j]
  var old=e.hp
  if old<=0 and (skill==null or int(skill.scope) not in [5,6]):continue
  var tick=lead+2*int(source.hits[-1][0] if soul_cut else entry[1])+(phase+lead)%2
  var group=[]
  var spacing=4*(int(entry[1])-int(source.hits[0][0])) if punches else 0
  var contact_time=(start_tick+tick+spacing)/40.
  if display or (not a.actor and visual!=null and visual.has("animation2_id")):
   stage_view(e,contact_time,initial_views[j] if initial_views[j]!=null else view_of(e))
   initial_views[j]=null
  if entry[2]==null:
   var slot=(state.team if e.actor else state.foes).find_custom(func(u):return is_same(u,e))
   if slot>=0 and (not soul_cut or (entry[1]==source.hits[-1][0] and not queue.any(func(q):return q[0]==j and q[2]!=null))):
    var when=contact_time
    events.append([-1-slot if e.actor else slot,when,"MISS",old,old,0,skill!=null and int(skill.id)==42])
   continue
  if entry[3] and e.effects.has("19"):
   group=state.team.filter(func(u):return u.hp>0 and u.effects.has("19") and not is_same(u,e))
  group.append(e)
  var shares=F.distribute(group,entry[2]) if group.size()>1 else [entry[2]]
  if int(entry[2])>0:
   counts[j]+=1
   e.combo=e.get("combo",0)+1
   e.combo_ticks=500
  # 102 and 194 roll each passive guard once for the whole attack.
  if not parries.has(j):
   parries[j]=false
   for sid in range(85,79,-1):
    if e.effects.has(str(sid)) and F.draw(100,ai.tape)<3*(1+(sid-80)%3):parries[j]=true
  if parries[j] and shares[-1]>0:shares[-1]=0
  var strike=e.get("combo",0)
  var old_sp=e.sp
  var part=settle(a,e,shares[-1],1 if F.has_id(source.element_set,30) else 0,skill)
  # 099:1892 and 109:402. Animation clocks run at half the RGSS tick rate.
  if riposte==null:
   a.action_end=[start_tick,tick+int(db.damage_wait)]
  if e.hp!=old:hit_applied.emit(e,e.hp,tick)
  totals[j]+=part
  sample[0 if part>=0 else 1]+=absi(part)
  sample[2 if old_sp>=e.sp else 3]+=absi(old_sp-e.sp)
  if part>0 and not shocked.has(j):
   shocked.append(j)
   ai.reduce_layers(e)
  for id in entry[4]:ai.add_state(e,id,is_same(e,a))
  if skill!=null and int(skill.id)==4 and a.actor and is_same(a,e):
   a.xufu_states=["10","17"].filter(func(key):return a.effects.has(key))
  for id in source.minus_state_set:ai.remove_state(e,str(int(id)))
  if source.minus_state_set.size():ai.recalc(e)
  knocked_out(e)
  if allow_counter:register_counter(pending,a,e,part)
  for i in group.size()-1:
   stage_view(group[i],contact_time,view_of(group[i]))
   var shared=settle(a,group[i],shares[i],0,skill)
   if allow_counter:register_counter(pending,a,group[i],shared)
  if display or (not a.actor and visual!=null and visual.has("animation2_id")):
   var target_id=state.foes.find_custom(func(obj):return is_same(obj,e))
   if e.actor:target_id=-1-state.team.find_custom(func(obj):return is_same(obj,e))
   if soul_cut and events.size()>first_number and events[-1][0]==target_id and not events[-1][2] is String:
    events[-1][2]+=part
    events[-1][3]=e.hp
   else:events.append([target_id,contact_time,part,e.hp,old,strike])
 schedule_fades(first_number)
 if visual!=null and visual.has("animation2_id") and (skill==null or int(skill.get("scope",0)) in [1,2] or targets.any(func(u):return u.actor!=a.actor)):
  schedule_total(first_number,a.actor,start_tick/40.)
 if not g.hd.is_empty():hit_audio.bind(self,action_start,first_number,skill,a)
 if F.has_id(source.plus_state_set,22):
  # Defer only the new looping flame. Keep mechanics and hit timing intact.
  # The marker belongs to this action, not subsequent counters or turns.
  if not newly_lit.is_empty() and tracks.size()>action_start:
   var last=tracks[action_start]
   for t in range(action_start+1,tracks.size()):
    if tracks[t].end_tick>last.end_tick:last=tracks[t]
   last.ignite_after=newly_lit.filter(func(u):return u.effects.has("22"))
  for j in targets.size():
   if targets[j].effects.has("22"):targets[j].curse_damage=totals[j]
 resolve_revivals()
 enqueue_counters(a,pending)
 if a.actor and skill!=null and skill.has("common_event_id") and riposte==null:
  if display:record_spell(a,skill,sample)
  a.last_output=totals.reduce(func(sum,n):return sum+n,0)
  Special.after(self,a,skill,targets,counts,critical)
  if a.can_use_talent and F.has_id(skill.element_set,6):
   a.at+=F.div_floor(a.talents.get("命运长夜",0)*10*state.maxat,100)
 if skill!=null and int(skill.get("common_event_id",0)) in [237,238]:
  Special.polarity_event(self,a,targets[0],int(skill.common_event_id))
 return totals
func complete_action(a,releasing=false):
 consume(a)
 finish_unit(a)
 count_turn(a)
 drain_forced()
 g.turn+=1
 if alive(state.foes).is_empty():
  victory()
  return
 if state.foes[state.target].hp<=0:target(1)
 # Troop 1 page 2 intervenes before the next AT tick.
 if not releasing:
  if state.troop==1 and g.events.tutorial_pending():
   state.resume_tutorial=true
   g.events.after()
  else:schedule()
# 086:109-149 and 133: remove_states_battle. No recovery on escape.
func remember_unit(actor):
 if not state.has("vitals"):state.vitals={}
 var kept={}
 for key in actor.effects:
  var turns=actor.effects[key]
  if not db.states[key].battle_only or (turns<0 and turns!=-3 and turns!=-4):kept[key]=turns
 state.vitals[str(int(actor.id))]=[actor.hp,actor.sp,kept]
func remember_party():
 for actor in state.team:remember_unit(actor)
var result_start=0.
var victory_pending=false
func sync_victory():
 if not victory_pending or g.mode!="win" or elapsed<result_start:return
 victory_pending=false
 g.play_victory()
 if state.get("result_sheet",{}).get("rows",[]).any(func(row):return row[3]>row[1]):
  g.effect("level_up")
 if state.get("result_sheet",{}).get("learned",false):g.effect("learn_se")
var spoils=[]
var progress_rows=[]
func victory():
  var drops={}
  var learned=false
  var base_exp=0
  spoils.clear()
  progress_rows.clear()
  if state.get("abort_page",false):return
  g.mode="win"
  victory_before_cleanup.emit()
  var before_cleanup=state.team.map(view_of)
  g.kit.check_boss_titles()
  g.kit.record_victory()
  var xp=0
  var gold=0
  var reward_key=g.events.active if g.events.active!="" else str(g.stage)
  var bonus=""
  if not state.cleared.has(reward_key):
   troop_pages(int(state.round_no),true)
   bonus=state.get("page_reward","")
   var gold_plus=0.
   var item_plus=0
   var special=state.variables.get("491",0)==3
   for actor in state.team:
    if actor.effects.has("148"):gold_plus+=.2
    if actor.effects.has("283"):gold_plus+=.1
    if special:gold_plus+=.7
    if actor.effects.has("274"):item_plus+=10
   var treasures=[]
   var levels=0
   for foe in state.foes:
    xp+=foe.exp
    levels+=foe.level
    gold+=foe.gold*(1+gold_plus)
    if F.draw(100,ai.tape)<foe.drop_chance+item_plus:treasures.append_array(foe.drops)
   for drop in treasures.slice(0,6):
    var prior=g.kit.count(drop[0])
    gain(drop[0],1,drop[1])
    if g.kit.count(drop[0])>prior:
     spoils.append(g.texts.item(drop[0]))
     drops[drop[0]]=drops.get(drop[0],0)+1
   var average=F.div_floor(levels,state.foes.size())
   if not state.has("actor_xp"):state.actor_xp={}
   var first=0
   for actor in state.team:
    var extra=.1 if actor.effects.has("268") else 0.
    if special:extra+=.2
    var gain=F.xp_award(actor.level,average,xp*(1+extra))
    if actor.hp<=0 or actor.effects.keys().any(func(k):return db.states[k].cant_get_exp):gain=0
    if actor.id==members()[0]:first=gain
    var prior=xp_for(actor.id)
    state.actor_xp[str(int(actor.id))]=clampi(prior+gain,0,9999999)
    progress_rows.append([g.texts.unit(actor),actor.level,xp_for(actor.id)-prior])
   if not state.has("vitals"):state.vitals={}
   for i in state.team.size():
    var actor=state.team[i]
    var updated=stats(i)
    if updated.level>actor.level and updated.skills.any(func(skill):return skill not in actor.skills):learned=true
    progress_rows[i].append(updated.level)
    if actor.effects.has("324"):state.flags["720"]=1
    for key in actor.effects.keys():
     if db.states[key].battle_only:ai.remove_state(actor,key,true)
    ai.recalc(actor)
    var values=F.after_battle(actor,updated)
    actor.hp=values[0]
    actor.sp=values[1]
    if actor.weapon_id==82:state.variables["237"]=state.variables.get("237",0)+1
    remember_unit(actor)
    for key in ["level","maxhp","maxsp"]:actor[key]=updated[key]
   base_exp=int(xp)
   xp=first
   state.cleared[reward_key]=true
   state.xp=xp_for(members()[0])
   gold=roundi(gold)
   var before_gold=state.gold
   gain_gold(gold)
   gold=state.gold-before_gold
  result_start=maxf(next_tick()/40.,elapsed+ring.arrival_tick()/40.)
  for hit in events:result_start=maxf(result_start,hit[1])
  for i in state.team.size():stage_view(state.team[i],result_start,before_cleanup[i])
  state.result_sheet={"learned":learned,"rows":progress_rows.duplicate(true),"xp":base_exp,"gold":gold,"drops":drops,"bonus":bonus}
  g.logtext=g.texts.message("log/reward",{"xp":int(xp),"gold":int(gold),"level":level(),"bonus":bonus})
  return
func manage(k):
 if k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
  sheet=posmod(sheet+(1 if k in [KEY_DOWN,KEY_S] else -1),members().size())
func background_data(name):
 if g.map_id==28 and state.get("troop",0)==27:return ring.cfg.backgrounds.burning_dojo
 return ring.cfg.backgrounds.get("spirit_dojo" if g.map_id in [25,26,27] else name)

func stage_layout():
 if not (g.item is Array) or g.item.size()<5 or g.hd.is_empty():return null
 var bg=background_data(g.item[4])
 return ring.cfg.stages.get(bg.stage) if bg!=null else null

# Each column shares a scale and a baseline across the five drawn poses.
var combo=preload("res://scripts/mokou_combo.gd").new()
var fallen_sheet
func fallen_boss(h,a,p,height):
 var id=int(a.id)
 ring.decor.sigil(h,p,false,false,0.,clampf(height/76.,.8,2.5))
 match id:
  12,13:lights.director.frame(h,lights.director.FALLEN,p,height)
  9:fallen(h,{"id":5},Rect2(p-Vector2(0,height-5.),Vector2(0,height)))
  2,22:opponents.draw(h,a,8,p,height)
  _:
   var body=g.artwork(a.img)
   var dim=body.get_size()*foe_scale(a)
   var angle=PI*.5 if dim.y>dim.x else PI
   var extent=dim.x if dim.y>dim.x else dim.y
   h.draw_set_transform(p-Vector2(0,extent*.5),angle,Vector2.ONE)
   h.draw_texture_rect(body,Rect2(-dim*.5,dim),false,Color("b3aabd"))
   h.draw_set_transform_matrix(Transform2D.IDENTITY)

func fallen(h,a,dest):
 if fallen_sheet==null:
  var image=preload("res://scripts/hd_image.gd").art("res://art/battle/down.png")
  image.generate_mipmaps()
  fallen_sheet=ImageTexture.create_from_image(image)
 var size=fallen_sheet.get_size()/Vector2(1,5)
 var foot=Vector2(dest.get_center().x,dest.end.y-5)
 var extent=size*dest.size.y/size.x*1.16
 var rect=Rect2(foot-extent*Vector2(.5,.89),extent)
 h.draw_texture_rect_region(fallen_sheet,rect,Rect2(Vector2(0,(int(a.id)-1)*size.y),size))
var gesture_sheet
const GESTURES=[
 [Rect2(72,1,325,472),Rect2(496,1,323,472)],
 [Rect2(6,489,411,423),Rect2(447,489,416,423)],
 [Rect2(1,918,431,430),Rect2(444,918,437,430)],
 [Rect2(48,1360,381,397),Rect2(495,1360,375,397)]]

func gesture(a,row):
 if g.hd.is_empty() or int(a.id) not in [1,2,3,4]:return Rect2()
 var index=(0 if row==1 else -1) if int(a.id) in [1,3] else {1:1,4:2,3:3}.get(row,-1)
 if index<0:return Rect2()
 if gesture_sheet==null:
  var image=preload("res://scripts/hd_image.gd").art("res://art/battle/gestures.png")
  image.generate_mipmaps()
  gesture_sheet=ImageTexture.create_from_image(image)
 return GESTURES[index][int(a.id>2)]

func twig_tip(time):
 # Fixed length, with the wrist as the origin even at the arc extremes.
 return Vector2(-45,-85).rotated(.11*sin(time))*1.32

func draw_cast(h,dest,region,sweep=0.):
 var scale=dest.size.x/region.size.x
 var pivot=Vector2(97,149)
 var tip=Vector2(52,64)
 var grip=dest.position+pivot*scale
 var arm=(tip-pivot)*scale
 var time=elapsed*3.8
 var points=PackedVector2Array()
 for i in 25:points.append(grip+twig_tip(time-(24-i)*.17).rotated(sweep)*scale)
 for i in 24:h.draw_line(points[i],points[i+1],Color(1,.83,.49,(i+1)*.037),1.25,true)
 var ray=points[-1]-grip
 var transform=Transform2D(arm.angle_to(ray),grip)
 var verts=PackedVector2Array()
 var uv=PackedVector2Array()
 for p in [Vector2.ZERO,Vector2(126,0),Vector2(126,149),Vector2(0,149)]:
  verts.append(transform*((p-pivot)*ray.length()/(tip-pivot).length()))
  uv.append((region.position+p)/gesture_sheet.get_size())
 h.draw_polygon(verts,PackedColorArray([Color.WHITE]),uv,gesture_sheet)
 for part in [Rect2(126,0,region.size.x-126,149),Rect2(0,149,region.size.x,region.size.y-149)]:
  h.draw_texture_rect_region(gesture_sheet,Rect2(dest.position+part.position*scale,part.size*scale),Rect2(region.position+part.position,part.size))
 h.skin.star(points[-1].x,points[-1].y,3,h.GOLD)

var trial_sheet
var early_sheet
# Original costumes, characters 1 and 2. Rows match STANCES below.
const EARLY_STANCES=[
 [Rect2(63,15,270,409),Rect2(421,27,302,397)],
 [Rect2(40,435,297,413),Rect2(398,432,340,416)],
 [Rect2(45,866,292,385),Rect2(434,877,300,374)],
 [Rect2(24,1262,324,346),Rect2(382,1288,386,320)],
 [Rect2(6,1618,348,360),Rect2(355,1650,432,328)]]
const STANCES=[
 [Rect2(66,16,190,310),Rect2(355,24,221,302),Rect2(708,14,182,312)],
 [Rect2(50,338,224,312),Rect2(346,332,257,318),Rect2(698,338,207,312)],
 [Rect2(54,677,229,300),Rect2(377,688,228,289),Rect2(692,690,216,287)],
 [Rect2(35,1030,251,262),Rect2(338,1036,284,256),Rect2(675,1040,265,252)],
 [Rect2(23,1340,289,265),Rect2(316,1360,319,245),Rect2(640,1355,307,250)]]
func stance(a,hp,slot=-1):
 if hp<=0:return 3
 if slot>=0 and not ring.steps.is_empty():
  var shown=ring.steps[0][1][slot]
  if shown[1]:return 1
  if shown[3]:return 2
 else:
  var displayed=shown_unit(-1-slot) if slot>=0 else a
  if displayed.has("casting"):return 1
  if displayed.guard:return 2
 return 3 if hp*4<=a.maxhp else 0

var chapter_art=preload("res://scripts/chapter_party_art.gd").new()
func costume_sheet(actor):
 return early_sheet if int(actor.id) in [1,2] else trial_sheet

func trial_region(actor,row=0):
 if g.hd.is_empty():return Rect2()
 var column=ring.cfg.columns.get(str(int(actor.id)))
 if column==null:return Rect2()
 var early=int(actor.id) in [1,2]
 if costume_sheet(actor)==null:
  var im=preload("res://scripts/hd_image.gd").art("res://art/battle/early_party.png" if early else "res://art/battle/party_chibi.png")
  if im==null:return Rect2()
  im.generate_mipmaps()
  if early:early_sheet=ImageTexture.create_from_image(im)
  else:trial_sheet=ImageTexture.create_from_image(im)
 return (EARLY_STANCES if early else STANCES)[row][int(column)]

# Only replace the character cells. The rest of each sheet contains strikes and particles.
const ACTOR_CELLS={"a妹红-格斗.png":40,"a妹红符卡动作.png":10,"a辉夜 平砍.png":2,"a辉夜平砍2.png":2,"a妖梦动作.png":10}
func pose_playing(slot):
 for track in tracks:
  if track.get("performer",-1)!=slot:continue
  if track.has("combo_start"):
   if (track.id=="2" or track.has("fists")) and elapsed*40.>=track.combo_start and elapsed*40.<track.end_tick:return true
   continue
  var frame=floori((elapsed*40.-track.at)*.5)
  var cells=g.media.battle_fx[track.id].frames
  if frame<0 or frame>=cells.size():continue
  for c in cells[frame]:
   if c[0]<track.actor_cells and c[6]>0:return true
 return false

func party_rect(i):
 var size=g.party[i].get_child(1).texture.get_size()/4
 var stage=stage_layout()
 if state.get("troop",0)>=35 and state.troop<=51:
  size*=112./size.y
  var feet=Vector2(798+i*35,220+i*109)
  if stage!=null and g.item[4]=="b沙漠.jpg":
   if state.team.size()>stage.feet.size():feet=Vector2(773+(i%2)*146,371+(i/2)*146+(i%2)*42)
   else:feet=Vector2(stage.feet[i][0],stage.feet[i][1])
  return Rect2(feet-Vector2(size.x*.5,size.y),size)
 if stage==null or i>=stage.feet.size():return Rect2(Vector2(805+i*23,144+i*116),size*2)
 var pose=stage.feet[i]
 size*=pose[2]
 return Rect2(Vector2(pose[0]-size.x*.5,pose[1]-size.y+5),size)

func body_foot(unit):
 if unit.actor:
  var rect=party_rect(state.team.find(unit))
  return Vector2(rect.get_center().x,rect.end.y-5.)
 var foot=unit_anchor(unit)
 if state.foes.size()==1 and stage_layout()==null:foot.y=363.
 return foot+Vector2(0,foe_height(unit)*.06)

func body_height(unit):
 if unit.actor:
  var height=party_rect(state.team.find(unit)).size.y
  return height if g.hd.is_empty() else chapter_art.model_height(int(unit.id),height)
 if (opponents.handles(unit) or unit.img in ["b幽幽子.png","b妖梦.png"]) and not g.hd.is_empty():return foe_height(unit)
 return g.artwork(unit.img).get_height()*foe_scale(unit)

func pose_reference(unit,custom):
 if custom:return 472. if int(unit.id) in [1,3] else 430.
 return trial_region(unit).size.y

func party_anchor(i):
 return party_rect(i).get_center() if stage_layout()!=null or int(state.get("troop",0)) in range(35,52) else Vector2(852,198+116*i)

const DEADLINE=preload("res://scripts/turn_clock.gd")
func remaining_turns():
 if g.mode!="battle" or not state.flags.get("24",0):return -1
 # Troop page zero starts V30. Use the displayed turn while the previous action is animating.
 var count=int(state.variables.get("30",0))
 return maxi(0,count+int(state.round_no)-int(displayed_turn()[1]))

func point(i):
 var n=state.foes.size()
 var layout=stage_layout()
 if layout!=null:
  var group=layout.groups.get(str(int(state.get("troop",0))),[])
  if n==1:return Vector2(layout.solo[0],layout.solo[1])
  if group.size()==n:return Vector2(group[i][0],group[i][1])
 if n==1:return Vector2(305,355)
 var spots=ring.cfg.formations.get(str(int(state.get("troop",0))),[])
 var ground=layout.get("ground_start",0) if layout!=null else 0
 if spots.size()==n:
  var dy=0.
  if ground>0:
   var top=spots[0][1]
   for pt in spots:top=minf(top,pt[1])
   dy=maxf(0.,ground-top)
  return Vector2(spots[i][0],spots[i][1]+dy)
 if g.map_id in [35,36,67,68,71]:
  # Keep the back rank on the sand, away from the rock on the left.
  if n==2:return [Vector2(506,311),Vector2(298,413)][i]
  if n==3:return [Vector2(510,318),Vector2(346,442),Vector2(242,307)][i]
  var phase=i*TAU/n-.35
  return Vector2(386+176*cos(phase),381+99*sin(phase))
 var angle=i*TAU/n-.35
 return Vector2(326+232*cos(angle),maxf(351,ground+156)+156*sin(angle))
func inventory(h):
 g.kit.bag_draw(h)
 if book_page>=0:
  var info=state.book_flow.prompt
  h.box(90,224,1100,246,Color("101f32"))
  h.art(g.kit.product("英雄之书").icon,129,241,40,40)
  g.dialogue.draw(h,"英雄之书",182,273,848,24,h.GOLD,false)
  g.dialogue.sync(g)
  g.dialogue.draw(h,g.dialogue.body,130,333,1030,20,h.PAPER)
  if book_page==2:
   for opt in 2:h.txt(140+180*opt,410,("▶  " if opt==book_choice else "")+info.options[opt],24,h.GOLD if opt==book_choice else h.DIM)

func panel(h):
 g.kit.draw_panel(h)

# Presentation only. x/y are the foot offset, z is the recoil angle.
func reaction(i,light):
 var side=1. if i<0 else -1.
 var rise=0.
 var force=0.
 if light!=null and light.id in [39,311] and light.has("targets"):
  var unit=state.team[-1-i] if i<0 else state.foes[i]
  for j in light.targets.size():
   if is_same(light.targets[j],unit):
    var t=elapsed*40.-light.start
    rise=lights.contact_fx.lift(light,j,t)
    # A landing outlasts the final contact. Only settle a target that was lifted.
    if rise<=12. and t>light.hits[-1] and lights.contact_fx.lift(light,j,t-6.)>12.:
     force=.23
    break
 for ev in events:
  if ev[0]!=i or ev[3]>=ev[4] or ev[3]<=0:continue
  var age=elapsed-ev[1]
  if age<0. or age>=.32:continue
  force=maxf(force,(.57+.43*smoothstep(0.,.055,age))*(1.-smoothstep(.07,.32,age)))
 var air=clampf(rise/90.,0.,1.)
 return Vector3(side*(force*10.+air*7.),-rise,side*(force*.115+air*.21))

# Restart on a real hit only. Never interrupt airborne art or recover on a miss.
func hit_age(i):
 var ticks=INF
 for ev in events:
  if ev[0]==i and ev[3]<ev[4] and ev[3]>0 and ev[1]<=elapsed:
   ticks=minf(ticks,(elapsed-ev[1])*40.)
 return ticks

func draw_wound(h,id,i,pivot,size,tint,mirror=false):
 var age=hit_age(i)
 var settle_at=[0.,5.,8.,4.,8.,6.][id]
 if age>=settle_at and tint.a<=.01:
  idle.recover(h,id,pivot,size,mirror)
 else:idle.hurt(self,h,id,pivot,size,tint,mirror)

func recoil(i):
 return reaction(i,lights.current(self)).x

func airborne_target(h,a,pivot,height,mirror):
 var center=pivot-Vector2(0,height*.48)
 if opponents.handles(a) and not g.hd.is_empty():
  var s=opponents.sample(a,8,height)
  h.draw_texture_rect(s[0],Rect2(center-s[1]*.5,s[1]),false)
  return
 if not a.actor and a.img=="b幽幽子.png" and not g.hd.is_empty():
  lights.director.frame(h,8,center,foe_height(a))
  return
 var id=int(a.id) if a.actor else (5 if a.img=="b妖梦.png" else 0)
 if not g.hd.is_empty() and id in chapter_art.SHEETS:
  chapter_art.paint(self,h,id,5,pivot,height,Color.TRANSPARENT,0)
  return
 if id in [1,2,3,4,5] and not g.hd.is_empty():
  idle.airborne(h,id,center,height,mirror)
  return
 var tex=foe_pose(a) if not a.actor else costume_sheet(a)
 var region=Rect2(Vector2.ZERO,tex.get_size()) if not a.actor else trial_region(a)
 if a.actor and not region.has_area():
  tex=g.party[members().find(id)].get_child(1).texture
  region=Rect2(Vector2(0,tex.get_height()/4.),tex.get_size()/4.)
 var size=region.size*(height/region.size.y)
 h.draw_set_transform(center,(-1. if mirror else 1.)*PI*.5,Vector2.ONE)
 h.draw_texture_rect_region(tex,Rect2(-size*.5,size),region)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func stagger(h,pivot,angle):
 var tr=Transform2D(angle,Vector2.ZERO)
 tr.origin=pivot-tr*pivot
 h.draw_set_transform_matrix(tr)

func shown_hp(i):
 var hp=null
 for j in events.size():
  var ev=events[j]
  if ev[0]!=i:continue
  if hp==null:hp=ev[4]
  if ev[1]>elapsed:break
  hp=revival_hits.get(j,ev[3])
 return shown_unit(i).hp if hp==null else hp
func prediction():
 var order=[]
 for a in alive(state.team):order.append([delay(a),g.texts.unit(a).split(" ")[-1],true])
 for e in alive(state.foes):order.append([delay(e),g.texts.unit(e),false])
 order.sort_custom(func(x,y):return x[0]<y[0])
 return order
var backdrops={}
func backdrop(h,name):
 var data=background_data(name)
 if data!=null and not g.hd.is_empty():
  if not backdrops.has(data.path):
   var im=preload("res://scripts/hd_image.gd").art(data.path)
   if im!=null:
    im.generate_mipmaps()
    backdrops[data.path]=ImageTexture.create_from_image(im)
  if backdrops.has(data.path):
   h.draw_texture_rect(backdrops[data.path],Rect2(0,0,1280,720),false,Color(data.light))
   h.box(0,0,1280,720,Color(data.shade))
   return
 h.draw_texture_rect(g.tex(name),Rect2(0,-48,1280,768),false)
 h.box(0,0,1280,720,Color("10152247"))

func spark_quantity():
 return maxi(0,mini(db.spark.amount,99+state.variables.get("11",0)-int(state.loot.get(db.spark.name,0))))

func foe_scale(a):
 var size=foe_height(a)
 var art=g.artwork(a.img).get_size()
 return minf(size/art.x,size*.93/art.y)

func foe_height(a):
 if not g.hd.is_empty() and poses.CH2.has(a.img):return poses.CH2[a.img][2]
 # Logical pixels on the 1280x720 battle canvas. The source files include
 # different margins, so the two redrawn bodies need explicit footprints.
 if not g.hd.is_empty():
  match a.img:
   "b幽幽子.png","b妖梦.png":
    if not state.get("team",[]).is_empty() and not g.party.is_empty():
     var slot=state.team.find_custom(func(u):return int(u.id)==5)
     return party_rect(slot if slot>=0 and slot<g.party.size() else 0).size.y
    return 108.
   "b剑道馆弟子1.png":return 108
   "b黑衣人1.png":
    var slot=state.get("team",[]).find_custom(func(u):return int(u.id) in [1,3])
    var reference=party_rect(slot).size.y if slot>=0 and slot<g.party.size() else 100.
    # The hood and narrow cloak give him less visual weight at equal height.
    return reference*1.12
   "bS娘.png":return 108.
   "b香霖子.png":return 101.
   "b拟态门徒.png":return 116
   "b小蜜蜂.png":return 34
   "b影牙巨龙.png":
    if state.foes.size()==1:return 346.
 var height=g.tex(a.img).get_height()
 return mini(357 if state.foes.size()==1 else (155 if state.foes.size()<5 else 108),roundi(height*lerpf(2.05,3.15,smoothstep(48.,108.,height))))

func breath_scale(seconds,slot):
 var phase=fposmod(seconds/(3.35+.19*(slot%4))+slot*.381966,1.)
 var breath=smoothstep(.0,.39,phase) if phase<.39 else 1.-smoothstep(.39,.94,phase)
 return 1.+.014*(breath-.5)

func dizzy_boss(h,a,p,size,tint):
 var id=int(a.id)
 var t=g.idle_seconds
 var tilt=0.
 var drop=0.
 var body=g.artwork(a.img)
 match id:
  9:
   idle.paint(self,h,5,p,size,t*.86,tint,true,true)
   return
  12,13:
   var wave=t*(3.05 if id==12 else 4.25)
   lights.director.frame(h,14,p,size,1.,1.,.07*sin(wave)+.035*sin(wave*2.),2.+sin(wave))
   return
  2:
   opponents.draw(h,a,opponents.COWER,p,size,false,2.5+1.8*sin(t*12.)*pow(.5+.5*cos(t*4.),2.))
   return
  22:
   h.draw_set_transform(p,.105+.057*sin(t*2.8),Vector2.ONE)
   opponents.draw(h,a,7,Vector2.ZERO,size,false,1.+cos(t*5.6))
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
   return
  1:
   body=poses.flight(t*.46)
   tilt=.09*sin(t*2.65)
   drop=.048*sin(t*4.1)
  80:
   tilt=.06+.047*cos(t*2.1)
   drop=.024*sin(t*2.1)
  14,174:
   var buzz=t*(6.7 if id==14 else 8.4)
   tilt=.25*sin(buzz*.5)+.045*sin(buzz*3.)
   drop=.12*sin(buzz)
  16:tilt=.29+.12*cos(4.2*t)+.05*sin(13.*t)
  21:
   tilt=.37*sin(t*3.65)
   drop=.09*cos(t*7.3)
  23:
   tilt=.38*sin(t*5.)
   drop=-.16*absf(sin(t*3.6))
 var dim=body.get_size()*foe_scale(a)
 var center=p+Vector2(0,dim.y*(drop-.5))
 h.draw_set_transform(center,tilt,Vector2.ONE)
 h.draw_texture_rect(body,Rect2(-dim*.5,dim),false)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func idle_transform(h,foot,slot):
 if not tracks.is_empty() and lights.current(self)!=null:return
 var stretch=breath_scale(g.clock,slot)
 h.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2.DOWN*stretch,Vector2(0,foot.y*(1.-stretch))))

func foe_pose(a):
 var body=base_foe_pose(a)
 return g.hue_variant(body,240) if int(a.id)==8 and a.img=="b史莱姆.png" else body

func base_foe_pose(a):
 var active=lights.current(self)
 if active!=null and active.id==300 and is_same(active.actor,a):return g.artwork(a.img)
 if not g.hd.is_empty() and a.img==poses.DRAGON:return poses.flight(g.clock)
 if not g.hd.is_empty() and a.has("casting"):
  if a.img=="b幽幽子.png":return poses.enemy(a.img,1)
  if a.img=="b妖梦.png":return poses.enemy(a.img,1)
 for action in stationary:
  if not is_same(action[0],a):continue
  var t=elapsed*40.-action[1]
  if t>=-6 and t<11:return poses.enemy(a.img,1 if t< -1 else 2 if t<5 else 3)
 if not g.hd.is_empty() and a.img=="b幽幽子.png":return poses.enemy(a.img)
 return g.artwork(a.img)

var layers=preload("res://scripts/combat_layers.gd").new()
func draw(h):
 var light=lights.current(self)
 if light!=null and layers.ROUTES.has(light.id) and light.has("beats") and not light.victims.is_empty():
  if not is_instance_valid(layers.vp):layers.setup(g)
  if not light.has("layer_ready"):layers.bind_fx(self,light)
  layers.prepare(self,light)
  layers.soundtrack(self,h,light)
 if light!=null and light.id==327:
  lights.quake_camera(h,light,elapsed*40.-light.start)
  backdrop(h,g.item[4])
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 elif light!=null and light.get("volcano",false):
  lights.volcano.backdrop_kick(h,elapsed*40.-light.start-light.hits[0])
  backdrop(h,g.item[4])
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 else:
  backdrop(h,g.item[4])
 if light!=null:lights.background(self,h,light)
 if light!=null and light.has("layer_ready"):layers.draw_layer(self,h,light,true)
 var e=state.foes[state.target]
 var won=g.mode=="win" and g.events.outcome in ["","victory"] and state.has("result_sheet")
 var targeting=g.mode=="battle" and g.events.scene=="" and ring.tab=="enemy" and not ring.busy() and e.hp>0
 if targeting:
  var icons=ring.marks.visible_keys(e,db)
  ring.decor.scroll(h,not icons.is_empty())
  ring.marks.row(h,icons,Vector2(105,87),14,e,db,ring.bold_font(h))
  if not ring.enemy_face(h,e,Vector2(54,53),32,false):h.art(e.img,30,29,48,48)
  ring.label(h,g.texts.unit(e),93,45,192,20,h.GOLD)
  ring.label(h,"%d / %d"%[shown_hp(int(state.target)),e.maxhp],290,45,140,16,h.PAPER)
  ring.decor.bar(h,93,63,328,shown_hp(int(state.target)),e.maxhp,h.RED)
  if e.maxsp>0:
   var spirit=clampf(float(e.sp)/e.maxsp,0.,1.)
   h.box(93,70,328,3,h.INK)
   if spirit>0:h.box(93,70,328*spirit,3,Color("72cfff"))
 for i in state.foes.size():
  var a=state.foes[i]
  if not foe_visible(i) or motion.performing(light,a):continue
  var p=point(i)
  var size=foe_height(a)
  if state.foes.size()==1 and stage_layout()==null:p.y=363
  if is_boss(a) and shown_hp(i)<=0:
   fallen_boss(h,a,p+Vector2(0,size*.06),size)
   continue
  var tint=flash_at(a)
  if tint!=null and light!=null and light.id==98 and light.has("layer_ready") and light.victims.has(a):
   if layers.collapse(self,h,a):continue
  if tint!=null:
   if stage_layout()!=null:
    var width=g.artwork(a.img).get_width()*foe_scale(a)
    ring.decor.sigil(h,p+Vector2(0,size*.055),false,false,elapsed,clampf(width/84.,.39,1.5),foe_alpha(i))
   if targeting and state.foes.size()>1 and i==state.target:h.skin.glow(p.x,p.y-size*.36,size*.65,h.GOLD)
   var dizzy=is_boss(a) and shown_unit(i).effects.has("2") and not g.hd.is_empty()
   if not dizzy and not g.hd.is_empty() and a.img==poses.DRAGON:
    p.y-=8.*sin(TAU*g.clock/1.05-PI*.7)
   var impact=reaction(i,light)
   p+=Vector2(impact.x,impact.y)
   var pivot=p+Vector2(0,size*.06)
   if dizzy and impact.z==0. and impact.y>=-12.:
    dizzy_boss(h,a,pivot,size,tint)
    continue
   if not dizzy and is_boss(a) and foe_cast(i) and impact.y>=-12.:
    lights.chant(h,a,pivot,size,g.clock)
   if impact.y< -12.:
    airborne_target(h,a,pivot,body_height(a),true)
    continue
   if opponents.handles(a) and not g.hd.is_empty():
    opponents.guard(self,h,a,pivot,size,impact.z!=0. or shown_hp(i)<=0,tint,i)
    continue
   if a.img=="b幽幽子.png" and not g.hd.is_empty():
    lights.director.guard(self,h,a,pivot,size,impact.z!=0.,tint,i)
    continue
   if impact.z!=0.:
    stagger(h,pivot,impact.z)
    if a.img=="b妖梦.png" and not g.hd.is_empty():
     draw_wound(h,5,i,pivot,size,tint,true)
     h.draw_set_transform_matrix(Transform2D.IDENTITY)
     continue
   var body=foe_pose(a)
   if not g.hd.is_empty() and a.img=="b鬼神大.png":
    if impact.z!=0. or hit_age(i)<5.:body=poses.enemy(a.img,2)
    elif foe_cast(i):body=poses.enemy(a.img,1)
   if not g.hd.is_empty() and a.img=="b妖梦.png":
    if foe_cast(i):drawings.draw(h,5,1,pivot,size,true)
    elif body!=g.artwork(a.img):drawings.draw(h,5,5,pivot,size,true)
    else:idle.paint(self,h,5,pivot,size,g.idle_seconds+.31,tint,true)
    continue
   if impact.z==0. and light!=null and is_same(light.actor,a) and not light.get("cast_list",[]).size() and light.has("victims") and light.id!=300:
    var move=lights.review.foe_shift(self,light,elapsed*40.-light.start)
    h.draw_set_transform_matrix(Transform2D(move.z,pivot+Vector2(move.x,move.y))*Transform2D(0.,-pivot))
   elif impact.z==0.:idle_transform(h,pivot,i+5)
   var ready=not g.hd.is_empty() and a.img=="b妖梦.png" and int(a.get("casting",{}).get("skill_id",0)) in [309,310,311]
   if ready:body=poses.dojo(0)
   var dim=body.get_size()*(body_height(a)/poses.IAIDO_HEIGHT if ready else foe_scale(a))
   var box=Rect2(p.x-dim.x/2.,p.y+size*.06-dim.y,dim.x,dim.y)
   if ready:box.size.x*=-1.
   var opacity=foe_alpha(i)
   h.draw_texture_rect(body,box,false,Color(1,1,1,opacity))
   tint.a*=opacity
   if tint.a>0:h.draw_texture_rect(mask_for(body),box,false,tint)
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
 for i in state.team.size():
  var a=state.team[i]
  var tex=g.party[i].get_child(1).texture
  var q=tex.get_size()/4
  var dest=party_rect(i)
  var staged_hp=shown_hp(-1-i)
  var tint=flash_at(a)
  if tint!=null and not motion.performing(light,a) and not pose_playing(i):
   var region=Rect2(Vector2(0,q.y),q)
   if staged_hp>0:ring.decor.sigil(h,Vector2(dest.get_center().x,dest.end.y-5),not ring.busy() and state.who==i,stance(a,staged_hp,i)==1,elapsed)
   if staged_hp<=0 and not g.hd.is_empty() and int(a.id) in [1,2,3,4,5]:
    fallen(h,a,dest)
    if not pouch and selected_scope() in [5,6] and i==ally_slot(selected_scope()):h.jewel(dest.end.x+15,dest.get_center().y,9,h.GOLD)
    ring.badge(h,i)
    continue
   var impact=reaction(-1-i,light)
   dest.position+=Vector2(impact.x,impact.y)
   if not g.hd.is_empty() and int(a.id) in chapter_art.SHEETS:
    var foot=Vector2(dest.get_center().x,dest.end.y-5.)
    var phase=stance(a,staged_hp,i)
    if staged_hp<=0:phase=6
    elif impact.y< -12.:phase=5
    elif impact.z!=0. or hit_age(-1-i)<4.:phase=4
    elif shown_unit(-1-i).effects.has("2"):phase=3
    if phase==4:stagger(h,foot,impact.z)
    var area=chapter_art.paint(self,h,int(a.id),phase,foot,body_height(a),tint,i)
    if phase==4:h.draw_set_transform_matrix(Transform2D.IDENTITY)
    if a.has("xufu_states"):lights.enhanced(h,a,area,phase,g.clock)
    if not pouch and selected_scope() in ([5,6] if staged_hp<=0 else [3,5]) and i==ally_slot(selected_scope()):
     h.jewel(area.end.x+15,area.get_center().y,9,h.GOLD)
    ring.badge(h,i)
    continue
   if impact.y< -12. and not g.hd.is_empty():
    airborne_target(h,a,Vector2(dest.get_center().x,dest.end.y-5.),dest.size.y,false)
    ring.badge(h,i)
    continue
   if impact.z!=0.:
    var pivot=Vector2(dest.get_center().x,dest.end.y-5.)
    stagger(h,pivot,impact.z)
    if not g.hd.is_empty() and int(a.id) in [1,2,3,4,5]:
     draw_wound(h,int(a.id),-1-i,pivot,dest.size.y,tint)
    else:
     h.draw_texture_rect_region(tex,dest,region)
    h.draw_set_transform_matrix(Transform2D.IDENTITY)
    ring.badge(h,i)
    continue
   var pose=stance(a,staged_hp,i)
   var visible_unit=shown_unit(-1-i)
   if visible_unit.effects.has("2") and not g.hd.is_empty() and int(a.id) in [1,2,3,4,5]:
    var foot=Vector2(dest.get_center().x,dest.end.y-5.)
    idle.paint(self,h,int(a.id),foot,dest.size.y,g.idle_seconds,tint,false,true)
    if not pouch and selected_scope() in [3,5] and i==ally_slot(selected_scope()):h.jewel(dest.end.x+15,dest.get_center().y,9,h.GOLD)
    ring.badge(h,i)
    continue
   if pose==2 and not g.hd.is_empty() and int(a.id) in [1,2,3,4,5]:
    var guard_box=idle.defend(self,h,int(a.id),Vector2(dest.get_center().x,dest.end.y-5.),dest.size.y,tint)
    if a.has("xufu_states"):lights.enhanced(h,a,guard_box,pose,g.clock)
    if not pouch and selected_scope() in [3,5] and i==ally_slot(selected_scope()):h.jewel(guard_box.end.x+15,guard_box.get_center().y,9,h.GOLD)
    ring.badge(h,i)
    continue
   if not g.hd.is_empty() and int(a.id) in [2,4] and visible_unit.effects.has("21") and not visible_unit.has("casting"):
    lights.treasures.focus(self,h,a,Vector2(dest.get_center().x,dest.end.y-5.),dest.size.y,1.,1.)
    ring.badge(h,i)
    continue
   if pose==0 and not g.hd.is_empty() and int(a.id) in [1,2,3,4,5]:
    var ground=Vector2(dest.get_center().x,dest.end.y-5.)
    var drawn=idle.paint(self,h,int(a.id),ground,dest.size.y,g.idle_seconds,tint)
    if a.has("xufu_states"):lights.enhanced(h,a,drawn[0],pose,g.clock,drawn[1])
    if not pouch and selected_scope() in [3,5] and i==ally_slot(selected_scope()):h.jewel(drawn[0].end.x+15,drawn[0].get_center().y,9,h.GOLD)
    ring.badge(h,i)
    continue
   # A queued turn can already have consumed casting before the HUD catches up.
   var seal=pose==1 and int(a.id) in [1,3]
   if not seal and not g.hd.is_empty() and int(a.id) in [3,4,5]:
    var id=int(a.id)
    var box=drawings.draw(h,id,drawings.STANCES[id][pose],Vector2(dest.get_center().x,dest.end.y-5.),dest.size.y)
    if a.has("xufu_states"):lights.enhanced(h,a,box,pose,g.clock)
    if not pouch and selected_scope() in [3,5] and i==ally_slot(selected_scope()):h.jewel(box.end.x+15,box.get_center().y,9,h.GOLD)
    ring.badge(h,i)
    continue
   var custom=gesture(a,pose) if staged_hp>0 else Rect2()
   var sample=custom if custom.has_area() else trial_region(a,pose)
   if sample.has_area():
    var foot=Vector2(dest.get_center().x,dest.end.y-5)
    var normal=pose_reference(a,custom.has_area())
    var height=dest.size.y*sample.size.y/normal
    var extent=Vector2(height*sample.size.x/sample.size.y,height)
    dest=Rect2(foot-Vector2(extent.x*.5,extent.y),extent)
    if custom.has_area() and int(a.id) in [2,4]:
     dest.position.x-=extent.x*.12
     if pose==3:
      var breath=1.6*sin(elapsed*5.4)
      dest.position.y+=breath
    tex=gesture_sheet if custom.has_area() else costume_sheet(a)
    region=sample
    if pose==1 and int(a.id)==5:
     tex=poses.dojo(0)
     region=Rect2(Vector2.ZERO,tex.get_size())
     extent=region.size*(body_height(a)/poses.IAIDO_HEIGHT)
     dest=Rect2(foot-Vector2(extent.x*.5,extent.y),extent)
    if pose==1 and custom.has_area() and int(a.id) in [2,4]:
     draw_cast(h,dest,region)
     if not pouch and selected_scope() in [3,5] and i==ally_slot(selected_scope()):h.jewel(dest.end.x+15,dest.get_center().y,9,h.GOLD)
     ring.badge(h,i)
     continue
   if pose==0:idle_transform(h,Vector2(dest.get_center().x,dest.end.y),i)
   h.draw_texture_rect_region(tex,dest,region,Color.WHITE if staged_hp>0 else Color(.3,.3,.3))
   if tint.a>0:h.draw_texture_rect_region(mask_for(tex),dest,region,tint)
   if a.has("xufu_states"):lights.enhanced(h,a,dest,pose,g.clock)
   if pose==0:h.draw_set_transform_matrix(Transform2D.IDENTITY)
  if not pouch and selected_scope() in [3,5] and i==ally_slot(selected_scope()):h.jewel(dest.end.x+15,dest.get_center().y,9,h.GOLD)
  ring.badge(h,i)
 if light!=null:
  motion.draw(self,h,light)
  lights.foreground(self,h,light)
  if light.has("layer_ready"):layers.draw_layer(self,h,light,false)
 for j in range(riposte_fx.size()-1,-1,-1):
  var cut=riposte_fx[j]
  var age=(elapsed-cut[2])*40.
  if age>14.:riposte_fx.remove_at(j)
  elif age>=-9.:lights.contact_fx.counter_cut(h,cut[0],cut[1],age,cut[3])
 if g.mode=="battle" or (won and elapsed<result_start) or (not won and not defeat_ready()):
  for side in [state.foes,state.team]:
   for i in side.size():
    var unit=side[i]
    var visible_unit=shown_unit(-1-i if unit.actor else i)
    if not visible_unit.effects.is_empty() and status_visible(unit,i):
     ring.marks.on_body(h,visible_unit,db,status_box(unit,i),g.clock+i*.37)
 if show_damage_numbers:draw_damage(h)
 draw_totals(h)
 if g.events.scene!="":return
 var remaining=remaining_turns()
 if remaining>=0:DEADLINE.draw(h,remaining)
 lights.draw_title(self,h,60 if remaining>=0 else 0)
 if g.mode=="battle":
  ring.draw(h)
  return
 if won:
  ring.rail(h)
  if elapsed>=result_start:ring.results(h,state.result_sheet,elapsed-result_start)
  return
 if (g.mode=="lost" or g.events.outcome in ["defeat","timeout"]) and not defeat_ready():
  ring.rail(h)
  return
 if g.mode=="lost":
  if defeat_ready():
   h.box(0,0,1280,720,Color(0.03,0.02,0.09,.32))
   ring.decor.panel(h,498,282,284,156,true)
   for i in 2:
    var rect=retry_rect(i)
    if retry_choice==i:
     h.skin.ribbon(rect.position.x,rect.position.y,rect.size.x,rect.size.y,h.skin.red,true)
     h.skin.butterfly(rect.position.x+23,rect.get_center().y,10,-.4)
    var text=["重试","返回标题"][i]
    var width=ring.bold_font(h).get_string_size(text,0,-1,21).x
    ring.label(h,text,640-width*.5,rect.get_center().y+8,200,21,h.PAPER if i==retry_choice else h.DIM)
  return
 ring.decor.panel(h,20,504,1240,205,true)
 ring.decor.cloud(h,Vector2(1114,659),30)
 if g.mode!="battle":
  var success=g.mode=="win" and g.events.outcome not in ["defeat","timeout"]
  h.moon.fit(g.texts.text("log/win" if success else ("log/end" if g.mode=="win" else "log/lose")),47,552,403,26,h.GOLD)
  h.moon.fit(g.logtext,465,548,750,18,h.PAPER)
  return

var retry_choice=0
func retry_rect(i):
 return Rect2(519,306+i*58,242,50)
func defeat_ready():
 if ring.busy():return false
 for hit in events:
  if elapsed<hit[1]+NUMBER_END:return false
 return true

var slots=[]
var sounds={}
var hit_audio=preload("res://scripts/hit_audio.gd").new()
func unit_anchor(unit):
 var side=state.team if unit.actor else state.foes
 var idx=side.find_custom(func(v):return is_same(v,unit))
 return party_anchor(idx) if unit.actor else point(idx)
func next_tick():
 var at=int(elapsed*40)
 for track in tracks:at=maxi(at,track.end_tick)
 for end in retire_at.values():at=maxi(at,ceili(end*40.))
 return at
func unit_fx_anchor(id,unit):
 var height=party_rect(state.team.find_custom(func(a):return is_same(a,unit))).size.y if unit.actor else foe_height(unit)
 return fx_anchor(id,unit_anchor(unit),unit.actor,Vector2(1280,720),height)
func fx_anchor(id,pos,actor,viewport_size,height=1.):
 # Section165. P0 full-screen animations 202 (enemy) and 199 (party).
 var position=int(g.media.battle_fx[str(id)].position)
 if position!=3:
  # MOD 166 uses integer quarter-height on party sprites and scaled pixels on foes.
  var offset=floorf(height*.25) if actor else height*.25
  return Vector2(pos.x,floorf(pos.y+(position-1)*offset))
 return Vector2(viewport_size.x*.5,viewport_size.y*(1./3. if actor else .5))
var flash_layer:ColorRect
var white_masks={}
func flash_at(unit):
 var now=int(elapsed*40)
 var latest=-1
 var color=Color.TRANSPARENT
 for track in tracks:
  if track.has("evaded") or track.get("custom_impact",false) or track.get("iaido",false) or track.get("treasure",false) or track.get("volcano",false) or track.get("eruption",false) or track.get("xufu",false) or track.get("curse_fire",false) or track.get("spirit_charge",false) or now<track.get("phoenix_hit",-1):continue
  if unit==null and track.id=="173":continue
  if unit!=null and not is_same(track.unit,unit):continue
  for q in g.media.battle_fx[track.id].flashes:
   if (q[1]==2)!=(unit==null):continue
   if q[3]!=0 and (q[3]==1)!=track.hit:continue
   var start=track.at+int(q[0])*2
   if track.has("fists"):start+=int(clampf(start-track.at-track.fists,0.,4.)*2.)
   if start>now or start<latest:continue
   latest=start
   var remaining=q[2]-(now-start)
   if remaining<=0:color=Color.TRANSPARENT
   elif q[1]==3:color=null
   else:
    # RGSS truncates the alpha after each Viewport.update.
    var alpha=int(q[7])
    for left in range(int(q[2]),int(remaining),-1):
     alpha=int(alpha*(left-1)/float(left))
    color=Color(q[4]/255.,q[5]/255.,q[6]/255.,alpha/255.*g.media.visual.flash_strength)
 return color
func mask_for(tex):
 if not white_masks.has(tex):
  var im=tex.get_image()
  im.convert(Image.FORMAT_RGBA8)
  var data=im.get_data()
  for k in range(0,data.size(),4):
   data[k]=255
   data[k+1]=255
   data[k+2]=255
  white_masks[tex]=ImageTexture.create_from_image(Image.create_from_data(im.get_width(),im.get_height(),im.has_mipmaps(),Image.FORMAT_RGBA8,data))
  white_masks[tex].set_size_override(Vector2i(tex.get_size()))
 return white_masks[tex]
# MOD scripts 165/166, including skill 186. The recipient determines the side.
func mirror_animation(id,actor):
 if int(id)==190:return true
 if actor:return int(id) in [80,477]
 return int(id) in [167,168,169,170,187,495]

func queue_track(id,at,pos,hit,sound=true,unit=null):
 tracks.append({"mirrored":mirror_animation(id,unit!=null and unit.actor),"unit":unit,"id":str(id),"at":at,"pos":pos,"hit":hit,"sound":sound,"last":-1,"end_tick":at+2*db.fx[str(id)][1].size()})
func hide_fx():
 if flash_layer:flash_layer.hide()
 for slot in slots:slot.hide()

func update_fx(h):
 hide_fx()
 if g.mode not in ["battle","win","lost"]:return
 sync_collapses()
 if remedy_cue!="" and elapsed>=remedy_at:
  g.effect(remedy_cue)
  remedy_cue=""
 for ev in events:
  if ev.size()==7 and ev[2] is String and ev[2]=="MISS" and not ev[6] and ev[1]<=elapsed:
   ev[6]=true
   g.effect("miss_swing")
 var tint=flash_at(null)
 var light=lights.current(self)
 if light!=null:
  var limit=.075 if light.id in [12,57,60,63,320,337,347,348,357,358,359,616,617,927] else .17
  tint.a=minf(limit,tint.a*(.26 if light.dash else .55))
 if tint.a>0:
  if not flash_layer:
   flash_layer=ColorRect.new()
   flash_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
   flash_layer.z_index=100
   h.add_child(flash_layer)
  flash_layer.color=tint
  flash_layer.size=h.get_viewport_rect().size
  flash_layer.show()
 var used=0
 for track in tracks:
  if track.has("audio_plan"):hit_audio.advance(self,h,track,elapsed*40.)
  var tick=elapsed*40.-track.at
  if track.has("finish_at") and elapsed*40.>=track.finish_at:
   if elapsed*40.<track.end_tick:
    var unit=state.team[track.performer]
    var obj=effect_slot(h,used)
    var s=drawings.Q.spell(15,body_height(unit),false)
    obj.texture=s[0]
    obj.region_rect=s[4]
    obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    obj.material=null
    obj.modulate=Color.WHITE
    obj.rotation=0.
    obj.flip_h=false
    obj.scale=s[1]/s[4].size
    obj.position=body_foot(unit)+Vector2(.5-s[2],-.5)*s[1]
    obj.show()
    used+=1
   continue
  if track.has("rainbow_speed"):
   if elapsed*40.>=track.end_tick:continue
   tick*=track.rainbow_speed
  if track.has("contacts"):
   while not track.contacts.is_empty() and tick+.00001>=track.contacts[0]:
    var contact=track.contacts.pop_front()
    if track.sound and not g.muted:
     var fx=g.media.battle_fx[track.id]
     for cue in fx.sounds:
      if cue[1]==PUNCH_IMPACT:
       play_cue(h,track,fx,cue,int(contact/2))
       break
  if track.has("fists") and elapsed*40.>=track.combo_start and elapsed*40.<track.end_tick:
   var offset=tick-track.fists
   var first=track.at+track.fists
   combo.attack(drawings,effect_slot(h,used),state.team[track.performer],party_rect(track.performer),track.pos,offset,first-track.combo_start,track.end_tick-first)
   used+=1
   tick-=clampf(offset,0.,12.)*2./3.
  if tick<0:continue
  used=draw_track(h,track,floori(tick*.5),used,fposmod(tick*.5,1.))
 if g.mode!="battle" or (not ring.busy() and ring.tab=="status"):return
 for side in [state.foes,state.team]:
  for i in side.size():
   var a=side[i]
   if not burn_visible(a) or not status_visible(a,i):continue
   var box=status_box(a,i)
   if menu_overlaps(box):continue
   var spr=effect_slot(h,used)
   used+=1
   var frame=3+int(g.clock*19.+i*5)%18
   spr.texture=g.artwork(g.media.battle_fx[str(int(db.burn_fx))].texture)
   spr.region_rect=Rect2((frame%5)*192,int(frame/5)*192,192,192)
   spr.position=box.get_center()+Vector2(0,box.size.y*.26)
   spr.scale=Vector2.ONE*clampf(box.size.y*.76,33.,108.)/192.
   spr.rotation=0.
   spr.flip_h=i%2==1
   spr.modulate=Color(1.,1.,1.,.78)
   spr.material=fx_material(1,0)
   spr.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
   spr.show()

func burn_visible(unit):
 var slot=(state.team if unit.actor else state.foes).find_custom(func(u):return is_same(u,unit))
 var view=shown_unit(-1-slot if unit.actor else slot) if slot>=0 else unit
 if not view.effects.has("22"):return false
 for track in tracks:
  if track.has("ignite_after") and elapsed*40.+.00001<track.end_tick:
   for target in track.ignite_after:
    if is_same(unit,target):return false
 return true

func status_visible(a,i):
 return shown_hp(-1-i if a.actor else i)>0 and flash_at(a)!=null and (not a.actor or not pose_playing(i))

func status_box(a,i):
 if a.actor:
  var rect=party_rect(i)
  var impact=reaction(-1-i,lights.current(self))
  rect.position+=Vector2(impact.x,impact.y)
  return rect
 var offset=reaction(i,lights.current(self))
 var foot=point(i)+Vector2(offset.x,foe_height(a)*.06+offset.y)
 if int(a.id)==2 and opponents.handles(a) and not g.hd.is_empty() and offset.y>=-12. and not motion.performing(lights.current(self),a):
  if opponents.guard_index(self,a,offset.z!=0. or shown_hp(i)<=0,i)==opponents.COWER:
   if state.foes.size()==1 and stage_layout()==null:foot.y+=363.-point(i).y
   var crouch=opponents.sample(a,opponents.COWER,foe_height(a))
   return Rect2(foot-crouch[1]*Vector2(crouch[2],1.),crouch[1])
 var dim=g.artwork(a.img).get_size()*foe_scale(a)
 return Rect2(foot-Vector2(dim.x*.5,dim.y),dim)

var fx_materials={}
func fx_material(mode,hue,mist=false):
 var key=Vector2i(mode+10*int(mist),hue)
 if fx_materials.has(key):return fx_materials[key]
 var mat=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code="""shader_type canvas_item;
render_mode %s, unshaded;
uniform float shift;
uniform bool mist;
void fragment(){
 vec3 c=COLOR.rgb;
 float hi=max(c.r,max(c.g,c.b));
 if(mist){COLOR.a*=0.76*smoothstep(0.0,0.45,hi);}
 float lo=min(c.r,min(c.g,c.b));
 float span=hi-lo;
 if(span>0.0 && shift>0.0){
  float h=c.r==hi?(c.g-c.b)/span:(c.g==hi?2.0+(c.b-c.r)/span:4.0+(c.r-c.g)/span);
  vec3 ramp=abs(mod(vec3(h+shift)+vec3(0.0,4.0,2.0),6.0)-3.0);
  COLOR.rgb=lo+span*clamp(ramp-1.0,0.0,1.0);
 }
}"""%["blend_mix","blend_add","blend_sub"][mode]
 mat.shader=shader
 mat.set_shader_parameter("mist",mist)
 mat.set_shader_parameter("shift",float(hue)/60.)
 mat.set_meta("blend",mode)
 fx_materials[key]=mat
 return mat
const PUNCH_IMPACT="fx_a攻击-打击-重-006.wav"
func cue_stream(file):
 if not sounds.has(file):
  var stream=g.content.audio(file)
  # Some imported WAVs include sampler loops. Battle cues are always one-shots.
  if stream is AudioStreamWAV:stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
  elif stream is AudioStreamOggVorbis or stream is AudioStreamMP3:stream.loop=false
  sounds[file]=stream
 return sounds[file]

func play_cue(h,track,f,cue,index):
 # Ordinary weapon attacks can still reach the raw animation sound table.
 if cue[1].begins_with("fx_w攻击-枪炮-"):
  cue=cue.duplicate()
  cue[1]=layers.RIFLE if cue[1].contains("重") else layers.SHOT
  cue[2]=100.
 var file=cue[1]
 if cue[3]*se_volume*f.volume<=0:
  cue_started.emit(int(track.id),index,file,0.,cue[2]*f.pitch,false)
  return
 var stream=cue_stream(file)
 if not stream:return
 var sound=AudioStreamPlayer.new()
 h.add_child(sound)
 sound.stream=stream
 sound.pitch_scale=cue[2]*f.pitch/100.
 sound.volume_db=linear_to_db(maxf(.001,cue[3]*se_volume*f.volume/10000.))
 sound.finished.connect(sound.queue_free)
 sound.play()
 cue_started.emit(int(track.id),index,cue[1],db_to_linear(sound.volume_db)*100,sound.pitch_scale*100,sound.playing)
func draw_track(h,track,index,used,weight=0.):
 var f=g.media.battle_fx[track.id]
 if track.last!=index and track.sound and not g.muted:
  for k in f.sounds.size():
   if track.has("retimed") and track.retimed.has(k):continue
   var cue=f.sounds[k]
   if cue[0]<=track.last or cue[0]>index:continue
   if track.has("evaded") and cue[4]!=2:continue
   if cue[4]!=0 and (cue[4]==1)!=track.hit:continue
   if track.has("contacts") and cue[1]==PUNCH_IMPACT:continue
   play_cue(h,track,f,cue,index)
 track.last=index
 if track.get("custom_impact",false) or track.get("iaido",false) or track.get("treasure",false) or track.get("volcano",false) or track.get("eruption",false) or track.get("xufu",false) or track.get("curse_fire",false) or track.get("spirit_charge",false) or elapsed*40.<track.get("phoenix_hit",-1):return used
 if track.has("fists"):
  # Each contact uses the original impact star, with an independent short decay.
  var t=elapsed*40.-track.at-track.fists
  if not track.hit or t<0. or t>=17.:return used
  var swing=int(t/6.)
  var age=fposmod(t,6.)/5.
  if age>=1.:return used
  var height=party_rect(track.performer).size.y
  var glove=track.pos+Vector2([41.,39.,35.][swing],[0.,-4.,-7.][swing])
  glove+=Vector2([-134.,-141.,-97.][swing],[-123.,-91.,-239.][swing])*height/poses.MOKOU_HEIGHT
  var star=[40,0,0,88.+40.*age,22.*swing+age*24.,0,255,1]
  used=draw_cell(h,track,f,star,used,1.-age)
  slots[used-1].position=glove
  return used
 if index>=f.frames.size():return used
 for i in f.frames[index].size():
  var cell=f.frames[index][i]
  if track.has("original_combo"):
   used=draw_cell(h,track,f,cell,used,1.)
   continue
  if track.has("combo_start") and cell[0]<40:continue
  if track.has("evaded") and not enemy_body(track,cell):continue
  # MOD cells change every two ticks. Sample transforms at display refresh,
  # keeping pose cuts and discontinuous particle spawns on their frame.
  if weight>0. and index+1<f.frames.size() and i<f.frames[index+1].size():
   var nxt=f.frames[index+1][i]
   var delta=Vector2(nxt[1]-cell[1],nxt[2]-cell[2])
   if not (track.has("combo_start") and nxt[0]<40) and cell[7]==nxt[7] and cell[5]==nxt[5] and delta.length_squared()<=96.*96.:
    cell=cell.duplicate()
    for k in [1,2,3,6]:cell[k]=lerpf(cell[k],nxt[k],weight)
    cell[4]=rad_to_deg(lerp_angle(deg_to_rad(cell[4]),deg_to_rad(nxt[4]),weight))
    if cell[0]!=nxt[0] and cell[7]==1 and not track.has("actor_zoom"):
     used=draw_cell(h,track,f,cell,used,1.-weight)
     cell[0]=nxt[0]
     used=draw_cell(h,track,f,cell,used,weight)
     continue
  used=draw_cell(h,track,f,cell,used,1.)
 return used

func effect_slot(h,used):
 if used>=slots.size():
  var s=Sprite2D.new()
  s.region_enabled=true
  s.region_filter_clip_enabled=true
  s.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  h.add_child(s)
  slots.append(s)
 return slots[used]

func enemy_body(track,cell):
 return cell[0]<track.get("enemy_cells",0) and (track.enemy_cells!=20 or cell[0]>=18)

func draw_cell(h,track,f,cell,used,alpha):
 if track.get("strip_giant",false) and cell[0]<10:return used
 if track.get("performed",false) and (cell[0]<track.get("actor_cells",0) or enemy_body(track,cell)):return used
 if track.get("quickdraw",false) and cell[0]<10:return used
 var obj=effect_slot(h,used)
 used+=1
 obj.texture=g.artwork(f.texture)
 var size=f.cell_size
 obj.region_rect=Rect2(int(cell[0])%int(f.columns)*size,int(cell[0]/f.columns)*size,size,size)
 var zoom=track.get("actor_zoom",1.)
 if track.has("fists"):
  # Keep the flash local to the glove so the follow-through stays readable.
  zoom=.42
  alpha*=.85
 var mirrored=track.get("mirrored",false)
 var direction=-1. if mirrored else 1.
 obj.position=track.pos+Vector2(direction*cell[1]+f.offset[0],cell[2]+f.offset[1])*zoom
 obj.rotation=deg_to_rad(-fposmod(direction*cell[4],360.))
 obj.scale=Vector2.ONE*cell[3]/100.*f.scale*g.media.visual.battle_scale*zoom
 obj.flip_h=bool(cell[5])!=mirrored
 obj.modulate.a=alpha*cell[6]/255.*f.opacity*g.media.visual.battle_opacity
 obj.modulate.a*=track.get('exposure',1.)
 if track.get("dim_fx",false):obj.modulate.a*=.68
 obj.material=fx_material(int(cell[7]),f.hue,track.get("moon_fog",false))
 obj.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 if enemy_body(track,cell):
  # Only the body cells use the idle sprite scale. Sparks share the atlas.
  var attacker=track.attacker
  var factor=foe_scale(attacker)
  var body_size=g.artwork(attacker.img).get_size()*factor
  obj.scale=Vector2.ONE*factor
  obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  if track.departing:
   obj.position.y+=foe_height(attacker)*.06-body_size.y*.5
  elif body_size.x>100:
   obj.position.x-=body_size.x*.36
  if not g.hd.is_empty() and poses.atlas.enemies.has(attacker.img):
   var col=poses.attack_col(track,int(cell[0]))
   if opponents.handles(attacker):
    # Track 173 lands past the target. Its final pose looks back at them.
    var reverse=not mirrored if track.enemy_cells==20 else mirrored
    opponents.slot(obj,attacker,col,foe_height(attacker),obj.position+Vector2(0,body_size.y*.5),reverse)
    return used
   if attacker.img=="b幽幽子.png":
    var drawing=lights.director.sample(lights.director.ATTACK[col],foe_height(attacker))
    obj.texture=drawing[0]
    obj.region_rect=drawing[4]
    obj.scale=drawing[1]/drawing[4].size
    obj.flip_h=mirrored
    obj.position+=Vector2((.5-drawing[2])*drawing[1].x*direction,(body_size.y-drawing[1].y)*.5)
    obj.show()
    return used
   if attacker.img=="b妖梦.png":
    drawings.slot(obj,5,[0,4,5,6][col],obj.position+Vector2(0,body_size.y*.5),body_height(attacker),true)
    obj.show()
    return used
   obj.texture=poses.flight(track.last/20.) if attacker.img==poses.DRAGON else poses.enemy(attacker.img,col)
   obj.region_rect=Rect2(Vector2.ZERO,obj.texture.get_size())
   obj.position.y+=(body_size.y-obj.texture.get_height()*factor)*.5
   obj.flip_h=not mirrored if track.enemy_cells==20 else mirrored
  elif attacker.img=="b毛玉.png":
   obj.texture=g.artwork(attacker.img)
   obj.region_rect=Rect2(Vector2.ZERO,obj.texture.get_size())
 if track.has("original_combo"):
  if cell[0]<38:poses.strike(obj,state.team[track.performer],int(cell[0]),party_rect(track.performer).size.y)
  else:
   # Keep the original hit effects at their own scale, clear of the body silhouette.
   obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
   obj.scale/=zoom
   obj.modulate.a*=.78
 elif cell[0]<track.get("actor_cells",0):
  var slot=track.performer
  var a=state.team[slot]
  if track.has("chapter_poses"):
   chapter_art.strike(obj,int(a.id),track.chapter_poses[int(cell[0])],party_rect(slot).size.y,cell)
   return used
  var casting=db.fx[track.id][0]=="a妹红符卡动作.png"
  var row=1 if casting else (0 if int(cell[0])==0 else 4)
  if int(a.id) in [3,4,5] and not (casting and int(a.id)==3):
   var id=int(a.id)
   var scale_y=party_rect(slot).size.y
   var frame=drawings.STANCES[id][row]
   if id==5:frame=[0,1,2,4,5,6,7,8,10,12][int(cell[0])]
   drawings.slot(obj,id,frame,obj.position+Vector2(0,scale_y*.5-5.),scale_y,cell[1]<0 if row==4 and int(track.id) in [2,4] else false)
   obj.show()
   return used
  var custom=gesture(a,row)
  var region=custom if custom.has_area() else trial_region(a,row)
  var height=party_rect(slot).size.y
  obj.texture=gesture_sheet if custom.has_area() else costume_sheet(a)
  obj.region_rect=region
  obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  obj.material=null
  var normal=pose_reference(a,custom.has_area())
  obj.scale=Vector2.ONE*(height/normal)
  if custom.has_area() and row==4:obj.position.x-=region.size.x*obj.scale.x*.14
  obj.position.y+=(height-region.size.y*obj.scale.y)*.5-5.
  if row==4 and int(track.id) in [2,4]:
   obj.flip_h=cell[1]<0
 obj.show()
 return used
var pouch=false
var cursor=0
var recipient=0
func remedies():
 var out=[]
 for id in ["8","7"]:
  for r in g.town.db.stores[id]:
   if r.id>8:continue
   var quantity=state.loot.get(r.name,0)
   if r.id==1:quantity=state.bag[0]
   if r.id==4:quantity=state.bag[1]
   if quantity>0:out.append([r,int(quantity)])
 for r in g.sys.db.recipes:
  if not r.has("formula") and r.stat==0 and state.loot.get(r.name,0)>0:
   var obj=r.duplicate()
   obj.scope=db.remedies[str(int(obj.id))].scope
   obj.cure=db.remedies[str(int(obj.id))].minus_state_set
   out.append([obj,int(state.loot[r.name])])
 return out
# RGSS 109:298-299. Resolve inventory and stats once; hold subsequent
# animation tracks until the user's cue and the recipient effect have played.
var remedy_at=0.
var remedy_cue=""
func present_remedy(user,target,obj):
 var targets=alive(state.team) if obj.scope==4 else [target]
 var cast=int(obj.animation1_id)
 var impact=int(obj.animation2_id)
 var at=maxi(next_tick(),ring.arrival_tick())
 if db.fx.has(str(cast)):
  queue_track(cast,at,unit_fx_anchor(cast,user),true,true,user)
  at+=maxi(0,2*db.fx[str(cast)][1].size()-10)
 # Animation 16 is a one-frame empty placeholder in the source database.
 if db.fx.has(str(impact)):
  for i in targets.size():
   var unit=targets[i]
   queue_track(impact,at,unit_fx_anchor(impact,unit),true,i==0,unit)
 var before=state.team.map(func(unit):return [unit.hp,unit.sp])
 for member in state.team:stage_view(member,at/40.,view_of(member))
 use_remedy(user,target,obj)
 remedy_at=at/40.
 remedy_cue="item_restore" if int(obj.id) in [7,8] else "item_recover"
 for i in state.team.size():
  var hp=state.team[i].hp
  var spirit_gain=state.team[i].sp-before[i][1]
  if hp>before[i][0]:events.append([-1-i,at/40.,before[i][0]-hp,hp,before[i][0],0])
  # shown_hp reads slots 3 and 4 even when only spirit changed.
  if spirit_gain>0:events.append([-1-i,at/40.,-spirit_gain,hp,hp,0,"sp"])

func use_remedy(user,target,obj):
 var changed=false
 var targets=alive(state.team) if obj.scope==4 else [target]
 for u in targets:
  if (u.hp<=0)!=(obj.scope==5):continue
  var old=[u.hp,u.sp,u.effects.duplicate()]
  var values=F.remedy(user,u,obj,F.elements(u,obj.element_set,db.states))
  var group=[]
  if u.hp>0 and u.effects.has("19") and F.can_link(obj,obj):
   group=state.team.filter(func(m):return m.hp>0 and m.effects.has("19") and not is_same(m,u))
  group.append(u)
  var shares=F.distribute(group,-values[0]) if group.size()>1 else [-values[0]]
  for i in group.size()-1:
   if settle(user,group[i],shares[i],0)!=0:changed=true
  u.hp=clampi(u.hp-shares[-1],0,u.maxhp)
  u.sp=clampi(u.sp+values[1],0,u.maxsp)
  for id in ai.prepare_states(u,obj.plus_state_set,is_same(u,user)):ai.add_state(u,id,is_same(u,user))
  for id in obj.minus_state_set:ai.remove_state(u,str(int(id)))
  if u.hp<=0:knocked_out(u)
  ai.recalc(u)
  if old!=[u.hp,u.sp,u.effects]:changed=true
 resolve_revivals()
 return changed
func item_input(k,step,ok):
 if k==KEY_I or k==KEY_ESCAPE:
  pouch=not pouch
  cursor=0
  recipient=int(state.who)
  return
 var choices=remedies()
 if choices.is_empty():return
 if k in [KEY_Q,KEY_R]:recipient=posmod(recipient+(1 if k==KEY_R else -1),state.team.size())
 cursor=grid_step(cursor,k,step,choices.size())
 if not ok:return
 var r=choices[cursor][0]
 var a=state.team[recipient]
 var obj=db.remedies[str(int(r.id))]
 if obj.scope!=4 and (a.hp<=0)!=(obj.scope==5):
  g.logtext=g.texts.text("log/target_invalid")
  return
 # 109:284-302. A valid target still uses the item and turn at full HP.
 restart_numbers()
 tracks.clear()
 stationary.clear()
 present_remedy(state.team[state.who],a,obj)
 var user=state.team[state.who]
 var consume_item=not user.effects.has("337")
 if user.effects.has("195"):
  F.draw(1,ai.tape)
  if randf()>.5:consume_item=false
 if consume_item:
  if r.id==1 or r.id==4:state.bag[0 if r.id==1 else 1]-=1
  else:state.loot[r.name]-=1
 g.logtext=g.texts.message("log/apply",{"item":g.texts.product(r),"actor":g.texts.unit(a)})
 pouch=false
 anim=0
 complete_action(state.team[state.who])
func draw_items(h):
 var choices=remedies()
 h.box(0,450,1280,48,h.INK)
 h.txt(48,483,g.texts.ui("action_target",{"actor":g.texts.unit(state.team[recipient])}),20,h.GOLD)
 if choices.is_empty():h.txt(68,602,g.texts.text("log/none"),20)
 var first=int(cursor/8)*8
 for i in range(first,mini(first+8,choices.size())):
  var x=40+302*(i%4)
  var y=561+int((i-first)/4)*68
  h.skin.frame(x,y,292,55,h.skin.red if cursor==i else h.skin.jade,9,cursor==i)
  h.art(choices[i][0].icon,x+12,y+11,32,32)
  h.txt(x+57,y+35,g.texts.product(choices[i][0])+" ×"+str(int(choices[i][1])),18)


func grid_step(current,k,step,total):
 if total<1:return 0
 if total<=4 or k not in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:return posmod(current+step,total)
 var row=posmod(int(current/4)+step,ceili(total/4.0))
 return mini(total-1,4*row+current%4)

const NUMBER_END=.59
const TOTAL_HOLD=2.
const TOTAL_FADE=.4
var damage_totals=[]
var party_hits={}

# A sequence may be calculated well before its animation starts. Cut off
# the previous result on the attack timeline, even for an enemy or a miss.
func schedule_fades(first):
 for i in range(first,events.size()):
  var hit=events[i]
  if hit[0]>=0 and hit[3]<=0 and hit[4]>0 and not is_boss(state.foes[hit[0]]):
   retire_at[hit[0]]=hit[1]+FADE_TICKS/40.

func schedule_total(first,player_attack,start):
 if start<=elapsed:
  damage_totals.clear()
 elif not damage_totals.is_empty():
  var previous=damage_totals.back()
  previous.cutoff=minf(previous.cutoff,start)
 if not player_attack:return
 var amount=0
 var last=start
 var victim=-1
 for i in range(first,events.size()):
  var ev=events[i]
  if ev[0]<0:continue
  last=maxf(last,ev[1])
  if ev[2] is String or ev[2]<=0 or ev[3]>ev[4]:continue
  victim=ev[0]
  amount+=int(ev[2])
  party_hits[ev[0]]=party_hits.get(ev[0],0)+1
 var count=0
 for slot in party_hits.keys():
  count+=party_hits[slot]
  if slot>=state.foes.size() or state.foes[slot].hp<=0:party_hits.erase(slot)
 if amount>0:damage_totals.append({"victim":victim,"amount":amount,"hits":count,"at":last+NUMBER_END,"age":-1.,"cutoff":INF})

func tick_totals(seconds):
 for i in range(damage_totals.size()-1,-1,-1):
  var row=damage_totals[i]
  if row.age>=0.:row.age+=seconds
  elif elapsed>=row.at:row.age=0.
  if elapsed>=row.cutoff or row.age>=TOTAL_HOLD+TOTAL_FADE:damage_totals.remove_at(i)

func restart_numbers():
 remedy_cue=""
 riposte_fx.clear()
 retire_at.clear()
 for i in range(damage_totals.size()-1,-1,-1):
  var row=damage_totals[i]
  if row.age<0. or elapsed>=row.cutoff:damage_totals.remove_at(i)
  else:row.cutoff=INF
 events=[]
 pending_views.clear()
 pending_turns.clear()
 revival_hits.clear()
 elapsed=0.

func menu_overlaps(rect):
 if ring.busy() or ring.tab not in ["bag","spell"]:return false
 var detailed=ring.tab=="spell" and g.platform.skill_details==1 and g.sel>0
 if detailed:return rect.intersects(Rect2(38,202,391,317)) or rect.intersects(Rect2(439,105,520,469))
 return rect.intersects(Rect2(470,202,391,317)) or rect.intersects(Rect2(24,399,435,120))

func total_center(index,width):
 var foot=point(index)
 var foe=state.foes[index]
 var extent=g.artwork(foe.img).get_size()*foe_scale(foe)
 var top=foot.y+foe_height(foe)*.06-extent.y
 # Keep both lines between the target banner, team cards and turn queue.
 var margin=width*.5+12.
 var x=foot.x
 var y=top-54.
 if ring.tab=="enemy" and not ring.busy() and index==state.target:
  y=minf(y,ring.target_tip(index).y-67.)
 if g.mode=="win" and state.has("result_sheet") and elapsed>=result_start:
  return Vector2(clampf(x,margin,970.-margin),92.)
 if y<142.:
  var gap=extent.x*.5+margin
  x+=gap if x+gap<=970.-margin else -gap
  y=foot.y-extent.y*.5
 x=clampf(x,margin,970.-margin)
 y=clampf(y,142.,556.)
 if menu_overlaps(Rect2(x-margin,y-32.,2.*margin,78.)):
  x=minf(x,431.-margin)
  y=150.
 return Vector2(x,y)

func draw_totals(h):
 if damage_totals.is_empty() or g.mode=="lost":return
 var row=damage_totals.front()
 if row.age<0. or elapsed>=row.cutoff:return
 var font=ring.bold_font(h)
 var opacity=1.-smoothstep(TOTAL_HOLD,TOTAL_HOLD+TOTAL_FADE,row.age)
 var text="总伤  %d"%row.amount
 var chain="总连击  %d"%row.hits
 var width=font.get_string_size(text,0,-1,28).x
 var index=row.victim
 var center=total_center(index,maxf(width,font.get_string_size(chain,0,-1,21).x))
 var pos=center-Vector2(width*.5,0)
 h.draw_string_outline(font,pos,text,0,-1,28,6,Color(.105,.047,.13,opacity))
 h.draw_string(font,pos,text,0,-1,28,Color(Color("ffe296"),opacity))

 var anchor=center+Vector2(-font.get_string_size(chain,0,-1,21).x*.5,30.)
 h.draw_string_outline(font,anchor,chain,0,-1,21,5,Color(.18,.047,.14,opacity))
 h.draw_string(font,anchor,chain,0,-1,21,Color(Color("ffc4df"),opacity))

# JSON restores numeric hits as floats. Preserve textual results such as MISS.
static func hit_label(ev,healing,spirit):
 if ev[2] is String:return ev[2]
 if healing:return "+%d"%(-ev[2] if spirit else ev[3]-ev[4])
 return "%d"%ev[2]

var show_damage_numbers=true
func draw_damage(h):
 var active_fx=lights.current(self)
 var font=ring.bold_font(h)
 var columns={}
 for ev in events:
  var age=elapsed-ev[1]
  if age<0 or age>NUMBER_END:continue
  var anchor=point(ev[0]) if ev[0]>=0 else party_anchor(-1-ev[0])
  var healing=ev[3]>ev[4] or (ev[3]==ev[4] and not ev[2] is String and ev[2]<0)
  var spirit=ev.size()>6 and ev[6] is String and ev[6]=="sp"
  var text=hit_label(ev,healing,spirit)
  if healing and not spirit:
   var center=anchor-Vector2(0,foe_height(state.foes[ev[0]])*.45) if ev[0]>=0 else anchor
   var bloom=1.-smoothstep(.05,.52,age)
   h.skin.glow(center.x,center.y,82.,Color(.16,1.,.32,.85*bloom))
   for k in 11:
    var q=center+Vector2(sin(k*2.4+age*3.)*35.,36.-age*155.-k%4*14.)
    h.draw_circle(q,2.6*bloom,Color(.53,1.,.61,bloom),true,-1,true)
  var width=font.get_string_size(text,0,-1,25).x
  anchor.y+=reaction(ev[0],active_fx).y
  var lift=57.
  if ev[0]>=0 and ev[0]<state.foes.size():
   var foe=state.foes[ev[0]]
   if active_fx!=null and active_fx.id==39 and active_fx.actor.actor and active_fx.has("targets") and is_same(foe,active_fx.targets[0]):
    anchor.x+=64.
   if active_fx!=null and active_fx.id==72 and active_fx.victims.has(foe):
    # Leave the sword path and the opponent's silhouette clear during the flurry.
    anchor.x-=maxf(104.,width*.5+74.)
   var visible_height=g.artwork(foe.img).get_height()*foe_scale(foe)
   lift=clampf(visible_height-.06*foe_height(foe)+10.,46.,maxf(46.,anchor.y-55.))
  var p=anchor+Vector2(-width*.5,-lift-75*age)
  p.x=clampf(p.x,8.,1272.-width)
  var opacity=1.-smoothstep(.43,NUMBER_END,age)
  var color=Color("aef6ff") if text=="MISS" else (Color("65ff89") if healing else h.GOLD)
  if spirit:color=Color("65baff")
  # Pack each target's simultaneous numbers vertically, newest below the last.
  p.y=maxf(p.y,columns.get(ev[0],30.))
  columns[ev[0]]=p.y+29
  h.draw_string_outline(font,p,text,0,-1,25,5,Color(Color.BLACK,opacity))
  h.draw_string(font,p,text,0,-1,25,Color(color,opacity))

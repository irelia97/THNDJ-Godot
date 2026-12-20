extends RefCounted
var g
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world_events.json"))
var transfers=JSON.parse_string(FileAccess.get_file_as_string("res://assets/transfers.json"))
var field=[]
var active=""
var lever=null
var sound=AudioStreamPlayer.new()
var scene=""
var line=0
var selected=0
var choice=-1
var eligible=true
var checkpoint=false
var outcome=""
var grace=0.
var rng=RandomNumberGenerator.new()
func tick(dt,manual,retrying=false):
 grace=maxf(0,grace-dt)
 if is_instance_valid(eye_node) and eye_node.is_inside_tree() and eye_node.visible:
  var eye=eye_node.get_child(1)
  if eye.frame>=4:
   eye.frame=int(eye.frame/4)*4+int(g.clock*40./13.)%4
   eye.modulate=Color.WHITE*(.96+.18*sin(g.clock*TAU/1.3))
   eye.modulate.a=1.
  else:eye.modulate=Color.WHITE
 for obj in field:
  var node=obj[2]
  if obj[1].key=="Map012/7/1":
   if not g.combat.state.cleared.has(obj[1].key):bat_route(obj,dt)
   continue
  if not node.visible:continue
  var s=g.combat.state
  if obj[1].has("escape_wait") and s.get("escape_timers",{}).has(obj[1].key):
   var key=obj[1].key
   s.escape_timers[key]-=dt
   if s.escape_timers[key]>0:continue
   s.escape_timers.erase(key)
   s.self_switches[key.substr(3).rsplit("/",true,1)[0]+"/"+obj[1].escape_wait[0]]=0
  var target=g.at(obj[0])
  node.position=node.position.move_toward(target,dt*3.5)
  var hover=not g.hd.is_empty() and obj[1].img in ["c小蜜蜂.png","c蜂后.png","c蝙蝠.png","c暗影之眼.png","c魔剑.png","c小幽灵.png","c冰霜巨龙.png","c影牙巨龙.png","c鱼.png"]
  if g.map_id==36 and not g.hd.is_empty() and obj[1].img in ["c小蛇.png","c蝎子.png"]:
   # Drive a complete cycle by tile distance and settle at the destination.
   var sprite=node.get_child(1)
   var remaining=clampf(node.position.distance_to(target),0.,1.)
   sprite.frame=int(sprite.frame/4)*4+int((1.-remaining)*4.)%4
  elif node.position!=target or hover:
   var sprite=node.get_child(1)
   sprite.frame=int(sprite.frame/4)*4+int(g.clock*g.media.motion.enemy_frame_rate)%4
  if not retrying and (g.town.auto or not g.walk.is_empty()):continue
  var dist=target.distance_to(g.at(g.cell))
  var active_page=g.passages.mobile_page(g,obj)
  if active_page==null or not active_page.solid:continue
  if manual and dist<.5 and int(active_page.trigger) in [1,2] and grace==0:
   challenge(obj)
   return
  if int(obj[1].motion) not in [1,2]:continue
  obj[3]-=dt
  if obj[3]>0:continue
  obj[3]=maxf(.5,2.6-.34*obj[1].frequency)
  var paths=g.m.edges[obj[0]].filter(func(k):
   if int(k)==g.cell:return true
   # Keep roaming enemies off sewer wall openings, ladder and fishing ledge.
   if g.map_id in [11,12,13,14,15,16] and not g.field_art.cells.is_empty():
    if int(g.field_art.cells[int(k)][1]) in [479,487,489,537]:return false
   if int(k)==g.goal or g.passages.rim(g,k):return false
   return not field.any(func(a):return a[2].visible and a[0]==k))
  if paths.is_empty():continue
  var dest=enemy_step(obj,paths)
  if dest==obj[0]:continue
  if dest==g.cell:
   if not retrying and grace==0 and active_page.trigger==2:
    challenge(obj)
    return
   continue
  var d=g.at(dest)-target
  node.get_child(1).frame=4*(2 if d.x>0 else 1 if d.x<0 else 0 if d.z>0 else 3)
  obj[0]=dest
# RGSS 024/025/184. Type 1 patrols, type 2 favours the larger axis.
# Use absolute distances on both axes for the 20-cell patrol boundary.
func enemy_step(obj,paths):
 var cell=int(obj[0])
 var w=int(g.m.w)
 var dx=int(g.cell)%w-cell%w
 var dz=int(g.cell)/w-cell/w
 var action=rng.randi_range(0,5)
 var approach=int(obj[1].motion)==2
 if approach and absi(dx)+absi(dz)>=20:action=4
 if approach and action<4:
  var xstep=signi(dx)
  var zstep=signi(dz)*w
  if absi(dz)>absi(dx) or (absi(dz)==absi(dx) and rng.randi_range(0,1)==1):
   var tmp=xstep
   xstep=zstep
   zstep=tmp
  for step in [xstep,zstep]:
   if step and float(cell+step) in paths:return cell+step
  return cell
 if not approach and action==5:return cell
 if action==(5 if approach else 4):
  var forward=cell+[w,-1,1,-w][int(obj[2].get_child(1).frame/4)]
  return forward if float(forward) in paths else cell
 return int(paths[rng.randi_range(0,paths.size()-1)])

# Map012 EV007 hides for 50 frames, then loops west, north, east and south.
func bat_route(obj,dt):
 var node=obj[2]
 obj[3]=fmod(obj[3]+dt*40.,100.+22.*8.)
 var t=(obj[3]-100.)/8.
 node.visible=t>=0.
 if t<0:return
 var x=18.-minf(t,10.)+clampf(t-11.,0.,10.)
 var y=9.-clampf(t-10.,0.,1.)+clampf(t-21.,0.,1.)
 obj[0]=roundi(x)+20*roundi(y)
 node.position=Vector3(x+.5,0,y+.5)
 var row=1 if t<10 else 3 if t<11 else 2 if t<21 else 0
 node.get_child(1).frame=row*4+int(t*2)%4
const LEVERS={"13":"013/2/A","14":"014/3/A","15":"015/12/A"}
var eye_node
var eye_key=""
func gate_open():
 var s=g.combat.state
 return s.get("variables",{}).get("25",0)>=9 or s.get("self_switches",{}).get(LEVERS["15"],0)==1 or s.get("levers",{}).get("15",false)

func page_index(key,dest):
 for ev in g.passages.maps[str(g.map_id)].cells.get(str(dest),[]):
  if ev.key==key:
   var page=g.passages.page(ev,g.combat.state)
   if page!=null:return ev.pages.find(page)
 return -1

func child():
 var page=page_index("017/2",14+9*int(g.m.w))
 if page in [0,1,2]:g.begin_side("017/2/"+str(page+1))

func is_eye(path):
 var eye=db.eyes.get(str(g.map_id))
 return eye!=null and path==eye[2]+"/1"

func bind_eye(node):
 eye_node=node
 var eye=db.eyes[str(g.map_id)]
 var i=page_index(eye[2],int(eye[0]+eye[1]*g.m.w))
 node.visible=i>=0
 if i>=0:node.get_child(1).frame=int(eye[3][i][0])

func recover(confirm):
 if confirm:g.effect("rest_me",1.,1.,true)
 if confirm and g.cut.enabled():
  var eye=db.eyes[str(g.map_id)]
  var index=page_index(eye[2],int(eye[0]+eye[1]*g.m.w))
  if g.cut.paired(g,eye[2]+"/"+str(index+1),0,finish_recovery.bind(true)):
   return
 finish_recovery(confirm)

func finish_recovery(confirm):
 var s=g.combat.state
 if confirm:
  g.combat.recover(0)
  s.self_switches[eye_key]=1
  bind_eye(eye_node)
 s.flags["3"]=1
 g.mode="field"
 eye_key=""

func interact(front):
 var id=str(g.map_id)
 var s=g.combat.state
 var eye=db.eyes.get(id)
 if eye!=null and front==int(eye[0]+eye[1]*g.m.w):
  var i=page_index(eye[2],front)
  if i<0 or eye[3][i][1]=="":return true
  eye_key=eye[2]+"/"+eye[3][i][1]
  s.flags["3"]=0
  g.walk=[]
  g.town.auto=false
  g.mode="recovery"
  g.sel=0
  return true
 if id=="17" and front==14+9*int(g.m.w):
  child()
  return true
 var obj=db.switches.get(id)
 if obj==null or front!=int(obj[0]+obj[1]*g.m.w):return false
 if id=="15" and gate_open():return false
 if g.stage not in [7,8,9] or s.self_switches.get(LEVERS[id],0):return true
 if id=="15" and g.stage!=9:
  g.notice=g.texts.ui("switch_locked")
  g.until=g.clock+2
  return true
 var next={"13":7,"14":8,"15":9}[id]
 g.walk=[]
 g.town.auto=false
 if next!=g.stage:
  g.stage=next
  g.seq=g.route[next][4]
  g.ix=0
  g.answers={}
 if use_switch():g.advance()
 return true

# RPG Maker command 116 erases this map instance only. Self switches survive.
func leave_map(id):
 var cleared=g.combat.state.get("cleared",{})
 for mob in db.mobs.get(str(id),[]):
  if mob.erase:cleared.erase(mob.key)
func prepare():
 grace=2.
 field=[]
 lever=null
 var s=g.combat.state
 var id=str(g.map_id)
 if not s.has("levers"):s.levers={}
 if not s.has("self_switches"):s.self_switches={}
 for key in LEVERS:
  if s.levers.get(key,false):s.self_switches[LEVERS[key]]=1
  if s.self_switches.get(LEVERS[key],0)==1:s.levers[key]=true
 if db.switches.has(id):
  var obj=db.switches[id]
  var node=g.actor(obj[2],int(obj[1]*g.m.w+obj[0]))
  lever=node.get_child(1)
  lever.frame=int(obj[3])+(12 if s.levers.has(id) and id!="15" else 0)
  if id=="15":node.visible=gate_open()
 prepare_story_foe()
 for mob in db.mobs.get(id,[]):
  var cell=int(mob.y*g.m.w+mob.x)
  var prefix=mob.key.substr(3).rsplit("/",true,1)[0]
  if s.cleared.has(mob.key):
   for letter in mob.local:s.self_switches[prefix+"/"+letter]=1
   continue
  var page=page_index(prefix,cell)
  if page==1 and mob.has("escape_wait"):
   if not s.has("escape_timers"):s.escape_timers={}
   if not s.escape_timers.has(mob.key):s.escape_timers[mob.key]=mob.escape_wait[1]
  elif page!=0:continue
  var actor=g.actor(mob.img,cell,mob.key.substr(3))
  field.append([cell,mob,actor,rng.randf_range(.75,2.5)])
  if mob.key=="Map012/7/1":
   field[-1][3]=0.
   bat_route(field[-1],0.)

# Story fights already use the route's contact trigger. Supply only the
# missing field actor, never a second roaming enemy or a second trigger.
func prepare_story_foe():
 var route=g.route[g.stage]
 if int(route[0])!=g.map_id:return
 var key=route[5]
 var role=g.track.db[g.stage][2].get(key.get_slice("/",1))
 if role==null or role[2] not in g.field_art.people.FOES:return
 if db.mobs.get(str(g.map_id),[]).any(func(m):return m.key=="Map"+key):return
 var prefix=key.rsplit("/",true,1)[0]
 if g.npcs.any(func(a):return a[1].rsplit("/",true,1)[0]==prefix):return
 var cell=int(role[0]+role[1]*g.m.w)
 var node=g.actor(role[2],cell,key)
 node.set_meta("story_foe",key)
 g.npcs.append([cell,key,node])

func use_switch():
 var s=g.combat.state
 var id=str(g.map_id)
 if g.stage not in [7,8,9]:return true
 if id not in LEVERS or s.self_switches.get(LEVERS[id],0):return false
 if id=="15" and (not s.levers.has("13") or not s.levers.has("14")) and s.variables.get("25",0)<8:
  g.notice=g.texts.ui("switch_locked")
  g.until=g.clock+2
  return false
 if g.cut.enabled() and lever:
  switching=true
  switch_time=0.
  switch_steps=[]
  var at=0.
  for op in g.route[g.stage][7]["0"]:
   var v=op[2]
   if int(op[1]) not in [106,209,210,250]:continue
   s.history["%s:%d"%[g.route[g.stage][5],op[0]]]=true
   if op[1]==250:switch_steps.append([at,"sound",v])
   if op[1]==106:at+=v[0]/20.
   if op[1]==209:
    for step in v[1]:
     if step[0]==15:at+=step[1][0]/20.
     if step[0]==41:switch_steps.append([at,"frame",(int(step[1][2])/2-1)*4+int(step[1][3])])
     if step[0]==42:switch_steps.append([at,"opacity",step[1][0]/255.])
  switch_steps.append([at+.18,"end",0])
  g.stop_repeat()
  g.mode="crossing"
  animate_switch(0.)
  return false
 if lever and id!="15":lever.frame=14
 if lever and id=="15":lever.get_parent().show()
 s.levers[id]=true
 g.notice=g.texts.ui("secret") if id=="15" else g.texts.ui("switch")
 g.until=g.clock+1.6
 return true
var switching=false
var switch_time=0.
var switch_steps=[]
func animate_switch(dt):
 switch_time+=dt
 while switch_steps and switch_time>=switch_steps[0][0]:
  var step=switch_steps.pop_front()
  var v=step[2]
  match step[1]:
   "sound":g.effect(v[0],v[2]/100.,v[1]/100.)
   "frame":lever.frame=v
   "opacity":
    lever.get_parent().show()
    lever.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
    lever.modulate.a=v
   "end":
    switching=false
    g.combat.state.levers[str(g.map_id)]=true
    g.mode="field"
    g.advance()
func engage():
 for obj in field:
  if obj[2].visible and not g.combat.state.get("escape_timers",{}).has(obj[1].key) and g.at(obj[0]).distance_to(g.at(g.cell))<1.6:
   challenge(obj)
   return true
 return false
# MOD 027/071/075. Only landed steps with no touch event consume the counter.
const DESERT_STEPS={67:30,68:40,71:30}
const DESERT_TROOPS={67:[35,36,37,33],68:[37,36,35],71:[37,36,35]}
const RANDOM_FIGHT="desert_random"
func reset_steps():
 var s=g.combat.state
 s.erase("desert_steps")
 if DESERT_STEPS.has(g.map_id):
  var n=DESERT_STEPS[g.map_id]
  s.desert_steps=rng.randi_range(0,n-1)+rng.randi_range(0,n-1)+1

func desert_fight(troop):
 var enemy=g.combat.db.groups[str(int(troop))][0]
 return ["fight",enemy.name,enemy.img,int(troop),"b沙漠.jpg",[],true]

func desert_step():
 if not DESERT_STEPS.has(g.map_id) or g.mode!="field" or active!="":return false
 var s=g.combat.state
 if not s.has("desert_steps"):reset_steps()
 s.desert_steps-=1
 if s.desert_steps>0:return false
 var pool=DESERT_TROOPS[g.map_id]
 var troop=pool[rng.randi_range(0,pool.size()-1)]
 reset_steps()
 s.cleared.erase(RANDOM_FIGHT)
 challenge([null,{"key":RANDOM_FIGHT,"fight":desert_fight(troop)}])
 return true

func challenge(obj):
 if obj[1].has("script"):
  g.begin_side(obj[1].script)
  return
 active=obj[1].key
 g.item=obj[1].fight
 g.walk=[]
 g.town.auto=false
 g.fight()
func can_escape():
 if active==RANDOM_FIGHT:return true
 if active=="" and g.stage>=g.second.initial_stage and g.item is Array and g.item.size()>6 and g.item[0] is String and g.item[0]=="fight":return g.item[6]
 for obj in field:
  if obj[1].key==active:return obj[1].can_escape
 return false
func finish():
 grace=3.
 if active=="":return false
 if outcome=="escape":
  var s=g.combat.state
  for mob in db.mobs.get(str(g.map_id),[]):
   if mob.key==active and mob.has("retreat"):
    var row=int(g.player.get_child(1).frame/4)
    var step=[-int(g.m.w),1,-1,int(g.m.w)][row]
    var occupied=g.passages.occupancy(g)
    for i in int(mob.retreat):
     if not g.passages.can_walk(g,g.cell,g.cell+step,occupied):break
     g.train.step(g,g.cell+step,row)
    g.passages.pending=-1
    g.delay=0.
    break
   if mob.key!=active or not mob.has("escape_wait"):continue
   if not s.has("escape_timers"):s.escape_timers={}
   s.escape_timers[active]=mob.escape_wait[1]
   s.self_switches[active.substr(3).rsplit("/",true,1)[0]+"/"+mob.escape_wait[0]]=1
 if outcome=="victory":
  var s=g.combat.state
  for mob in db.mobs.get(str(g.map_id),[]):
   if mob.key!=active:continue
   var prefix=active.substr(3).rsplit("/",true,1)[0]
   for letter in mob.local:
    var key=prefix+"/"+letter
    if s.self_switches.get(key,0):continue
    s.self_switches[key]=1
    if mob.score>0:g.vm.write_variable(s,41,s.variables.get("41",0)+int(mob.score))
    if active=="Map011/28/1":
     g.kit.award("32")
 for obj in field:
  if obj[1].key==active and outcome=="victory":obj[2].hide()
 active=""
 g.mode="field"
 g.world.visible=true
 g.sel=0
 return true
func start():
 checkpoint=false
 outcome=""
 scene=""
 var id=int(g.item[3])
 if id in [17,20,27] and g.combat.state.flags.get("711",0)==1:
  show_page(str(id)+("-3" if id==27 else "-1"))
 if id in [1,2,28]:
  show_page(str(id)+"-0")
func show_page(id):
 scene=id
 selected=0
 choice=-1
 eligible=true
 line=-1
 forward(false)
func forward(skip):
 var s=g.combat.state
 var list=db.dialogue[scene]
 while true:
  line+=1
  if line>=list.size():
   scene=""
   if s.get("resume_tutorial",false):
    s.erase("resume_tutorial")
    g.combat.schedule()
   else:g.combat.start_clock()
   return
  var row=list[line]
  var arg=row[1]
  match row[0]:
   "402":eligible=choice==int(arg[0])
   "404","412":eligible=true
   "111":eligible=s.flags.get(str(int(arg[1])),0)==1
   "411":eligible=not eligible
   "121":
    if eligible:s.flags[str(int(arg[0]))]=1-int(arg[2])
   "313":
    if eligible:
     var unit=s.team[int(arg[0])-1]
     var st=str(int(arg[2]))
     unit.effects[st]=maxi(1,g.combat.db.states[st].hold_turn)
     g.combat.ai.recalc(unit)
   "line":
    if is_choice_prompt(list):continue
    if eligible:
     if not skip:return
     g.backlog.battle_line(g,row)
   "pick":
    if eligible:return
func is_choice_prompt(list):
 return line>=0 and line+1<list.size() and list[line][0]=="line" and list[line][2].strip_edges()=="" and list[line+1][0]=="pick"
func handle(k,step,ok):
 if scene=="":return false
 var row=db.dialogue[scene][line]
 if row[0]=="pick":
  selected=posmod(selected+step,row[1].size())
  if ok:
   g.backlog.choice(g,row[1],selected,"battle/"+scene+"/"+str(line))
   choice=selected
   forward(false)
 elif ok or k==KEY_X:forward(k==KEY_X)
 return true
func tutorial_pending():
 var s=g.combat.state
 return not checkpoint and s.troop==1 and g.mode=="battle" and s.foes[0].hp>0 and s.foes[0].hp*100<=s.foes[0].maxhp*80
func after():
 var s=g.combat.state
 var t=int(g.item[3])
 if g.mode=="win" and outcome=="":
  outcome="victory"
  g.combat.victory_pending=true
  g.combat.sync_victory()
 if g.mode=="lost" and t in [16,27,211]:
  outcome="defeat"
  g.logtext="败北后继续剧情"
  g.mode="win"
 if t in [27,51]:
  if g.mode=="battle" and not s.get("abort_page",false):g.combat.hero_turn()
  if s.get("abort_page",false) and g.mode=="battle":
   outcome="timeout"
   g.mode="win"
   g.logtext="坚持至第 20 回合"
  if outcome!="":s.flags["24"]=0
 if t==1 and tutorial_pending():
  checkpoint=true
  show_page("1-1")
 if t==2 and outcome=="victory":s.flags["1"]=1
func draw(h):
 if scene=="":return
 var row=db.dialogue[scene][line]
 if row[0]=="pick":
  h.skin.choices(row[1],selected,"battle/"+scene+"/"+str(line),true)
 else:h.skin.talk(row[1],row[3])
func save():
 return [active,scene,line,selected,choice,eligible,checkpoint,outcome]
func restore(a):
 active=a[0]
 if active==RANDOM_FIGHT:g.item=desert_fight(g.combat.state.troop)
 scene=a[1]
 line=int(a[2])
 selected=int(a[3])
 choice=int(a[4])
 eligible=a[5]
 checkpoint=a[6]
 outcome=a[7]
 if scene!="" and is_choice_prompt(db.dialogue[scene]):forward(false)
 for obj in field:
  if obj[1].key==active:g.item=obj[1].fight
 if active!="" and g.combat.state.cleared.has(active):
  for group in db.mobs.values():
   for mob in group:
    if mob.key==active:g.item=mob.fight

var pulse=null
func parallel_tick(dt):
 var s=g.combat.state
 if s.get("flags",{}).get("8",0)!=1:
  if s.has("heartbeat"):s.erase("heartbeat")
  if pulse and pulse.playing:pulse.stop()
  return
 if not s.has("heartbeat") or s.heartbeat.done:s.heartbeat=g.vm.cursor("CommonEvents/63")
 g.vm.tick(s.heartbeat,s,dt,heartbeat_sound)
func heartbeat_sound(_code,p):
 if g.muted:return
 if not pulse:
  pulse=AudioStreamPlayer.new()
  g.add_child(pulse)
 g.media.sound(pulse,g.content,"heartbeat",p[0].pitch/100.,p[0].volume/100.)

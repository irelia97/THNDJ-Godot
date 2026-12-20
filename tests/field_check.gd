extends SceneTree
var g
var b
func _initialize():
 run.call_deferred()

func setup(stage,progress):
 b.reset()
 g.town.init_state()
 b.state.variables={"25":progress,"41":0}
 b.state.flags["3"]=1
 g.enter(stage)

func face(id,x,y):
 g.town.place(id,x,y+1)
 g.cell=int(x+(y+1)*g.m.w)
 g.player.position=g.at(g.cell)
 g.player.get_child(1).frame=12

func dismiss_cards():
 for i in 10:
  if not g.hud.achievement_visible():return
  g.hud.tick_achievements(2.)
  g.player_key(KEY_ENTER)
 assert(not g.hud.achievement_visible())

func dialogue():
 var tasks=0
 for n in 60:
  dismiss_cards()
  if g.mode=="task_intro":
   tasks+=1
   g.key(KEY_ESCAPE)
  elif g.mode=="talk":g.key(KEY_ENTER)
  else:break
 return tasks

func cycle():
 assert(g.save_game())
 g.restore()

func mob(id):
 for obj in g.events.field:
  if obj[1].key==id and obj[2].visible:return obj
 return null

func win(id):
 var obj=mob(id)
 assert(obj!=null,id)
 g.events.challenge(obj)
 for i in 500:
  dismiss_cards()
  if g.mode!="battle":break
  var u=b.state.team[b.state.who]
  g.sel=2 if id=="Map168/7/1" and u.id==3 and u.sp>=100 else 0
  g.key(KEY_ENTER)
 if g.mode!="win":print("Failure ",id," ",g.mode," ",g.logtext," ",b.state.foes[0].hp," ",b.state.team.map(func(u):return [u.level,u.hp]))
 assert(g.mode=="win" and b.state.foes.all(func(u):return u.hp==0),id)
 for tick in 600:
  dismiss_cards()
  if b.defeat_ready() and b.elapsed>=b.result_start:break
  g._process(.1)
 g.key(KEY_ENTER)
 dismiss_cards()
 if g.mode=="talk":dialogue()
 assert(g.mode=="field" and mob(id)==null)

var capture="--capture-field" in OS.get_cmdline_user_args()
func snapshot(label):
 if not capture:return
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png("res://verification/reports/field-"+label+".png")==OK)
func run():
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 b=g.combat
 g.muted=true
 g.SAVE="user://field_capture_only.json" if capture else "user://field_check_only.json"
 seed(824)
 for first in [13,14]:
  setup(7,6)
  face(15,3,25)
  g.key(KEY_ENTER)
  assert(not g.events.gate_open() and b.state.variables["25"]==6)
  face(first,14,5)
  g.key(KEY_ENTER)
  assert(b.state.variables["25"]==7 and g.stage==(8 if first==13 else 7))
  cycle()
  face(first,14,5)
  g.key(KEY_ENTER)
  assert(b.state.variables["25"]==7)
  face(15,3,25)
  g.key(KEY_ENTER)
  assert(not g.events.gate_open())
  face(27-first,14,5)
  g.key(KEY_ENTER)
  assert(g.stage==9 and b.state.variables["25"]==8)
  face(15,5,31)
  assert(g.begin_side("015/11/1"))
  dialogue()
  assert(b.state.self_switches["015/11/A"]==1 and g.cell==3+29*g.m.w)
  face(15,3,25)
  g.key(KEY_ENTER)
  assert(g.mode=="talk")
  dialogue()
  assert(g.map_id==15 and g.stage==10 and g.events.gate_open())
  for key in ["013/2/A","014/3/A","015/12/A"]:assert(b.state.self_switches[key]==1)
  cycle()
  g.key(KEY_ENTER)
  assert(g.map_id==16 and b.state.flags["20"]==1 and b.state.flags["3"]==0)
  print("Gate order OK ",first)
 for choice in [-1,0,1]:
  setup(21,18)
  var honey=g.events.db.honey
  if choice>=0:b.gain(honey,1,114)
  face(3,63,32)
  g.key(KEY_ENTER)
  if choice>=0:
   assert(g.stage==35 and g.mode=="talk")
   dialogue()
   assert(g.stage==21 and g.map_id==3 and b.state.self_switches["003/7/A"]==1)
   g.key(KEY_ENTER)
  assert(g.map_id==4)
  face(17,14,9)
  g.key(KEY_ENTER)
  dialogue()
  if choice<0:
   assert(g.mode=="field" and not b.state.self_switches.has("017/2/A"))
  else:
   assert(g.mode=="pick")
   cycle()
   assert(g.mode=="pick")
   if choice:g.key(KEY_DOWN)
   else:await snapshot("honey")
   g.key(KEY_ENTER)
   var count=dialogue()
   assert(count==(2 if choice==0 else 0))
   assert(g.mode=="field" and g.stage==21 and g.map_id==17)
   assert(b.state.variables["41"]==1-choice and b.state.loot[honey]==choice)
   assert(("8" in b.state.get("tasks",[]))==(choice==0))
   assert(b.state.self_switches["017/2/A"]==1 and b.state.flags["3"]==1)
   cycle()
   face(17,14,9)
   g.key(KEY_ENTER)
   assert(g.stage==37)
   dialogue()
   assert(g.mode=="field" and b.state.variables["41"]==1-choice)
  print("Honey branch OK ",choice)
 for mask in 8:
  setup(21,18)
  for who in [3,4,5]:b.set_level(who,65)
  if mask&1:
   face(11,5,40)
   win("Map011/28/1")
  if mask&2:
   b.gain(g.events.db.honey,1,114)
   face(17,14,9)
   g.key(KEY_ENTER)
   dialogue()
   assert(g.mode=="pick")
   g.key(KEY_ENTER)
   dialogue()
  if mask&4:
   face(26,10,54)
   win("Map026/31/1")
  cycle()
  var sum=0
  for j in 3:
   var expected=(mask>>j)&1
   assert(b.state.self_switches.get(["011/28/A","017/2/A","026/31/A"][j],0)==expected)
   sum+=expected
  assert(b.state.variables["41"]==sum)
 print("Eight independent side combinations OK")
 setup(26,20)
 for who in [3,4,5]:b.set_level(who,65)
 for id in ["Map011/28/1","Map015/9/1","Map026/31/1","Map026/20/1","Map026/21/1","Map026/22/1","Map027/8/1","Map027/9/1","Map168/7/1"]:
  var map=int(id.substr(3,3))
  if map==168:
   for who in [3,4,5]:b.set_level(who,99)
  face(map,5,5)
  b.recover(0)
  win(id)
  var key=id.substr(3).rsplit("/",true,1)[0]+"/A"
  assert(b.state.self_switches[key]==1,str(key))
  face(3,5,5)
  face(map,5,5)
  assert(mob(id)==null)
  cycle()
  assert(mob(id)==null)
  print("Permanent OK ",id)
 assert(b.state.variables["41"]==2 and b.state.titles["32"])
 setup(7,6)
 for who in [3,4]:b.set_level(who,45)
 var id="Map013/4/1"
 g.events.challenge(mob(id))
 g.key(KEY_ESCAPE)
 b.elapsed=100.
 b.ring.tick(100.)
 b.sync_escape()
 assert(mob(id)!=null and not b.state.cleared.has(id))
 win(id)
 cycle()
 assert(mob(id)==null)
 var gold=b.state.gold
 face(12,5,5)
 face(13,5,5)
 assert(mob(id)!=null)
 win(id)
 assert(b.state.gold>gold)
 print("Temporary erase, escape, respawn and rewards OK")
 face(2,33,7)
 var bee="Map002/26/1"
 g.events.challenge(mob(bee))
 g.key(KEY_ESCAPE)
 b.elapsed=100.
 b.ring.tick(100.)
 b.sync_escape()
 assert(b.state.self_switches["002/26/A"]==1)
 g.events.tick(1.,false)
 cycle()
 g.events.tick(2.9,false)
 assert(b.state.self_switches["002/26/A"]==1)
 g.events.tick(.11,false)
 assert(b.state.self_switches["002/26/A"]==0)
 win(bee)
 face(3,5,5)
 face(2,33,7)
 assert(mob(bee)!=null and not b.state.self_switches["002/26/A"])
 print("Bee escape wait and reentry OK")
 setup(26,20)
 var uses=0
 for map in [2,12,15,25,26,27,168]:
  var eye=g.events.db.eyes[str(map)]
  var limit=1 if map in [15,27] else 3
  for n in limit:
   face(map,eye[0],eye[1])
   b.state.vitals={"3":[1,1,{}],"4":[1,1,{}],"5":[1,1,{}]}
   g.key(KEY_ENTER)
   assert(g.mode=="recovery",str(map))
   if map==12 and n==0:await snapshot("eye")
   if n==0:g.key(KEY_ESCAPE)
   else:
    g.key(KEY_DOWN)
    g.key(KEY_ENTER)
   assert(g.mode=="field" and b.state.vitals.size()==3)
   g.key(KEY_ENTER)
   g.key(KEY_ENTER)
   assert(g.mode=="field" and b.state.vitals.is_empty() and b.state.flags["3"]==1)
   assert(b.state.self_switches[eye[2]+"/"+"ABC"[n]]==1)
   uses+=1
   cycle()
  face(3,5,5)
  face(map,eye[0],eye[1])
  b.state.vitals={"3":[1,1,{}]}
  g.key(KEY_ENTER)
  assert(g.mode=="field" and b.state.vitals.size()==1)
 assert(uses==17)
 print("Recovery OK 7 devices 17 uses")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.4,true,false,true).timeout
 g.queue_free()
 await create_timer(.65,true,false,true).timeout
 await process_frame
 quit()

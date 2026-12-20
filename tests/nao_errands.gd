extends "res://tests/interlude_save.gd"
var g
var fast=false

func visit(key,choice=-1,sound_only=false):
 var pos=g.second.db.places[key]
 var mid=int(pos[0])
 if g.map_id!=mid:
  var entrance={37:[28,44],46:[10,21],47:[9,15],51:[10,16]}[mid]
  g.town.place(mid,entrance[0],entrance[1],8)
 var k=int(pos[1]+pos[2]*g.m.w)
 var actor=g.npcs.filter(func(a):return a[1]==key and a[2].visible)
 print("Visit ",key," visible ",actor.size()," cell ",g.cell)
 assert(not actor.is_empty(),str(key))
 if key in ["037/37/1","037/38/1"]:
  var home=actor[0][0]
  for i in 90:
   g.street.patrol_tick(g,.05)
   k=actor[0][0]
   if k!=home and actor[0][2].position.is_equal_approx(g.at(k)):break
  assert(k!=home and g.second.page_at(home)==null)
  assert(g.mode=="field")
 assert(g.second.page_at(k).id==key)
 g.goal=k
 assert(g.search_path(g.passages.occupancy(g)),str(key))
 g.cell=g.guide_stop
 g.walk.clear()
 g.face_guide_stop()
 g.train.reset(g)
 g.key(KEY_ENTER)
 assert(g.route[g.stage][5]==key,str(key))
 if sound_only:
  assert(g.mode=="field" and g.seq[g.ix-2][0]==250)
  assert(g.media.audio.effects.has(g.seq[g.ix-2][1][0]))
  return
 assert(g.mode!="field",str(key))
 var picked=false
 var turned=false
 var escaped=false
 for tick in 500:
  if g.mode=="field":break
  if key=="046/1/1" and not fast and g.track.cast.has("1") and g.track.cast["1"].get_child(1).frame==0:turned=true
  if key=="037/37/1" and g.mode=="trap":
   assert(g.actions.poses["37"][1]==int(k)/int(g.m.w)+10)
   escaped=true
  match g.mode:
   "talk":
    if g.item[1][0]=="猫猫小翼":
     g.hud.skin.bind(g.hud)
     g.camera(true)
     assert(not g.hud.skin.anchor("猫猫小翼").is_empty(),key)
    g.key(KEY_X if fast else KEY_ENTER)
   "task_intro":g.key(KEY_ESCAPE)
   "crossing":pass
   "trap":
    # The rescue page waits for its three sound-bearing jumps (209/210).
    assert(key in ["037/37/1","051/7/1"] and g.actions.waiting())
   "pick":
    assert(choice>=0 and not picked)
    picked=true
    if not fast:
     assert(g.save_game())
     g.restore()
     assert(g.mode=="pick")
    g.sel=choice
    g.key(KEY_ENTER)
   _:assert(false,str(g.mode))
  g._process(.25)
 if key=="046/1/1" and not fast:assert(turned)
 if key=="037/37/1" and not fast:assert(escaped)
 assert(picked==(choice>=0) and g.mode=="field" and g.combat.state.flags["3"]==1,str(key))

func repeat_chat(mid,page):
 var entrance={46:[10,21],47:[9,15]}[mid]
 g.town.place(mid,entrance[0],entrance[1],8)
 var npc=g.npcs.filter(func(a):return a[1]==page and a[2].visible)
 assert(npc.size()==1,page)
 var gate=g.goal
 g.goal=npc[0][0]
 assert(g.search_path(g.passages.occupancy(g)))
 g.cell=g.guide_stop
 g.walk.clear()
 g.face_guide_stop()
 g.goal=gate
 g.key(KEY_ENTER)
 assert(g.mode=="read" and g.reading_event==page,page)
 g.key(KEY_ESCAPE)
 assert(g.mode=="field")

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://nao-errands-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 for trial in 3:
  fast=trial!=1
  var file=FileAccess.open(g.SAVE,FileAccess.WRITE)
  file.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
  file.close()
  g.restore()
  var s=g.combat.state
  s.variables["25"]=29
  s.variables["42"]=4
  s.variables["51"]=8
  s.tasks.push_front("12")
  g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.CONTEST),true)
  g.ix=g.seq.size()
  g.town.place(45,15,17,8)
  g.combat.gain("勇者徽章",2)
  var badge=g.kit.product("勇者徽章")
  if trial==0:visit("047/1/1")
  assert(g.kit.swap(0,4,badge))
  if trial==0:visit("046/1/1")
  assert(g.kit.swap(1,4,badge))
  if trial==0:
   visit("047/1/1",1)
   visit("046/1/1",1)
   assert(s.self_switches["047/1/A"] and s.self_switches["046/1/A"])
   repeat_chat(46,"046/1/2")
   repeat_chat(47,"047/1/2")
   assert("13" not in s.tasks and "14" not in s.tasks and g.kit.count("好吃的栗子")==0)
   continue
  visit("047/1/1",0)
  visit("046/1/1",0)
  s=g.combat.state
  assert(s.tasks.slice(0,2)==["14","13"] and g.kit.count("好吃的栗子")==1)
  visit("046/1/3")
  visit("047/1/3")
  assert(s.variables["54"]==1 and s.variables["55"]==1)
  visit("037/37/1")
  assert(s.variables["54"]==2 and g.save_game())
  g.restore()
  s=g.combat.state
  visit("037/38/1")
  assert(s.variables["54"]==3 and g.kit.count("好吃的栗子")==0 and g.kit.count("猫猫小翼")==1)
  visit("047/1/3")
  assert(g.sys.task_done("13") and g.kit.count("猫语项链")==1 and g.kit.count("猫猫小翼")==0)
  visit("047/2/2",-1,true)
  assert(not s.self_switches.get("047/2/A",0))
  assert(g.kit.swap(1,4,g.kit.product("猫语项链")))
  visit("047/2/2")
  assert(s.self_switches["047/2/A"])
  visit("047/2/3")
  if fast:
   s.flags["445"]=1
   g.passages.refresh(g)
   visit("047/2/4")
  visit("051/7/1")
  assert(s.variables["55"]==2 and not g.sys.task_done("14"))
  visit("046/1/3")
  assert(g.sys.task_done("14") and s.variables["42"]==6 and s.variables["25"]==29)
  assert(g.save_game())
  g.restore()
  assert(g.sys.task_done("14") and g.sys.task_done("13"))
  repeat_chat(46,"046/1/4")
  repeat_chat(46,"046/3/1")
  repeat_chat(47,"047/1/4")
  assert(g.combat.state.variables["42"]==6 and g.kit.count("猫语项链")==0)
  assert(g.kit.gear(1,4)=="猫语项链")
  for recipe in g.second.db.errand_recipes:
   assert(g.kit.count(recipe.name)==1)
   var i=g.sys.db.recipes.find(recipe)
   assert(i in g.sys.recipe_ids())
   for need in recipe.needs:g.combat.gain(need[0],int(need[1]))
   g.sys.craft(i,1,true)
   assert(g.kit.count(recipe.name)==2)
  assert(g.sys.db.recipes.find(g.second.db.recipe) not in g.sys.recipe_ids())
  print("Errands complete ",trial)
 DirAccess.remove_absolute(g.SAVE)
 print("Nao errands OK")
 g.queue_free()
 await process_frame
 quit()

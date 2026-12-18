extends SceneTree
var g
func _initialize():
 run.call_deferred()
func setup(stage,v):
 g.combat.reset()
 g.town.init_state()
 g.combat.state.variables={"25":v,"41":0}
 g.combat.state.flags["3"]=1
 g.enter(stage)
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://town_%d.json"%Time.get_ticks_usec()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 g.menu("chapters")
 assert(g.entries().slice(3,9)==[41,5,3,4,42,6])
 g.page=3
 g.key(KEY_ENTER)
 assert(g.stage==41 and g.map_id==7)
 setup(3,3)
 assert(g.save_game())
 g.restore()
 assert(g.stage==41 and g.map_id==3)
 g.town.place(3,58,14)
 g.player.get_child(1).frame=12
 g.key(KEY_SPACE)
 assert(g.stage==41 and g.mode=="talk" and g.map_id==7)
 for id in ["007/4/1","010/11/1","003/28/1"]:
  assert(g.route[g.stage][5]==id and g.mode=="talk")
  var pos=g.ix
  assert(g.save_game())
  g.restore()
  assert(g.ix==pos and g.mode=="talk" and g.route[g.stage][5]==id)
  for j in 180:
   if g.route[g.stage][5]!=id:break
   if g.mode=="pick":g.sel=g.item[1].size()-1
   g.key(KEY_ESCAPE if g.mode=="gallery" else KEY_ENTER)
 assert(g.stage==4 and g.combat.state.variables["25"]==4 and g.combat.state.variables["41"]==2)
 assert("3" in g.combat.state.tasks)
 print("Town shop, two scores and story saves OK")
 setup(5,5)
 g.town.place(10,15,10)
 assert(g.save_game())
 g.restore()
 assert(g.stage==42 and g.mode=="talk" and g.map_id==10)
 g.advance(true)
 assert(g.stage==6 and g.mode=="talk" and g.map_id==11)
 print("Footprints save OK")
 setup(22,10)
 g.combat.state.flags["51"]=1
 g.town.place(19,14,23)
 assert(g.stage==43 and g.mode=="talk")
 g.advance(true)
 assert(g.stage==22 and g.combat.state.self_switches["019/5/A"])
 g.town.place(19,14,23)
 assert(g.stage==22 and g.mode=="field")
 print("Dojo first visit OK")
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()

extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://hd_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true

 g.set_process(false)
 g.set_process_unhandled_input(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(4,3)
 g.mode="field"
 var prefix="street68-" if "--classic-field" not in OS.get_cmdline_user_args() else "street-old-"
 for point in [[5,19,10],[3,49,25],[3,44,32],[3,34,31],[3,55,14],[3,63,29],[3,31,19],[5,16,17],[24,19,11]]:
  g.town.place(point[0],point[1],point[2])
  if prefix=="street68-":
   assert(g.field_art.materials.has("houses"))
   assert(g.field_art.materials.has("dojo")==(point[0]!=3))
   assert(g.field_art.materials.has("market"))
   assert(g.field_art.materials.has("goods")==(point[0]==3))
  await photo(prefix+str(point[0])+"x"+str(point[1]))
  if point[0]==5 and point[1]==19 and prefix=="street68-":
   for npc in g.npcs:
    if npc[1]!="005/3/1":continue
    var door=npc[2].get_child(1)
    assert(door.texture==g.field_art.town_art.doors)
    for frame in [4,8,12]:
     door.frame=frame
     await photo(prefix+"door"+str(frame))
 g.town.place(2,15,23)
 assert(g.field_art.town_art.cleared.is_empty())
 print("TOWN ART OK")
 quit()

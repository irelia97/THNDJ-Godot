extends "res://tests/ring_check.gd"

func shot(label):
 if DisplayServer.get_name()=="headless":return
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 img.save_png("res://verification/reports/"+label+".png")

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://frontier-test-"+str(OS.get_process_id())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 g.set_process(false)
 g.title.hide()
 g.muted=true
 b=g.combat
 setup(3,35)
 g.mode="field"

 for loc in [[35,13,7],[37,13,8],[37,11,32],[37,24,32],[37,36,31],[37,7,20],[37,19,20],[37,31,20],[51,13,23],[52,9,10]]:
  g.stage=g.route.find_custom(func(r):return r[5]==g.interlude.DESERT)
  g.combat.state.variables["25"]=29
  g.town.place(loc[0],loc[1],loc[2],8)
  g.update_mask()
  g.camera(true)
  g.hud.queue_redraw()
  if g.map_id in [51,52]:
   var lights=g.npcs.filter(func(a):return a[2].get_child(1).has_meta("cave_flame"))
   print("lights ",lights.size())
   assert(lights.size()==(3 if g.map_id==51 else 2))
   var frames={}
   for i in 12:
    g.street.tick(g,.05)
    frames[lights[0][2].get_child(1).frame]=1
   assert(frames.size()==4)
  await shot("repair-%s-%s"%[loc[0],loc[1]])
 for key in [g.interlude.SUITE,"052/2/1"]:
  var index=g.route.find_custom(func(r):return r[5]==key)
  print(key," ",index)
  assert(index>=0)
  g.enter(index,true)
  if key==g.interlude.SUITE:
   g.town.place(44,10,12,4)
   g.interlude.start_cast(g,g.interlude.db.suite_track)
  else:
   g.town.place(52,9,10,8)
  g.actions.finish()
  for i in 4:g._process(.15)
  g.camera(true)
  if g.map_id==44:g.hud.hide()
  await shot("repair-talk-"+str(g.map_id))
  g.hud.show()
 print("Cave review passed")
 quit()

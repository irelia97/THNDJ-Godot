extends SceneTree
func _initialize():
 run.call_deferred()

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://scenery-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 g.combat.state.self_switches["032/11/A"]=1
 var views=[[29,39,63],[29,48,16],[29,20,38],[30,14,14],[30,14,26],[32,15,26],[32,15,15],[36,13,39],[36,44,28],[36,65,9],[36,33,13],[36,57,42],[37,28,36],[37,28,23],[37,28,7],[37,9,21]]
 for view in views:
  var id=view[0]
  if id!=g.map_id:
   if id==37:
    g.combat.state.variables["25"]=26
    g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.TOWN),true)
   if id==36:
    g.combat.state.variables["25"]=25
    g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.DESERT),true)
   g.town.place(id,view[1],view[2])
  g.cell=g.nearest(view[1],view[2])
  g.train.reset(g)
  g.camera(true)
  g.notice=""
  g.hud.hide()
  for j in 3:await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  if id==37 and view[2]==23 and not "--scenery-baseline" in OS.get_cmdline_user_args():
   im.save_png("res://verification/reports/nao-street.png")
  im.resize(800,450,Image.INTERPOLATE_LANCZOS)
  var tag="base" if "--scenery-baseline" in OS.get_cmdline_user_args() else "detail"
  im.save_png("res://verification/reports/"+tag+"-%d-%d.png"%[id,view[2]])
  if id==36 and view[2]==39 and tag=="detail":
   var gust=g.world.get_node("SandGust")
   g.mode="field"
   gust.set_process(false)
   gust._process(gust.pause+.01)
   gust._process(gust.duration*.5)
   assert(gust.visible and gust.material.get_shader_parameter("strength")>.4)
   await process_frame
   await RenderingServer.frame_post_draw
   var screen=root.get_texture().get_image()
   screen.resize(800,450,Image.INTERPOLATE_LANCZOS)
   screen.save_png("res://verification/reports/detail-wind.png")
   gust._process(gust.duration)
   assert(not gust.visible and gust.pause>=9.)
  print("View ",view," camera ",g.cam.position," size ",g.cam.size)
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await create_timer(.75).timeout
 quit()

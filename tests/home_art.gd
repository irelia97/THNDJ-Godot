extends "res://tests/scene_cut_check.gd"

func shot(label):
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im.save_webp("res://verification/reports/"+label+".webp",true,.96)==OK)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://home_art_%d.json"%OS.get_process_id()
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 g.muted=true
 root.add_child(g)
 g.title.hide()
 g.set_process(false)
 b=g.combat
 setup(33,22)
 g.ix=13
 g.mode="talk"
 g.advance()
 for step in 80:g._process(.1)
 assert(g.ix==14 and not g.actions.at_home_desk())
 g.advance()
 for step in 80:g._process(.1)
 assert(g.ix==15 and g.cell==12+11*g.m.w)
 var pos=[g.player.position,g.party[1].position]
 print("Desk ",pos," trail ",g.train.trail)
 for h in [720,1440]:
  root.content_scale_size=Vector2i(1280,720)
  root.size=Vector2i(h*16/9,h)
  await shot("home-desk-"+str(h))
 assert(pos[0].z>12.5 and pos[1].z>12.5 and pos[1].x-pos[0].x>.9)
 assert(g.save_game())
 g.restore()
 print("Restored ",g.player.position,g.party[1].position)
 assert(g.player.position.is_equal_approx(pos[0]) and g.party[1].position.is_equal_approx(pos[1]))
 for line in [16,17,18]:
  g.advance()
  for step in 12:g._process(.1)
  assert(g.ix==line and g.player.position.is_equal_approx(pos[0]) and g.party[1].position.is_equal_approx(pos[1]))
  if line==17:await shot("home-desk-restored")
 if DisplayServer.get_name()=="headless":
  print("Home art OK")
  g.queue_free()
  await process_frame
  quit()
  return
 g.hud.hide()
 for unit in g.party:unit.hide()
 for view in [[30,15.,14.,10.8],[29,32.,54.,14.],[29,35.,31.,58.],[17,10.,12.,21.],[20,12.,10.,22.],[4,12.,10.,20.],[173,10.,10.,20.]]:
  g.town.place(view[0],10,10,2)
  for unit in g.party:unit.hide()
  g.cam.position=Vector3(view[1],14,view[2]+8.4)
  g.cam.size=view[3]
  g.cam.rotation.x=-atan2(1.,.6)
  await shot("home-%d-%d"%[view[0],view[3]])
 print("Home art OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

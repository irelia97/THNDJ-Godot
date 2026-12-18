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
 setup(7,6)
 g.town.place(3,43,29)
 g.mode="field"
 for x in [44,45,46]:assert(g.passages.rim(g,x+30*73))
 g.train.reset(g)
 g.train.trail[1][0]=g.cell-1
 g.train.tick(g,1.)
 g.camera(true)
 for j in 3:
  assert(g.passages.can_walk(g,g.cell,g.cell+1,g.passages.occupancy(g)))
  g.train.step(g,g.cell+1,2)
  for i in 12:
   g.clock+=1./60.
   g.train.tick(g,1./60.)
   g.camera()
   await process_frame
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   var p=g.cam.unproject_position(g.player.global_position)
   var k=Vector2(im.get_size())/Vector2(1280,720)
   var frame=im.get_region(Rect2i(Vector2i((p-Vector2(180,106))*k),Vector2i(Vector2(270,133)*k)))
   assert(frame.save_png("res://verification/reports/walk76-%02d.png"%(j*12+i))==OK)
 await photo("street76")
 print("Walk OK")
 g.queue_free()
 await process_frame
 await create_timer(.35).timeout
 quit()

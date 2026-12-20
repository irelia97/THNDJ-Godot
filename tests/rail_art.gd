extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://rail_art.json"
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 g.muted=true
 root.add_child(g)
 g.set_process(false)
 g.title.hide()
 b=g.combat
 setup(15,12)
 for id in b.members():b.set_level(id,6)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 b.ring.tick(12.)
 for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
  root.content_scale_size=Vector2i(1280,720)
  root.size=size
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  if DisplayServer.get_name()!="headless":
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   assert(im.get_size()==size)
   var ratio=size.y/720.
   var area=Rect2i(Rect2(Vector2(218,577)*ratio,Vector2(837,141)*ratio))
   assert(im.get_region(area).save_png("res://verification/reports/rail-%d.png"%size.y)==OK)
 print("Rail preview OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

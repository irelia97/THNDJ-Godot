extends "E:/THNDJ/TH813HD/tests/ring_check.gd"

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
 setup(22,10)
 b.state.self_switches["019/5/A"]=1
 g.town.place(19,4,4)
 g.key(KEY_Q)
 g.player.get_child(1).frame=12
 g.train.trail[1][0]=g.cell+int(g.m.w)
 g.train.tick(g,2.)
 g.camera(true)
 g.hud.hide()
 for a in g.npcs:
  if a[1].begins_with("019/1/"):print("door ",a[2].get_child(1).position)
 await photo("door84")
 g.town.place(19,15,20)
 g.street.tick(g,.6)
 await photo("duel84")
 var node
 for a in g.npcs:
  if a[1].begins_with("019/6/"):node=a[2]
 if node and "--film" in OS.get_cmdline_user_args():
  var pair=node.get_child(1).get_meta("pair")
  pair.time=0.
  pair.contacts=0
  pair.touching=false
  g.muted=false
  for j in 96:
   var previous=pair.contacts
   g.street.tick(g,1./30.)
   if pair.contacts>previous:
    assert(pair.clack.playing)
    print("Clack ",j)
   await process_frame
   await RenderingServer.frame_post_draw
   var pt=Vector2i(g.cam.unproject_position(node.position)*2.)
   root.get_texture().get_image().get_region(Rect2i(pt-Vector2i(320,200),Vector2i(640,360))).save_png("res://verification/reports/pair-%03d.png"%j)
  assert(pair.contacts==2)
  g.muted=true
 g.until=0
 g.hud.show()
 g.town.place(22,9,18)
 print("Entry ",g.cell," ",g.player.position," ",g.mode," ",g.song)
 g.actions.finish()
 g.camera(true)
 g.dialogue.reveal(g)
 print("First ",g.player.position," ",g.track.cast["3"].position," ",g.track.cast["2"].position)
 await photo("first84")
 for j in 3:
  g.actions.finish()
  g.key(KEY_ENTER)
 g.actions.finish()
 g.camera(true)
 g.dialogue.reveal(g)
 await photo("turn84")
 g.queue_free()
 await create_timer(.5).timeout
 quit()


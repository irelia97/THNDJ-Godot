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
 setup(28,21)
 g.events.outcome="victory"
 g.ix=27
 for i in range(28,76):
  g.advance()
  print(i," ",g.ix," ",g.mode," ",g.actions.poses.keys())
  assert(g.mode=="talk" and g.ix==i)
  g.actions.finish()
  if i>=43:
   var role=g.track.cast["4"]
   print("frame ",role.get_child(1).frame," ",role.visible," double ",g.track.cast["8"].visible)
   assert(role.visible and not g.track.cast["8"].visible)
   assert(role.get_child(1).frame==(6 if i<69 else [7,7,7,5,8,8,5][i-69]))
   if i in [43,69,72,73,75]:
    g.camera(true)
    g.dialogue.sync(g)
    g.dialogue.tick(g,5.)
    await photo("story76-"+str(i))
 print("Story sequence OK")
 g.queue_free()
 await process_frame
 quit()

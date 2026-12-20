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
 g.town.place(28,15,28)
 g.actions.finish()
 g.events.outcome="victory"
 g.ix=27
 for i in range(28,76):
  g.advance()
  assert(g.mode=="talk" and g.ix==i)
  if i==69:
   var sprite=g.track.cast["4"].get_child(1)
   var anchor=sprite.position
   var scale_at_rest=sprite.pixel_size
   var frames=[sprite.frame]
   for tick in 170:
    g.actions.tick(.025)
    assert(sprite.position.is_equal_approx(anchor) and is_equal_approx(sprite.pixel_size,scale_at_rest))
    if sprite.frame!=frames.back():frames.append(sprite.frame)
   print("Eye sequence ",frames)
   assert(frames==[6,5,6,5,6,5])
  g.actions.finish()
  if i>=43:
   var role=g.track.cast["4"]
   assert(role.visible and not g.track.cast["8"].visible)
   g.camera(true)
   for lead in [g.player,g.track.cast["7"]]:
    assert(lead.visible and absf(lead.position.x-g.cam.position.x)<3. and absf(lead.position.z-(g.cam.position.z-8.4))<3.)
   assert(role.get_child(1).frame==(6 if i<69 else 5))
   if i in [43,44,47,69,72,73,75]:
    g.camera(true)
    g.dialogue.sync(g)
    g.dialogue.tick(g,5.)
    await photo("story76-"+str(i))
 print("Story sequence OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

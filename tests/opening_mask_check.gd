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
 for choice in 3:
  setup(0,0)
  while g.ix<35:
   if g.mode=="pick":g.answers[str(int(g.item[2]))]=choice
   g.advance()
   if choice==0 and g.ix==10:
    for j in 4:g._process(.2)
    await photo("mask74-mid")
   g.actions.finish()
   if choice==0 and g.ix in [1,9,11]:
    g.camera(true)
    g.dialogue.sync(g)
    g.dialogue.tick(g,5.)
    await photo("mask74-"+str(g.ix))
  g.camera(true)
  g.dialogue.sync(g)
  g.dialogue.tick(g,5.)
  var actor=g.track.cast["18"]
  assert(actor.visible and g.ix==35)
  await photo("mask74-wake"+str(choice))
  if choice==0:
   while g.ix<43:
    g.advance()
    g.actions.finish()
   g.camera(true)
   g.dialogue.sync(g)
   g.dialogue.tick(g,5.)
   await photo("mask74-43")
 print("Mask OK")
 g.queue_free()
 await process_frame
 await create_timer(.5).timeout
 quit()

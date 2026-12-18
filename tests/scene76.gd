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
    for node in g.world.get_children():
     if node is Node3D and node.visible and node.get_child_count()>1 and node.get_child(1) is Sprite3D:
      var sp=node.get_child(1)
      if sp.visible and sp.texture in g.field_art.people.textures.values():print("Visible ",node.position," ",sp.frame," ",sp.modulate.a," ",g.field_art.people.textures.find_key(sp.texture))
    await photo("scene76-mid")
   g.actions.finish()
   if choice==0 and g.ix in [1,2,4,9,11]:
    g.camera(true)
    g.dialogue.sync(g)
    g.dialogue.tick(g,5.)
    if g.ix in [1,2,4]:
     var sprite=g.track.cast["17"].get_child(1)
     assert(sprite.texture==g.field_art.people.textures["c妹红动作1.png"])
     assert(sprite.frame=={1:0,2:1,4:4}[g.ix])
    await photo("scene76-"+str(g.ix))
  g.camera(true)
  g.dialogue.sync(g)
  g.dialogue.tick(g,5.)
  var actor=g.track.cast["18"]
  assert(actor.visible and g.ix==35)
  await photo("scene76-wake"+str(choice))
  if choice==0:
   while g.ix<43:
    g.advance()
    g.actions.finish()
   g.camera(true)
   g.dialogue.sync(g)
   g.dialogue.tick(g,5.)
   await photo("scene76-43")
 print("Mask OK")
 g.queue_free()
 await process_frame
 await create_timer(.5).timeout
 quit()

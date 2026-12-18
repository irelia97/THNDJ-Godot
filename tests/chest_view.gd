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
 setup(4,4)
 g.mode="field"
 for row in [[2,38,8,0],[11,1,13,1],[2,2,35,0]]:
  g.town.place(row[0],row[1],row[2])
  g.player.get_child(1).frame=row[3]*4
  if not g.take_chest():continue
  print("Reward ",g.chest_reward)
  g.clock+=.5
  g.camera(true)
  await photo("reward74-"+str(row[1]))
 print("Reward OK")
 g.queue_free()
 await process_frame
 await create_timer(.35).timeout
 quit()

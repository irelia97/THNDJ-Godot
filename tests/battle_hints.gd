extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://battle_hints_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.muted=true
 g.title.hide()
 b=g.combat
 for stage in [0,1]:
  setup(stage,stage)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
  g.fight()
  g.events.scene=""
  settle_ui()
  assert(b.state.troop==stage+1 and b.ring.tab=="wheel" and not b.ring.busy())
  await photo("hint-status" if stage==0 else "hint-speed")
  if stage==0:
   g.player_key(KEY_V)
   assert(b.ring.tab=="status")
   g.player_key(KEY_V)
   assert(b.ring.tab=="wheel")
  else:
   g.player_key(KEY_PLUS)
   assert(g.speeds[1]==2)
   g.player_key(KEY_MINUS)
   assert(g.speeds[1]==1)
 DirAccess.remove_absolute(g.SAVE+".speed")
 print("Battle hints and shortcuts OK")
 g.queue_free()
 await create_timer(.35).timeout
 quit()

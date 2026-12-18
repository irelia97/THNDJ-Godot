extends "res://tests/ring_check.gd"

func run():
 seed(813)
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://fx_test_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(7,6)
 g.mode="field"
 g.town.place(11,8,6)
 var base=g.field_sheet("c史莱姆.png")
 for obj in g.events.field:
  if obj[1].img=="c史莱姆.png":assert(obj[2].get_child(1).texture==base)
 g.town.place(13,9,6)
 var mob=g.events.field.filter(func(o):return o[1].img=="c史莱姆.png")[0]
 assert(mob[2].get_child(1).texture!=base)
 g.item=mob[1].fight.duplicate(true)
 g.fight()
 g.events.scene=""
 b.start_clock()
 settle_ui()
 b.state.who=0
 b.state.target=2
 var plain=b.foe_pose(b.state.foes[0])
 var poison=b.foe_pose(b.state.foes[2])
 assert(plain!=poison and poison==b.foe_pose(b.state.foes[2]))
 assert(plain==g.artwork("b史莱姆.png"))
 print("Slime variants OK")
 await photo("slimes83")
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
  channel.stream=null
 g.queue_free()
 await create_timer(.45).timeout
 quit()

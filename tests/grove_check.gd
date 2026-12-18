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
 setup(0,0)
 for i in 48:
  if g.ix>=24:break
  if g.mode=="pick":g.answers[str(int(g.item[2]))]=0
  g.advance()
  g.actions.finish()
  g.camera(true)

  if g.ix not in [1,10,18,23]:continue
  g.dialogue.sync(g)
  g.dialogue.tick(g,5.)
  if g.ix in [1,10,18,23]:
   var a=g.track.cast["18"]
   print(g.ix," ",a.position," ",a.visible," ",g.forest_mask.visible)
   assert(a.visible)
   await photo("grove72-"+str(g.ix))
 setup(4,3)
 g.mode="field"
 g.town.place(2,34,10)
 g.camera(true)
 await photo("grove72-path")
 g.town.place(2,23,16)
 g.camera(true)
 await photo("grove72-walk")
 for pos in [[2,23,32],[2,10,24],[2,31,28],[3,8,28],[3,26,9],[5,27,17],[29,16,38]]:
  g.town.place(pos[0],pos[1],pos[2]+2)
  g.camera(true)
  await photo("grove72-p"+str(pos[0])+"x"+str(pos[1]))
 print("GROVE OK")
 quit()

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
 setup(7,6)
 g.mode="field"
 g.hud.hide()
 for rec in [[4,5,13],[19,6,21],[25,12,15],[30,17,30],[167,34,10],[168,32,21],[29,37,32],[29,45,65],[173,9,12]]:
  g.town.place(rec[0],rec[1],rec[2])
  print("Edge ",rec," landed ",g.at(g.cell))
  var occupied=g.passages.occupancy(g)
  var prev=[g.cell-1,g.cell+1,g.cell+int(g.m.w),g.cell-int(g.m.w)].filter(func(k):return g.passages.can_walk(g,k,g.cell,occupied) and not g.passages.rim(g,k))
  assert(not prev.is_empty())
  g.train.trail[1][0]=prev[0]
  g.train.tick(g,2.)
  g.camera(true)
  await photo("edge83-%d-%d"%[rec[0],rec[1]])
 print("Border views OK")
 g.queue_free()
 await process_frame
 quit()


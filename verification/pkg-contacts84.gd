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
 g.town.place(19,15,20)
 var node
 var doors=0
 for a in g.npcs:
  if a[1].begins_with("019/6/"):node=a[2]
  if a[1] in ["019/1/1","019/2/1","019/3/1"]:
   assert(a[2].get_child(1).position.y<.15)
   doors+=1
 assert(doors==3)
 var pair=node.get_child(1).get_meta("pair")
 assert(pair.clack.stream and pair.clack.stream.get_length()>.2)
 for fps in [30,60,120]:
  pair.time=0.
  pair.contacts=0
  pair.touching=false
  g.muted=false
  for j in int(3.2*fps):
   var old=pair.contacts
   g.street.tick(g,1./fps)
   if pair.contacts!=old:
    assert(pair.clack.playing and pair.touching)
    assert(absf(pair.time-(.46+1.6*old))<.04)
    var side=old%2
    assert(pair.pose(side).x>pair.pose(1-side).x)
    pair.clack.stop()
   else:assert(not pair.clack.playing)
  assert(pair.contacts==2)
 g.street.tick(g,.47)
 assert(pair.clack.playing)
 g.mode="talk"
 g.street.tick(g,.01)
 assert(not pair.clack.playing)
 g.mode="field"
 g.muted=true
 for j in 96:
  g.street.tick(g,1./30.)
  assert(not pair.clack.playing)
 g.town.place(5,19,8)
 await process_frame
 await process_frame
 assert(not is_instance_valid(pair))
 print("Dojo contacts and doors OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()


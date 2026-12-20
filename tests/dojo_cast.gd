extends "res://tests/ring_check.gd"

func check_pair():
 for id in ["7","9"]:
  var actor=g.track.cast[id]
  var expected=g.field_sheet("c剑道馆弟子1.png" if id=="7" else "c剑道馆弟子2.png")
  assert(actor.visible and actor.get_child(1).texture==expected,id)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://dojo_cast_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(14,13)
 b.state.flags["51"]=1
 g.town.place(19,15,32)
 check_pair()
 var moving=false
 for i in 95:
  g.actions.finish()
  g.key(KEY_ENTER)
  if g.ix==73:
   assert(g.ambience==15)
   var cast=g.track.cast
   assert(cast["18"].position.z<cast["19"].position.z)
   g.actions.tick(.55)
   for j in 6:assert(cast[g.actions.PUPILS[j]].get_child(1).frame==[0,12,12,0,0,12][j])
   g.camera(true)
   g.dialogue.sync(g)
   g.dialogue.full=true
   await photo("dojo-chatter")
   g.actions.tick(1.4)
   assert(cast["16"].get_child(1).frame==0 and cast["18"].get_child(1).frame==12)
  if g.ix==77:
   for j in 6:assert(g.track.cast[g.actions.PUPILS[j]].get_child(1).frame==(8 if j<3 else 4))
  if g.ix>=92:
   var start=g.track.cast["9"].position
   for tick in 240:
    if not g.actions.waiting() and g.actions.clips.is_empty():break
    g.actions.tick(1./60.)
    check_pair()
    if g.track.cast["9"].position!=start:moving=true
  if g.ix==96:break
 assert(g.ix==96 and g.item[1][1].begins_with("轻松点"))
 g.actions.finish()
 check_pair()
 assert(moving and g.track.cast["7"].position.x<g.track.cast["9"].position.x,str([moving,g.track.cast["7"].position,g.track.cast["9"].position]))
 g.camera(true)
 g.dialogue.sync(g)
 g.dialogue.full=true
 await photo("dojo-pair")
 print("Dojo trial cast OK")
 g.queue_free()
 await process_frame
 quit()

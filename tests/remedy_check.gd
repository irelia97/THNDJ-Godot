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
 setup(7,6)
 g.item=g.events.field[0][1].fight.duplicate(true)
 g.item[3]=6
 g.item[4]="b室江镇树林.jpg"
 g.fight()
 g.events.scene=""
 b.start_clock()
 b.elapsed=100.
 b.ring.tick(100.)
 b.state.who=0
 var user=b.state.team[0]
 var target=b.state.team[1]
 for key in b.db.remedies:
  var obj=b.db.remedies[key]
  target.hp=0 if obj.scope==5 else 1
  b.restart_numbers()
  b.tracks.clear()
  b.present_remedy(user,target,obj)
  assert(b.tracks[0].id=="8" and b.tracks[0].unit==user)
  if obj.animation2_id!=16:
   assert(b.tracks.back().id==str(int(obj.animation2_id)))
   assert(b.tracks.size()==(1+b.alive(b.state.team).size() if obj.scope==4 else 2))
   if key in ["1","4","7"]:
    b.elapsed=b.tracks.back().at/40.+.23
    b.update_fx(g.hud)
    await photo("remedy74-"+key)
 print("Remedies OK ",b.db.remedies.size())
 g.queue_free()
 await process_frame
 await create_timer(.4).timeout
 quit()

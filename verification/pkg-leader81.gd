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
 for stage in [7,13]:
  setup(stage,6 if stage==7 else 12)
  g.town.place(3,43,29)
  g.mode="field"
  g.player.show()
  var team=b.members().duplicate()
  assert(team.size()==g.party.size())
  var trail=g.train.trail.duplicate(true)
  for step in range(1,team.size()+1):
   g.command(KEY_Q,true)
   g.command(KEY_Q,false)
   print("Leader ",g.notice," ",g.train.shown)
   assert(g.train.shown==step%team.size())
   assert(g.train.trail==trail and b.members()==team)
   for j in team.size():
    assert(g.party[j].get_child(1).texture==g.field_sheet(g.train.outfits[(j+step)%team.size()]))
  g.key(KEY_Q)
  g.mode="talk"
  assert(g.train.shown==0 and g.player.get_child(1).texture==g.field_sheet(g.train.outfits[0]))
  g.mode="battle"
  assert(g.train.shown==0)
  g.mode="field"
  assert(g.train.shown==1)
  b.state.flags["20"]=1
  g.train.tick(g,.1)
  g.key(KEY_Q)
  assert(g.train.shown==0)
  b.state.flags["20"]=0
  g.train.tick(g,.1)
  assert(g.train.shown==1)
  if stage==13:g.key(KEY_Q)
  var wanted=team.size()-1
  assert(g.save_game())
  g.key(KEY_Q)
  g.restore()
  print("Restored ",g.train.shown," ",g.mode)
  assert(g.train.shown==wanted and b.members()==team)
  g.key(KEY_Q)
  assert(g.train.shown==0)
  DirAccess.remove_absolute(g.SAVE)
 print("Leader cycle OK")
 g.queue_free()
 await process_frame
 quit()


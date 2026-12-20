extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://q_battles_"+str(Time.get_ticks_usec())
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
 for stage in [14,28,0,1,15]:
  setup(stage,{0:0,1:0,14:13,15:13,28:21}[stage])
  if stage<2:
   g.advance(true)
   for step in 12:
    if g.mode=="battle":break
    if g.mode=="pick":g.key(KEY_ENTER)
    elif g.mode=="reveal":g.key(KEY_X)
    else:g.advance(true)
  else:
   var fights=g.seq.filter(func(x):return x[0]=="fight")
   if stage==14 and fights.is_empty():fights=g.route[15][4].filter(func(x):return x[0]=="fight")
   g.item=fights[0].duplicate(true)
   if stage==14:g.item[3]=16
   g.fight()
  assert(g.mode=="battle")
  g.events.scene=""
  b.start_clock()
  settle_ui()
  var troop=str(int(b.state.troop))
  await photo("q-idle-"+troop)
  b.events=[]
  for i in b.state.team.size():b.events.append([-1-i,100.,10,90,100])
  for i in b.state.foes.size():b.events.append([i,100.,10,90,100])
  b.elapsed=100.08
  await photo("q-impact-"+troop)
  b.elapsed=100.22
  await photo("q-settle-"+troop)
 print("Q battles OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

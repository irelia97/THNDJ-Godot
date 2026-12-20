extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://guard_gallery_"+str(Time.get_ticks_usec())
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
 g.town.place(3,37,3)
 g.mode="field"
 g.camera(true)
 b.state.variables["303"]=5
 b.state.variables["304"]=5
 g.clock=0.
 await photo("bridge-q")
 b.state.gallery={"001":1,"002":1,"003":1,"004":1,"005":1}
 g.key(KEY_F)
 assert(g.mode=="pause" and g.field_menu.page=="archive")
 g.key(KEY_UP)
 assert(g.field_menu.cursor==5)
 await photo("gallery-menu")
 g.key(KEY_ENTER)
 assert(g.mode=="gallery")
 for i in 5:
  assert(g.page==i)
  await photo("gallery-hd-"+str(i))
  if i==4:
   g.key(KEY_ENTER)
   assert(g.gallery_full)
   await photo("gallery-yuyuko-full")
   g.key(KEY_ESCAPE)
  g.key(KEY_RIGHT)
 g.key(KEY_ENTER)
 assert(not g.gallery_full)
 g.key(KEY_LEFT)
 g.key(KEY_ENTER)
 assert(g.gallery_full)
 await photo("gallery-large")
 g.key(KEY_ESCAPE)
 g.key(KEY_ESCAPE)
 assert(g.mode=="pause" and g.field_menu.cursor==5)
 g.key(KEY_ESCAPE)
 g.key(KEY_V)
 assert(g.mode=="gallery")
 g.key(KEY_ESCAPE)
 assert(g.mode=="field")
 for stage in [14,0]:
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
  b.ring.steps.clear()
  for a in b.state.team:
   a.erase("casting")
   a.guard=true
   assert(b.stance(a,a.hp)==2)
  await photo("guard-"+str(stage))
 print("Guard and gallery OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

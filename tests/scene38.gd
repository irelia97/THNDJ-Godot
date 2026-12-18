extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://punch_capture_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 root.size=Vector2i(1280,720)
 g.set_process_unhandled_input(false)
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1920,1080)
 g.hud.skin.bind(g.hud)
 g.hud.moon.bind(g.hud)
 setup(5,3)
 b.state.flags["20"]=1
 b.state.flags["29"]=1
 g.town.place(10,5,10,6)
 g.advance()
 for i in range(1,18):
  assert(g.mode=="talk" and g.ix==i)
  g.actions.tick(.1)
  if i==17:assert(not g.town.dining.table.get_child(0).visible)
  g.actions.finish()
  g.camera(true)
  g.dialogue.sync(g)
  g.dialogue.full=true
  var seat=g.town.dining.table
  print(i," ",g.player.position," ",g.player.visible," ",g.player.get_child(1).visible," ",seat.get_child(0).visible)
  assert(seat.get_child(1).visible and seat.get_child(0).visible==(i==17))
  assert(g.player.visible and g.player.get_child(1).visible==(i!=17))
  assert(g.player.position==(Vector3(5.5,0,10.5) if i<16 else Vector3(11.5,0,10.5) if i==16 else Vector3(13.5,0,8.5)))
  if i in [1,16,17]:await photo("meal38-"+str(i))
  if i<17:g.key(KEY_ENTER)
 assert(g.save_game())
 g.restore()
 assert(g.town.dining.table.get_child(0).visible and not g.player.get_child(1).visible)
 DirAccess.remove_absolute(g.SAVE)
 g.key(KEY_X)
 for prompt in 8:
  if g.mode=="pick":
   g.sel=g.item[1].size()-1
   g.key(KEY_ENTER)
  elif g.mode in ["talk","reveal"]:g.key(KEY_X)
  else:break
 print("After X ",g.mode," ",g.ix," ",b.state.get("gallery"))
 assert(g.mode=="gallery" and b.state.gallery.size()==3)
 await photo("book38")
 g.key(KEY_ESCAPE)
 print("Return ",g.stage," ",g.ix," ",g.mode)
 assert(g.mode=="pick" and g.ix==101 and b.state.gallery.size()==3)
 print("Meal and gallery OK")
 for code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
  setup(7,6)
  g.town.place(8,5,5)
  g.town.visit("8")
  g.command(code,true)
  for tick in 40:
   g._process(.4)
   if g.mode=="shop":break
  assert(g.mode=="shop" and not g.held_confirm)
  g.command(code,false)
  setup(7,6)
  g.town.place(17,14,10)
  g.player.get_child(1).frame=12
  g.command(code,true)
  print("Child ",g.mode," ",g.stage," ",g.held_confirm)
  assert(g.mode=="talk" and g.held_confirm)
  for tick in 80:
   g._process(.4)
   if g.mode!="talk":break
  assert(g.mode in ["field","pick"] and not g.held_confirm)
  g.command(code,false)
 print("NPC hold OK")
 setup(0,0)
 g.ix=104
 g.advance()
 assert(g.mode=="battle")
 g.events.scene=""
 b.start_clock()
 settle_ui()
 for i in 4:
  g.clock=i*1.05/6.
  assert(b.foe_pose(b.state.foes[0])==b.poses.enemy("b影牙巨龙.png",i))
  if i in [0,3]:await photo("wing38-"+str(i))
 print("Flight OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

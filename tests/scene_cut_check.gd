extends SceneTree
var g
var b
func _initialize():
 run.call_deferred()

func setup(stage,progress):
 b.reset()
 g.town.init_state()
 b.state.variables={"25":progress,"41":0}
 b.state.flags["3"]=1
 g.enter(stage)
 g.update_mask()
 g.until=0

var original="--original-art" in OS.get_cmdline_user_args()
func photo(label):
 if DisplayServer.get_name()=="headless":return
 if original:label="base-"+label
 for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
  root.content_scale_size=Vector2i(800,600) if label=="scroll" else Vector2i(1280,720)
  root.size=size
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  print(label," ",im.get_size())
  assert(im.get_size()==(Vector2i(size.y*4/3,size.y) if label=="scroll" else size))
  assert(im.save_png("res://verification/reports/"+label+"-"+str(size.y)+".png")==OK)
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
 g.SAVE="user://hd_check_only.json"
 g.set_process(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.speeds[0]=4
 g.apply_speed()
 for row in [[41,3,10],[5,3,3],[4,4,10],[42,5,11]]:
  setup(row[0],row[1])
  g.town.place(g.map_id,15,10)
  if row[0]==5:
   g.combat.state.flags["20"]=1
   g.combat.state.flags["29"]=1
   g.town.place(10,5,10)
   g.advance()
   for line in 180:
    g.actions.finish()
    if g.ix==g.seq.size():break
    g.key(KEY_ESCAPE if g.mode=="gallery" else KEY_ENTER)
   assert(g.item[1][1]=="喂……" and "饭钱" in g.seq[-2][1][1])
   assert(g.player.visible and g.track.cast["11"].visible)
  else:
   g.ix=g.seq.size()
   g.item=g.seq.back()
   g.mode="talk"
   g.track.frame()
  var origin=g.map_id
  g.key(KEY_ENTER)
  assert(g.cut.active and g.mode=="crossing")
  g._process(2.)
  assert(g.map_id==origin and is_equal_approx(g.cut.modulate.a,.5))
  if row[0]==5:await photo("dinner-fade")
  g.key(KEY_ENTER)
  g._process(4.)
  assert(g.map_id==origin and g.cut.modulate.a==1.)
  g._process(1.)
  assert(g.map_id==row[2] and g.cut.opening and g.cut.modulate.a==1.)
  if row[0]==5:
   assert(g.cut.delay==.75 and g.cut.fade==1.)
   await photo("dinner-black")
  g._process((g.cut.delay+.5)*4.)
  assert(is_equal_approx(g.cut.modulate.a,.5))
  if row[0]==5:await photo("town-fade")
  g._process(2.1)
  assert(not g.cut.active and g.mode=="talk")
  print("Transfer OK ",origin," -> ",g.map_id)
 if DisplayServer.get_name()!="headless" or "--test-doors" in OS.get_cmdline_user_args():
  for id in [4,6,7,8,10,17,18,19]:
   var origin_id=3 if id<17 else 5
   setup(4,4)
   g.town.place(origin_id,58 if origin_id==3 else 12,14)
   var gate=g.town.exits.find_custom(func(a):return a[1][2]==id)
   g.town.through(gate)
   assert(g.cut.active and g.map_id==origin_id)
   var landing=g.cut.door[1]
   g._process(.6)
   assert(g.cut.door_sprite!=null and g.cut.door_sprite.frame/4==2)
   for n in 25:g._process(.2)
   assert(g.map_id==id and g.mode=="field" and not g.cut.active)
   assert(g.cell==int(landing[1]+landing[2]*g.m.w) and g.player.get_child(1).frame/4==3)
   var exit_gate=g.town.exits.find_custom(func(a):return a[1][2]==origin_id)
   assert(exit_gate>=0)
   g.town.through(exit_gate)
   assert(g.cut.active)
   landing=g.cut.door[1]
   for n in 30:g._process(.2)
   assert(g.map_id==origin_id and g.mode=="field" and not g.cut.active)
   assert(g.cell==int(landing[1]+landing[2]*g.m.w) and g.player.get_child(1).frame/4==0)
   print("Door landing ",origin_id," <-> ",id)
  print("Door pairs OK")
 setup(4,4)
 g.town.place(10,6,10)
 g.combat.state.gold=3000
 for visit in 3:
  g.town.restaurant()
  for line in (14 if visit==0 else 4):g.key(KEY_ENTER)
  if visit!=0:
   if visit==2:g.key(KEY_DOWN)
   g.key(KEY_ENTER)
  assert(g.cut.active)
  for step in 34:g._process(.4)
  print("seat ",visit," ",g.cell," ",g.mode," ",g.cut.active," ",g.cut.elapsed," ",g.cut.swap_time)
  assert(not g.cut.active and g.mode=="read" and g.cell==17+12*36)
  for line in 6:g.key(KEY_ENTER)
  assert(g.cut.active)
  for step in 34:g._process(.4)
  assert(not g.cut.active and g.mode=="field" and g.cell==8+10*36)
 assert(g.combat.state.gold==975)
 print("Meals OK")
 setup(7,6)
 var eye=g.events.db.eyes["12"]
 g.town.place(12,eye[0],eye[1]+1)
 assert(g.events.interact(int(eye[0]+eye[1]*g.m.w)))
 g.key(KEY_ENTER)
 assert(g.cut.active)
 for step in 34:g._process(.4)
 assert(g.mode=="field" and g.combat.state.self_switches["012/8/A"])
 print("Recovery OK")
 setup(33,22)
 g.ix=14
 g.mode="talk"
 g.advance()
 assert(g.cut.active)
 for step in 34:g._process(.4)
 print("Room ",g.mode," ",g.map_id," ",g.cell," ",g.m.w," ",g.ix," ",g.cut.active)
 assert(g.mode=="talk" and g.map_id==30 and g.cell==12+11*g.m.w)
 assert(g.route[33][7]["14"][1][2].slice(1,4)==[30.,13.,12.])
 assert(g.actions.poses["-1"].slice(0,2)==[12,11])
 print("Room transfer OK")
 Engine.time_scale=1.
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()

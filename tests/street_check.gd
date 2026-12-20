extends SceneTree
var g
var live="--capture-street" in OS.get_cmdline_user_args()
func _initialize():
 run.call_deferred()
func shot(label):
 if not live:return
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1920,1080)
 g.camera(true)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im.save_png("res://verification/reports/street-"+label+".png")==OK)
func move(dir):
 g.controls.active["test"]=dir
 g._process(.21)
 g.controls.active.erase("test")
 g._process(.21)
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://street_test_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 g.muted=true
 g.set_process(false)
 g.combat.reset()
 g.town.init_state()
 g.combat.state.variables={"25":4}
 g.enter(4)
 g.town.place(2,38,8)
 var box=int(38+9*g.m.w)
 var origin=g.cell
 assert(origin==box-40)
 for opened in [false,true]:
  assert(g.passages.attempt(g,0,1)==origin)
  assert(not g.passages.can_walk(g,origin,box,g.passages.occupancy(g)))
  g.goal=box
  g.path()
  assert(g.walk.is_empty())
  if opened:assert(not g.take_chest())
  else:
   g.key(KEY_SPACE)
   assert(g.combat.state.opened.has("002/30/1"))
  g.town.place(2,38,9)
  assert(g.cell!=box)
  g.town.place(2,38,8)
 var checked=0
 for map in g.passages.maps.values():
  for k in map.boxes:
   for bit in [1,2,4,8]:
    assert(not g.passages.allows(map,k,bit,g.combat.state,true,{},true))
   checked+=1
 assert(checked==84,str(checked))
 print("Chest OK ",checked)
 g.town.place(3,64,22)
 assert(not g.media.visual.street.has("paths"))
 print("Street extras removed")
 g.street.tick(g,.41)
 assert(g.street.washer.get_child(1).frame==2)
 var mask=g.wind_texture.get_image()
 var count=0
 var still=0
 for rec in g.m.tiles:
  var leaf=false
  for layer in rec[1]:
   if layer[1]>0:leaf=int(layer[0]) in [403,404,405,411,412,413,419,420,421,432]
  var on=mask.get_pixel(int(rec[0])%int(g.m.w),int(rec[0])/int(g.m.w)).r>.5
  assert(leaf==on)
  if on:count+=1
  else:still+=1
 assert(count>0 and still>0)
 print("Foliage OK ",count," static ",still)
 await shot("town")
 g.key(KEY_C)
 assert(g.mode=="panel")
 g.player_key(KEY_RIGHT)
 assert(g.mode=="bag")
 await shot("bag")
 g.key(KEY_ESCAPE)
 for id in [6,7,8]:
  g.mode="field"
  var exit=g.town.db.links[str(id)][0]
  var x=int(exit[0])
  var y=int(exit[1])
  g.town.place(id,x,y-3)
  g.train.reset(g)
  g.key(KEY_E)
  assert(g.mode=="field")
  g.key(KEY_SPACE if id==6 else KEY_ENTER)
  for j in {6:3,7:1,8:8}[id]:
   assert(g.mode=="read" and g.reading_event=="%03d/1/1"%id and g.line_no==j)
   g.key(KEY_ENTER)
  assert(g.mode=="shop")
  g.key(KEY_ESCAPE)
  if id!=8:
   assert(g.mode=="read" and g.line_no==(1 if id==7 else 3))
   g.key(KEY_ENTER)
   assert(g.mode=="field")
  g.town.place(id,x+3,y-3)
  var before=g.cell
  move("down")
  assert(g.cell==before+g.m.w)
  move("down")
  assert(g.cell==before+g.m.w)
  if id==6:await shot("field")
  for j in 3:move("left")
  for j in 2:move("down")
  assert(g.mode=="field" and g.map_id==3 and g.cell==exit[3]+exit[4]*g.m.w)
  print("Exit OK ",id," field")
 for guided in [false,true]:
  g.combat.reset()
  g.town.init_state()
  g.combat.state.variables={"25":4}
  g.enter(4)
  g.town.place(3,9,28)
  if guided:
   g.key(KEY_T)
   for i in 4:
    if g.mode=="field":g._process(.21)
  else:move("left")
  assert(g.mode=="talk" and g.stage==4 and g.ix>0)
  print("Auto story OK ",guided)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.4).timeout
 DirAccess.remove_absolute(g.SAVE+".device")
 g.queue_free()
 await process_frame
 quit()

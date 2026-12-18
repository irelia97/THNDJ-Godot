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
 setup(0,0)
 g.advance()
 g.actions.finish()
 g.camera(true)
 g.dialogue.sync(g)
 g.dialogue.tick(g,5.)
 for name in ["2.png","hakiimoto.png","c妹红-幻想乡.png","ui_item_log.png"]:
  var texture=g.tex(name)
  if original:continue
  var row=g.hd[name]
  print(name," ",texture.get_size()," physical ",texture.get_image().get_size())
  assert(texture.get_size()==Vector2(row[1],row[2]))
  var factor=5 if name in g.field_art.people.PEOPLE or name in g.field_art.people.walk.ROWS else row[3]
  assert(texture.get_image().get_size()==Vector2i(row[1]*factor,row[2]*factor))
 for j in 8:
  g.advance()
  g.actions.finish()
 assert(g.ix==9 and g.track.cast["17"].position.x==11.5)
 g.camera(true)
 g.advance()
 for j in 8:
  g._process(.2)
  assert(is_equal_approx(g.track.cast["17"].position.x,11.5-(j+1)*.5))
  if j==3:
   await photo("walking")
   assert(is_equal_approx(g.track.cast["17"].position.x,9.5))
 print("Four steps OK")
 g.actions.finish()
 setup(4,3)
 g.town.place(2,30,1)
 for x in [30,31]:
  assert(not g.passages.can_walk(g,x+40,x,g.passages.occupancy(g)))
  assert(g.npcs.any(func(a):return a[0]==x and a[2].visible))
 assert(g.street.swimmers.size()==4)
 assert(g.town.route(2,166)==-1)
 assert(not g.town.exits.any(func(pair):return pair[1][2]==166))
 g.player.get_child(1).frame=12
 g.key(KEY_ENTER)
 assert(g.map_id==2)
 g.key(KEY_TAB)
 assert(g.mode=="field")
 var a=g.hud.firefly_position(9,2,1.)
 var ref=g.cam.unproject_position(g.player.position)
 g.cam.position.x+=1.
 var d=g.hud.firefly_position(9,2,1.)-a
 assert(d.length()>1 and d.distance_to(g.cam.unproject_position(g.player.position)-ref)<.01)
 g.camera(true)
 await photo("mine")
 g.town.place(2,7,1)
 g.camera(true)
 await photo("north-bank")
 g.town.place(2,30,1)
 b.state.variables["25"]=56
 assert(g.town.route(2,166)==-1)
 b.state.variables["25"]=57
 assert(g.town.route(2,166)==166)
 g.town.prepare()
 b.state.flags["186"]=1
 var gate=g.town.exits.find_custom(func(pair):return pair[1][2]==166)
 assert(gate>=0)
 g.town.through(gate)
 assert(g.map_id==2 and g.town.route(2,166)==-1)
 b.state.flags["186"]=0
 g.town.through(gate)
 assert(g.map_id==166)
 g.town.place(2,30,1)
 print("Mine gates and world lights OK")
 g.passages.refresh(g)
 assert(not g.npcs.any(func(a):return a[0] in [30,31] and a[2].visible))
 b.state.variables["25"]=3
 g.town.place(2,30,51)
 g.street.tick(g,.6)
 g.camera(true)
 await photo("fish")
 if DisplayServer.get_name()!="headless":
  g.set_process(true)
  g.town.place(3,48,30)
  assert(g.curtain.visible)
  g.set_process(false)
  await create_timer(.6).timeout
  assert(not g.curtain.visible)
 print("Signs and fish OK")
 setup(2,1)
 g.advance()
 g.actions.finish()
 g.key(KEY_ENTER)
 assert(g.mode=="reveal")
 var duration=g.track.duration()
 assert(g.track.reveal_alpha(0.)==0 and g.track.reveal_alpha(duration)==0)
 assert(g.track.reveal_alpha(.15)>0 and g.track.reveal_alpha(.15)<1)
 var old_scale=Engine.time_scale
 Engine.time_scale=4.
 for step in 10:g.track.tick_reveal(.2)
 assert(is_equal_approx(g.track.reveal_alpha(g.track.timer),.5))
 await photo("costume-half")
 for step in 10:g.track.tick_reveal(.2)
 assert(is_equal_approx(g.track.reveal_alpha(g.track.timer),1.))
 await photo("costume")
 Engine.time_scale=old_scale
 if DisplayServer.get_name()!="headless":
  g.set_process(true)
  g.key(KEY_ENTER)
  assert(g.curtain.visible)
  g.set_process(false)
  await create_timer(1.2,true,false,true).timeout
  assert(not g.curtain.visible)
 if g.mode=="reveal":g.key(KEY_ENTER)
 for n in 12:
  if g.mode=="reveal":break
  g.actions.finish()
  g.key(KEY_ENTER)
 assert(g.mode=="reveal" and g.track.art.contains("辉夜") and g.track.timer==0.)
 for n in 10:g.track.tick_reveal(.1*Engine.time_scale)
 g.track.tick_reveal(5.)
 for n in 5:g.track.tick_reveal(.1*Engine.time_scale)
 assert(is_equal_approx(g.track.reveal_alpha(g.track.timer),.5))
 await photo("costume-out")
 for n in 6:
  if g.mode=="reveal":g.track.tick_reveal(.1*Engine.time_scale)
 assert(g.mode=="talk")
 print("Fade OK")
 setup(5,3)
 b.state.flags["29"]=1
 b.state.flags["20"]=1
 g.town.place(10,5,10)
 g.advance()
 var dinner_view=g.cam.transform
 var dinner_size=g.cam.size
 for j in 40:
  g.actions.finish()
  g.camera()
  assert(g.cam.transform==dinner_view and g.cam.size==dinner_size)
  assert(g.player.visible and not g.party[1].visible)
  assert(g.track.cast["11"].visible and g.track.cast["10"].visible)
  for npc in g.npcs:
   if npc[1].begins_with("010/10/"):assert(not npc[2].visible)
  if g.ix==6 or "安抚我吧" in g.item[1][1] or "还对一千万" in g.item[1][1]:
   g.dialogue.sync(g)
   g.dialogue.full=true
   print("Restaurant ",g.ix," ",g.player.position)
   await photo("dinner-"+str(g.ix))
  if "安抚我吧" in g.item[1][1]:break
  g.key(KEY_ENTER)
 assert(g.ix==23 and g.player.position.distance_to(g.at(13+8*36))<.1)
 print("Dinner seats OK")
 for stage in [0,1,2,3,4,6,12,14,22,41,42]:
  setup(stage,3)
  var view=g.cam.transform
  var zoom=g.cam.size
  for mode in ["talk","pick","read","talk"]:
   g.mode=mode
   g.track.highlight=g.party[1]
   g.track.focus=g.player.position+Vector3(8,0,5)
   g.camera()
   assert(g.cam.transform==view and g.cam.size==zoom)
 print("Stable conversation camera OK")
 g.intro.set_process(false)
 g.mode="intro"
 g.intro.show()
 g.intro.media(231,[49,"p序章-幻想乡.jpg",0,0,0,0,100,100,255,0])
 g.intro.media(231,[50,"p序章-资料1.png",0,0,0,-15,100,100,255,0])
 await photo("scroll")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()

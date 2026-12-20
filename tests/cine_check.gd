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
 var c=g.cinema
 setup(30,22)
 g.muted=false
 g.audio(9)
 g.ambient(11)
 # Stop at a choice immediately after the original cue, before map autoplay.
 g.seq=g.seq.duplicate()
 g.seq.resize(237)
 for pos in [166,236]:
  g.ix=pos
  g.seq[pos]=["pick",["OK"],0,[]]
  g.mode="talk"
  g.key(KEY_X)
  assert(g.mode=="pick" and g.fades.is_empty())
  if pos==166:
   assert(g.song==9 and g.music.playing and g.ambience==11 and g.bg.playing)
  else:assert(g.song==-1 and not g.music.playing)
 g.audio(9)
 g.fade_audio(g.bg,5.)
 g.effect("event_gain",1.,1.,true)
 g.audio(5)
 g.finish_story_audio()
 assert(g.song==5 and g.music.playing and not g.music.stream_paused)
 assert(g.ambience==-1 and not g.bg.playing and g.fades.is_empty())
 g.muted=true
 print("Story skip audio OK")
 setup(28,21)
 g.ix=75
 assert(c.begin(g))
 c.tick(.01)
 assert(c.current==415)
 c.tick(2.5)
 assert(is_equal_approx(c.gray,.4))
 c.tick(2.5)
 assert(is_equal_approx(c.gray,.8))
 c.reset()
 assert(g.fx.get_shader_parameter("scene_gray")==0.)
 print("Youmu tone and reset OK")
 for pair in [[28,75],[30,166],[30,215],[30,220],[30,225],[30,236],[33,19],[33,79]]:
  g.stage=pair[0]
  g.ix=pair[1]
  b.state.variables["41"]=12
  assert(c.begin(g))
  var shots={426:"youmu",427:"poem",811:"grade",1129:"memory",1193:"fin",1232:"loading",110:"pc"}
  for i in 3000:
   if c.queue.is_empty() and c.delay<=.051:break
   c.tick(.05)
   if shots.has(c.current) and c.delay<.85:
    await photo(shots[c.current])
    shots.erase(c.current)
  print(pair," last ",c.current)
  if pair[1]==166:assert(not shots.has(811))
  if pair[1]!=19:c.reset()
 for test in [[0,"D"],[1,"C"],[8,"B"],[12,"A"],[15,"S"]]:
  g.stage=30
  g.ix=166
  b.state.variables["41"]=test[0]
  assert(c.begin(g))
  for i in 800:
   c.tick(.05)
   if c.current==811:break
  assert(c.current==811 and c.pics[2][0]==g.tex("cine_pictures_评价等级"+test[1]+".png"))
  assert(c.score_time>.5 and c.pics[2][1]==Vector3(90,320,255))
  print("Rank OK ",test)
  c.reset()
 setup(33,22)
 g.town.place(30,12,11)
 for x in [11,22]:
  for accept in [false,true]:
   g.cell=x+12*int(g.m.w)
   g.player.get_child(1).frame=12
   g.mode="field"
   b.state.vitals={"3":[1,0]}
   g.key(KEY_SPACE)
   assert(g.mode=="read" and not g.bed.is_empty())
   g.key(KEY_ENTER)
   assert(g.mode=="bed_choice")
   if not accept:g.key(KEY_RIGHT)
   g.key(KEY_ENTER)
   for i in 8:
    if g.mode!="read":break
    g.key(KEY_ENTER)
   assert(g.cut.active==accept)
   for i in 100:
    if g.cut.active:g._process(.05*Engine.time_scale)
   assert(g.mode=="field" and g.bed.is_empty() and b.state.flags["3"]==1)
   assert(b.state.vitals.has("3")!=accept)
   print("Bed OK ",x," ",accept)
 g.content.stop()
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45,true,false,true).timeout
 g.queue_free()
 await create_timer(.75,true,false,true).timeout
 print("Cinema checks OK")
 quit()

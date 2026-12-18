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
  assert(im.save_png("E:/THNDJ/TH813HD/verification/reports/"+label+"-"+str(size.y)+".png")==OK)
func settle_ui():
 b.elapsed=100.
 b.ring.tick(100.)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://ch1_visual_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(22,10)
 b.state.flags["51"]=1
 g.town.place(19,15,26)
 await dialogue_photo("first-visit")
 g.key(KEY_X)
 g.key(KEY_T)
 assert(not g.walk.is_empty())
 await photo("review-guide")
 for sample in [[22,11,22,9,8],[12,11,16,9,7],[14,13,19,14,16]]:
  setup(sample[0],sample[1])
  g.town.place(sample[2],sample[3],sample[4])
  g.cell=g.goal+int(g.m.w)
  g.train.reset(g)
  g.camera(true)
  g.player.get_child(1).frame=12
  if sample[0]==14:await photo("review-near")
  g.key(KEY_ENTER)
  assert(g.mode=="talk")
  await dialogue_photo("event-"+str(sample[0]))
 setup(15,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 b.start_clock()
 settle_ui()
 b.state.who=0
 b.sequence(b.state.team[0],[b.state.foes[0]],null,true)
 b.elapsed=b.events[0][1]+.06
 b.update_fx(g.hud)
 await photo("review-hit")
 b.tracks.clear()
 b.events.clear()
 g.mode="lost"
 g.logtext=""
 b.update_fx(g.hud)
 await photo("review-retry")
 setup(28,21)
 assert(b.slots.all(func(slot):return not slot.visible))
 g.ix=75
 assert(g.cinema.begin(g))
 g.cinema.tick(.01)
 g.cinema.tick(5.)
 await photo("review-tone")
 g.cinema.reset()
 for row in [[28,75,427,"poem"],[30,166,811,"rank"],[30,225,1129,"memory"],[30,236,1193,"fin"],[30,236,1232,"loading"],[33,19,110,"pc"]]:
  setup(row[0],21)
  g.ix=row[1]
  b.state.variables["41"]=12
  assert(g.cinema.begin(g))
  for tick in 3000:
   g.cinema.tick(.05)
   if g.cinema.current==row[2] and g.cinema.delay<.85:break
  assert(g.cinema.current==row[2])
  await photo("review-"+row[3])
  g.cinema.reset()
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 g.content.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await create_timer(.75).timeout
 print("Chapter visual OK")
 quit()

func dialogue_photo(label):
 g.actions.finish()
 g.dialogue.sync(g)
 g.dialogue.tick(g,4.)
 print(label," ",g.map_id," ",g.cell," ",g.cam.position)
 await photo("review-"+label)


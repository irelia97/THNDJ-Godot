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
 g.SAVE+=".json"
 g.set_process(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 setup(4,4)
 g.town.place(3,59,16)
 g.camera(true)
 await photo("shops")
 g.town.place(3,64,31)
 g.camera(true)
 await photo("windows")
 g.town.place(6,7,7)
 g.camera(true)
 await photo("shoplight")
 g.town.place(10,6,10)
 g.party[1].show()
 g.party[1].position=g.at(6+11*36)
 g.camera(true)
 await photo("restaurant")
 assert(g.street.patrols.size()==1)
 var maid=g.street.patrols[0].actor
 assert(maid[0]==348 and maid[2].visible)
 assert(not g.passages.can_walk(g,347,348,g.passages.occupancy(g)))
 for j in 100:g.street.tick(g,.05)
 assert(maid[0]!=348)
 g.cell=347
 g.train.reset(g)
 assert(g.passages.attempt(g,1,0)==348)
 assert(g.passages.can_walk(g,347,348,g.passages.occupancy(g)))
 g.controls.active["test"]="right"
 g._process(.21)
 g.controls.active.erase("test")
 g._process(.21)
 assert(g.cell==348)
 var before=maid[0]
 assert(g.save_game())
 g.restore()
 DirAccess.remove_absolute(g.SAVE)
 assert(g.cell==348 and g.map_id==10)
 maid=g.street.patrols[0].actor
 assert(maid[0]==before and maid[0]!=348)
 g.camera(true)
 await photo("aisle")
 for j in 360:
  g.street.tick(g,.05)
  assert(maid[0]!=348)
 print("Restaurant aisle OK")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 var count=0
 for key in g.media.audio.effects:
  var cue=g.media.audio.effects[key]
  var stream=g.content.audio(cue.file)
  assert(stream and stream.get_length()>0,key)
  count+=1
 print("Streams ",count)
 var probe=AudioEffectCapture.new()
 AudioServer.add_bus_effect(0,probe)
 g.muted=false
 g.item=["fight","","",8]
 g.mode="win"
 g.events.outcome=""
 g.events.after()
 assert(g.fanfare.playing and g.fanfare.get_meta("cue")=="victory")
 var first=g.fanfare
 g.events.after()
 assert(g.fanfare==first)
 await create_timer(.42).timeout
 var peak=0.
 for frame in probe.get_buffer(probe.get_frames_available()):
  peak=maxf(peak,frame.length())
 print("Victory peak ",peak)
 assert(peak>.001)
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 g.combat.state.victory_me={"name":""}
 g.events.outcome=""
 g.events.after()
 assert(g.fanfare==first)
 g.muted=true
 g.queue_free()
 await process_frame
 await create_timer(.5).timeout
 print("Details OK")
 quit()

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
 if original:label="base-"+label
 for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
  root.content_scale_size=Vector2i(1280,720)
  root.size=size
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  print(label," ",im.get_size())
  assert(im.get_size()==size)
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
 var t=g.title
 t.set_process(false)
 t.ticks=29
 t._process(0.)
 await photo("title-start")
 t.start=true
 t.ticks=44.5
 t._process(0.)
 await photo("title-move")
 t.ticks=88
 for i in 5:
  assert(t.pointer(t.transform*(t.origins[i]+Vector2(183,94))) and t.choice==i)
 t.choice=0
 t._process(.25)
 await create_timer(.65).timeout
 await photo("title-wide")
 await create_timer(.6).timeout
 t._process(.6)
 if not original:
  assert(t.snow!=null and t.snow_time>.5)
  assert(t.layers["1"].get_child(0).texture==g.tex("menu_winter.png"))
 await photo("title-water")
 t.choose(1,false)
 assert(t.choice==1)
 t.choose(-1,false)
 t.choose(0,true)
 assert(g.mode=="intro")
 print("Title OK")
 g.music.stop()
 g.bg.stop()
 t.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()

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
 while g.ix<49:
  g.advance()
  g.actions.finish()
 assert(g.forest_mask.visible)
 g.advance()
 var wipe=g.actions.clips.filter(func(c):return c[0]=="forest_light")[0]
 g.camera(true)
 g._process(wipe[1]/40.)
 assert(g.forest_mask.visible and g.forest_mask.material.get_shader_parameter("progress")==0.)
 await photo("forest-dark")
 g._process(.5)
 assert(g.forest_mask.visible and is_equal_approx(g.forest_mask.material.get_shader_parameter("progress"),.5))
 await photo("forest-half")
 g._process(.5)
 assert(not g.forest_mask.visible and g.song==5)
 await photo("forest-lit")
 print("Forest light OK ",wipe[1]," + ",wipe[2])
 quit()

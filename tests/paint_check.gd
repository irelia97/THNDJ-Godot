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

 g.set_process(false)
 g.set_process_unhandled_input(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(0,0)
 await photo("field-opening")
 setup(4,3)
 g.mode="field"
 var prefix="classic" if "--classic-field" in OS.get_cmdline_user_args() else "paint"
 for point in [[2,15,27],[2,10,26],[2,20,35],[2,30,28],[2,24,49],[3,27,19],[5,15,14],[11,10,11],[19,15,13],[25,20,15]]:
  g.town.place(point[0],point[1],point[2])
  await photo(prefix+str(point[0])+"x"+str(point[1]))
 for key in g.data.maps:
  var id=int(key)
  if id==9:continue
  g.load_map(id,5,5)
  assert(g.field_art.cells.size()==g.m.w*g.m.h or prefix=="classic" or original)
  if prefix=="paint" and not original:
   assert(g.field_art.materials.has("trees")== (id in [2,3,5]))
   assert(g.field_art.materials.has("garden")== (id in [2,3]))
  await process_frame
 print("FIELD OK")
 quit()

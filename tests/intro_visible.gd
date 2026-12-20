extends SceneTree
var g
var b
func _initialize():run.call_deferred()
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
 g.set_process(true)
 g.intro.set_process(false)
 g.title.set_process(false)
 g.title.start=true
 g.title.choice=0
 g.title.ticks=88
 g.key(KEY_ENTER)
 assert(g.mode=="difficulty" and g.difficulty.selected==1)
 g.key(KEY_ENTER)
 var intro=g.intro
 root.content_scale_size=Vector2i(800,600)
 root.size=Vector2i(1920,1080)
 g.title.hide()
 intro.set_process(true)
 await create_timer(6.0).timeout
 assert(intro.hint==0.)
 print("Layers ",intro.layers.keys()," alpha ",intro.layers.values()[0].modulate.a)
 for state in [false,true,false]:
  var e=InputEventKey.new()
  e.keycode=KEY_ESCAPE
  e.pressed=state
  Input.parse_input_event(e)
  await process_frame
  await create_timer(.35).timeout
  await RenderingServer.frame_post_draw
  var img=root.get_texture().get_image()
  var label="held" if state else ("released" if intro.hint>0. else "expired")
  assert(img.get_size()==Vector2i(1920,1080))
  if state:img.save_png("res://verification/reports/intro-corner.png")
  var area=img.get_region(Rect2i(1477,25,414,78))
  area.save_png("res://verification/reports/esc-"+label+".png")
  print(label," ",intro.hint," ",intro.held," ",area.get_pixel(4,4))
  var letters=0
  for x in range(94,405):
   for y in range(10,74):
    var c=area.get_pixel(x,y)
    if c.r>.88 and c.g>.84 and c.b>.72:letters+=1
  assert((letters>500)==(label!="expired"))
  if state:
   assert(intro.hint>0. and intro.held>0.)
   var gold=area.get_pixel(68,39)
   assert(gold.r>.8 and gold.g>.6)
 intro.hold_skip(true,1.1)
 intro.hold_skip(false,.1)
 for frame in 600:
  if intro.page>=0:break
  await process_frame
 assert(intro.page>=0)
 for i in 2:
  await create_timer(1.6).timeout
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://verification/reports/warp-%d.png"%i)
 print("ESC input done")
 quit()

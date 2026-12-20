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
 g.set_process(false)
 g.intro.set_process(false)
 g.title.set_process(false)
 g.title.start=true
 g.title.choice=0
 g.title.ticks=88
 g.key(KEY_ENTER)
 assert(g.mode=="difficulty" and g.difficulty.selected==1)
 g.key(KEY_ENTER)
 var intro=g.intro
 for part in 2:
  intro.hold_skip(false,5.)
  assert(intro.hint==0.)
  g.command(KEY_ESCAPE,true)
  g.command(KEY_ESCAPE,false)
  intro.hold_skip(false,.3)
  assert(intro.hint>3. and intro.held==0.)
  intro.hold_skip(true,.5)
  assert(is_equal_approx(intro.held,.5))
  if DisplayServer.get_name()!="headless":
   root.content_scale_size=Vector2i(800,600)
   root.size=Vector2i(1600,1200)
   g.hud.queue_redraw()
   await process_frame
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_png("res://verification/reports/skip-ring-%d.png"%part)==OK)
  intro.hold_skip(false,.01)
  assert(intro.held==0. and intro.hint>0.)
  intro.hold_skip(true,1.1)
  if part==0:
   intro.hold_skip(true,2.)
   assert(not intro.skipping and intro.wait_release)
   intro.hold_skip(false,.01)
 for frame in 200:
  if g.mode=="intro":intro._process(.05)
 assert(g.hud.z_index==0)
 assert(g.cut.active and g.cut.modulate.a==1. and g.mode=="crossing")
 for frame in 66:
  g._process(.05*Engine.time_scale)
  if frame==31:assert(absf(g.cut.modulate.a-.5)<.04)
 assert(not g.cut.active and g.mode=="talk" and not g.actions.waiting())
 print("Intro hint, release latch and forest fade passed")
 quit()

extends "res://tests/ring_check.gd"

func run():
 assert("--mirror-test" in OS.get_cmdline_user_args())
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://mirror_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 g.mirror.rng.seed=813
 for story in [false,true]:
  setup(15 if story else 7,12 if story else 6)
  if not story:
   g.cell=g.events.field[0][0]
   g.camera(true)
  await photo("mirror-before" if not story else "mirror-story")
  g.speeds[1]=4 if story else 1
  g.muted=false
  g.set_process(true)
  if story:
   g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
   g.fight()
  else:g.key(KEY_ENTER)
  g.set_process(false)
  var cracks=g.effect_players.filter(func(c):return is_instance_valid(c) and c.get_meta("cue","")=="mirror_cracks")
  assert(cracks.size()==1 and cracks[0].stream.get_length()<g.mirror.BREAK_AT)
  assert(Engine.time_scale==g.speeds[1])
  assert(g.mirror.visible and g.mode=="battle" and not g.world.visible)
  g.muted=false
  var time=b.elapsed
  var line=g.events.line
  g.player_key(KEY_ENTER)
  assert(g.events.line==line)
  if not story and "--record-mirror" in OS.get_cmdline_user_args():
   root.size=Vector2i(1280,720)
   var folder=ProjectSettings.globalize_path(g.SAVE+"_frames")
   assert(DirAccess.make_dir_absolute(folder)==OK)
   await RenderingServer.frame_post_draw
   for i in 74:
    g._process(Engine.time_scale/60.)
    await RenderingServer.frame_post_draw
    var image=root.get_texture().get_image()
    assert(image.save_png(folder+"/mirror-%02d.png"%i)==OK)
   print("Capture ",folder)
   assert(not g.mirror.visible)
   continue
  for stamp in [.16,.38,.51,.52,.72,.96]:
   g._process((stamp-g.mirror.elapsed)*Engine.time_scale)
   assert(is_equal_approx(g.mirror.elapsed,stamp) and time==b.elapsed)
   var count=g.effect_players.filter(func(c):return is_instance_valid(c) and c.get_meta("cue","")=="mirror_break" and c.playing).size()
   if stamp<g.mirror.BREAK_AT:assert(count==0)
   if stamp==g.mirror.BREAK_AT:
    assert(count==1)
    assert(absf(g.effect_players.back().stream.get_length()+stamp-1.2)<.001)
    assert(is_equal_approx(g.mirror.END,1.2))
   if not story:await photo("mirror-"+str(int(stamp*100)))
  g.muted=true
  for c in g.effect_players:
   if is_instance_valid(c):
    c.stop()
    c.stream=null
    c.queue_free()
  g._process(.3*Engine.time_scale)
  assert(not g.mirror.visible and g.mirror.frame==null and g.mirror.shards.is_empty())
  g._process(.016*Engine.time_scale)
  assert(b.elapsed>time)
  await photo("mirror-end" if not story else "mirror-story-end")
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
  channel.stream=null
 await create_timer(.4,true,false,true).timeout
 g.queue_free()
 await create_timer(.4,true,false,true).timeout
 print("Mirror transitions OK")
 quit()

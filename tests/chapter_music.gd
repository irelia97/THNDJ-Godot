extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://chapter_music_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"CardTest")
 var capture=AudioEffectCapture.new()
 capture.buffer_length=2.
 AudioServer.add_bus_effect(bus,capture)
 g.chapter.music.bus="CardTest"
 var peak=0.
 var frames=0
 g.combat.reset()
 g.enter(1)
 g.town.place(2,25,53)
 g.muted=false
 g.speeds[0]=4
 g.apply_speed()
 var start=Time.get_ticks_msec()
 g.chapter.begin()
 var playing=false
 var ended=false
 while g.mode=="chapter_card":
  await process_frame
  var samples=capture.get_buffer(capture.get_frames_available())
  frames+=samples.size()
  for v in samples:peak=maxf(peak,maxf(absf(v.x),absf(v.y)))
  if g.chapter.music.playing:
   assert(g.map_id==2 and not g.chapter.closing)
   playing=true
  elif playing:ended=true
  assert(Time.get_ticks_msec()-start<27000)
 assert(playing and ended and g.map_id==3 and not g.chapter.music.playing)
 print("Chapter music completed before town at 4x, milliseconds ",Time.get_ticks_msec()-start)
 print("Chapter measured peak ",peak," frames ",frames)
 assert(peak>.001 and frames>0)
 AudioServer.remove_bus(bus)
 Engine.time_scale=1.
 g.music.stop()
 g.bg.stop()
 await create_timer(.5).timeout
 g.queue_free()
 await create_timer(.7).timeout
 quit()

extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://combo_capture_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 root.size=Vector2i(1280,720)
 var path="res://verification/reports/combo/"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
 for stage in [0,7]:
  setup(stage,0 if stage==0 else 6)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0] if stage==0 else g.events.field[0][1].fight.duplicate(true)
  if stage==7:
   g.item[3]=6
   g.item[4]="b室江镇树林.jpg"
  g.fight()
  g.events.scene=""
  b.start_clock()
  settle_ui()
  b.state.who=0
  var unit=b.state.team[0]
  var target=b.state.foes[0]
  target.hp=target.maxhp
  b.sequence(unit,[target],b.db.skills["2"],true)
  var track=b.tracks.filter(func(t):return t.id=="2")[0]
  for i in 240:
   b.elapsed=track.combo_start/40.+i/60.
   b.update_fx(g.hud)
   g.hud.queue_redraw()
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   assert(im.save_jpg(path+"%04d.jpg"%(i+(0 if stage==0 else 240)),.96)==OK)
  print("Captured ",stage)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()

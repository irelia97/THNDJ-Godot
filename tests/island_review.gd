extends "res://tests/network_shop.gd"
func prism_frames(label,origin):
 if not "--prism-video" in OS.get_cmdline_user_args():return
 var path="res://verification/logs/prism/"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
 g.hud.hide()
 for frame in 156:
  await RenderingServer.frame_post_draw
  var frame_image=root.get_texture().get_image()
  var side=roundi(frame_image.get_width()*.14)
  var region=frame_image.get_region(Rect2i(Vector2i(Vector2(origin)*frame_image.get_width()/1600.),Vector2i(side,side)))
  assert(region.save_png(path+label+"%03d.png"%frame)==OK)
 g.hud.show()

func shot(label,hud=false):
 if DisplayServer.get_name()=="headless":return
 g.title.hide()
 g.hud.visible=hud
 if hud:
  g.dialogue.sync(g)
  g.dialogue.reveal(g)
  g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_webp("res://verification/reports/review-"+label+".webp",true,.97)==OK)
 g.hud.show()

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://review-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 root.size=Vector2i(1600,900)
 var s=g.combat.state
 for a in [[48,15,"temple"],[46,45,"ladder"]]:
  g.town.place(29,a[0],a[1],8)
  await shot(a[2])
 g.restore()
 g.key(KEY_T)
 for tick in 1300:
  g._process(.15)
  if g.mode=="read":break
 assert(g.map_id==32 and g.mode=="read")
 assert(g.song==20 and g.ambience==-1)
 for line in 18:
  g.dialogue.sync(g)
  if line in [6,11]:
   assert(g.dialogue.inks.size()>0 and not "c[" in g.dialogue.body)
   if line==11:await shot("formula",true)
  g.key(KEY_ENTER)
 settle()
 for tick in 40:g._process(.15)
 approach(8,13)
 await shot("mirrors")
 if DisplayServer.get_name()!="headless":
  await create_timer(.65).timeout
  await shot("mirrors-b")
  await prism_frames("hall",Vector2i(600,350))
 g.key(KEY_ENTER)
 await shot("mirror-question",true)
 g.key(KEY_ESCAPE)
 assert(g.mode=="field" and g.map_id==32)
 g.key(KEY_ENTER)
 assert(g.mode=="mirror_confirm")
 var pos=g.hud.skin.choice_rect(2,1,false).get_center()
 assert(g.story_choice_click(pos) and g.mode=="field" and g.map_id==32)
 g.key(KEY_ENTER)
 assert(g.story_choice_click(g.hud.skin.choice_rect(2,0,true).get_center()))
 for tick in 120:
  if g.mode=="field" and g.map_id==2:break
  g._process(.2)
 print("Mirror to forest ",g.map_id," ",g.mode," ",g.stage," ",g.at(g.cell))
 assert(g.map_id==2 and g.mode=="field" and g.interlude.unlocked(g))
 assert(g.song==1 and g.ambience==11)
 assert(g.save_game())
 g.restore()
 assert(g.map_id==2)
 assert(g.song==1 and g.ambience==11)
 approach(36,31)
 next()
 for tick in 120:
  if g.mode=="field" and g.map_id==32:break
  g._process(.2)
 print("Return hall ",g.map_id," ",g.mode," ",g.stage)
 assert(g.map_id==32)
 assert(g.song==20 and g.ambience==-1)
 g.town.place(30,14,32,8)
 open_pc(0)
 g.town.cursor=5
 await shot("shop",true)
 g.restore()
 g.interlude.desert(g,[36,12,39,2])
 for i in 128:
  g._process(.3)
  if g.mode=="talk" and g.ix==27:break
  if g.mode=="talk" and g.ix==26:await shot("seal-before",true)
  if g.mode=="talk":g.key(KEY_ENTER)
 for t in 24:g._process(.1)
 print("Desert ",g.ix," ",g.player.position," ",g.track.cast["1"].position)
 assert(g.ix==27)
 assert(g.song==360 and g.ambience==361 and is_equal_approx(g.music.pitch_scale,.9))
 for id in ["1","2"]:
  assert(g.player.position.z-g.track.cast[id].position.z>=2.1)
 await shot("seal",true)
 assert(g.track.cast["2"].has_node("Prism") and not g.track.cast["2"].get_child(1).visible)
 if DisplayServer.get_name()!="headless":
  await create_timer(.65).timeout
  await shot("seal-b",true)
  await prism_frames("desert",Vector2i(656,0))
 until("pick")
 next()
 for tick in 300:
  if g.mode=="field":break
  if g.mode=="talk":g.key(KEY_ENTER)
  if g.mode=="task_intro":g.key(KEY_ESCAPE)
  g._process(.2)
 var wind=g.world.get_node("SandGust")
 wind.pause=0.
 wind.age=3.
 wind.duration=6.
 wind.peak=1.
 wind.speed=1.25
 wind.set_process(false)
 wind._process(0.)
 await shot("dust")
 wind.hide()
 var mob=g.events.field.filter(func(o):return o[1].img=="c小蛇.png")[0]
 g.events.challenge(mob)
 await shot("viper",true)
 var ev=InputEventKey.new()
 ev.pressed=true
 ev.keycode=KEY_F1
 root.push_input(ev,true)
 print("F1 ",g.mode," ",g.events.outcome," ",g.combat.clear_requested)
 assert(g.mode=="win" and g.events.outcome=="victory")
 print("Island review OK")
 g.queue_free()
 await process_frame
 quit()

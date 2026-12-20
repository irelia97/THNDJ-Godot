extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://punch_capture_"+str(Time.get_ticks_usec())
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
 g.set_process_unhandled_input(false)
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1920,1080)
 g.hud.skin.bind(g.hud)
 g.hud.moon.bind(g.hud)
 var total=0
 for step in g.route:
  for item in step[4]:
   if not item[0] is String or item[0]!="say" or item[1][2]=="":continue
   var face=item[1][2]
   assert(g.artwork(face)==g.tex(face),str(face))
   assert(g.artwork(face)!=null,str(face))
   total+=1
 print("Portrait lines OK ",total)
 setup(7,6)
 g.town.place(11,9,4)
 g.mode="field"
 g.open_section(9)
 await photo("journal-route")
 var s=b.state
 s.tasks=["9","8","7","6","5","4","3","2","1"]
 s.variables["51"]=5
 assert(g.sys.task_done("8") and g.sys.task_done("7") and not g.sys.task_done("9"))
 g.sys.index=2
 await photo("journal-done")
 g.sys.index=1
 await photo("journal-open")
 g.sys.index=9
 await photo("journal-last")
 g.mode="task_intro"
 s.tasks=["1"]
 g.sel=0
 s.variables["51"]=0
 await photo("journal-intro")
 print("Journal layout OK")
 g.mode="field"
 s.gallery={"001":1,"002":1,"003":1,"004":1,"005":1}
 g.key(KEY_V)
 g.page=2
 await photo("gallery-locked")
 s.gallery_mod={"001":"001_1","002":"002_1","003":"003_1"}
 for page in 5:
  g.page=page
  await photo("gallery-"+str(page))
 g.key(KEY_ENTER)
 await photo("gallery-full")
 g.key(KEY_ESCAPE)
 g.key(KEY_ESCAPE)
 setup(41,3)
 g.town.place(7,5,10)
 for j in 560:
  if g.stage!=41:break
  if g.cut.active or g.cinema.active:
   g._process(.2)
   continue
  g.actions.finish()
  if g.mode=="pick":g.sel=g.item[1].size()-1
  g.key(KEY_ESCAPE if g.mode=="gallery" else KEY_ENTER)
 print("Shop exit ",g.stage," ",g.ix," ",g.mode)
 assert(g.stage==5)

 for tick in 90:
  g._process(.05)
  assert(is_instance_valid(g.town.dining.table) and g.player.get_child(1).visible)
  assert(not g.town.dining.table.get_child(0).visible and g.town.dining.table.get_child(1).visible)
  assert(g.player.position==Vector3(5.5,0,10.5))
  if tick in [0,10,30,60,89]:
   print("Arrival ",tick," ",g.map_id," ",g.mode," ",g.ix," ",g.player.get_child(1).visible," ",is_instance_valid(g.town.dining.table)," ",g.track.cast.keys())
   if tick in [0,30,89]:await photo("entry36-"+str(tick))
 g.dialogue.sync(g)
 g.dialogue.full=true
 await photo("dialogue36")
 g.track.begin_reveal("p幽幽子立体绘.png")
 g.track.timer=g.media.motion.reveal_fade_seconds
 await photo("reveal36")
 setup(28,5)
 g.ix=44
 g.advance()
 g.dialogue.sync(g)
 g.dialogue.full=true
 await photo("farewell36")
 for info in [[42,22,"18"],[29,38,"4"],[34,102,"9"]]:
  setup(info[0],5)
  g.ix=info[1]
  g.advance()
  print("Transfer ",info," ",g.actions.emotes.size()," ",g.actions.barrier)
  assert(g.actions.emotes.size()==1)
  var fx=g.actions.emotes[0]
  assert(fx[0]==info[2] and fx[1][2].size()==30)
  g.actions.tick((fx[2]+16.)/40.)
  g.camera(true)
  await photo("transfer-"+str(info[0]))
 print("Travel and transfers OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

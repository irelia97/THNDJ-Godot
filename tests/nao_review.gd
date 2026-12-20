extends SceneTree
func _initialize():
 run.call_deferred()

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://scenery-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 g.combat.state.self_switches["032/11/A"]=1
 var views=[[36,62,41],[36,19,5],[37,20,35],[38,12,15],[39,12,14],[40,12,14],[41,12,14],[42,12,14],[46,10,15],[47,10,13],[48,11,13],[49,9,12],[50,9,13]]
 for view in views:
  var id=view[0]
  if "--palms" in OS.get_cmdline_user_args() and id!=36:break
  if id!=g.map_id:
   if id==37:
    g.combat.state.variables["25"]=26
    g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.TOWN),true)
   if id==36:
    g.combat.state.variables["25"]=25
    g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.DESERT),true)
   g.town.place(id,view[1],view[2])
  g.cell=g.nearest(view[1],view[2])
  g.train.reset(g)
  if id==36 and view[1]==19:
   g.train.restore(g,[[g.cell,3,0],[19+7*80,1,0]])
  g.camera(true)
  g.notice=""
  print(id," zone ",g.m.zone.size()," cell ",g.cell)
  g.hud.hide()
  if id==41:
   assert(g.passages.rim(g,310))
   g.cell=288
   g.train.reset(g)
   g.player.get_child(1).frame=12
   var target=g.npcs.filter(func(a):return a[1]=="041/4/1")[0][2].get_child(1)
   var facing=target.frame
   g.key(KEY_ENTER)
   assert(target.frame==facing)
   assert(g.mode=="read" and g.reading_event=="041/4/1")
   assert(g.hud.skin.speaker("顾客A")!=null)
   g.hud.show()
  if id==37:
   g.cell=35*45+20
   g.train.reset(g)
   g.player.get_child(1).frame=4
   g.key(KEY_ENTER)
   print("Side ",g.mode,g.route[g.stage][5])
   assert(g.mode=="talk" and g.route[g.stage][5]=="037/24/1")
   g.hud.show()
  if g.mode in ["read","talk"]:g.dialogue.sync(g);g.dialogue.reveal(g)
  for j in 3:await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  im.resize(1200,675,Image.INTERPOLATE_LANCZOS)
  im.save_png("res://verification/reports/nao-%d-%d.png"%[id,view[2]])
  if g.mode in ["read","talk"]:
   for n in 100:
    if g.mode=="field":break
    g.key(KEY_ENTER)
    g._process(.35)
   assert(g.mode=="field")
  print("View ",view," camera ",g.cam.position," size ",g.cam.size)
 var board=Image.create(8*160,4*240,false,Image.FORMAT_RGBA8)
 for r in 2:
  var file=["c妹红.png","c妹红-幻想乡.png"][r]
  g.field_sheet(file)
  var sheets=g.field_art.people.walk.sheets[file]
  for j in 8:
   var raw=sheets[0 if j%2==0 else 2].get_image()
   for d in 2:
    var rect=Rect2i(j/2*160,d*720,160,240)
    board.blit_rect(raw,rect,Vector2i(j*160,(r*2+d)*240))
 board.save_png("res://verification/reports/nao-step.png")
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await create_timer(.75).timeout
 quit()

extends "res://tests/ring_check.gd"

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
 setup(7,6)
 g.town.place(3,45,27)
 g.mode="field"
 var grid=Control.new()
 g.hud.add_child(grid)
 var sheets=[]
 for n in ["c辉夜.png","c辉夜-幻想乡（2）.png","c妹红.png","c妹红-幻想乡.png","c妖梦.png"]:
  var tex=g.field_sheet(n)
  assert(tex.has_meta("stride_rate"))
  var sheet=tex.get_image()
  sheet.clear_mipmaps()
  for d in 4:
   var first=sheet.get_region(Rect2i(160,d*240,160,240))
   var other=sheet.get_region(Rect2i(480,d*240,160,240))
   if d in [1,2] and "妹红" in n:assert(first.get_data()!=other.get_data())
   if "妖梦" in n and d in [0,3]:
    var head=Rect2i(0,0,160,74)
    assert(first.get_region(head).get_data()==other.get_region(head).get_data())
  sheets.append(tex)
 grid.draw.connect(func():
  grid.draw_rect(Rect2(0,0,1280,720),Color("273637"))
  for j in sheets.size():
   for i in 12:
    var src=Rect2(i%4*32,[0,1,3][int(i/4)]*48,32,48)
    grid.draw_texture_rect_region(sheets[j],Rect2(6+106*i,144*j,96,144),src)
 )
 await photo("gait76")
 grid.queue_free()
 await process_frame
 print("Gait OK")
 setup(5,5)
 g.mode="talk"
 g.ix=1
 g.track.frame()
 assert(g.track.cast["11"].get_child(1).frame==5)
 assert(g.track.cast["11"].get_child(1).texture==g.field_art.people.textures["c妹红动作1.png"])
 setup(28,21)
 g.mode="talk"
 for line in [1,43,69,72,73,75]:
  g.ix=line
  g.item=g.seq[line-1]
  g.track.frame()
  g.camera(true)
  g.dialogue.sync(g)
  g.dialogue.tick(g,5.)
  await photo("farewell76-"+str(line))
  var role=g.track.cast["4"].get_child(1)
  assert(role.frame=={1:4,43:6,69:7,72:5,73:8,75:5}[line])
  assert(role.texture==g.field_art.people.textures["c辉夜动作1.png"])
  print("Stage ",g.stage," frame ",role.frame," double ",g.track.cast["8"].visible)
  if line>1:assert(not g.track.cast["8"].visible)
 print("Shared scenes OK")
 g.queue_free()
 await process_frame
 await create_timer(.35).timeout
 quit()

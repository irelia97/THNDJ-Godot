extends "E:/THNDJ/TH813HD/tests/ring_check.gd"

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
 setup(1,1)
 g.mode="talk"
 g.ix=12
 g.item=g.seq[11]
 g.track.frame()
 g.dialogue.sync(g)
 g.camera(true)
 await photo("merchant80")
 var names=["c妹红.png","c妹红-幻想乡.png","c妖梦.png","c辉夜.png","c辉夜-幻想乡（2）.png","c香霖子.png"]
 var sheets=[]
 for n in names:
  var tex=g.field_sheet(n)
  var im=tex.get_image()
  im.clear_mipmaps()
  im.save_png("res://verification/reports/walksheet80-"+str(sheets.size())+".png")
  sheets.append(tex)
 var grid=Control.new()
 g.hud.add_child(grid)
 var draw=func():
  grid.draw_rect(Rect2(0,0,1280,720),Color("10131e"))
  for j in 6:
   for d in 3:
    grid.draw_texture_rect_region(sheets[j],Rect2(10+j*210,d*238,160,240),Rect2(0,[0,48,144][d],32,48))
 grid.draw.connect(draw)
 await photo("lineup80")
 grid.free()
 setup(7,6)
 g.mode="field"
 g.town.place(3,52,10)
 g.camera(true)
 await photo("roofs80")
 g.hud.hide()
 g.town.place(3,47,10)
 g.train.reset(g)
 g.camera(true)
 await photo("cover80")
 print("Behind roof at ",g.cell," position ",g.player.position)
 g.player.position.z+=1.6
 await photo("occluded80")
 g.player.hide()
 await photo("empty80")
 g.queue_free()
 await process_frame
 quit()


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
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1280,720)
 g.hud.hide()
 var progress=[0,1,2,3,4,3,5,6,7,8,8,9,11,12,13,13,14,14,15,16,17,18,10,19,19,19,20,20,20,21,21,9,22,22,23,18,4,9,22,7,9,3,5,11]
 var count=0
 for i in g.route.size():
  setup(i,progress[i])
  g.mode="talk"
  g.hud.hide()
  var seen={}
  for line in g.track.db[i][1]:
   var roles=g.track.db[i][1][line][1]
   var cells=[]
   for rec in roles.values():cells.append([rec[0],rec[1],rec[2]])
   cells.sort_custom(func(a,b):return str(a)<str(b))
   if cells.is_empty() or seen.has(str(cells)):continue
   seen[str(cells)]=true
   g.track.clear()
   g.ix=int(line)+1
   g.track.frame()
   for actor in g.party:actor.hide()
   var center=Vector3.ZERO
   for actor in g.track.cast.values():center+=actor.position
   if g.track.cast.is_empty():continue
   center/=g.track.cast.size()
   var span=5.
   for actor in g.track.cast.values():
    span=maxf(span,maxf(absf(actor.position.x-center.x)*.58,absf(actor.position.z-center.z))+2.)
   g.cam.position=Vector3(center.x,14,center.z+8.)
   g.cam.size=minf(span*2.,21.)
   await process_frame
   await process_frame
   await RenderingServer.frame_post_draw
   var prefix="cast70" if "--after" in OS.get_cmdline_user_args() else "oldcast70"
   var path="res://verification/reports/"+prefix+"-"+str(count)+"-1080.png"
   assert(root.get_texture().get_image().save_png(path)==OK)
   print("Cast ",count," ",i," ",line," ",cells)
   count+=1
  print("Stage ",i," ",seen.size())
 print("CAST OK ",count)
 quit()

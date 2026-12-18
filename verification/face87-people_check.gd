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
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1280,720)
 g.hud.hide()
 setup(13,12)
 var art=g.field_art.people
 for name in art.PEOPLE:
  var tex=g.tex(name)
  var im=tex.get_image()
  assert(Vector2(im.get_size())==tex.get_size()*5,name)
  var size=im.get_size()/4
  for row in 4:
   var frames={}
   for col in 4:
    var part=im.get_region(Rect2i(size*Vector2i(col,row),size))
    var box=part.get_used_rect()
    assert(box.has_area() and box.end.y<size.y,name)
    frames[hash(part.get_data())]=true
   if name in art.STRIDE or name.begins_with("c日系-路人") and row in [1,2]:assert(frames.size()>=3,name)
 print("Sheets checked ",art.PEOPLE.size())
 var frame=0
 var capture=DisplayServer.get_name()!="headless"
 for pt in [[3,41,29],[3,57,15],[2,3,10],[10,14,10],[19,10,17],[3,36,34]]:
  setup(13,12)
  g.mode="field"
  g.restoring_map=true
  g.town.place(pt[0],pt[1],pt[2])
  g.restoring_map=false
  assert(g.party.size()==3 and g.cell==pt[2]*int(g.m.w)+pt[1])
  var checked=0
  for step in 10:
   var dest=g.cell+1
   if g.passages.can_walk(g,g.cell,dest,g.passages.occupancy(g)):
    g.train.step(g,dest,2)
    checked+=1
   for tick in 5:
    g.clock+=.04
    g.train.tick(g,.04)
    g.street.tick(g,.04)
    g.camera(true)
    g.cam.size=9.
    g.cam.position=Vector3(g.player.position.x,14,g.player.position.z+7.6)
    if capture:
     await process_frame
     await RenderingServer.frame_post_draw
     var shot=root.get_texture().get_image()
     assert(shot.save_jpg("res://verification/reports/team71-%03d.jpg"%frame,.96)==OK)
    frame+=1
  print("Walk ",pt," steps ",checked)
  assert(checked>=5 and g.party[2].visible)
 print("PARTY OK ",frame)
 quit()


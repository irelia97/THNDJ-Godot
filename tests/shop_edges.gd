extends "res://tests/ring_check.gd"

func shot(label):
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 img.save_png("res://verification/reports/"+label+".png")

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://frontier-test-"+str(OS.get_process_id())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 g.set_process(false)
 g.title.hide()
 g.muted=true
 b=g.combat
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 g.stage=g.route.find_custom(func(r):return r[5]==g.interlude.TOWN)
 g.mode="field"
 g.hud.hide()
 b.state.variables["25"]=29
 var count=0
 for loc in [[6,10,10],[7,11,9],[8,11,9],[41,12,14],[42,12,14],[50,9,10],[43,14,20],[44,10,12],[29,44,67],[65,15,23],[72,15,23]]:
  var mid=loc[0]
  g.town.place(mid,loc[1],loc[2],8)
  g.camera(true)
  var w=int(g.m.w)
  var occ=g.passages.occupancy(g)
  var closed=g.passages.void_cells.get(mid,{}).duplicate()
  if mid in [6,7,8]:
   var masks=g.passages.maps[str(mid)].masks
   for i in masks.size():
    if masks[i]==15:closed[i]=true
  if mid in [41,42,50]:
   var kinds=g.interlude.detail.rooms[str(mid)].kinds
   for i in kinds.size():
    if int(kinds[i])==0:closed[i]=true
  for k in closed:
   assert(g.passages.rim(g,k) or g.passages.maps[str(mid)].masks[k]==15)
   assert(g.m.edges[k].is_empty() and not g.m.zone.has(float(k)))
   for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
    var origin=k-dir.x-dir.y*w
    if origin<0 or origin>=g.m.edges.size() or abs(origin%w-k%w)>1 or g.passages.rim(g,origin):continue
    if g.passages.maps[str(mid)].masks[origin]==15:continue
    assert(not g.passages.can_walk(g,origin,k,occ))
    if not g.town.exits.is_empty() and origin==g.town.exits[0][0] and dir.y==1:continue
    g.cell=origin
    assert(g.passages.attempt(g,dir.x,dir.y)==origin)
    count+=1
  g.cell=loc[1]+loc[2]*w
  if mid==43:
   g.goal=19+19*w
   assert(g.search_path(occ))
   g.walk.clear()
  if mid in [6,7,8,41,42,50,43,44]:
   for actor in g.party:actor.hide()
   await shot("shop-edge-"+str(mid))
  print(mid," edge checks ",count)
 g.queue_free()
 await process_frame
 await process_frame
 print("Shop boundaries OK")
 quit()

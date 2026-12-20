extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://map_projection.json"
 g.muted=true
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 g.set_process(false)
 var save=FileAccess.open(g.SAVE,FileAccess.WRITE)
 save.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 save.close()
 g.restore()
 g.title.hide()
 g.hud.hide()
 var render=DisplayServer.get_name()!="headless"
 var result={}
 var keys=g.data.maps.keys()
 keys.erase("30")
 keys.push_front("30")
 var directory="res://verification/reports/projection/"
 if render:DirAccess.make_dir_recursive_absolute(directory)
 for key in keys:
  var id=int(key)
  g.town.place(id,10,10,2)
  g.mode="field"
  var art=g.field_art
  var detail=art.detail
  var w=int(g.m.w)
  var height=int(g.m.h)
  var inventory={}
  var leftovers={}
  for item in detail.props:
   var tag=item[0]+"/"+str(item[1])
   assert(item[3]>0 and item[4]>0 and item[2].is_finite(),key+tag)
   inventory[tag]=inventory.get(tag,0)+1
  for k in art.cells.size():
   var row=art.cells[k]
   if row[1] and not detail.cleaned.has(k) and not art.town_art.cleared.has(k):
    var tile=str(int(row[1]))
    leftovers[tile]=leftovers.get(tile,0)+1
  if id in [30,32]:
   for base in art.decor_bases:
    assert(art.floor_data.masks[base]==0 and art.solids.has(base))
  if id==32:assert(art.decor_bases.size()==6)
  if detail.BED_STYLE.has(id):
   var expected={4:2,17:1,20:6,21:5,22:1,173:1}
   assert(inventory.get("beds/"+str(detail.BED_STYLE[id]))==expected[id])
   assert(inventory.get("rooms/5",0)==(1 if id==21 else 0))
  if id==30:
   assert(inventory.get("beds/0")==1 and inventory.get("beds/1")==1)
   assert(art.decor_bases.size()==2)
   for x in [7,9]:
    for y in [21,23]:assert(g.passages.rim(g,x+y*w))
   assert(not g.passages.rim(g,10+22*w))
   for base in art.decor_bases:
    assert(detail.cleaned[base] in [47,48] and art.cells[base][1]==0)
   assert(leftovers.is_empty(),str(leftovers))
   for i in [0,1,2,3,4,5,6,7,8,9,10,11,13,14,15]:
    assert(inventory.has("furnish/"+str(i)),str(i))
   for y in [18,26]:
    assert(detail.cleaned[6+w*y]==20 and detail.cleaned[6+w*(y+1)]==21)
  result[key]=[g.m.name,w,height,inventory,leftovers,art.batches.keys(),art.decor_bases.size()]
  print("Projection ",key," ",g.m.name)
  if render:
   for unit in g.party:unit.hide()
   var center=Vector3(w*.5,0,height*.5)
   var view=maxf(height/sqrt(1.36),w*.5625)
   if id==30:
    center=Vector3(14.5,0,21.)
    view=23.
   g.cam.position=center+Vector3(0,14,8.4)
   g.cam.size=view
   g.cam.rotation.x=-atan2(1.,.6)
   await process_frame
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   assert(im.save_webp(directory+key+".webp",true,.96)==OK)
   if id==30:
    g.cam.position=Vector3(14.5,14,24.5+8.4)
    g.cam.size=12.4
    await process_frame
    await RenderingServer.frame_post_draw
    var close=root.get_texture().get_image()
    assert(close.save_webp(directory+"loft-close.webp",true,.96)==OK)
  await process_frame
 var file=FileAccess.open("res://verification/logs/map_projection.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(result," ",true))
 file.close()
 print("Map projection OK ",result.size())
 g.queue_free()
 await create_timer(.45).timeout
 quit()

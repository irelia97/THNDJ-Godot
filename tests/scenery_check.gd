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
 setup(4,4)
 g.mode="field"
 g.restoring_map=true
 var actors=0
 var blocked=0
 for key in g.data.maps:
  var id=int(key)
  g.town.place(id,5,5)
  var solids=g.field_art.solids
  var nav=g.passages.maps[key]
  for unit in g.party+g.npcs.map(func(n):return n[2]):
   var sprite=unit.get_child(1)
   if sprite.billboard!=BaseMaterial3D.BILLBOARD_ENABLED:continue
   assert(sprite.texture_filter!=BaseMaterial3D.TEXTURE_FILTER_NEAREST)
   actors+=1
  var w=int(g.m.w)
  for k in solids:
   for off in [-1,1,w,-w]:
    assert(not g.passages.can_walk(g,k+off,k,[{},{}]))
   blocked+=1
  if not solids.is_empty():
   print("Bases ",key," ",JSON.stringify(solids.keys()))
   for k in solids:
    assert(not nav.cells.has(str(k)) and k not in nav.boxes,str([key,k]))
  await process_frame
 print("Scenery OK ",g.data.maps.size()," maps ",actors," actors ",blocked," solid cells")
 g.queue_free()
 await process_frame
 await create_timer(.5).timeout
 quit()

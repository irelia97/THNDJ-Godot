extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://decor.json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 g.combat.state.self_switches["032/11/A"]=1
 var art=g.field_art
 var maps=0
 var checked=0
 for key in g.data.maps:
  var id=int(key)
  if id<29 or id>76:continue
  g.town.place(id,10,10,2)
  var w=int(g.m.w)
  var floor_data=g.passages.maps[key]
  var occupied=g.passages.occupancy(g)
  for k in art.decor_bases:
   assert(not floor_data.cells.has(str(k)))
   assert(g.passages.rim(g,k))
   for delta in [w,1,-1,-w]:
    assert(not g.passages.can_walk(g,k-delta,k,occupied))
   checked+=1
  if id==29:
   assert(art.decor_bases.has(39+67*w))
   var foot=39+66*w
   assert(not g.passages.rim(g,foot))
   g.cell=foot
   assert(g.passages.attempt(g,0,1)==foot)
   var landing=g.passages.SOUTH_LANDING
   assert(art.detail.island_pixel(landing,63).r8==1 and floor_data.terrain[landing]==0)
   var old_goal=g.goal
   for y in [66,67]:
    for dx in [1,-1]:
     g.cell=y*w+(40 if dx==1 else 45)
     g.goal=g.cell+5*dx
     assert(g.search_path(occupied) and g.walk.size()==5)
     for dest in g.walk:
      assert(dest==g.cell+dx and g.passages.attempt(g,dx,0)==dest)
      assert(g.m.zone.has(float(dest)) and g.m.edges[g.cell].has(float(dest)))
      g.cell=dest
    for x in range(41,45):
     g.cell=y*w+x
     var dy=1 if y==66 else -1
     assert(g.passages.attempt(g,0,dy)==g.cell+dy*w)
     assert(g.passages.attempt(g,0,-dy)==g.cell)
   g.goal=old_goal
   g.walk.clear()
   var river_lips=0
   var falls=0
   for k in art.cells.size():
    var row=art.cells[k]
    var pixel=art.detail.island_pixel(k,art.detail.cleaned.get(k,0))
    if row.has(478.) or row.has(486.):assert(pixel.r8==65)
    if row[0]>=144 and row[0]<192:
     # The cliff corner at (12,47) overlays the path beside the stair.
     assert(pixel.r8==(44 if k==12+47*w else 58))
    if row.any(func(v):return v>=288 and v<336):
     falls+=1
     assert(pixel.g8>0)
     if pixel.g8 in [10,11]:
      river_lips+=1
      assert(art.detail.island_pixel(k-w,0).r8==63)
      assert(art.detail.island_pixel(k+w,0).g8==pixel.g8-8)
     if pixel.g8>=5 and pixel.g8<=7:assert(art.detail.island_pixel(k-w,0).g8>32)
   assert(river_lips==4)
   assert(falls==208,str(falls))
   if "--export-island" in OS.get_cmdline_user_args():
    for node in g.world.get_children():
     if node is MeshInstance3D and node.mesh is PlaneMesh and node.material_override is ShaderMaterial:
      if node.material_override.shader==preload("res://shaders/field_ground.gdshader"):
       var image=node.material_override.get_shader_parameter("regions").get_image()
       image.convert(Image.FORMAT_RGB8)
       var out=FileAccess.open("res://verification/logs/island-mask.bin",FileAccess.WRITE)
       out.store_buffer(image.get_data())
       out.close()
  print("Map ",id," decoration bases ",art.decor_bases.size()," solids ",art.solids.size())
  maps+=1
  await process_frame
 assert(maps>=40 and checked>20)
 print("Decorations OK ",maps," maps ",checked," bases")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://art2-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var field=g.field_art
 var people=field.people
 var count=0
 for n in people.PEOPLE:
  var spec=people.PEOPLE[n]
  if spec[0] not in people.CHAPTER_CAST and spec[0] not in ["raiders","specials","onigami"]:continue
  count+=1
  var sheet=people.sheet(n)
  assert(sheet.get_size()==Vector2(spec[2],spec[3])*4)
  var im=sheet.get_image()
  assert(im.has_mipmaps())
  var cell=im.get_size()/4
  if spec[0] in ["tenshi","iku"]:
   assert(people.sources[spec[0]].get_pixel(0,0).a<0.1)
   for direction in 4:
    var idle=im.get_region(Rect2i(Vector2i(0,direction)*cell,cell))
    var step=im.get_region(Rect2i(Vector2i(1,direction)*cell,cell))
    assert(idle.get_data()!=step.get_data(),n)
  for i in 16:
   var frame=im.get_region(Rect2i(Vector2i(i%4,i/4)*cell,cell))
   var box=frame.get_used_rect()
   assert(box.size.y>=spec[4]*5-4 and box.end.y<=cell.y and box.size.x>24,n)
  print("Field ",n," ",cell)
 assert(count==14)
 var events=field.detail.ruin_events
 for file in events.FALLEN.keys()+events.PROPS:
  var tex=events.sheet(file)
  var src=Image.load_from_file("res://assets/"+file)
  assert(tex.get_size()==Vector2(src.get_size()))
  var frame=tex.get_image().get_size()/4
  var slots=events.FALLEN[file].keys() if file in events.FALLEN else [12] if file==events.CRYSTAL else [0]
  for slot in slots:
   var part=tex.get_image().get_region(Rect2i(Vector2i(slot%4,slot/4)*frame,frame))
   assert(part.get_used_rect().has_area(),file)
 for mid in people.EVENT_POSES:
  var event=people.EVENT_POSES[mid]
  var original=g.tex(event[0])
  var replaced=people.scene_sheet(event[0],original,mid)
  assert(replaced!=people.scene_sheet(event[0],original,28))
  var image=replaced.get_image()
  var span=image.get_size()/4
  for slot in event[2]:
   var pose=image.get_region(Rect2i(Vector2i(slot%4,slot/4)*span,span))
   var used=pose.get_used_rect()
   print("Scene ",mid," ",slot," ",used)
   assert(used.size.x>=event[2][slot][4]*5-6)
   assert(used.end.y==event[2][slot][5]*5)
   if mid!=61:assert(used.size.x>used.size.y)
 for mid in [65,66,72]:
  g.map_id=mid
  g.m=g.data.maps[str(mid)]
  field.prepare(g)
  var plane=MeshInstance3D.new()
  field.build(g,plane,null)
  var mat=plane.material_override
  assert(mat.get_shader_parameter("painting")==field.picture("summit7" if mid==66 else "bridge6"))
  assert(mat.get_shader_parameter("crisis")== (mid==72))
  plane.free()
 for mid in [31,76]:
  g.map_id=mid
  g.m=g.data.maps[str(mid)]
  field.prepare(g)
  var room=MeshInstance3D.new()
  field.build(g,room,null)
  var front=room.get_node("HeavenFurniture" if mid==76 else "HakugyokuFurniture")
  assert(front.material_override.albedo_texture==room.material_override.albedo_texture)
  assert(room.material_override.albedo_texture==field.picture(field.CHAPTER_ROOMS[mid]))
  assert(g.m.tops.all(func(t):return field.detail.cleaned.has(int(t[0]))))
  var arrays=front.mesh.surface_get_arrays(0)
  var vertices=arrays[Mesh.ARRAY_VERTEX]
  var coords=arrays[Mesh.ARRAY_TEX_UV]
  assert(vertices.size()>(100 if mid==76 else 60))
  for i in vertices.size():
   var pt=vertices[i]+Vector3(10,0,10)
   var projection=Vector2(pt.x,pt.z-.6*pt.y)
   assert(projection.distance_to(coords[i]*20.)<.001)
   var boundary=(pt.y+.6*pt.z-192.*.0051)/.6
   assert(roundi(boundary) in [6,7,9,11] and abs(boundary-round(boundary))<.001)
  print(mid," occlusion OK ",vertices.size()/3," triangles")
  room.free()
 for id in field.ruin_tiles:
  var m=g.data.maps[id]
  assert(field.ruin_tiles[id].size()==int(m.w*m.h)*3)
 for key in field.CHAPTER_ROOMS.values()+["drive","ruinwall","ruinstone","bridge6","summit7"]:
  assert(field.picture(key).get_size().x*field.picture(key).get_size().y>=1400000,key)
 for bg in ["b山洞.jpg","b遗迹内部.jpg","b遗迹天桥.jpg","b遗迹天桥红.jpg"]:
  var cfg=g.combat.background_data(bg)
  assert(g.combat.ring.cfg.stages.has(cfg.stage))
  assert(preload("res://scripts/hd_image.gd").art(cfg.path).get_width()>=1280)
 for n in g.combat.poses.CH2:
  var tex=g.artwork(n)
  assert(tex==g.combat.poses.enemy(n) and tex.get_image().has_mipmaps() and tex.get_height()>240,n)
  print("Battle ",n," ",tex.get_size())
 for phase in [1,2]:
  assert(g.combat.poses.enemy("b鬼神大.png",phase)!=g.artwork("b鬼神大.png"))
 print("Chapter two art OK")
 g.queue_free()
 await process_frame
 quit()

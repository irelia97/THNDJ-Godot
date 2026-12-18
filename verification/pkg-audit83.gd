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
 setup(7,6)
 g.mode="field"
 g.hud.get_parent().hide()
 var outputs={}
 for name in g.data.maps:
  var id=int(name)
  if id==9:continue # chapter-card backdrop
  g.town.place(id,5,5)
  var w=int(g.m.w)
  var h=int(g.m.h)
  var ground=g.world.get_children().filter(func(n):return n is MeshInstance3D and n.mesh is PlaneMesh and n.material_override is ShaderMaterial and n.material_override.shader==preload("res://shaders/field_ground.gdshader"))[0]
  for node in g.world.get_children():node.visible=node==ground
  var mask=ground.material_override.get_shader_parameter("regions").get_image()
  var rows=[]
  var masks=g.passages.maps[name].masks
  for k in w*h:
   rows.append([roundi(mask.get_pixel(k%w,k/w).r*255),int(masks[k]),int(g.passages.rim(g,k))])
  outputs[name]=rows
  root.content_scale_size=Vector2i(w,h)*16
  root.size=root.content_scale_size
  g.cam.size=h
  g.cam.position=Vector3(w*.5,35.,h*.5)
  g.cam.rotation=Vector3(-PI/2,0,0)
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  assert(im.get_size()==Vector2i(w,h)*16)
  assert(im.save_png("res://verification/reports/ground83-"+name+".png")==OK)
  print("Ground ",name," ",rows.size())
 var f=FileAccess.open("res://verification/reports/ground83.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(outputs))
 f.close()
 print("Ground audit OK ",outputs.size())
 g.queue_free()
 await process_frame
 quit()



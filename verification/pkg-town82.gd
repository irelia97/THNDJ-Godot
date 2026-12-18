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
 for rec in [[58,6,"shore"],[8,29,"shaft"],[55,24,"shops"],[39,20,"seam"],[64,14,"face"]]:
  g.town.place(3,rec[0],rec[1])
  g.camera(true)
  if rec[2]=="shops":
   for npc in g.npcs:
    if npc[1] in ["003/4/1","003/6/1","003/7/1","003/7/2"]:assert(not npc[2].get_child(1).visible)
  if rec[2]=="face":
   g.player.get_child(1).frame=8
   g.key(KEY_ENTER)
   print("NPC ",g.mode," ",g.reading_event," ",g.street.listener)
   if is_instance_valid(g.street.listener):print("Row ",g.street.listener.frame)
   g.dialogue.sync(g)
   g.dialogue.tick(g,5.)
  await photo(rec[2]+"82")
  if rec[2]=="seam" and DisplayServer.get_name()!="headless":
   var base=g.cam.position
   for i in 25:
    g.cam.position=base+Vector3(0.,0.,i/12.)
    await process_frame
    await RenderingServer.frame_post_draw
    var im=root.get_texture().get_image()
    var pt=g.cam.unproject_position(Vector3(43.5,0,20.5))*Vector2(im.get_size())/Vector2(1280,720)
    assert(im.get_region(Rect2i(Vector2i(pt)-Vector2i(184,260),Vector2i(368,520))).save_png("res://verification/reports/stall82-%03d.png"%i)==OK)
   g.cam.position=base
 assert(g.street.listener.frame==4)
 var npc_sprite=g.street.listener
 var saved_frame=g.street.prior_frame
 g.mode="field"
 assert(g.street.listener==null and npc_sprite.frame==saved_frame)
 var origin=g.player.position
 for d in 4:
  g.player.position=npc_sprite.get_parent().position+[Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD][d]
  g.read_event("003/31/1")
  assert(npc_sprite.frame==d*4)
  g.mode="field"
  assert(npc_sprite.frame==saved_frame)
 g.player.position=origin
 print("Four directions and restore OK")
 g.town.place(11,14,19)
 g.train.trail[1][0]=g.cell-1
 g.train.tick(g,2.)
 g.camera(true)
 print("Canal cell ",g.cell)
 assert(g.cell==679)
 await photo("canal82")
 var total=0
 for id in range(11,17):
  if id!=11:g.town.place(id,5,5)
  var floor_mesh=g.world.get_children().filter(func(n):return n is MeshInstance3D and n.material_override is ShaderMaterial and n.material_override.shader==preload("res://shaders/field_ground.gdshader"))[0]
  var mask=floor_mesh.material_override.get_shader_parameter("regions").get_image()
  var w=int(g.m.w)
  for k in g.field_art.cells.size():
   if int(g.field_art.cells[k][0]) in [68,82,84] and int(g.passages.maps[str(id)].masks[k])!=15:
    assert(roundi(mask.get_pixel(k%w,k/w).r*255)==69)
    total+=1
 print("Canal edge tiles OK ",total)
 g.queue_free()
 await process_frame
 quit()


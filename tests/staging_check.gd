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
 # Real chapter progress thresholds plus side stories, including the rescue.
 var views=[
  [3,3,3,49,26],[4,4,3,65,14],[4,4,3,70,20],[4,4,3,49,34],[4,4,3,33,31],
  [5,3,10,19,8],[42,5,10,22,8],[42,5,10,6,8],
  [4,4,6,10,9],[4,4,7,11,8],[4,4,8,11,8],
  [36,5,17,13,9],[37,10,17,13,9],[38,22,17,13,9],
  [11,10,4,10,5],[18,16,4,10,5],[21,19,4,10,5],[30,22,4,10,5],
  [13,11,19,15,16],[14,12,19,15,16],[14,13,19,15,16],[16,14,19,15,16],[43,21,19,15,16],[30,22,19,15,16],
  [14,12,20,9,7],[30,22,20,9,7],[22,10,22,10,7],
  [40,9,166,14,11],[40,9,166,9,19],[40,9,173,12,9],[40,9,166,14,11,3],
  [31,9,11,23,36],[10,8,16,7,6],[30,22,29,12,31],[4,4,3,67,41],
  [4,4,3,72,17],[15,13,23,15,14],[27,20,27,23,9],[28,20,28,15,14],
  [0,0,2,24,48],[24,19,24,19,11],[40,8,168,21,6],[9,8,15,9,10],
  [9,7,12,9,9],[9,8,12,9,9],[30,22,29,37,65],[24,19,24,8,12],
  [4,5,3,49,23],[35,18,3,49,23],[30,22,3,70,20],[5,3,10,15,8],
  [4,4,3,13,33],[4,4,3,37,7],[4,4,3,49,25],[4,4,3,45,26],[4,4,3,54,26],
  [40,9,169,15,13],[40,9,167,12,38],[9,8,12,13,7],[9,7,12,13,7],[40,9,168,21,6],[31,9,11,14,39]]
 for i in views.size():
  var row=views[i]
  setup(row[0],row[1])
  g.mode="field"
  b.state.flags["29"]=1
  if row[0]==35:
   for id in ["003/13/A","003/14/A","007/1/A","010/2/A"]:b.state.self_switches[id]=1
  if row[0]==37:b.state.self_switches["017/2/A"]=1
  if row.size()>5:b.state.variables["66"]=row[5]
  g.restoring_map=true
  g.town.place(row[2],row[3],row[4])
  g.restoring_map=false
  assert(g.map_id==row[2])
  if row[2]==17:
   var kid=g.npcs.filter(func(a):return a[1].begins_with("017/2/"))[0]
   assert(kid[2].visible and kid[2].get_child(1).frame==(0 if row[0]==36 else 1))
  if row[2]==24:
   var frames={}
   for unit in g.street.ornaments:
    var sprite=unit[2].get_child(1)
    if sprite.has_meta("fire_phase"):frames[sprite.frame]=true
   assert(frames.size()>1)
   g.street.tick(g,.17)
  g.player.hide()
  for n in g.party:n.hide()
  g.cam.position=Vector3(row[3]+.5,14,row[4]+8.4)
  g.cam.size=9.4 if i not in [14,15,16,17,31,39,40,41,42] else 12.
  for n in g.npcs:
   if n[2].visible and not g.passages.decorations.has(n[1]):print(i," ",n[1]," ",n[2].position)
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  var prefix="after70" if "--after" in OS.get_cmdline_user_args() else "before70"
  assert(image.save_png("res://verification/reports/"+prefix+"-"+str(i)+"-1080.png")==OK)
  print("View ",i," ",row)
 print("STAGING OK ",views.size())
 quit()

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
 setup(7,6)
 g.mode="field"
 g.hud.skin.bind(g.hud)
 for row in [[31,19,"003/901/1"],[63,38,"003/902/1"],[49,28,"003/903/1"]]:
  g.town.place(3,row[0],row[1])
  g.player.get_child(1).frame=12
  g.camera(true)
  g.player_key(KEY_ENTER)
  assert(g.mode=="read" and g.reading_event==row[2],str([row,g.cell,g.mode,g.reading_event]))
  g.dialogue.sync(g)
  g.dialogue.full=true
  assert(g.hud.skin.speaker(g.reading[0][0])==g.world.get_node("StallVendor"+str(row[0])))
  await photo("stall-"+str(row[0]))
  g.key(KEY_ENTER)
  g.dialogue.sync(g)
  g.key(KEY_ENTER)
  assert(g.mode=="field" and g.kit.review(row[2]).size()==2)
 print("Market conversations OK")
 for row in [[10,24,10,3,"010/10/1"],[10,24,10,4,"010/10/2"],[19,13,19,12,"019/7/2"],[19,16,19,12,"019/9/2"],[19,16,19,22,"019/9/4"]]:
  b.state.variables["25"]=row[3]
  b.state.flags["29"]=1
  g.town.place(row[0],row[1],row[2],8)
  g.player_key(KEY_ENTER)
  assert(g.mode=="read" and g.reading_event==row[4],str([row,g.mode,g.reading_event]))
  g.key(KEY_ESCAPE)
  assert(g.mode=="field")
 print("Restaurant and dojo conversation pages OK")
 setup(7,6)
 g.mode="field"
 for rec in [[3,56,15,"north"],[3,56,26,"south"],[3,32,19,"umbrella"],[5,6,4,"lattice"],[5,14,9,"east"],[5,29,15,"home"]]:
  g.town.place(rec[0],rec[1],rec[2])
  g.camera(true)
  if rec[0]==3:
   for x in [31,49,63]:assert(g.world.has_node("StallVendor"+str(x)))
  await photo("entry-"+rec[3])
  if not original:
   for key in ["houses","dojo"]:
    if not g.world.has_node("Field_"+key):continue
    var mesh=g.world.get_node("Field_"+key).mesh
    var ids=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
    for rec_building in g.field_art.town_art.placements:
     if rec_building[0]!=key or rec_building.size()<7:continue
     var expected_vertices=12 if key=="houses" else 6
     assert(ids.count(Vector2(rec_building[6],0))==expected_vertices)
 # These shops lie on the same column in different rows.
 for target in [6,4]:
  g.town.place(3,63,23 if target==6 else 33)
  var shop=g.town.exits.find_custom(func(a):return a[1][2]==target)
  assert(shop>=0)
  g.town.through(shop)
  assert(g.cut.active)
  g.cut.tick(.21)
  var motion=g.field_art.materials.houses.get_shader_parameter("entry_motion")
  assert(motion.x==target and motion.y>0.)
  await photo("entry-shop-"+str(target))
  for step in 25:
   if g.cut.active:g.cut.tick(.2)
  assert(g.map_id==target)
 g.town.place(3,67,14)
 var tavern=g.town.exits.find_custom(func(a):return a[1][2]==10)
 g.town.through(tavern)
 assert(g.cut.active and not g.cut.door_sprite.visible)
 g.cut.tick(.15)
 assert(g.field_art.materials.houses.get_shader_parameter("entry_motion").x==10)
 await photo("entry-open")
 for step in 25:
  if g.cut.active:g.cut.tick(.2)
 assert(g.map_id==10)
 g.town.place(3,58,14)
 var gate=g.town.exits.find_custom(func(a):return a[1][2]==7)
 g.town.through(gate)
 assert(g.cut.active and not g.cut.door_sprite.visible)
 g.cut.tick(.21)
 assert(g.field_art.materials.houses.get_shader_parameter("entry_motion").x==7)
 await photo("entry-lift")
 for step in 25:
  if g.cut.active:g.cut.tick(.2)
 assert(g.map_id==7)
 var town=g.field_art.town_art
 for i in [4,6,7,8,10,17,18,19]:
  var origin=3 if i<17 else 5
  var expected="curtain_lift" if i in [4,6,7,8,18] else "door_open"
  assert(town.entrance_sound(origin,i,"door_open")==expected)
  assert(town.entrance_sound(i,origin,"door_open")==expected)
  assert(g.content.audio(g.media.audio.effects[expected].file)!=null)
 print("Entrance sounds OK")
 setup(1,1)
 g.town.place(3,37,0)
 for j in 90:
  if g.mode=="talk" and g.ix==31:break
  g.actions.finish()
  g.key(KEY_ENTER)
 assert(g.mode=="talk" and g.ix==31)
 g.actions.finish()
 g.camera(true)
 g.dialogue.reveal(g)
 var label="形迹可疑一脸奸商样的奇怪少女"
 assert(g.item[1][0]==label)
 assert(g.seq.filter(func(row):return row[0]=="say" and row[1][0]==label).size()==46)
 assert(g.dialogue.body.begins_with("哎，当然"))
 await photo("entry-name")
 print("Merchant name OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

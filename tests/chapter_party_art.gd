extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://party-art2-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var file=FileAccess.open(g.SAVE,FileAccess.WRITE)
 file.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 file.close()
 g.restore()
 var b=g.combat
 var art=b.chapter_art
 var foot=Vector2(810,410)
 for id in art.SHEETS:
  var distinct=[]
  for pose in 9:
   var sample=art.sample(id,pose,foot,112.)
   assert(sample[0] not in distinct and sample[0].get_image().has_mipmaps())
   distinct.append(sample[0])
   assert(is_equal_approx(sample[1].end.y,foot.y))
   assert(sample[1].size.x>45 and sample[1].size.y>40)
   if id==6:
    # Guard-to-tip lengths, relative to the original standing height of 346.
    var img=sample[0].get_image()
    var start=[Vector2i(344,381),Vector2i(344,280),Vector2i(329,325),Vector2i(348,441),Vector2i(383,344),Vector2i(347,340),Vector2i(322,488),Vector2i(461,231),Vector2i(270,345)][pose]
    var tip=[Vector2i(159,462),Vector2i(244,80),Vector2i(300,111),Vector2i(155,507),Vector2i(170,357),Vector2i(140,296),Vector2i(125,490),Vector2i(602,77),Vector2i(26,345)][pose]
    var origin=Vector2i(412-art.frames[id][pose][1],514-img.get_height())
    assert(origin.x>5 and origin.y>5 and origin.x+img.get_width()<635)
    assert(start.distance_to(tip)>195)
    for step in range(5,98):
     var pt=Vector2i(Vector2(start).lerp(Vector2(tip),step*.01).round())-origin
     var color=img.get_pixelv(pt)
     assert(color.a>.8 and (color.r>.85 or (color.r>.45 and color.r>color.b+.25)),str([pose,step,pt,color]))
   if pose==8:assert(sample[1].size.x>88)
   if pose==6:assert(sample[1].size.x>sample[1].size.y)
  print("Checked poses ",id," ",distinct.size())
 for pair in [[6,7],[8,10]]:
  b.state.ch2_party=[3,4]
  for id in pair:
   g.second.roster(id,false,true)
   b.set_level(id,20)
  b.recover(0)
  g.town.place(65,10,23)
  g.item=g.route[g.second.stages["065/2/1"]][4].filter(func(x):return x[0] is String and x[0]=="fight")[0]
  for slot in [2,3]:
   b.start()
   var a=b.state.team[slot]
   var id=int(a.id)
   print("Attack ",id," weapon ",a.weapon_id)
   assert(id==pair[slot-2])
   b.sequence(a,[b.state.foes[0]],null,true)
   var checked=0
   for track in b.tracks:
    if not track.has("chapter_poses"):continue
    assert(track.performer==slot)
    var fx=g.media.battle_fx[track.id]
    for frame in fx.frames.size():
     b.elapsed=(track.at+frame*2+.25)/40.
     var visible=fx.frames[frame].any(func(c):return c[0]<track.actor_cells and c[6]>0)
     if not visible:continue
     assert(b.pose_playing(slot))
     b.update_fx(g.hud)
     assert(b.slots.any(func(s):return s.visible and distinct_pose(art,id,s.texture)))
     checked+=1
   print("Attack frames ",checked)
   assert(checked>0)
   b.elapsed=9999.
   assert(not b.pose_playing(slot))
   b.tracks.clear()
   b.events.clear()
   b.hide_fx()
 DirAccess.remove_absolute(g.SAVE)
 print("Chapter two party art OK")
 g.queue_free()
 await process_frame
 quit()

func distinct_pose(art,id,tex):
 return art.frames[id].any(func(p):return p[0]==tex)

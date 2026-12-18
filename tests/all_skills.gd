extends "res://tests/ring_check.gd"

func run():
 seed(813)
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://fx_test_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(15,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 var template=b.state.duplicate(true)
 check_body_scales()
 var covered={}
 var count=0
 var steps=0
 var clip="--motion-clip" in OS.get_cmdline_user_args()
 var frame=0
 var folder=OS.get_environment("TH_CLIP")
 if clip:DirAccess.make_dir_recursive_absolute(folder)
 var capture=DisplayServer.get_name()!="headless"
 if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://verification/reports/skills"))
 for enemy in [false,true]:
  var skills=b.db.enemy_skills if enemy else b.db.skills
  for key in skills:
   var spell=skills[key]
   b.state=template.duplicate(true)
   b.events.clear()
   b.tracks.clear()
   b.elapsed=0.
   b.ring.reset(g)
   var team=b.state.team
   var n=int(key)
   if enemy:
    for group in b.db.groups.values():
     var found=group.find_custom(func(u):return u.actions.any(func(a):return a.kind==1 and a.skill_id==n))
     if found<0:continue
     if n==300 and group[found].img!="b幽幽子.png":continue
     var mob=group[found].duplicate(true)
     b.ai.init_unit(mob)
     mob.hp=mob.maxhp
     mob.at=0
     mob.guard=false
     b.state.foes=[mob]
     break
    var caster=b.state.foes[0]
    caster.casting={"kind":1,"skill_id":n,"target_slot":0}
    b.ai.run(b,caster)
   else:
    var index=2 if n in [37,38,39,40,41,42] else (1 if n in [15,16,17,22,23,25,27,29,31,33] else 0)
    b.state.who=index
    if spell.scope==5:
     team[1].hp=0
     team[1].effects["1"]=0
     b.state.ally=1
    var targets=b.skill_targets(team[index],spell,b.state.foes[0])
    b.sequence(team[index],targets,spell,true)
   for id in [spell.animation1_id,spell.animation2_id]:
    if id==0:continue
    assert(b.tracks.any(func(t):return int(t.id)==id),key)
    covered[str(int(id))]=true
   var last=b.next_tick()
   var visible=0
   var light=b.tracks[0].get("light")
   if light!=null and light.has("cast_list"):
    for entry in light.cast_list:
     var plan=entry[1]
     for pose in [plan[0],plan[1],plan[3]]+plan[2]:
      assert(b.motion.sprite(b,entry[0],pose,105.)[0]!=null)
   elif n==300:
    assert(light!=null and light.id==300 and b.tracks[0].get("spirit_charge",false))
    assert(b.lights.AURA.has(light.actor.img))
   elif n<900:
    assert(n in [2,38,310,478],key)
    print("Original ",key)
   var record=clip and n in [1,23,35,37,39,48,300,303,314,316,317,318]
   for tick in last+1:
    b.elapsed=tick/40.
    b.update_fx(g.hud)
    if n in b.lights.CUSTOM_IMPACT and b.lights.current(b)!=null:
     assert(b.tracks[0].get("custom_impact",false))
     assert(light.contacts.size()==spell.hits.size() and light.points.size()>0)
     if tick-light.start in light.hits:visible+=1
    if n in [5,8] and not enemy and b.lights.current(b)!=null:
     assert(light.get("eruption" if n==5 else "volcano",false) and b.motion.performing(light,light.actor))
     if n==5:assert(light.feet.size()==b.state.foes.size() and not light.feet.is_empty())
     if n==8:
      assert(light.contacts.size()==light.hits.size())
      assert(light.rain.size()==31 and not light.has("feet"))
      for flame in light.rain:assert(Rect2(44,296,585,262).has_point(flame[0]))
      assert(light.hits.size()==6 and light.hits[0]>0)
      for i in 6:
       assert(light.hits[i]-light.hits[-1]==[-10,-8,-6,-4,-2,0][i])
       assert(b.events.any(func(e):return roundi(e[1]*40.)==light.start+light.hits[i]))
     visible+=1
    elif enemy and n in [309,310,311,314,315,316,317,318,319] and b.lights.current(b)!=null:
     assert(b.motion.performing(light,light.actor))
     assert(light.contacts.size()==spell.hits.size())
     if n<=311:
      assert(light.iaido and spell.hits==b.db.skills[str(n-272)].hits)
     else:
      assert(light.director and light.targets.size()==light.points.size())
      if n==318:assert(light.hits.size()==16 and light.hits[7]-light.hits[0]<40)
      if n==317:
       assert(light.actor.effects.has("28"),str(light.actor.effects))
       assert(light.petals.size()>=215)
      if n==314:
       assert(light.hits.size()==2)
       for beat in light.hits:
        assert(b.events.any(func(event):return roundi(event[1]*40.)==light.start+beat))
      if n==319:
       assert(light.hits.size()==6)
       assert(b.events.size()==1 and roundi(b.events[0][1]*40.)==light.start+light.hits[-1])
       if tick<light.start+light.hits[-1]:assert(b.shown_hp(b.events[0][0])==b.events[0][4])
     assert(b.flash_at(null)==Color.TRANSPARENT)
     visible+=1
    elif not enemy and n==48 and b.lights.current(b)!=null:
     assert(light.pair and light.hits.size()==5 and light.cast_list.size()==2)
     assert(b.tracks.any(func(track):return track.id=="120"))
     visible+=1
    elif n in [37,38,39] and not enemy and b.lights.current(b)!=null:
     assert(light.iaido and b.motion.performing(light,light.actor))
     assert(b.flash_at(null)==Color.TRANSPARENT)
     assert(light.contacts.size()==[4,6,8][n-37])
     if n==38:
      for i in 6:
       assert(spell.hits[i][1]==(60 if i==5 else 10))
       assert(light.hits[i]-light.hits[0]==[0,6,12,18,24,40][i])
     visible+=1
    elif n in [22,23,25,27,29,31,33] and not enemy and b.lights.current(b)!=null:
     assert(light.treasure and light.contacts.size()==spell.hits.size())
     if n==31:
      assert(spell.hits.size()==9 and spell.hits.all(func(hit):return hit[1]==5))
      assert(light.end-light.start<=136)
     if n==23:
      assert(light.disk.shots.size()==25*spell.hits.size())
      for wave in spell.hits.size():
       for target in light.contacts[wave]:
        assert(target in light.disk.contacts[spell.hits[wave][0]])
     assert(b.motion.performing(light,light.actor) and b.flash_at(light.actor)==Color.TRANSPARENT)
     visible+=1
    elif n==4 and not enemy and b.lights.current(b)!=null:
     # The ground seal and casting stance are drawn directly on the HUD.
     assert(light.get("xufu",false) and b.motion.performing(light,light.actor))
     assert(b.gesture(light.actor,1).size.y==472 and b.gesture_sheet!=null)
     assert(b.flash_at(light.actor)==Color.TRANSPARENT)
     visible+=1
    elif n==300 and b.lights.current(b)!=null:
     assert(not b.motion.performing(light,light.actor))
     assert(b.flash_at(light.actor)==Color.TRANSPARENT)
     visible+=1
    elif b.slots.any(func(x):return x.visible):visible+=1
    steps+=1
    if record and tick%2==0:
     root.content_scale_size=Vector2i(1280,720)
     root.size=Vector2i(1280,720)
     g.hud.queue_redraw()
     await RenderingServer.frame_post_draw
     assert(root.get_texture().get_image().save_jpg(folder.path_join("%04d.jpg"%frame),.94)==OK)
     frame+=1
    if capture and not clip and tick==int(last*.55):
     root.content_scale_size=Vector2i(1280,720)
     root.size=Vector2i(1920,1080)
     g.hud.queue_redraw()
     await RenderingServer.frame_post_draw
     var im=root.get_texture().get_image()
     assert(im.save_jpg("res://verification/reports/skills/"+("enemy" if enemy else "party")+key+".jpg",.92)==OK)
   assert(visible>0 or (n in [40,433] and light!=null and light.has("cast_list")),key)
   print("Skill ",key," ",spell.name," ticks ",last," visible ",visible)
   count+=1
   if count%8==0:await process_frame
 assert(count==82)
 check_volcano_bomb(template)
 print("All skills OK ",count," effects ",covered.size()," ticks ",steps)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.5).timeout
 g.queue_free()
 await create_timer(.8).timeout
 quit()

func check_volcano_bomb(template):
 b.state=template.duplicate(true)
 b.events.clear()
 b.tracks.clear()
 b.elapsed=0.
 var s=b.state
 var user=s.team[0]
 var target=s.foes[0]
 assert(user.id==3 and b.F.has_id(b.db.skills["11"].plus_state_set,49))
 for foe in s.foes:
  foe.hp=2000000
  foe.maxhp=foe.hp
  foe.limits[0]=foe.hp
  foe.eva=0
 target.ranks[49]=1
 user.effects["28"]=1
 b.sequence(user,[target],b.db.skills["11"],true)
 assert(target.effects.has("49") and s.forced.is_empty())
 user.effects.erase("28")
 var missed=b.db.skills["8"].duplicate(true)
 missed.hit=0
 b.ai.tape=[]
 for i in 6:b.ai.tape.append([100,99])
 b.sequence(user,[target],missed,true)
 assert(target.effects.has("49") and s.forced.is_empty() and b.ai.tape.is_empty())
 b.ai.tape=null
 user.effects["28"]=1
 b.sequence(user,s.foes,b.db.skills["8"],true)
 assert(not target.effects.has("49") and s.forced.size()==1)
 var end=b.next_tick()
 var before=s.foes.map(func(u):return u.hp)
 s.variables["98"]=40
 b.ai.tape=[[50001,15]]
 b.drain_forced()
 for i in s.foes.size():assert(before[i]-s.foes[i].hp==100015)
 assert(b.tracks[-1].id=="374" and b.tracks[-1].at==end)
 b.elapsed=(end+2)/40.
 b.update_fx(g.hud)
 b.ai.tape=null
 b.ai.add_state(target,49)
 for i in 2:b.finish_unit(target)
 assert(target.effects.has("49") and s.forced.is_empty())
 b.finish_unit(target)
 assert(not target.effects.has("49") and s.forced.size()==1)
 user.effects["100"]=1
 s.variables["9"]=2
 s.variables["98"]=60
 b.ai.tape=[[50001,0]]
 b.drain_forced()
 assert(s.variables["137"]==200000*s.team.size()*2)
 b.ai.tape=null
 b.ai.add_state(target,49)
 b.ai.remove_state(target,"49",true)
 assert(s.forced.is_empty())
 print("Volcano bomb OK")

func check_body_scales():
 var director=b.lights.director
 for kind in 5:
  var initial=director.cut_transform(kind,-5.)*director.GRIP
  for tick in range(-5,6):
   var tr=director.cut_transform(kind,tick)
   assert(is_equal_approx((tr*director.POINT).distance_to(tr*director.GRIP),director.POINT.distance_to(director.GRIP)))
   if tick==5:assert(initial.distance_to(tr*director.GRIP)>100.)
 var beats=[69.,85.,97.,111.]
 var kinds=[0,1,3,2]
 for tick in range(65,115):
  var pose=director.motion(kinds,beats,tick)
  assert(is_equal_approx((pose*director.POINT).distance_to(pose*director.GRIP),director.POINT.distance_to(director.GRIP)))
 for kind in [1,2]:
  var delta=director.cut_transform(kind,3.)*director.POINT-director.cut_transform(kind,-4.)*director.POINT
  assert(absf(delta.x)>300. and absf(delta.x)>2.*absf(delta.y))
 # Both source facings, before applying the enemy/player mirror.
 for front in [-1.,1.]:
  var rear=0.
  for step in 41:
   var feet=b.lights.iaido.footing(step/40.,front)
   assert(feet[0]==Vector2.ZERO)
   assert(-front*feet[1].x>=rear-.001)
   rear=-front*feet[1].x
   if step==30:
    assert(feet[2].y>=46. and rear>80.)
    var leg=b.lights.iaido.right_leg(feet[2],front)
    assert(leg[1].x>leg[2].x+25. and leg[1].y<leg[2].y)
    assert(absf((leg[0]-leg[1]).angle_to(leg[2]-leg[1]))<PI*.65)
  assert(b.lights.iaido.footing(1.,front)[2].y<b.lights.iaido.footing(.75,front)[2].y)
 # Test both costume sets, including cropped, airborne and crouching poses.
 var obj=Sprite2D.new()
 for id in range(1,6):
  var actor={"actor":true,"id":id}
  var height=107.
  var reference=0.
  for n in (40 if id in [1,3] else 4):
   var frame=b.motion.sprite(b,actor,n,height)
   var source=frame[4].size if frame[4].has_area() else frame[0].get_size()
   var factor=frame[1]/source
   if n==0:reference=factor.y
   assert(factor.is_equal_approx(Vector2.ONE*reference))
  if id in [1,3]:
   for code in b.poses.CELLS.size():
    obj.scale=Vector2.ONE*(.2+code*.07)
    b.poses.strike(obj,actor,code,height)
    assert(obj.scale.is_equal_approx(Vector2.ONE*reference))
 obj.free()
 var checked={}
 for group in b.db.groups.values():
  for enemy in group:
   if checked.has(enemy.img) or not b.poses.atlas.enemies.has(enemy.img):continue
   checked[enemy.img]=true
   for n in 4:
    var frame=b.motion.sprite(b,enemy,n,b.body_height(enemy))
    var scale=frame[1]/frame[0].get_size()
    assert(scale.is_equal_approx(Vector2.ONE*b.foe_scale(enemy)),enemy.img)
 print("Fixed body scales OK, enemies ",checked.size())

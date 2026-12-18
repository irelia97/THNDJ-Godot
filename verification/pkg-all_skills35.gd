extends "E:/THNDJ/TH813HD/tests/ring_check.gd"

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
   elif n<900:
    assert(n in [2,38,310,478],key)
    print("Original ",key)
   var record=clip and n in [1,23,35,37,39,48,300,303,314,316,317,318]
   for tick in last+1:
    b.elapsed=tick/40.
    b.update_fx(g.hud)
    if b.slots.any(func(x):return x.visible):visible+=1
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
 print("All skills OK ",count," effects ",covered.size()," ticks ",steps)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.5).timeout
 g.queue_free()
 await create_timer(.8).timeout
 quit()


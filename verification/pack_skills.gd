extends SceneTree
var g
var b
func _initialize():
 run.call_deferred()

func setup(stage,progress):
 b.reset()
 g.town.init_state()
 b.state.variables={"25":progress,"41":0}
 b.state.flags["3"]=1
 g.enter(stage)
 g.update_mask()
 g.until=0

var original="--original-art" in OS.get_cmdline_user_args()
func photo(label):
 if DisplayServer.get_name()=="headless":return
 if original:label="base-"+label
 for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
  root.content_scale_size=Vector2i(800,600) if label=="scroll" else Vector2i(1280,720)
  root.size=size
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  print(label," ",im.get_size())
  assert(im.get_size()==(Vector2i(size.y*4/3,size.y) if label=="scroll" else size))
  assert(im.save_png("E:/THNDJ/TH813HD/verification/reports/"+label+"-"+str(size.y)+".png")==OK)
func settle_ui():
 b.elapsed=100.
 b.ring.tick(100.)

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
 var capture=DisplayServer.get_name()!="headless"
 if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("E:/THNDJ/TH813HD/verification/reports/skills"))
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
   for tick in last+1:
    b.elapsed=tick/40.
    b.update_fx(g.hud)
    if b.slots.any(func(x):return x.visible):visible+=1
    steps+=1
    if capture and tick==int(last*.55):
     root.content_scale_size=Vector2i(1280,720)
     root.size=Vector2i(1920,1080)
     g.hud.queue_redraw()
     await RenderingServer.frame_post_draw
     var im=root.get_texture().get_image()
     assert(im.save_jpg("E:/THNDJ/TH813HD/verification/reports/skills/"+("enemy" if enemy else "party")+key+".jpg",.92)==OK)
   assert(visible>0,key)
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


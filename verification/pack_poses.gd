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
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://punch_capture_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 root.size=Vector2i(1280,720)
 g.set_process_unhandled_input(false)
 setup(6,6)
 g.mode="field"
 g.speeds=[3,4]
 g.apply_speed()
 var ctrl=InputEventKey.new()
 ctrl.keycode=KEY_CTRL
 ctrl.pressed=true
 g._unhandled_input(ctrl)
 assert(Engine.time_scale==2.)
 g.mode="battle"
 assert(Engine.time_scale==2.)
 ctrl.pressed=false
 g._unhandled_input(ctrl)
 assert(Engine.time_scale==4.)
 ctrl.pressed=true
 g._unhandled_input(ctrl)
 g.mode="field"
 assert(Engine.time_scale==2.)
 root.focus_exited.emit()
 assert(Engine.time_scale==3. and g.speeds==[3,4])
 g.speeds=[1,1]
 g.apply_speed()
 print("Hold Ctrl OK")
 var bodies={}
 for group in b.db.groups.values():
  for enemy in group:
   assert(b.poses.atlas.enemies.has(enemy.img))
   assert(g.artwork(enemy.img)==b.poses.enemy(enemy.img))
   for col in 4:
    var sprite=b.poses.enemy(enemy.img,col)
    assert(sprite.get_height()>60 and sprite.get_width()>60)
    bodies[sprite]=true
 assert(bodies.size()==80)
 print("80 HD enemy poses OK")
 for i in 10:
  var peak=0.
  for j in 200:
   var scale=b.breath_scale(j*.025,i)
   assert(scale>=.992 and scale<=1.008)
   peak=maxf(peak,scale)
  assert(peak>1.006)
 print("Idle breath OK")
 await photo("065-map")
 g.illustrated_image("i物理-火.png").save_png("E:/THNDJ/TH813HD/verification/reports/065-bird.png")
 print("Field map ",g.map_id)
 var moved=false
 g.events.rng.seed=65
 for obj in g.events.field:
  if obj[1].key=="Map012/7/1" or int(obj[1].motion) not in [1,2]:continue
  var before=obj[0]
  if g.at(before).distance_to(g.at(g.cell))<=9:continue
  obj[3]=0.
  g.events.tick(.05,false)
  if before!=obj[0]:
   moved=true
   break
 print("Far patrol ",moved)
 assert(moved)
 g.player_key(KEY_C)
 for j in 5:
  assert(g.field_menu.tab(g)==j)
  if j in [1,2,3]:
   g.player_key(KEY_TAB)
   assert(b.sheet==0 if j==1 else g.sys.actor==0)
   if j==1:await photo("065-tab")
   g.player_key(KEY_SPACE if j==1 else KEY_ENTER)
   if j==1:
    for key in [KEY_Q,KEY_R]:
     g.player_key(key)
     assert(b.sheet==0)
    await photo("065-profile")
   g.player_key(KEY_TAB)
   assert(b.sheet==1 if j==1 else g.sys.actor==1)
   if j==3:await photo("065-stats")
   if j==2:await photo("065-skills")
   g.player_key(KEY_ESCAPE)
  elif j==4:
   g.player_key(KEY_ENTER)
   await photo("065-make")
   g.player_key(KEY_ESCAPE)
  else:await photo("065-bag")
  g.player_key(KEY_RIGHT)
 g.player_key(KEY_ESCAPE)
 print("Focus and profiles OK")
 var beats=[]
 b.cue_started.connect(func(id,frame,file,volume,pitch,playing):
  if file==b.PUNCH_IMPACT and playing:beats.append(roundi(b.elapsed*40.)))
 for stage in [0,7]:
  root.size=Vector2i(1280,720)
  setup(stage,0 if stage==0 else 6)
  g.item=g.seq.filter(func(x):return x[0]=="fight")[0] if stage==0 else g.events.field[0][1].fight.duplicate(true)
  if stage==7:
   g.item[3]=6
   g.item[4]="b室江镇树林.jpg"
  g.fight()
  g.events.scene=""
  b.start_clock()
  settle_ui()
  b.state.who=0
  var unit=b.state.team[0]
  var target=b.state.foes[0]
  target.hp=target.maxhp
  b.state.team[1].casting={}
  b.state.team[1].rt=10
  b.state.team[1].rtp=20
  await photo("065-twig-"+str(stage))
  b.state.team[1].erase("casting")
  unit.effects["28"]=2
  target.maxhp=999999
  target.hp=target.maxhp
  b.events.clear()
  b.tracks.clear()
  b.sequence(unit,[target],null,true)
  var track=b.tracks.filter(func(t):return t.has("fists"))[0]
  var first=track.at+track.fists
  beats.clear()
  g.muted=false
  for tick in range(track.combo_start,track.end_tick+3):
   b.elapsed=tick/40.
   b.update_fx(g.hud)
   b.update_fx(g.hud)
  var hits=b.events.filter(func(ev):return ev[0]==0).map(func(ev):return roundi(ev[1]*40.))
  print("Punch ticks ",stage," ",beats," damage ",hits)
  assert(beats==[first,first+6,first+12] and hits==beats)
  g.muted=true
  await create_timer(.8).timeout
  if stage==7:
   b.tracks.clear()
   b.events.clear()
   b.sequence(unit,[target],b.db.skills["2"],true)
   var skill=b.tracks.filter(func(t):return t.id=="2")[0]
   for j in [33,51]:
    b.elapsed=(skill.at+2*j+.25)/40.
    b.update_fx(g.hud)
    await photo("065-combo-"+str(j))
 var checked={}
 for key in b.db.groups:
  var group=b.db.groups[key]
  for enemy in group:
   if checked.has(enemy.img):continue
   checked[enemy.img]=true
   var mob=enemy.duplicate(true)
   b.ai.init_unit(mob)
   mob.at=0
   mob.hp=mob.maxhp
   mob.guard=false
   mob.effects["28"]=1
   var unit=b.state.team[0]
   unit.hp=999999
   unit.maxhp=999999
   unit.effects.clear()
   b.state.foes=[mob]
   b.state.target=0
   b.elapsed=0.
   b.ring.reset(g)
   b.tracks.clear()
   b.stationary.clear()
   b.events.clear()
   b.hide_fx()
   if mob.img in ["b小蜜蜂.png","b拟态门徒.png"]:await photo("065-foe-"+str(int(mob.id)))
   b.sequence(mob,[unit],null)
   var seen={}
   var sample=false
   for tick in maxi(60,b.next_tick()+1):
    b.elapsed=tick/40.
    b.update_fx(g.hud)
    for col in 4:
     var tex=b.poses.enemy(mob.img,col)
     if b.foe_pose(mob)==tex or b.slots.any(func(x):return x.visible and x.texture==tex):
      seen[col]=true
      if col==2 and not sample and mob.img in ["b小蜜蜂.png","b蘑菇.png","b拟态门徒.png"]:
       await photo("065-attack-"+str(int(mob.id)))
       sample=true
   print("HD battle ",mob.img," ",seen.keys())
   assert(seen.size()==4,mob.img)
 assert(checked.size()==20)
 print("HD enemy attacks OK")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()


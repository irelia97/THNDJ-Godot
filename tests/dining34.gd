extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://menu_polish_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 g.hud.moon.bind(g.hud)
 setup(7,7)
 g.mode="field"
 g.town.place(11,8,37)
 var k=6+39*int(g.m.w)
 assert(g.field_art.walkable_surface(11,k,int(g.m.w),31)==69)
 for obj in g.events.field:
  if obj[1].key=="Map011/18/1":
   obj[0]=k
   obj[2].position=g.at(k)
 g.camera(true)
 await photo("ledge34")
 g.town.place(11,13,37)
 var bridge=37*35+14
 assert(g.passages.attempt(g,1,0)==bridge)
 assert(g.passages.can_walk(g,bridge,bridge+1,g.passages.occupancy(g)))
 g.town.place(11,15,37)
 assert(g.passages.attempt(g,-1,0)==bridge)
 for branch in [0,1]:
  setup(14,13)
  b.state.flags["51"]=branch
  g.town.place(19,15,32)
  assert(g.mode=="talk" and g.cell==1039)
  assert(g.track.cast["10"].visible)
  if branch==1:
   g.dialogue.sync(g)
   g.dialogue.full=true
   await photo("teacher34")
  for j in 22:
   g.actions.finish()
   if g.cell==591:break
   g.key(KEY_ENTER)
  assert(g.cell==591 and g.player.position==g.at(591))
  assert(g.actions.poses["8"][2]=="c妖梦.png" and g.actions.poses["5"][2]=="c辉夜.png")
  assert(g.actions.poses["8"].slice(0,2)==[14,17])
  g.camera(true)
  if branch==1:
   g.dialogue.sync(g)
   g.dialogue.full=true
   await photo("approach34")
  g.key(KEY_X)
  assert(g.mode=="battle" and g.cell==591)
  if branch==1:
   settle_ui()
   b.state.team[2].rt=25
   b.state.team[2].rtp=100
   b.state.team[2].casting={"rate":10}
   await photo("challenge34")
   b.state.team[2].erase("casting")
   b.state.who=2
   b.tracks.clear()
   b.events.clear()
   b.elapsed=0.
   b.ring.reset(g)
   b.sequence(b.state.team[2],b.state.foes,b.db.skills["38"],true)
   var scene=b.tracks[0].light
   var heard=[]
   b.cue_started.connect(func(id,frame,file,_volume,_pitch,playing):
    if id==165 and playing:heard.append([frame,file]))
   if DisplayServer.get_name()=="headless":
    g.muted=false
    for tick in range(int(scene.end-scene.start)):
     b.elapsed=(scene.start+tick)/40.
     b.update_fx(g.hud)
    g.muted=true
    # Retimed cues are reported relative to the start of the whole move.
    var finisher="fx_054-Cannon03.ogg"
    var frame=int((scene.hits[-1]-b.hit_audio.onset(finisher,150))/2.)
    assert(heard.count([frame,finisher])==1,str(heard))
    print("Single finisher cue OK ",heard)
   assert(scene.dash and scene.points.size()==3)
   for tick in [20,scene.hits[0]+2,scene.hits[-1]+2]:
    b.elapsed=(scene.start+tick)/40.
    b.update_fx(g.hud)
    await photo("blade34-"+str(tick))
   if "--clip" in OS.get_cmdline_user_args():
    root.content_scale_size=Vector2i(1280,720)
    root.size=Vector2i(1280,720)
    for tick in range(0,int(scene.end-scene.start),2):
     b.elapsed=(scene.start+tick)/40.
     b.update_fx(g.hud)
     g.hud.queue_redraw()
     await RenderingServer.frame_post_draw
     root.get_texture().get_image().save_png("res://verification/reports/blade-%03d.png"%int(tick/2))
 setup(14,13)
 b.state.flags["51"]=1
 g.town.place(19,15,32)
 for j in 25:
  g.actions.finish()
  if g.cell==591:break
  g.key(KEY_ENTER)
 g.ix=102
 for j in 60:
  if g.ix==124:break
  g.actions.finish()
  g.key(KEY_ENTER)
 g.actions.finish()
 g.camera(true)
 g.dialogue.sync(g)
 g.dialogue.full=true
 assert(g.ix==124 and g.cell==591)
 await photo("release34")
 setup(15,14)
 g.town.place(23,15,18)
 assert(g.mode=="talk" and g.cell==591 and g.track.cast["4"].visible)
 await photo("phase34")
 print("Automatic duel and passage OK")
 setup(4,4)
 g.mode="field"
 for point in [[63,9],[68,20],[11,31]]:
  g.town.place(3,point[0],point[1])
  g.camera(true)
  await photo("town34-"+str(point[0]))
 g.town.place(10,6,9)
 assert(g.passages.attempt(g,0,-1)==g.cell)
 await photo("counter34")
 g.player_key(KEY_C)
 assert(g.mode=="panel")
 await photo("status34")
 g.player_key(KEY_RIGHT)
 assert(g.mode=="bag")
 g.player_key(KEY_LEFT)
 assert(g.mode=="panel")
 g.player_key(KEY_ESCAPE)
 b.state.recipes=range(11)
 g.open_section(4)
 g.sys.index=9
 g.field_menu.focus=g.field_menu.CONTENT
 await photo("craft34")
 for i in 11:
  assert(g.artwork(g.hud.moon.dish_icon(i))!=null)
  for item in g.sys.db.recipes[i].needs:
   assert(g.artwork(g.hud.moon.ingredient_icon(item[0]))!=null)
 print("Craft and status OK")
 g.mode="field"
 setup(4,4)
 g.town.place(10,6,10)
 g.combat.state.gold=3000
 for visit in 3:
  g.town.restaurant()
  for line in (14 if visit==0 else 4):g.key(KEY_ENTER)
  if visit!=0:
   if visit==2:g.key(KEY_DOWN)
   g.key(KEY_ENTER)
  assert(g.cut.active)
  for step in 34:g._process(.4)
  print("seat ",visit," ",g.cell," ",g.mode," ",g.cut.active," ",g.cut.elapsed," ",g.cut.swap_time)
  assert(not g.cut.active and g.mode=="read" and g.cell==17+12*36)
  assert(g.town.dining.table.get_child_count()==4)
  g.dialogue.sync(g)
  g.dialogue.full=true
  if visit==0:await photo("order34")
  for line in 6:g.key(KEY_ENTER)
  assert(g.cut.active)
  for step in 34:g._process(.4)
  assert(not g.cut.active and g.mode=="field" and g.cell==8+10*36)
 assert(g.combat.state.gold==975)
 print("Meals OK")
 setup(5,3)
 b.state.flags["29"]=1
 b.state.flags["20"]=1
 g.town.place(10,5,10)
 g.advance()
 g.actions.finish()
 g.camera()
 assert(g.town.dining.table.get_child_count()==4)
 await photo("story34")
 setup(31,9)
 g.town.place(11,19,37)
 var poison=g.field_sheet("c史莱姆.png",false,"011/25/1")
 assert(poison!=g.field_sheet("c史莱姆.png"))
 for n in g.npcs:
  if n[1] in ["011/24/1","011/25/1","011/26/1"]:assert(n[2].get_child(1).texture==poison)
 for i in 19:
  g.advance()
  g.actions.finish()
  if g.mode=="battle":break
  for id in ["24","25","26"]:
   if g.track.cast.has(id):assert(g.track.cast[id].get_child(1).texture==poison)
  if i==1:
   assert(g.track.cast.has("25"))
   g.dialogue.sync(g)
   g.dialogue.full=true
   await photo("rescue34")
 print("Rescue slime hues OK")
 setup(22,10)
 g.mode="field"
 g.town.place(20,9,8)
 g.player.get_child(1).frame=12
 g.key(KEY_Q)
 assert(g.train.shown==1)
 for button in [KEY_ENTER,KEY_SPACE]:
  g.command(button,true)
  assert(g.mode=="read" and g.reading_event=="020/1/1" and g.train.shown==1)
  for tick in 40:
   g.dialogue.tick(g,.45)
   g.repeat_dialogue(.45)
   if g.mode=="field":break
  assert(g.mode=="field" and g.map_id==20 and g.song==1 and g.held_confirm==0)
  g.command(button,false)
 print("Lounge dialogue OK")
 g.town.place(19,4,4)
 g.town.through(g.town.exits.find_custom(func(e):return e[1][2]==20))
 for tick in 40:
  assert(g.train.shown==1)
  if not g.cut.active:break
  g._process(.25)
 assert(g.map_id==20 and g.train.shown==1)
 g.town.place(22,9,18)
 g.actions.finish()
 for tick in 100:
  if g.ix>=51:break
  if g.cut.active or g.cinema.active:g._process(.17)
  else:
   g.actions.finish()
   g.key(KEY_ENTER)
 g.actions.finish()
 g.dialogue.sync(g)
 g.dialogue.full=true
 await photo("office34")
 assert(g.song==14)
 g.key(KEY_X)
 print("After office ",g.stage," ",g.map_id," ",g.song)
 assert(g.stage==12 and g.map_id==22 and g.song==14)
 setup(15,12)
 for id in b.members():b.set_level(id,6)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 b.ring.record(b.ring.snapshot(),40)
 assert(b.ring.busy())
 await photo("clock34")
 settle_ui()
 b.state.who=1
 b.state.team[1].skills=[17,22,23,25,27,31]
 g.platform.skill_details=1
 g.sel=1
 b.ring.tab="spell"
 var font=b.ring.bold_font(g.hud)
 for id in b.db.skills:
  var name=g.texts.skill(int(id),b.db.skills[id].name)
  var length=font.get_string_size(name,0,-1,16).x
  var cost=font.get_string_size(b.ring.t("cost")%999,0,-1,16).x
  assert(length+cost<=328)
 await photo("spells34")
 print("Dining and field OK")
 g.queue_free()
 await process_frame
 await create_timer(.25).timeout
 quit()

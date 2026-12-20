extends "res://tests/ring_check.gd"
func run():
 seed(813)
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://trio_"+str(Time.get_ticks_usec())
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
 setup(14,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 g.clear_curtain()
 var out=OS.get_environment("TH_PREVIEW_DIR")
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1920,1080)
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 g.hud.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 b.backdrops[b.ring.cfg.backgrounds[g.item[4]].path]=ImageTexture.create_from_image(Image.load_from_file(out.path_join("道场-春樱.png")))
 var template=b.state.duplicate(true)
 var short_run="--sample" in OS.get_cmdline_user_args()
 var total=0
 var font=SystemFont.new()
 font.font_names=["Microsoft YaHei UI","Microsoft YaHei"]
 var layer=CanvasLayer.new()
 root.add_child(layer)
 var label=Label.new()
 label.add_theme_font_override("font",font)
 label.add_theme_font_size_override("font_size",24)
 label.add_theme_color_override("font_color",Color("ffefcf"))
 label.add_theme_color_override("font_outline_color",Color("241733"))
 label.add_theme_constant_override("outline_size",7)
 label.position=Vector2(72,105)
 layer.layer=99
 layer.add_child(label)
 var closeup="--closeup" in OS.get_cmdline_user_args()
 var revised="--revised" in OS.get_cmdline_user_args()
 var combo_only="--combo" in OS.get_cmdline_user_args()
 var folder=out.path_join("trio_samples" if short_run else "trio_emotion_frames")
 if combo_only:folder=out.path_join("trio_combo_frames")
 if closeup:folder=out.path_join("trio_closeup")
 if revised:folder=out.path_join("revised_close" if closeup else "revised_frames")
 if "--bridges" in OS.get_cmdline_user_args():folder=out.path_join("bridges_frames")
 var director_test="--director" in OS.get_cmdline_user_args()
 if director_test:folder=out.path_join("director_hd_frames")
 var ready_test="--ready" in OS.get_cmdline_user_args()
 if ready_test:folder=out.path_join("sword_ready_frames")
 var parallel_test="--parallel" in OS.get_cmdline_user_args()
 if parallel_test:folder=out.path_join("parallel_frames")
 var wind_test="--wind" in OS.get_cmdline_user_args()
 if wind_test:folder=out.path_join("wind2_frames")
 var air_test="--air" in OS.get_cmdline_user_args()
 if air_test:
  folder=out.path_join("revised_air_clean")
  b.show_damage_numbers=false
 DirAccess.make_dir_recursive_absolute(folder)
 for entry in ([314,37,309,315] if ready_test else [314,315,316,317,318,319] if director_test else ([0,1,2] if air_test else ([2] if combo_only else [15,17,23,6,35,1,37,38,39,40,42,41,310,311]))):
  var id=311 if air_test else entry
  if ready_test:director_test=id in [314,315]
  if parallel_test and id not in [1,42]:continue
  if wind_test and id not in [1,39,42]:continue
  if revised and id not in [15,17,1,37,38,39,42,41,311]:continue
  if closeup and id not in ([15,37,38,39,41,311] if revised else [1,15,37]):continue
  if "--jade" in OS.get_cmdline_user_args() and id!=15:continue
  var slot=2 if id in [37,38,39,40,41,42] else (1 if id in [15,17,23] else 0)
  b.state=template.duplicate(true)
  if air_test:b.state.team=[b.state.team[entry]]
  b.events.clear()
  b.tracks.clear()
  b.stationary.clear()
  b.collapse_queue.clear()
  b.elapsed=0.
  b.ring.reset(g)
  b.state.who=slot
  var caster=b.state.team[slot]
  var spell=(b.db.enemy_skills if id>=300 else b.db.skills)[str(id)]
  for unit in b.state.team+b.state.foes:unit.hp=unit.maxhp
  var foe=b.state.foes[0]
  if wind_test and id==39:foe=b.state.foes[b.state.foes.find_custom(func(a):return a.img=="b幽幽子.png")]
  seed(813+id)
  caster.rt=1
  caster.rtp=1
  label.text=caster.name+"    /    "+spell.name
  if id>=300:
   for group in b.db.groups.values():
    var index=group.find_custom(func(u):return u.img==("b幽幽子.png" if director_test else "b妖梦.png"))
    if index<0:continue
    caster=group[index].duplicate(true)
    b.ai.init_unit(caster)
    caster.hp=caster.maxhp
    caster.at=0
    caster.guard=false
    b.state.foes=[caster]
    break
   label.text="敌方妖梦    /    "+spell.name
   if director_test:
    label.text="西行寺 幽幽子    /    "+spell.name
    caster.casting={"kind":1,"skill_id":id,"target_slot":0}
    b.ai.run(b,caster)
   else:b.sequence(caster,b.state.team if id==310 else [b.state.team[0]],spell,true)
  else:
   b.sequence(caster,b.skill_targets(caster,spell,foe),spell,true)
  var end=b.next_tick()
  var f=b.tracks[0].light
  print(id," START ",total," end ",end," hits ",f.hits," contacts ",f.contacts)
  if id==15:
   assert(f.hits.size()==5 and f.contacts.size()==5)
   for j in b.state.foes.size():
    var records=b.events.filter(func(ev):return ev[0]==j)
    assert(records.size()==5)
    print("JADE ",j," ",records)
  if id>=300:print("TEAM ",b.events)
  var counter_tick=end+4
  if id==41 and not revised:
   var state_tick=end
   end+=23
   print("COUNTER ",state_tick," ",end)
  for tick in range(-5,end+8):
   if not revised and id==41 and tick>=counter_tick:label.text="魂魄 妖梦    /    六根清净斩 · 反击"
   if short_run and not (tick in [int(f.start+f.hits[0]),int(f.start+f.hits[-1]),int(f.start+f.hits[0])+10,end-5,counter_tick,counter_tick+3,roundi(end*.5)]):continue
   b.elapsed=maxf(tick,0.)/40.
   g.clock=b.elapsed
   g.idle_seconds=total/40.
   if not revised and id==41 and tick==counter_tick:
    assert(caster.effects.has("169"))
    var amount=b.counter(foe,caster,2,0,"169")
    print("Riposte ",amount," ",b.riposte_fx)
    assert(not b.riposte_fx.is_empty())
   if ready_test:
    if tick>=f.start+f.hits[0]-(10 if id==314 else 5):continue
    var focus=b.body_foot(caster)-Vector2(0,b.body_height(caster)*.52)
    g.hud.scale=Vector2.ONE*3.8
    g.hud.position=Vector2(640,366)-focus*g.hud.scale
    label.position=Vector2(55,42)
   elif air_test:
    if tick<32 or tick>108:continue
    var focus=b.body_foot(f.targets[0])+Vector2(-5,-117)
    g.hud.scale=Vector2.ONE*3.65
    g.hud.position=Vector2(640,366)-focus*g.hud.scale
    label.position=Vector2(55,42)
    label.text=["妹红","辉夜","妖梦"][entry]+"    /    浮空受击"
   elif closeup:
    var center=b.body_foot(caster)-Vector2(0,b.body_height(caster)*.55)
    if id==1:center.y-=46.
    if id in [37,38,39,311] and tick>=f.hits[0]-5 and tick<f.hits[-1-int(id in [37,38])]+5:
     center=b.body_foot(f.targets[0])+Vector2(20,-98 if id in [39,311] else -56)
    g.hud.scale=Vector2.ONE*(2.9 if id==1 else 3.7)
    g.hud.position=Vector2(640,366)-center*g.hud.scale
    label.position=Vector2(55,42)
   b.update_fx(g.hud)
   g.hud.queue_redraw()
   await RenderingServer.frame_post_draw
   var path=folder.path_join("%05d.jpg"%total)
   var result=root.get_texture().get_image().save_jpg(path,.96)
   assert(result==OK)
   total+=1
 print("FINISHED ",total)
 g.queue_free()
 layer.queue_free()
 await create_timer(.3).timeout
 quit()

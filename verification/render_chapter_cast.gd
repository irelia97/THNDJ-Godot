extends "res://tests/ring_check.gd"
var audio_tick=0
var transients={}
var played={}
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
 var cues="--cues" in OS.get_cmdline_user_args()
 g.muted=not cues
 if cues:
  b.cue_started.connect(func(_id,_index,file,v,p,_playing):
   if v>0.:
    var key=[file,roundi(p*100.)]
    played[key]=played.get(key,0)+1
    var audible=audio_tick+b.hit_audio.onset(file,p)
    transients[audible]=true
   if v>0.:print("CUE ",JSON.stringify([audio_tick,file,v,p])))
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
 var batch=int(OS.get_environment("TH_BATCH"))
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
 label.position=Vector2(54,101)
 layer.layer=99
 layer.add_child(label)
 var folder=out.path_join("cast_"+str(batch))
 DirAccess.make_dir_recursive_absolute(folder)
 var jobs=[]
 for key in b.db.skills:
  var n=int(key)
  var lane=2 if n>=37 and n<=42 else 1 if n>=15 and n<=33 else 0
  if batch==lane:jobs.append([lane,n,null])
 jobs.sort_custom(func(x,y):return x[1]<y[1])
 # Select the second match for the master's complete move list.
 for group in [[2,15,16],[17,27],[24,18,210]][batch-3] if batch>=3 else []:
  for unit in b.db.groups[str(group)]:
   if int(unit.id) not in [2,9,10,11,13,14,20,22,174]:continue
   var ids=[]
   for cmd in unit.actions:
    if cmd.kind==1 and int(cmd.skill_id) not in ids:ids.append(int(cmd.skill_id))
   ids.sort()
   for n in ids:jobs.append([3,n,unit])
 for job in jobs:
  var id=job[1]
  var only=OS.get_environment("TH_ONLY_SKILL")
  if only!="" and str(id)!=only:continue
  var enemy=job[0]==3
  var spell=(b.db.enemy_skills if enemy else b.db.skills)[str(id)]
  b.state=template.duplicate(true)
  b.events.clear()
  b.tracks.clear()
  b.stationary.clear()
  b.riposte_fx.clear()
  b.collapse_queue.clear()
  b.elapsed=0.
  b.ring.reset(g)
  b.state.who=0 if enemy else job[0]
  for unit in b.state.team+b.state.foes:unit.hp=unit.maxhp
  var caster=b.state.team[b.state.who]
  if enemy:
   caster=job[2].duplicate(true)
   b.ai.init_unit(caster)
   caster.at=0
   caster.guard=false
   caster.hp=caster.maxhp
   b.state.foes=[caster]
  if spell.power<0:
   for u in (b.state.foes if enemy else b.state.team):u.hp=int(u.maxhp*.42)
  if not enemy and spell.scope==5:
   b.state.team[1].hp=0
   b.state.team[1].effects["1"]=0
   b.state.ally=1
  var who="妹红 × 辉夜" if id==48 else "妖梦（敌方）" if enemy and caster.id==9 else caster.name
  label.text=who+"    /    "+spell.name
  seed(813+id)
  caster.rt=1
  caster.rtp=1
  if enemy:
   caster.casting={"kind":1,"skill_id":id,"target_slot":0}
   b.ai.run(b,caster)
  else:b.sequence(caster,b.skill_targets(caster,spell,b.state.foes[0]),spell,true)
  var end=b.next_tick()
  print("CLIP ",total," ",id," ",int(caster.id)," ",who," · ",spell.name)
  played.clear()
  var anchor=total+12
  var tail=80 if id==4 else 14
  for tick in range(-12,end+tail):
   b.elapsed=maxf(tick,0.)/40.
   g.clock=b.elapsed
   g.idle_seconds=total/40.
   if cues and tick<0:
    total+=1
    continue
   audio_tick=total
   b.update_fx(g.hud)
   if cues:
    total+=1
    if total%40==0:await process_frame
    continue
   g.hud.queue_redraw()
   await RenderingServer.frame_post_draw
   var result=root.get_texture().get_image().save_jpg(folder.path_join("%05d.jpg"%total),.95)
   assert(result==OK)
   total+=1
  if cues:
   var verified={}
   for key in played:
    assert(key[0] not in ["fx_field_cut.wav","fx_field_sweep.wav","fx_field_steel.wav","fx_field_clink.wav"])
   var fx_light=b.tracks[0].get("light") if not b.tracks.is_empty() else null
   if fx_light!=null and id in [3,5,8,15,42,312,313,314,315,316,318,319,326]:
    var impact=fx_light.start+fx_light.hits[0]
    var plan=b.tracks[0].get("audio_plan",[])
    var at_file=func(t,file):
     return plan.any(func(e):return e[1]==file and e[0]+b.hit_audio.onset(file,e[2])==t)
    match id:
     3:
      assert(at_file.call(impact,"fx_119-Fire03.ogg"))
      assert(at_file.call(impact,"fx_117-Fire01.ogg"))
     5:assert(at_file.call(impact,"fx_054-Cannon03.ogg"))
     8:
      assert(at_file.call(impact-52,"fx_field_whirl.wav"))
      assert(fx_light.end-fx_light.start-fx_light.hits[-1]<=4)
     15:
      for hit in fx_light.hits:assert(at_file.call(fx_light.start+hit,"fx_a攻击-打击-重-006.wav"))
     42:
      for hit in fx_light.hits:assert(at_file.call(fx_light.start+hit-b.lights.contact_fx.TRAVEL,b.hit_audio.BLADE))
     312,326:assert(at_file.call(impact,"fx_160-Skill04.ogg"))
     313:assert(at_file.call(impact,b.hit_audio.EDGE))
     314,315,316,318,319:
      if id==318:assert(at_file.call(fx_light.start+fx_light.hits[8]-10,"fx_field_sheathe.wav"))
      assert(not plan.any(func(e):return e[1]=="fx_field_petal.wav"))
      for i in fx_light.hits.size():
       var hit=fx_light.start+fx_light.hits[i]
       if b.events.any(func(ev):return roundi(ev[1]*40.)==hit and ev[3]<ev[4]):
        assert(at_file.call(hit,b.hit_audio.SLASH))
   if id not in [314,315,316,317,318,319]:
    var expected={}
    for tr in b.tracks:
     if not tr.sound:continue
     var fx=g.media.battle_fx[tr.id]
     for c in fx.sounds:
      if tr.has("evaded") and c[4]!=2:continue
      if c[4]!=0 and (c[4]==1)!=tr.hit:continue
      if c[3]*fx.volume<=0.:continue
      var key=[c[1],roundi(c[2]*fx.pitch*100.)]
      if id==313 and tr.id=="174":key[0]="fx_a攻击-剑-重-002.wav"
      expected[key]=expected.get(key,0)+1
    for key in expected:
     assert(played.get(key,0)>=expected[key],"Missing original cue %s for %d"%[key[0],id])
    print("ORIGINAL ",id," ",expected.values().reduce(func(x,y):return x+y,0))
   for ev in b.events:
    if (ev[0]<0)!=enemy or ev[3]>=ev[4]:continue
    var at=anchor+roundi(ev[1]*40.)
    assert(transients.has(at),"Missing audible contact at %d for skill %d"%[at,id])
    verified[at]=true
   print("SYNC ",id," ",verified.size())
 print("FINISHED ",total)
 g.queue_free()
 layer.queue_free()
 await create_timer(.3).timeout
 quit()

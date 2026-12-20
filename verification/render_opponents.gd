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
 var folder=out.path_join("opponent_frames")
 DirAccess.make_dir_recursive_absolute(folder)
 var original=g.item.duplicate(true)
 for entry in [[10,0],[11,0],[10,312],[11,313],[10,39],[11,39],[22,330],[22,331],[22,332],[22,333],[22,300],[22,39]]:
  if "--basic" in OS.get_cmdline_user_args() and entry[1]!=0:break
  var unit_id=entry[0]
  var id=entry[1]
  b.state=template.duplicate(true)
  g.item=original.duplicate(true)
  if unit_id==22:
   g.item=["fight","黑衣人1","b黑衣人1.png",27,"b剑道馆暗.jpg"]
   var hood=b.db.groups["27"][0].duplicate(true)
   b.ai.init_unit(hood)
   hood.at=0
   hood.guard=false
   b.state.foes=[hood]
  b.events.clear()
  b.tracks.clear()
  b.stationary.clear()
  b.collapse_queue.clear()
  b.elapsed=0.
  b.ring.reset(g)
  b.state.who=2 if id==39 else 0
  for unit in b.state.team+b.state.foes:unit.hp=unit.maxhp
  var caster=b.state.foes.filter(func(u):return int(u.id)==unit_id)[0]
  var spell=(b.db.enemy_skills if id>=300 else b.db.skills).get(str(id))
  label.text=caster.name+"    /    "+("普通攻击" if id==0 else spell.name if id!=39 else "浮空受击")
  seed(813+id)
  if id==0:
   b.sequence(caster,[b.state.team[0]],null)
  elif id==39:
   b.sequence(b.state.team[2],[caster],spell,true)
  else:
   caster.rt=1
   caster.rtp=1
   caster.casting={"kind":1,"skill_id":id,"target_slot":0}
   b.ai.run(b,caster)
  var end=b.next_tick()
  print(id," START ",total," end ",end," ",caster.name)
  for tick in range(-12,end+7):
   if short_run and tick%6!=0:continue
   b.elapsed=maxf(tick,0.)/40.
   g.clock=b.elapsed
   g.idle_seconds=total/40.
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

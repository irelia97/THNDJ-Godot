extends SceneTree
func _initialize():
 run.call_deferred()
func write(path,table):
 var out=FileAccess.open(path,FileAccess.WRITE)
 out.store_string(JSON.stringify(table))
 out.close()
func capture(label):
 for i in 10:await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png("res://verification/resource-"+label+".png")==OK)
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://resources-check-"+str(Time.get_ticks_usec())
 var root_dir=g.SAVE+"-pack/"
 var settings=root_dir+"settings/"
 var texts=root_dir+"zh_CN/text/"
 for folder in [settings,texts]:
  assert(DirAccess.make_dir_recursive_absolute(folder)==OK)
 g.content.root=root_dir
 var cue="story/002/17/1/14"
 write(root_dir+"zh_CN/lines.json",{cue:"legacy"})
 write(texts+"custom.json",{cue:"Override","ui/save":"Test save","ui/load":"","goods/Items/1/name":"Bandage","menu/title/0":"New game","menu/subtitle/0":"Start a journey","menu/sidebar/0":"Items : F","menu/footer/0":"Journal","log/guard":"Guard: {actor}","log/attack":"Attack","recipe/103/name":"Fish","log/reward":"Invalid {value}"})
 write(settings+"audio.json",{"tracks":{"5":{"file":"chest.ogg","pitch":1.2,"volume_db":-20}},"effects":{"chest":{"file":"missing.ogg"}}})
 write(settings+"score.json",{"interval":.2,"files":{"3":"chest.ogg"}})
 write(settings+"visual.json",{"light":{"bloom":.18},"flash_strength":0})
 write(settings+"motion.json",{"text_step":.06,"text_fade":0})
 write(settings+"battle_fx.json",{"1":{"scale":.5,"opacity":.25,"offset":[30,40],"columns":0}})
 root.add_child(g)
 assert(g.texts.ui("save")=="Test save" and g.texts.ui("load")=="读取进度")
 assert(g.music.stream is AudioStreamOggVorbis and is_equal_approx(g.music.pitch_scale,1.2) and g.music.volume_db==-20)
 assert(g.chime.stream!=null and g.score_sound.melody(3) is AudioStreamOggVorbis)
 assert(is_equal_approx(g.score_sound.melody(1).get_length(),.66))
 assert(is_equal_approx(g.fx.get_shader_parameter("bloom"),.18))
 assert(g.dialogue.step==.06 and g.dialogue.fade>0.)
 g.muted=true
 g.town.init_state()
 assert(g.texts.message("log/guard",{"actor":"A"})=="Guard: A")
 assert(g.texts.text("log/reward").contains("{xp}"))
 assert(g.texts.item("焖烧鲤鱼")=="Fish")
 assert(g.texts.replaced("title",0) and not g.texts.replaced("title",1))
 if "--capture" in OS.get_cmdline_user_args():
  g.title.start=true
  g.title.ticks=88
  g.title.choice=0
  await capture("title")
 g.enter(0)
 var shop=g.town
 shop.seller="8"
 shop.cursor=shop.goods().find_custom(func(r):return r.kind==0 and r.id==1)
 assert(shop.cursor>=0)
 var obj=shop.goods()[shop.cursor]
 var s=g.combat.state
 var before=s.bag[0]
 s.gold=2000
 var old_stock=s.shops[obj.name]
 shop.input(KEY_ENTER,0,true)
 assert(g.kit.confirming and s.gold==2000 and s.bag[0]==before)
 shop.input(KEY_ENTER,0,true)
 assert(s.gold==2000-obj.price and s.bag[0]==before+1)
 assert(g.texts.product(obj)=="Bandage" and g.texts.item(obj.name)=="Bandage")
 assert(not s.loot.has("Bandage") and not s.shops.has("Bandage") and obj.name=="速效绷带")
 assert(old_stock<0 or s.shops[obj.name]==old_stock-1)
 if "--capture" in OS.get_cmdline_user_args():
  await capture("field")
  g.mode="shop"
  await capture("shop")
  g.mode="field"
 var hash_before=g.saves.anchors(g.seq)
 g.advance()
 g.dialogue.sync(g)
 assert(g.dialogue.body=="Override" and g.saves.anchors(g.seq)==hash_before)
 if "--capture" in OS.get_cmdline_user_args():
  g.dialogue.reveal(g)
  for j in 5:await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png("res://verification/resource-text.png")==OK)
 var b=g.combat
 var spec=g.media.battle_fx["1"]
 assert(spec.columns==5 and spec.scale==.5)
 var tick=b.next_tick()
 b.queue_track(1,tick,Vector2.ZERO,true,false)
 var until_tick=b.next_tick()
 var index=spec.frames.find_custom(func(frame):return not frame.is_empty())
 assert(index>=0)
 var cell=spec.frames[index][0]
 b.draw_track(g.hud,b.tracks[0],index,0)
 var slot=b.slots[0]
 assert(slot.position==Vector2(cell[1]+30,cell[2]+40))
 assert(is_equal_approx(slot.scale.x,cell[3]*.005))
 assert(is_equal_approx(slot.modulate.a,cell[6]/255.*.25))
 spec.frames=[]
 assert(b.next_tick()==until_tick and until_tick==tick+2*b.db.fx["1"][1].size())
 g.item=g.seq.filter(func(row):return row[0]=="fight")[0]
 g.fight()
 var options=b.actions()
 assert(options[0]=="Attack" and options.any(func(label):return label.begins_with("Bandage ×")))
 assert(b.db.items[0].name=="速效绷带")
 var count=b.state.bag[0]
 b.state.team[b.state.who].hp=1
 g.sel=b.state.team[b.state.who].skills.size()+2
 b.act()
 assert(b.state.bag[0]==count-1 and not b.state.loot.has("Bandage"))
 for file in ["audio","score","visual","motion","battle_fx"]:
  DirAccess.remove_absolute(settings+file+".json")
 DirAccess.remove_absolute(texts+"custom.json")
 DirAccess.remove_absolute(root_dir+"zh_CN/lines.json")
 for dir in [texts,root_dir+"zh_CN",settings,root_dir]:DirAccess.remove_absolute(dir)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.4).timeout
 g.queue_free()
 await process_frame
 print("Resource overrides OK")
 quit()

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
  assert(im.save_png("res://verification/reports/"+label+"-"+str(size.y)+".png")==OK)
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://hd_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true

 g.set_process(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(3,4)
 g.mode="field"
 var s=b.state
 s.gold=10000
 g.open_section(1)
 assert(g.mode=="panel")
 if not original:
  for name in ["藤原 妹红","蓬莱山 辉夜","魂魄 妖梦"]:
   var key="profile_"+name+".png"
   assert(g.hd.has(key) and g.artwork(key)==g.tex(key))
 await photo("p1-actor")
 g.key(KEY_ESCAPE)
 g.town.seller="6"
 g.mode="shop"
 g.key(KEY_DOWN)
 g.key(KEY_RIGHT)
 await photo("p1-armory")
 g.key(KEY_ENTER)
 assert(g.kit.confirming and s.gold==10000)
 g.key(KEY_ENTER)
 var hat=g.town.goods()[1]
 assert(g.kit.count(hat.name)==2 and s.gold==8400 and s.equip[0].is_empty())
 g.key(KEY_ESCAPE)
 g.open_section(1)
 g.key(KEY_ENTER)
 g.key(KEY_DOWN)
 g.key(KEY_ENTER)
 g.key(KEY_DOWN)
 var old=b.stats(0).pdef
 var preview=g.kit.preview(0,1,hat)
 assert(preview.pdef>old and b.stats(0).pdef==old)
 await photo("p1-equip")
 g.key(KEY_ENTER)
 assert(g.kit.count(hat.name)==1 and b.stats(0).pdef==preview.pdef)
 g.key(KEY_ENTER)
 g.key(KEY_ENTER)
 assert(g.kit.count(hat.name)==2 and b.stats(0).pdef<old)
 g.key(KEY_ESCAPE)
 g.key(KEY_ESCAPE)
 g.town.seller="6"
 g.town.cursor=0
 g.mode="shop"
 g.key(KEY_TAB)
 g.town.cursor=g.kit.wares().find_custom(func(r):return r.name==hat.name)
 g.player_key(KEY_LEFT)
 assert(g.kit.amount==2)
 g.key(KEY_RIGHT)
 assert(g.kit.amount==1)
 g.key(KEY_RIGHT)
 assert(g.kit.amount==2)
 await photo("p1-sell")
 g.key(KEY_ENTER)
 assert(g.kit.confirming and g.kit.count(hat.name)==2 and s.gold==8400)
 g.kit.pointer(g.kit.confirm_rect(1).get_center())
 assert(not g.kit.confirming and g.kit.count(hat.name)==2)
 g.key(KEY_ENTER)
 g.kit.pointer(g.kit.confirm_rect(0).get_center())
 assert(g.kit.count(hat.name)==0 and s.gold==9200)
 g.key(KEY_ESCAPE)
 b.gain(b.db.items[0].name,3,1)
 s.vitals={"3":[1,1,{}]}
 g.key(KEY_C)
 assert(g.mode=="panel")
 g.player_key(KEY_RIGHT)
 g.kit.bag_index=g.kit.stock().find_custom(func(r):return r.id==1 and r.kind==0)
 g.key(KEY_ENTER)
 await photo("p1-bag")
 g.muted=false
 g.key(KEY_ENTER)
 if "--test-sound" in OS.get_cmdline_user_args():
  assert(g.effect_players.any(func(c):return is_instance_valid(c) and c.playing and c.get_meta("cue")=="item_recover"))
 g.muted=true
 print("use ",g.mode,s.bag,s.vitals,g.kit.notice,g.kit.bag_index,g.kit.stock().map(func(o):return o.name))
 assert(s.bag[0]==2 and s.vitals["3"][0]>1)
 g.key(KEY_ESCAPE)
 assert(g.mode=="field" and g.save_game())
 s.gold=0
 g.restore()
 assert(g.kit.gear(0,1)=="" and b.state.gold==9200)
 g.town.seller="8"
 g.town.cursor=0
 g.kit.reset()
 g.mode="shop"
 var bandage=g.kit.wares()[0]
 var before=g.kit.remaining(bandage)
 var owned=b.state.bag[0]
 assert(bandage.id==1 and before>=3)
 b.state.gold=4*bandage.price-1
 g.player_key(KEY_LEFT)
 assert(g.kit.amount==3)
 g.player_key(KEY_RIGHT)
 assert(g.kit.amount==1)
 g.player_key(KEY_LEFT)
 g.player_key(KEY_LEFT)
 assert(g.kit.amount==2)
 g.player_key(KEY_A)
 assert(g.kit.amount==1)
 b.state.bag[0]=b.item_limit()-2
 g.player_key(KEY_A)
 assert(g.kit.amount==2)
 g.player_key(KEY_LEFT)
 b.state.bag[0]=owned
 b.state.gold=bandage.price-1
 g.player_key(KEY_LEFT)
 g.player_key(KEY_ENTER)
 assert(g.kit.amount==1 and not g.kit.confirming and b.state.bag[0]==owned)
 b.state.gold=999999
 g.player_key(KEY_LEFT)
 assert(g.kit.amount==mini(before,b.item_limit()-owned))
 g.player_key(KEY_D)
 assert(g.kit.amount==1)
 b.state.gold=9200
 print("Shop bidirectional wrap OK")
 assert(g.kit.pointer(Vector2.ZERO) and b.state.gold==9200)
 g.key(KEY_ENTER)
 assert(g.kit.confirming and g.kit.remaining(bandage)==before)
 g.key(KEY_ESCAPE)
 assert(g.mode=="shop" and not g.kit.confirming and b.state.gold==9200)
 g.key(KEY_ENTER)
 g.key(KEY_ENTER)
 assert(g.kit.remaining(bandage)==before-1)
 g.key(KEY_ESCAPE)
 g.town.seller="6"
 g.town.cursor=0
 g.kit.reset()
 g.mode="shop"
 g.key(KEY_TAB)
 g.town.cursor=g.kit.wares().find_custom(func(r):return r.name==bandage.name)
 assert(g.town.cursor>=0)
 g.key(KEY_ENTER)
 assert(g.kit.confirming)
 g.key(KEY_ENTER)
 assert(g.kit.remaining(bandage)==1)
 g.key(KEY_ESCAPE)
 g.town.seller="8"
 assert(g.kit.remaining(bandage)==before-1)
 print("Store stock isolation OK")
 print("Loadout, resale, field remedy and save OK")
 b.state.recipes=range(11)
 g.open_section(4)
 g.field_menu.focus=g.field_menu.CONTENT
 for i in [9,3,0]:
  g.sys.index=i
  var recipe=g.sys.db.recipes[i]
  for need in recipe.needs:b.state.loot[need[0]]=5*need[1]
  b.state.loot[recipe.name]=0
  g.sys.quantity=1
  g.command(KEY_RIGHT,true)
  for tick in 12:g.repeat_navigation(.1)
  assert(g.sys.quantity==5)
  g.command(KEY_RIGHT,false)
  g.command(KEY_LEFT,true)
  for tick in 12:g.repeat_navigation(.1)
  g.command(KEY_LEFT,false)
  assert(g.sys.quantity==1)
  g.sys.quantity=5
  var snapshot=b.state.loot.duplicate()
  g.player_key(KEY_ENTER)
  assert(g.sys.confirming)
  await photo("p1-craft-confirm-"+str(i))
  g.player_key(KEY_C)
  g.player_key(KEY_RIGHT)
  g.player_key(KEY_ENTER)
  assert(not g.sys.confirming and g.sys.quantity==5 and b.state.loot==snapshot)
  g.player_key(KEY_ENTER)
  g.player_key(KEY_ESCAPE)
  assert(not g.sys.confirming and g.mode=="systems")
  g.player_key(KEY_ENTER)
  g.field_menu.pointer(g,g.sys.confirm_rect(1).get_center())
  assert(not g.sys.confirming and b.state.loot==snapshot)
  g.player_key(KEY_ENTER)
  g.muted=false
  var channels=g.effect_players.filter(func(c):return is_instance_valid(c) and not c.is_queued_for_deletion()).size()
  g.field_menu.pointer(g,g.sys.confirm_rect(0).get_center())
  if DisplayServer.get_name()!="headless" or "--test-sound" in OS.get_cmdline_user_args():
   assert(g.effect_players.size()==channels+1 and g.effect_players.back().get_meta("cue")=="craft_se" and g.effect_players.back().playing)
  g.muted=true
  assert(not g.sys.confirming and b.state.loot[recipe.name]==5)
  for need in recipe.needs:assert(b.state.loot[need[0]]==0)
  g.player_key(KEY_ENTER)
  assert(not g.sys.confirming and b.state.loot[recipe.name]==5)
  assert(g.sys.craft_warning!="" and g.sys.quantity==1)
  await photo("craft-missing-"+str(i))
  g.player_key(KEY_ESCAPE)
  assert(g.sys.craft_warning=="" and g.mode=="systems")
  for key in [KEY_LEFT,KEY_RIGHT]:
   g.command(key,true)
   g.repeat_navigation(.5)
   assert(g.sys.quantity==1 and not g.held_navigation)
   g.command(key,false)
  g.player_key(KEY_ENTER)
  g.player_key(KEY_ENTER)
  assert(g.sys.craft_warning=="" and b.state.loot[recipe.name]==5)
 print("Craft confirmation OK")
 g.mode="field"
 g.player_key(KEY_ESCAPE)
 g.field_menu.page="about"
 g.field_menu.cursor=0
 assert(g.texts.ui("pause_credits").contains("Godot高清版"))
 print("User directory ",OS.get_user_data_dir())
 await photo("p1-about")
 g.field_menu.close(g)
 setup(3,4)
 s=b.state
 g.mode="field"
 var event="002/17/1"
 for n in [0,2,2]:g.kit.remember(event,g.texts.book_id(event,n))
 assert(g.kit.review(event).size()==2)
 g.open_section(6)
 g.key(KEY_ENTER)
 assert(g.reading.size()==2 and g.reading[1]==g.data.book[event][2])
 g.key(KEY_ESCAPE)
 g.key(KEY_ESCAPE)
 assert(g.mode=="field")
 var old_history=s.history.duplicate(true)
 for side in [0,1]:
  s.tasks=["3"]
  s.history={"003/34/1:205" if side==0 else "003/34/1:255":true}
  g.sys.recover_tasks()
  g.sys.recover_tasks()
  assert(s.tasks==(["4","3"] if side==0 else ["5","3"]))
 s.history=old_history
 s.tasks=["1","2","3","4","5","6","7","8","9"]
 assert(g.sys.tasks().size()==9)
 for stage_value in 7:
  s.variables["51"]=stage_value
  for task_id in ["1","2","3","5","6","7","9"]:
   var goal={"1":1,"2":1,"3":2,"5":3,"6":4,"7":5,"9":6}[task_id]
   assert(g.sys.task_entry(task_id)[0].ends_with("◆")==bool(stage_value>=goal))
  assert(g.sys.task_entry("4")[0].ends_with("◇"))
 s.variables["52"]=1
 assert(g.sys.task_entry("4")[0].ends_with("◆"))
 assert(g.sys.task_entry("8")[0].ends_with("▲"))
 print("Task thresholds OK")
 s.variables["51"]=1
 s.variables["52"]=0
 s.recipes=[0]
 for need in g.sys.db.recipes[0].needs:b.gain(need[0],need[1]*2)
 s.flags["75"]=0
 g.open_section(7)
 assert(g.mode=="field")
 s.flags["75"]=1
 s.tp={"3":4,"4":3}
 s.unlocked_assists={"0":true,"1":true}
 b.set_level(3,17)
 b.set_level(4,17)
 for key in [KEY_H,KEY_J,KEY_K,KEY_L,KEY_Y,KEY_U,KEY_I,KEY_O,KEY_P]:
  g.open_section([KEY_F,KEY_G,KEY_H,KEY_J,KEY_K,KEY_L,KEY_Y,KEY_U,KEY_I,KEY_O,KEY_P].find(key))
  if key==KEY_O:g.sys.index=5
  if key==KEY_K:
   g.key(KEY_RIGHT)
   g.key(KEY_ENTER)
   assert(g.sys.confirming)
   g.key(KEY_ENTER)
   assert(s.loot[g.sys.db.recipes[0].name]==2)
  if key==KEY_J:
   g.key(KEY_RIGHT)
   assert(g.sys.pending[0]==1)
   g.key(KEY_TAB)
   assert(g.sys.pending[0]==0)
  if key==KEY_U:
   g.key(KEY_ENTER)
   g.key(KEY_DOWN)
   g.muted=false
   var learned=func():return g.effect_players.filter(func(c):return is_instance_valid(c) and c.playing and c.get_meta("cue")=="learn_se").size()
   var prior=learned.call()
   g.key(KEY_ENTER)
   g.key(KEY_ENTER)
   assert(s.tp["3"]==4 and learned.call()==prior and g.lessons.awakening.scheme.is_empty())
   g.key(KEY_ESCAPE)
   g.key(KEY_UP)
   for t in 4:g.key(KEY_ENTER)
   g.key(KEY_ESCAPE)
   g.key(KEY_DOWN)
   g.key(KEY_ENTER)
   g.key(KEY_ENTER)
   assert(g.lessons.awakening.points(g)==0 and s.tp["3"]==4)
   for k in [KEY_ESCAPE,KEY_ESCAPE,KEY_UP,KEY_ENTER]:g.key(k)
   if "--test-sound" in OS.get_cmdline_user_args():assert(learned.call()==prior+1)
   g.muted=true
   assert(s.tp["3"]==0)
   g.key(KEY_ESCAPE)
   g.key(KEY_TAB)
   assert(g.mode=="assists")
   g.key(KEY_ENTER)
   await photo("p1-assist")
   g.key(KEY_ESCAPE)
  if key==KEY_H:
   s.vitals={"4":[0,0,{}]}
   g.sys.index=b.stats(0).skills.find(7)
   g.key(KEY_RIGHT)
   g.key(KEY_ENTER)
   assert(s.vitals["4"][0]>0)
  if key==KEY_P:
   g.kit.award("32")
   g.kit.award("32")
   assert(s.loot["鲤鱼王"]==1)
   assert(g.kit.reward_icon("32")=="i鱼.png")
   g.page=31
   while g.hud.achievement_visible():
    g.hud.tick_achievements(1.)
    g.key(KEY_ENTER)
  await photo("p1-"+OS.get_keycode_string(key))
  g.key(KEY_ESCAPE)
  assert(g.mode=="field","%s -> %s"%[OS.get_keycode_string(key),g.mode])
 s.save_disabled=true
 g.open_section(5)
 g.key(KEY_ENTER)
 assert(g.mode=="files" and not g.slots.writing and g.slots.problem==g.texts.ui("save_locked"))
 g.key(KEY_ESCAPE)
 assert(g.mode=="systems")
 g.key(KEY_ESCAPE)
 assert(g.mode=="field")
 s.save_disabled=false
 assert(g.save_game())
 s.seen_lines.clear()
 g.restore()
 assert(g.kit.review(event).size()==2 and g.kit.review_key(event,1)==g.texts.book_id(event,2))
 print("Systems OK")
 setup(15,12)
 for id in b.members():b.set_level(id,6)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.sel=1
 assert(g.kit.pointer(Vector2.ZERO) and g.sel==1)
 assert(b.grid_step(1,KEY_DOWN,1,8)==5 and b.grid_step(5,KEY_UP,-1,8)==1)
 await photo("p1-battle")
 for a in b.state.team:a.level=7
 b.state.flags["200"]=1
 g.kit.check_boss_titles()
 assert(not b.state.get("titles",{}).has("31") and not b.state.flags["200"])
 for a in b.state.team:a.level=6
 b.state.flags["200"]=1
 for enemy in b.state.foes:enemy.hp=0
 b.victory()
 assert(b.progress_rows.size()==b.state.team.size())
 assert(b.state.titles.has("31") and g.kit.count(g.saves.catalog["Items/77"])==10)
 await photo("p1-victory")
 while g.hud.achievement_visible():
  g.hud.tick_achievements(1.)
  g.key(KEY_ENTER)
 g.mode="field"
 g.open_section(8)
 g.sys.index=g.kit.bestiary().find_custom(func(enemy):return enemy.id==13)
 assert(g.sys.index>=0 and g.sys.rows()[g.sys.index]!="？？？")
 assert(g.kit.rules.book_total==379 and g.kit.book_rank(13)==1)
 assert(g.kit.global_seen()==1)
 await photo("p1-discovery")
 g.key(KEY_TAB)
 assert(g.sys.book_page==1)
 await photo("p1-bio")
 b.state.enemy_info["13"]=2
 b.state.foes[0].hidden=true
 g.kit.record_victory()
 assert(b.state.beasts["13"]==1)
 b.state.foes[0].hidden=false
 g.kit.record_victory()
 assert(g.kit.book_rank(13)==2 and b.state.beasts["13"]==2)
 b.state.erase("enemy_info")
 assert(g.kit.book_rank(13)==1)
 print("Bestiary OK")
 g.key(KEY_ESCAPE)
 setup(28,18)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 for lv in [11,10,10]:
  for a in b.state.team:a.level=lv
  b.state.flags["200"]=1
  g.kit.check_boss_titles()
  assert(g.kit.count(g.saves.catalog["Items/99"])==int(lv<11))
 print("Boss title thresholds OK")
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
  channel.stream=null
 g.queue_free()
 await create_timer(.4,true,false,true).timeout
 print("P1 menus OK")
 quit()

extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://venue_test_"+str(Time.get_ticks_usec())
 root.add_child(g)
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(4,4)
 g.town.place(10,6,10)
 g.mode="field"
 b.state.tasted=true
 b.state.gold=1874
 g.sys.meal(true)
 assert(not g.sys.restaurant_booked() and b.state.gold==1874)
 b.state.gold=5000
 b.state.recipes=[0.0,1,2,3,4,5,6,7,8]
 assert(not g.sys.learn_recipe(0))
 g.sys.meal(true)
 assert(g.sys.meal_learned==1 and b.state.recipes.size()==10)
 g.sys.meal(true)
 assert(g.sys.restaurant_booked() and b.state.gold==3125)
 assert(g.save_game())
 b.state.erase("booked_restaurants")
 g.restore()
 assert(g.map_id==10 and g.sys.restaurant_booked())
 g.town.restaurant()
 g.key(KEY_ENTER)
 assert(g.line_no==3)
 g.key(KEY_ENTER)
 assert(g.mode=="systems" and g.sys.rows().size()==2)
 g.key(KEY_DOWN)
 g.key(KEY_ENTER)
 assert(g.mode=="field" and b.state.gold==3125)
 g.town.place(3,10,10)
 assert(not g.sys.restaurant_booked())
 g.sys.meal(true)
 assert(b.state.gold==1250 and b.state.booked_restaurants.size()==2)
 g.sys.meal(false)
 assert(g.sys.meal_learned==0 and b.state.variables["29"]==10 and b.state.recipes.size()==10)
 print("Restaurant payment, save, return and independent location OK")
 setup(14,13)
 assert(not g.sys.restaurant_booked())
 g.town.place(19,15,32)
 var scene=g.field_sheet("c幽幽子动作.png").get_image()
 var rect=scene.get_region(Rect2i(480,0,160,240)).get_used_rect()
 assert(rect.size.y>=218 and rect.end.y==220,str(rect))
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 b.ring.reset(g)
 b.events.clear()
 b.tracks.clear()
 var boss=b.state.foes[0]
 assert(boss.id==12 and b.is_boss(boss))
 boss.casting={"skill_id":314}
 boss.rt=10
 boss.rtp=100
 var snap=b.ring.snapshot()
 b.ring.steps=[[snap,snap,1.,false]]
 boss.erase("casting")
 assert(b.foe_cast(0)==314)
 b.ring.steps.clear()
 assert(b.foe_cast(0)==0)
 var student=b.state.foes[1]
 var youmu=b.state.team[2]
 youmu.effects={"169":1,"28":1}
 student.effects={"28":1}
 student.hp=1
 b.elapsed=0.
 b.sequence(student,[youmu],null)
 var end=b.next_tick()
 assert(end>0 and not b.state.forced.is_empty())
 b.drain_forced()
 assert(student.hp==0 and b.riposte_fx.size()==1)
 var hit=b.riposte_fx[0][2]
 assert(b.tracks.any(func(t):return t.id=="163" and t.at>=end))
 assert(b.events.any(func(ev):return ev[0]==1 and ev[1]==hit and ev[2]>0 and ev[3]==0))
 b.elapsed=hit-.001
 assert(b.foe_visible(1) and b.shown_hp(1)==1)
 b.elapsed=hit
 assert(b.shown_hp(1)==0)
 b.restart_numbers()
 assert(b.riposte_fx.is_empty())
 var gray=b.ring.gray_face(b.ring.portrait_sheet("dojo")).get_image()
 var pixel=gray.get_pixel(268,263)
 assert(pixel.a>0 and pixel.r==pixel.g and pixel.g==pixel.b)
 assert(not b.clear_requested)
 var foe=b.state.foes[2]
 var hp=foe.hp
 b.settle(foe,youmu,1,0)
 assert(youmu.hp>0)
 b.settle(youmu,foe,0,0)
 assert(foe.hp==hp)
 assert(b.settle(youmu,boss,1,0)<boss.maxhp and boss.hp>0)
 g.command(KEY_F1,true)
 g.command(KEY_F1,false)
 assert(g.mode=="win" and not b.clear_requested and g.events.outcome=="victory")
 assert(foe.hp==0 and boss.hp==0 and b.state.has("result_sheet"))
 var gold=b.state.gold
 g.command(KEY_F1,true)
 assert(b.state.gold==gold and not b.clear_requested)
 print("Youmu weapon counter, delayed damage and grayscale OK")
 boss.hp=0
 b.state.foes[1].hp=0
 b.elapsed=10.
 assert(b.foe_visible(0) and not b.foe_visible(1))
 assert(b.alive(b.state.foes).is_empty())
 assert(g.kit.profile_palette(boss)!=g.kit.profile_palette(b.state.team[2]))
 print("Dojo scene, cast timeline, boss, disciple and palettes OK")
 setup(15,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 for u in b.state.team:u.level=6
 for u in b.state.foes:u.hp=0
 b.state.flags["200"]=1
 b.victory()
 g.kit.award("31")
 g.kit.award("32")
 assert(g.hud.achievements==["31","32"],str(g.hud.achievements))
 assert(g.kit.reward_icon("31")=="i铁矿石.png")
 assert(g.artwork(g.kit.TITLE_ICON)!=null)
 for key in g.kit.rules.prizes:
  var icon=g.kit.reward_icon(key)
  assert(icon!="" and g.artwork(icon)!=null,key)
 b.result_start=1.
 b.elapsed=0.
 g.hud.tick_achievements(5.)
 assert(g.hud.achievement_age==0.)
 b.elapsed=1.
 g.muted=false
 var audio_enabled=DisplayServer.get_name()!="headless" or "--test-sound" in OS.get_cmdline_user_args()
 var cues=func():return g.effect_players.filter(func(c):return is_instance_valid(c) and c.get_meta("cue")=="achievement")
 var start=b.elapsed
 g._process(.1)
 if audio_enabled:assert(cues.call().size()==1 and cues.call()[0].playing)
 g.command(KEY_ENTER,true)
 g.command(KEY_ENTER,false)
 g._process(12.)
 assert(g.hud.achievements==["31","32"] and b.elapsed==start and cues.call().size()==int(audio_enabled))
 g.player_key(KEY_ESCAPE)
 assert(g.hud.achievements.size()==2)
 g.command(KEY_ENTER,true)
 assert(g.hud.achievements==["32"] and g.mode=="win")
 assert(b.state.title_modes["32"]==2)
 g._process(9.)
 if audio_enabled:assert(cues.call().size()==2 and cues.call()[1].playing)
 g.command(KEY_ENTER,false)
 assert(g.hud.achievements==["32"])
 g.command(KEY_ENTER,true)
 g.command(KEY_ENTER,false)
 assert(g.mode=="win")
 g.muted=true
 assert(g.hud.achievements.is_empty())
 print("Victory achievements 31, 32 in order and all reward icons OK")
 for sample in [[19,16,"c蘑菇.png",19],[20,17,"c蜂后.png",18],[34,23,"c毛玉.png",28]]:
  setup(sample[0],sample[1])
  var units=g.npcs.filter(func(a):return a[2].has_meta("story_foe"))
  assert(units.size()==1,str(sample))
  var unit=units[0]
  var sprite=unit[2].get_child(1)
  assert(sprite.is_visible_in_tree() and sprite.modulate.a>0. and unit[0]==g.goal,str(unit))
  assert(sprite.texture==g.field_sheet(sample[2]))
  var image=sprite.texture.get_image()
  var cell=image.get_size()/4
  for n in 16:
   assert(image.get_region(Rect2i(Vector2i(n%4,n/4)*cell,cell)).get_used_rect().has_area())
  b.state.variables["25"]+=1
  g.passages.refresh(g)
  assert(not unit[2].visible)
  b.state.variables["25"]-=1
  g.passages.refresh(g)
  assert(unit[2].visible)
  if sample[0]!=34:
   assert(g.passages.contact(g,unit[0],sample[0]==19))
   assert(g.mode=="battle" and b.state.troop==sample[3])
   assert(not b.clear_requested and g.test_hint_until==0 and not b.alive(b.state.foes).is_empty())
   if sample[0]==20:
    g.events.scene="test_intro"
    g.key(KEY_F1)
    assert(b.clear_requested and not b.alive(b.state.foes).is_empty())
    g.events.scene=""
    b.try_clear()
    assert(g.mode=="win" and b.alive(b.state.foes).is_empty() and not b.clear_requested)
  print("Story enemy ",sample[2]," OK")
 for suffix in ["",".auto",".bak",".chronicle"]:
  if FileAccess.file_exists(g.SAVE+suffix):DirAccess.remove_absolute(g.SAVE+suffix)
 g.music.stop()
 g.bg.stop()
 g.content.stop()
 await create_timer(.35,true,false,true).timeout
 g.queue_free()
 await process_frame
 quit()


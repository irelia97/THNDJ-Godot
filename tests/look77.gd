extends "res://tests/ring_check.gd"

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
 g.set_process_unhandled_input(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(7,6)
 g.town.place(3,47,16)
 g.mode="field"
 g.camera(true)
 await photo("shops77")
 g.town.place(3,62,33)
 g.camera(true)
 await photo("wide77")
 var grid=Control.new()
 g.hud.add_child(grid)
 var sheets=[]
 for n in ["c辉夜.png","c辉夜-幻想乡（2）.png","c妹红.png","c妹红-幻想乡.png","c妖梦.png"]:
  g.field_sheet(n)
  var pair=g.field_art.people.walk.sheets[n]
  sheets.append(pair)
  for texture in pair:
   var atlas=texture.get_image()
   for k in 16:
    var r=atlas.get_region(Rect2i(k%4*160,k/4*240,160,240)).get_used_rect()
    assert(r.has_area() and r.end.y==226)
 for d in [0,1,3]:
  var draw=func():
   grid.draw_rect(Rect2(0,0,1280,720),Color("38434f"))
   for j in 5:
    for i in 8:
     grid.draw_texture_rect_region(sheets[j][i%2],Rect2(32+160*i,144*j,96,144),Rect2(i/2*32,d*48,32,48))
  grid.draw.connect(draw)
  grid.queue_redraw()
  await photo("walk77-"+str(d))
  grid.draw.disconnect(draw)
 grid.free()
 setup(15,12)
 for id in b.members():b.set_level(id,6)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 settle_ui()
 b.ring.tab="spell"
 g.platform.skill_details=1
 var actor=b.state.team[b.state.who]
 actor.sp=0
 g.sel=1
 g.muted=false
 g.player_key(KEY_ENTER)
 assert(b.ring.warning_left>0.)
 assert(g.effect_players.any(func(x):return is_instance_valid(x) and x.get_meta("cue")=="buzzer_se"))
 g.muted=true
 await photo("sp77")
 b.ring.back()
 b.events.clear()
 b.tracks.clear()
 var mob=b.state.foes[0]
 actor.hits=[[2,10]]
 actor.element_set=[]
 actor.effects.clear()
 mob.effects.clear()
 b.ai.tape=[[100,99]]
 b.sequence(actor,[mob],null,true)
 b.ai.tape=null
 print(b.events)
 assert(b.events.size()==1 and b.events[0][2]=="MISS" and b.events[0][0]==0)
 b.elapsed=b.events[0][1]+.12
 b.update_fx(g.hud)
 await photo("miss77")
 b.hide_fx()
 b.tracks.clear()
 b.restart_numbers()
 actor.hits=[[2,100]]
 g.muted=false
 var count_cues=func():return g.effect_players.filter(func(x):return is_instance_valid(x) and x.get_meta("cue")=="enemy_collapse_se").size()
 var before=count_cues.call()
 actor.effects["28"]=1
 var full=mob.hp
 b.sequence(actor,[mob],null,true)
 b.elapsed=b.next_tick()/40.
 b.update_fx(g.hud)
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 assert(mob.hp>0 and mob.hp<full and count_cues.call()==before)
 b.tracks.clear()
 b.restart_numbers()
 mob.hp=1
 actor.effects["28"]=1
 b.sequence(actor,[mob],null,true)
 var stop=b.next_tick()/40.
 assert(mob.hp==0 and stop>b.events[0][1])
 var fatal=b.events.filter(func(e):return e[0]==0 and e[3]==0 and e[4]>0)[0]
 b.elapsed=fatal[1]-.001
 b.update_fx(g.hud)
 assert(count_cues.call()==before)
 b.elapsed=fatal[1]
 b.update_fx(g.hud)
 if DisplayServer.get_name()!="headless":
  assert(count_cues.call()==before)
  g.hud.queue_redraw()
  await RenderingServer.frame_post_draw
 assert(count_cues.call()==before+1)
 b.elapsed=stop-.001
 b.update_fx(g.hud)
 assert(b.shown_hp(0)==0 and b.foe_visible(0) and 0 not in b.collapse_queue)
 b.elapsed=stop
 b.update_fx(g.hud)
 assert(b.foe_visible(0)==b.is_boss(mob) and 0 not in b.collapse_queue)
 assert(count_cues.call()==before+1)
 g.muted=true
 print("Lethal attack OK")
 b.tracks.clear()
 g.mode="lost"
 for u in b.state.team:u.hp=0
 b.events=[[-1,1.,150,0,150,0]]
 b.elapsed=.9
 g.player_key(KEY_ENTER)
 assert(g.mode=="lost" and not b.defeat_ready())
 b.elapsed=1.7
 assert(b.defeat_ready())
 await photo("retry77")
 g.player_key(KEY_ENTER)
 assert(g.mode=="battle" and b.state.retry_count==1)
 settle_ui()
 g.mode="lost"
 g.player_key(KEY_DOWN)
 g.player_key(KEY_ENTER)
 assert(g.mode=="title")
 setup(7,6)
 var encounter=g.events.field[0]
 g.cell=encounter[0]
 g.key(KEY_ENTER)
 settle_ui()
 assert(g.events.can_escape())
 b.state.team[1].at=0
 for foe in b.state.foes:foe.at=0
 b.ring.click(b.ring.node(4))
 g.player_key(KEY_ENTER)
 assert(g.mode=="battle" and b.escaping and b.ring.busy())
 await photo("escape77")
 settle_ui()
 b.sync_escape()
 assert(g.mode=="field" and not b.escaping)
 print("Presentation OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

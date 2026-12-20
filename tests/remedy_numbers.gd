extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://remedy_numbers_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(15,12)
 b.set_level(3,22)
 b.state.bag[1]=1
 b.gain("焖烧鲤鱼",1)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 settle_ui()
 var target=b.state.team[1]
 target.hp=target.maxhp-72
 target.sp=target.maxsp-115
 b.present_remedy(b.state.team[0],target,b.db.remedies["4"])
 assert(b.events.size()==1 and b.events[0][2]==-115 and b.events[0][6]=="sp")
 assert(b.shown_hp(-2)==target.hp and target.sp==target.maxsp)
 var impact=b.events[0][1]
 b.elapsed=impact-.001
 assert(b.shown_unit(-2).sp==target.maxsp-115)
 g.muted=false
 b.update_fx(g.hud)
 assert(b.remedy_cue=="item_recover")
 b.elapsed=impact
 b.update_fx(g.hud)
 assert(b.remedy_cue=="")
 if "--test-sound" in OS.get_cmdline_user_args():
  assert(g.effect_players.any(func(c):return is_instance_valid(c) and c.playing and c.get_meta("cue")=="item_recover"))
 g.muted=true
 assert(b.shown_unit(-2).sp==target.maxsp)
 b.restart_numbers()
 b.tracks.clear()
 b.present_remedy(b.state.team[0],target,b.db.remedies["4"])
 assert(b.events.is_empty())
 target.sp-=126
 settle_ui()
 g.player_key(KEY_I)
 b.cursor=b.remedies().find_custom(func(r):return r[0].id==103)
 assert(b.cursor>=0)
 g.player_key(KEY_ENTER)
 b.recipient=1
 g.player_key(KEY_ENTER)
 assert(b.events.size()>=2 and b.events[0][2]==-72 and b.events[1][2]==-126)
 assert(b.events[1][6]=="sp" and b.events[0][1]==b.events[1][1])
 b.elapsed=b.events[0][1]+.25
 assert(b.shown_hp(-2)==target.maxhp)
 b.update_fx(g.hud)
 await photo("remedy-numbers")
 print("Spirit and health numbers OK")
 settle_ui()
 b.state.who=0
 var actor=b.state.team[0]
 b.ring.choose(2)
 var cost=b.cost(b.db.skills[str(int(actor.skills[0]))],actor)
 actor.sp=cost
 assert(not b.ring.insufficient())
 g.platform.skill_details=0
 await photo("spell-cost")
 actor.sp=0
 assert(b.ring.insufficient())
 g.platform.skill_details=1
 await photo("spell-gray")
 if DisplayServer.get_name()!="headless":assert(not g.hud.gray_icons.is_empty())
 actor.sp=actor.maxsp
 assert(not b.ring.insufficient())
 print("Spell cost boundary OK")
 b.restart_numbers()
 var unit=b.state.team[0]
 unit.effects["25"]=1
 var original_hp=unit.hp
 b.stage_view(unit,1.,b.view_of(unit))
 unit.hp=0
 b.knocked_out(unit)
 b.events.append([-1,1.,original_hp,0,original_hp,1])
 b.resolve_revivals()
 b.elapsed=.999
 assert(b.shown_hp(-1)==original_hp and b.shown_unit(-1).effects.has("25"))
 b.elapsed=1.
 assert(b.shown_hp(-1)==unit.maxhp and not b.shown_unit(-1).effects.has("25"))
 assert(b.ring.display_row(b.ring.snapshot())[0][2] and not -1 in b.collapse_queue)
 print("Revival and state display OK")
 b.restart_numbers()
 unit.effects["309"]=1
 unit.maxsp=20000
 var foe=b.state.foes[0]
 foe.hp=1
 b.stage_view(unit,1.5,b.view_of(unit))
 unit.hp=0
 b.knocked_out(unit)
 assert(foe.hp==0 and b.shown_hp(0)==1)
 g.muted=false
 b.elapsed=1.499
 b.sync_collapses()
 assert(0 in b.collapse_queue and -1 in b.collapse_queue)
 b.elapsed=1.5
 b.sync_collapses()
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 assert(b.shown_hp(0)==0 and b.collapse_queue.is_empty())
 if "--test-sound" in OS.get_cmdline_user_args():
  for key in ["enemy_collapse_se","actor_collapse_se"]:
   assert(g.effect_players.any(func(c):return is_instance_valid(c) and c.playing and c.get_meta("cue")==key))
 print("Retaliation sync OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

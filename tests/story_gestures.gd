extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://gesture_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 g.intro.begin()
 g.intro.hold_skip(true,1.1)
 g.intro.hold_skip(false,.01)
 g.intro.hold_skip(true,1.1)
 g.intro._process(2.)
 if g.cut.active:g.cut.tick(4.)
 g.actions.finish()
 assert(b.state.dialogue_log[0][2].begins_with("我沉睡了很久"))
 assert(b.state.dialogue_log[1][1]=="intro/1")
 g.dialogue.sync(g)
 while g.mode!="battle":
  if g.mode=="pick":g.key(KEY_ENTER)
  elif g.mode=="talk":g.key(KEY_X)
  else:
   print(g.mode)
   break
  g.dialogue.sync(g)
 var log_entries=b.state.dialogue_log
 assert(log_entries[2][2]=="…………" and log_entries[6][2]=="头……头好痛……")
 assert(log_entries[14][3].size()==3 and log_entries[14][4]==0)
 print("Opening log OK ",log_entries.size())
 g.events.scene=""
 b.start_clock()
 settle_ui()
 for a in b.state.team:
  a.casting={"rate":1}
  a.rt=1
  a.rtp=200
 b.state.flags["26"]=1
 g.events.show_page("1-1")
 assert(g.events.scene=="1-1")
 var before=b.elapsed
 g._process(1.)
 assert(b.elapsed==before and b.state.team[1].rt==1)
 g.events.scene=""
 await photo("seal")
 for a in b.state.team:a.erase("casting")
 b.state.team[1].hp=1
 await photo("resting")
 b.victory()
 g.events.after()
 g.key(KEY_ENTER)
 g.actions.finish()
 assert(g.track.cast["17"].visible and not g.player.visible)
 g.dialogue.sync(g)
 g.dialogue.full=true
 g.camera(true)
 await photo("returned")
 g.backlog.open(g)
 g.backlog.scroll=maxi(0,g.backlog.rows.size()-13)
 await photo("history-start")
 g.backlog.scroll=g.backlog.rows.size()-36
 await photo("history-choice")
 g.backlog.visible=false
 while g.mode=="talk" and not g.cut.active:
  g.advance()
  assert(not (g.player.visible and g.track.cast.has("17") and g.track.cast["17"].visible))
 if g.cut.active:
  g.cut.tick(10.)
  g.cut.tick(10.)
 print("Forest return OK")
 setup(1,1)
 g.ix=140
 g.item=g.seq[139]
 g.fight()
 g.events.scene=""
 b.start_clock()
 settle_ui()
 b.victory()
 g.events.after()
 g.key(KEY_ENTER)
 if g.cut.enabled():
  assert(g.cut.active and g.mode=="win")
  g.cut.tick(.5)
  assert(g.cut.opening and g.cut.resume=="talk")
  g.cut.tick(.6)
  g.advance()
  assert(g.cut.active)
  g.cut.tick(.5)
  assert(g.stage==2 and g.map_id==2)
  g.cut.tick(.6)
  assert(not g.cut.active)
  print("Merchant transitions OK")
 setup(3,3)
 b.set_level(3,2)
 g.player_key(KEY_C)
 assert(g.mode=="panel")
 g.player_key(KEY_ENTER)
 await photo("status-enter")
 g.player_key(KEY_ENTER)
 g.town.seller="6"
 b.gain(g.town.goods()[1].name,1)
 g.player_key(KEY_DOWN)
 g.player_key(KEY_ENTER)
 g.player_key(KEY_DOWN)
 assert(g.kit.picking and g.kit.cursor==1)
 await photo("gear-list")
 g.open_section(3)
 g.player_key(KEY_D)
 assert(g.sys.pending[0]==1)
 await photo("constitution")
 g.player_key(KEY_A)
 assert(g.sys.pending[0]==0)
 g.open_section(4)
 assert(g.sys.rows().is_empty())
 b.state.recipes=[9]
 assert(g.sys.rows()==[g.sys.db.recipes[9].name])
 await photo("known-craft")
 g.mode="field"
 g.player_key(KEY_F)
 assert(g.field_menu.page=="archive")
 g.open_section(8)
 # The bestiary reserves every slot and masks undiscovered names.
 assert(not g.sys.rows().is_empty() and g.sys.rows().all(func(name):return name=="？？？"))
 g.mode="field"
 g.open_section(10)
 assert(g.entries().is_empty())
 g.key(KEY_DOWN)
 b.state.titles={"2":true}
 assert(g.entries().size()==1 and g.entries()[0][0]=="2")
 print("Equipment, stats and discovery OK")
 g.mode="win"
 g.muted=false
 b.elapsed=0.
 b.result_start=1.
 b.state.result_sheet={"rows":[["a",1,25,2],["b",1,25,2]]}
 b.victory_pending=true
 b.sync_victory()
 assert(b.victory_pending)
 b.elapsed=1.
 b.sync_victory()
 b.sync_victory()
 var levels=g.effect_players.filter(func(c):return c.get_meta("cue")=="level_up")
 assert(levels.size()==1 and levels[0].stream.get_length()>1.)
 b.state.result_sheet.rows=[["a",1,25,1]]
 b.victory_pending=true
 b.sync_victory()
 assert(g.effect_players.filter(func(c):return c.get_meta("cue")=="level_up").size()==1)
 print("Level sound OK")
 for channel in g.effect_players:channel.stop()
 g.mode="field"
 setup(0,0)
 g.item=g.seq[104]
 g.fight()
 g.events.scene=""
 b.start_clock()
 settle_ui()
 var dragon=b.state.foes[0]
 g.audio(-1)
 g.battle_music_pending=true
 g.shatter()
 assert(g.effect_players.any(func(c):return c.get_meta("cue")=="mirror_break" and c.playing))
 assert(g.music.playing and not g.battle_music_pending)
 print("Shatter music OK")
 g.muted=true
 b.state.team[0].effects={"2":3,"10":5,"17":4,"12":6}
 dragon.combo_ticks=500
 var clock_before=b.ring.clock_time
 var old_row=b.ring.snapshot()
 b.advance_combo([dragon],80)
 b.ring.record(old_row,80)
 b.ring.tick(.75)
 assert(b.ring.combo_remaining()==470 and is_equal_approx(b.ring.clock_time-clock_before,.75))
 await photo("battle-clock")
 b.ring.tick(1.25)
 assert(b.ring.combo_remaining()==420)
 await photo("battle-idle")
 b.ring.begin_target()
 await photo("battle-target")
 b.ring.back()
 b.state.team[0].effects={}
 b.sequence(dragon,[b.state.team[0]],null)
 var launch=b.tracks.filter(func(t):return t.id=="103")[0]
 var impact=b.tracks.filter(func(t):return t.id=="104")[0]
 for t in [launch.at+4.,impact.at+22.]:
  b.elapsed=t/40.
  b.update_fx(g.hud)
  assert(is_equal_approx(b.slots[0].scale.x,b.foe_scale(dragon)))
  await photo("dragon-launch" if t<impact.at else "dragon-strike")
 b.tracks.clear()
 b.events.clear()
 b.elapsed=0.
 b.update_fx(g.hud)
 b.state.bag[0]=2
 b.state.team[1].hp=1
 g.player_key(KEY_I)
 b.cursor=b.remedies().find_custom(func(pair):return pair[0].id==1)
 g.player_key(KEY_ENTER)
 assert(b.ring.tab=="recipient")
 b.recipient=1
 await photo("item-field")
 g.muted=false
 b.ring.click(b.party_rect(1).get_center())
 assert(b.state.bag[0]==1 and b.state.team[1].hp>1)
 assert(b.tracks.any(func(track):return track.id=="8" and track.sound))
 print("Foe scale and field targeting OK")
 # Let the audio thread consume play requests issued in the same frame.
 await create_timer(.18,true,false,true).timeout
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
 await create_timer(.25,true,false,true).timeout
 g.queue_free()
 await create_timer(.65,true,false,true).timeout
 quit()

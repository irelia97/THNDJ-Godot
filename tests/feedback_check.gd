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
 g.mode="field"
 var eye=g.events.db.eyes["12"]
 g.town.place(12,eye[0],eye[1]+1)
 g.muted=false
 g.audio(1)
 await create_timer(.18).timeout
 assert(g.events.interact(int(eye[0]+eye[1]*g.m.w)))
 g.key(KEY_ENTER)
 assert(g.fanfare.playing and g.music.stream_paused)
 var pos=g.music.get_playback_position()
 for step in 34:g._process(.4)
 assert(g.mode=="field" and g.fanfare.playing)
 g.hold_speed(true)
 await create_timer(.33,true,false,true).timeout
 assert(g.music.stream_paused and abs(g.music.get_playback_position()-pos)<.08)
 await g.fanfare.finished
 assert(g.music.playing and not g.music.stream_paused)
 print("Recovery resume OK ",pos)
 g.play_victory()
 g.audio(2,.75)
 assert(g.fanfare.playing and not g.music.playing and g.music_position()==.75)
 g.audio(1,1.4)
 assert(not g.music.playing and g.music_position()==1.4)
 await g.fanfare.finished
 assert(g.music.playing and g.song==1 and g.held_music<0.)
 print("Victory resume OK")
 g.effect("rest_me",1.,1.,true)
 g.effect("victory",1.,1.,true)
 g.audio(-1)
 await g.fanfare.finished
 assert(not g.music.playing and g.song==-1)
 print("Replacement and stop OK")
 g.hold_speed(false)
 g.muted=true
 setup(7,6)
 g.item=g.events.field[0][1].fight.duplicate(true)
 g.item[3]=6
 g.item[4]="b室江镇树林.jpg"
 g.fight()
 g.events.scene=""
 b.start_clock()
 b.elapsed=100.
 b.ring.tick(100.)
 b.state.who=0
 var target=b.state.foes[0]
 target.hp=target.maxhp
 b.sequence(b.state.team[0],[target],null,true)
 var total=b.damage_totals.back()
 var amount=0
 for ev in b.events:
  if ev[2] is not String:amount+=maxi(0,ev[2])
 assert(total.amount==amount and amount>0)
 b.elapsed=total.at-.01
 b.tick_totals(.01)
 assert(total.age<0.)
 b.elapsed=total.at
 b.tick_totals(.01)
 b.update_fx(g.hud)
 assert(total.age==0.)
 await photo("feedback74-total")
 b.restart_numbers()
 b.tick_totals(2.)
 assert(total.age==2.)
 b.tick_totals(.2)
 await photo("feedback74-fade")
 b.tick_totals(.21)
 assert(b.damage_totals.is_empty())
 b.events=[[0,.2,14,0,5],[1,.4,24,9,33],[2,.5,"MISS",9,9],[3,.6,-30,31,1]]
 b.schedule_total(0,true,0.)
 assert(b.damage_totals.size()==1 and b.damage_totals[0].amount==38)
 b.elapsed=1.3
 b.tick_totals(.1)
 assert(b.damage_totals.front().age==0.)
 b.schedule_total(0,false,1.7)
 b.elapsed=1.69
 b.tick_totals(.39)
 assert(b.damage_totals.size()==1)
 b.elapsed=1.7
 b.tick_totals(.01)
 assert(b.damage_totals.is_empty())
 b.events.append([-1,.7,41,20,61])
 b.schedule_total(0,true,0.)
 assert(b.damage_totals.back().amount==38)
 b.tick_totals(.1)
 b.schedule_total(1,true,1.7)
 assert(b.damage_totals.size()==1 and b.damage_totals.front().amount==24)
 b.schedule_total(2,true,1.7)
 assert(b.damage_totals.is_empty())
 b.sequence(target,[b.state.team[0]],null)
 assert(b.damage_totals.is_empty())
 print("Enemy, next attack, miss and queued cutoff OK")
 b.restart_numbers()
 b.party_hits.clear()
 target.hp=target.maxhp
 target.combo_ticks=500
 b.events=[[0,.1,10,90,100],[0,.2,10,80,90]]
 b.schedule_total(0,true,0.)
 assert(b.damage_totals.back().hits==2)
 b.advance_combo([target],499)
 b.state.who=1
 b.schedule_total(1,true,0.)
 assert(b.damage_totals.back().hits==3)
 b.advance_combo([target],1)
 b.schedule_total(1,true,0.)
 assert(b.damage_totals.back().hits==1)
 print("Total OK ",amount)
 g.queue_free()
 await process_frame
 await create_timer(.4).timeout
 quit()

extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://travel_review_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(1,0)
 g.cell=int(38+9*g.m.w)
 g.player.position=g.at(g.cell)
 for i in 12:
  g.advance()
  g.actions.finish()
 g.player.position=g.at(int(38+9*g.m.w))
 g.actions.pan=Vector2.ZERO
 g.camera(true)

 g.dialogue.sync(g)
 g.dialogue.full=true
 assert(g.ix==12)
 assert(g.track.cast["16"].get_child(1).texture==g.field_art.people.sheet("c香霖子.png",true))
 var sheet=g.track.cast["16"].get_child(1).texture.get_image()
 assert(sheet.save_png("res://verification/reports/merchant-directions.png")==OK)
 await photo("merchant-first")
 g.ix=139
 g.advance()
 assert(g.mode=="battle")
 g.events.scene=""
 b.start_clock()
 settle_ui()
 var foe=b.state.foes[0]
 assert(b.opponents.handles(foe))
 for i in 12:assert(b.opponents.tile(2,i)!=null)
 assert(b.opponents.guard_index(b,foe,false,0)==b.opponents.COWER)
 await photo("merchant-cower")
 b.stationary.append([foe,b.elapsed*40.])
 assert(b.opponents.guard_index(b,foe,false,0)==3)
 b.stationary.pop_back()
 assert(b.opponents.guard_index(b,foe,false,0)==b.opponents.COWER)
 assert(b.opponents.guard_index(b,foe,true,0) in [7,b.opponents.RECOIL])
 assert(b.opponents.guard_index(b,foe,false,0)==b.opponents.COWER)
 foe.effects["4"]=3
 await photo("merchant-blind")
 var fire="fx_m魔法-火-中-001.wav"
 print("Source loop mode ",g.content.audio(fire).loop_mode)
 var stream=b.cue_stream(fire)
 assert(stream.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 var count=g.hud.get_child_count()
 for pitch in [70.9,85.72,100.16]:
  b.play_cue(g.hud,{"id":"465"},{"volume":1.,"pitch":1.},[0,fire,pitch,54],0)
 assert(g.hud.get_child_count()==count+3)
 await create_timer(stream.get_length()/.709+.45).timeout
 assert(g.hud.get_child_count()==count)
 print("Three flight sounds released at ",stream.get_length()/.709+.45)
 setup(2,2)
 var reveals=0
 for stage in g.track.db:
  for key in stage[0]:
   var name=stage[0][key]
   assert(g.artwork(name)==g.tex(name) and g.hd.has(name))
   reveals+=1
 print("Original reveal events ",reveals)
 for key in ["1","6"]:
  g.track.begin_reveal(g.track.db[2][0][key])
  g.track.timer=g.track.duration()*.5
  await photo("change-"+key)
 for id in g.gallery:
  var page=g.hud.portraits.portrait(g,id)
  assert(page[0].get_width()>=650 and page[0].get_height()>=780)
  assert(page[0]==g.hud.portraits.portrait(g,id)[0])
 b.state.gallery={"001":1}
 g.mode="gallery"
 g.page=0
 await photo("gallery-first")
 g.mode="field"
 g.field_menu.open(g,true)
 g.field_menu.cursor=4
 await photo("archive-footer")
 g.field_menu.close(g)
 b.set_level(3,17)
 g.open_section(2)
 g.sys.index=b.stats(0).skills.find(1)
 assert(g.sys.index>=0)
 await photo("fire-icon")
 print("Travel review OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

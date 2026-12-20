extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://flight_check_"+str(Time.get_ticks_usec())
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
 setup(0,0)
 while g.ix<104:
  g.advance()
  if g.mode=="pick":
   g.actions.finish()
   var count=g.item[1].size()
   var skin=g.hud.skin
   assert(is_equal_approx((skin.choice_rect(count,0,true).position.y+skin.choice_rect(count,count-1,false).end.y)/2.,360.))
   for i in count:assert(skin.choice_at(skin.choice_rect(count,i,false).get_center(),count,0)==i)
   assert(skin.choice_at(Vector2.ZERO,count,0)==-1)
   if count==3:await photo("opening-choice")
   g.answers[str(int(g.item[2]))]=0
  if g.ix==100:
   var route=g.actions.clips.filter(func(c):return c[0]=="19")
   var last=route.back()
   for part in [.6,.8,.95]:
    g.actions.elapsed=lerpf(route[0][1],last[1]+last[2],part)
    g.clock=g.actions.elapsed/g.actions.fps
    g.actions.sample()
    var dragon=g.track.cast["19"].get_child(1)
    assert(dragon.frame>=12 and dragon.position.y>2.5)
    g.camera(true)
    await photo("opening-approach"+str(int(part*100)))
  g.actions.finish()
  if g.ix==101:
   g.camera(true)
   g.dialogue.sync(g)
   g.dialogue.full=true
   var node=g.track.cast["19"]
   var sprite=node.get_child(1)
   var pos=node.position
   var frames={}
   for i in 6:
    g.clock=i*1.05/6.+.01
    g.actions.tick(.01)
    assert(node.position==pos and node.visible and sprite.position.y>2.5)
    frames[sprite.frame]=true
    if i<4:await photo("opening-wing"+str(i))
   assert(frames.size()==4)
 g.advance()
 assert(g.mode=="battle")
 g.events.scene="1-0"
 g.events.line=6
 await photo("opening-battle-choice")
 var menu=g.events.db.dialogue[g.events.scene][g.events.line][1]
 assert(g.story_choice_click(Vector2(100,585)) and g.events.line==6)
 assert(g.story_choice_click(g.hud.skin.choice_rect(menu.size(),1,false).get_center()))
 assert(g.events.choice==1)
 g.events.scene=""
 b.start_clock()
 settle_ui()
 assert(b.foe_height(b.state.foes[0])==346.)
 for i in [0,3]:
  g.clock=i*1.05/6.
  await photo("opening-dragon"+str(i))
 setup(3,4)
 g.mode="field"
 g.camera(true)
 await photo("opening-map")
 assert(g.sys.minimap_visible)
 g.player_key(KEY_M)
 assert(not g.sys.minimap_visible)
 g.player_key(KEY_M)
 assert(g.sys.minimap_visible)
 setup(15,12)
 g.mode="field"
 g.camera(true)
 assert(b.members().size()==3)
 await photo("opening-party3")
 print("Opening flight, story choices and minimap OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

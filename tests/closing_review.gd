extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://closing_review_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(28,21)
 assert(g.field_sheet("c暗影之眼.png").get_width()==160)
 g.ix=75
 assert(g.cinema.begin(g))
 for t in 1400:
  g.cinema.tick(.05)
  if g.cinema.current==427 and g.cinema.delay<.84:break
 assert(g.cinema.current==427 and g.cinema.pics[1][0]==g.cinema.sakura)
 await photo("sakura-poem")
 g.cinema.reset()
 setup(29,21)
 g.town.place(21,9,16,8)
 if g.ix==0:g.advance()
 for i in range(1,40):
  if i>1:g.advance()
  assert(g.ix==i)
  if i==39:
   g.actions.tick(.24)
   assert(not g.track.cast["4"].visible)
   g.actions.tick(.02)
   assert(g.track.cast["4"].visible and g.track.cast["4"].get_child(1).modulate.a<1.)
  g.actions.finish()
  if i in [37,38]:assert(not g.track.cast.has("4") or not g.track.cast["4"].visible)
  if i==39:assert(g.track.cast["4"].visible)
  if i<=3:assert(g.track.cast["2"].get_node("Futon").visible)
  if i==4:assert(g.track.cast["2"].get_child(1).visible and not g.track.cast["2"].get_node("Futon").visible)
  if i in [1,3,4,37,39]:
   g.camera(true)
   g.dialogue.sync(g)
   g.dialogue.tick(g,5.)
   await photo("rest-"+str(i))
 print("Futon and offstage speaker OK")
 setup(30,21)
 g.town.place(29,19,37,8)
 if g.ix==0:g.advance()
 assert(g.mode=="talk" and g.ix==1 and not g.actions.waiting())
 assert(not g.actions.clips.any(func(c):return c[0]=="camera"))
 g.dialogue.sync(g)
 g.dialogue.tick(g,.2)
 g.camera(true)
 await photo("island-arrive")
 print("Island opening OK ",g.actions.barrier)
 setup(15,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 settle_ui()
 b.state.team[2].guard=true
 b.state.team[0].casting={"command":2,"skill_id":2,"rate":10}
 b.state.team[0].rt=10
 b.state.team[0].rtp=20
 assert(b.stance(b.state.team[0],10,0)==1 and b.stance(b.state.team[2],10,2)==2)
 await photo("seal-and-parry")
 print("Seal and parry OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

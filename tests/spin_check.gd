extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://spin_check_"+str(Time.get_ticks_usec())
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
 for stage in [14,0]:
  setup(stage,{0:0,1:0,14:13,15:13,28:21}[stage])
  if stage<2:
   g.advance(true)
   for step in 12:
    if g.mode=="battle":break
    if g.mode=="pick":g.key(KEY_ENTER)
    elif g.mode=="reveal":g.key(KEY_X)
    else:g.advance(true)
  else:
   var fights=g.seq.filter(func(x):return x[0]=="fight")
   if stage==14 and fights.is_empty():fights=g.route[15][4].filter(func(x):return x[0]=="fight")
   g.item=fights[0].duplicate(true)
   if stage==14:g.item[3]=16
   g.fight()
  assert(g.mode=="battle")
  g.events.scene=""
  b.start_clock()
  settle_ui()
  b.ring.steps.clear()
  for a in b.state.team:
   a.erase("casting")
   a.guard=true
   assert(b.stance(a,a.hp)==2)
  root.content_scale_size=Vector2i(1280,720)
  root.size=Vector2i(2560,1440)
  for i in 24:
   g.idle_seconds=i/32.4
   await capture_frame("spin",stage,i,1)
  for phase in ["win","lost","battle"]:
   g.mode=phase
   var previous=g.idle_seconds
   g._process(.05)
   assert(g.idle_seconds>previous)
   assert(b.stance(b.state.team[1],b.shown_hp(-2),1)==2)
  for a in b.state.team:a.guard=false
  b.ring.reset(g)
  b.events.clear()
  b.tracks.clear()
  b.elapsed=0.
  var spell=b.db.skills["1"]
  var a=b.state.team[0]
  b.state.who=0
  b.sequence(a,b.skill_targets(a,spell,b.state.foes[0]),spell,true)
  for t in [10,39,52,68,74,86,104,157,162,164,166,169,173,176,181,189]:
   b.elapsed=(b.tracks[0].light.start+t)/40.
   b.update_fx(g.hud)
   await capture_frame("seal",stage,t,0)
  if stage==14:
   b.restart_numbers()
   b.tracks.clear()
   b.sequence(a,[b.state.foes[0]],b.db.skills["2"],true)
   var end=b.tracks.filter(func(tr):return tr.has("finish_at"))[0]
   b.elapsed=(end.finish_at+3.)/40.
   b.update_fx(g.hud)
   await capture_frame("fold",stage,0,0)
   b.restart_numbers()
   b.tracks.clear()
   var mob=b.state.foes[0]
   mob.casting={"kind":1,"skill_id":301,"target_slot":0}
   b.ai.run(b,mob)
   b.elapsed=(b.tracks[0].title[0]+6.)/40.
   b.update_fx(g.hud)
   await capture_frame("enemy",stage,0,0)
 print("Spin and seal OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

func capture_frame(label,stage,i,slot):
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var p=b.party_rect(slot)
 var region=Rect2i(Vector2i(Vector2(p.get_center().x,p.end.y)*2)-Vector2i(270,460),Vector2i(480,500))
 var screen=root.get_texture().get_image()
 if i in [164,169,176] or label in ["fold","enemy"]:
  screen.resize(1280,720,Image.INTERPOLATE_LANCZOS)
  assert(screen.save_png("res://verification/reports/full-%s%d-%02d.png"%[label,stage,i])==OK)
 var img=root.get_texture().get_image().get_region(region)
 assert(img.save_png("res://verification/reports/%s%d-%02d.png"%[label,stage,i])==OK)

extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://island_test_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 for branch in [1,0]:
  setup(30,21)
  g.town.place(29,19,37,8)
  b.state.flags["51"]=branch
  b.state.variables["41"]=15 if branch else 0
  if g.curtain.visible:
   assert(not g.sys.show_minimap())
   g.clear_curtain()
  assert(g.sys.show_minimap(),str([g.mode,g.cut.active,g.cinema.active,g.cinema.mask.visible,g.curtain.visible,g.chapter.visible,g.actions.barrier,g.events.switching]))
  if branch and DisplayServer.get_name()!="headless":
   g.hud.queue_redraw()
   await process_frame
   await RenderingServer.frame_post_draw
   assert(g.hud.drew_minimap)
   var before=root.get_texture().get_image()
   var captured=g.transition_frame()
   var rect=Rect2i(Vector2(1090,30)*Vector2(before.get_size())/Vector2(1280,720),Vector2(160,160)*Vector2(before.get_size())/Vector2(1280,720))
   assert(before.get_region(rect).get_data()!=captured.get_region(rect).get_data())
   g.cut.active=true
   assert(not g.sys.show_minimap())
   g.cut.active=false
   assert(g.sys.show_minimap())
  g.advance()
  assert(g.ix==1 and not g.actions.waiting())
  var report=false
  var exit_seen=false
  var second_exit=false
  for n in 300:
   if g.cinema.active:
    for frame in 4000:
     assert(not g.sys.show_minimap())
     if not g.cinema.score.is_empty() and not report:
      report=true
      if branch:
       await photo("island-score")
       # A stale event page can leave a visible node with an empty sprite.
       g.track.cast["4"].get_child(1).texture=null
       g.track.cast["4"].hide()
     g._process(.05*Engine.time_scale)
     if g.cinema.current in [818,820]:
      var ghost=g.track.cast["4"]
      assert(ghost.is_visible_in_tree()==bool(branch))
      if branch:assert(ghost.get_child(1).texture!=null and ghost.get_child(1).modulate.a==1.)
     if not g.cinema.active:break
   if g.ix==236 and g.mode=="crossing":break
   if g.mode=="gallery":
    g.advance()
    continue
   assert(g.mode=="talk",str([g.mode,g.ix,g.cinema.current]))
   var cast=g.track.cast
   var idx=g.ix-1
   if idx==175:
    assert(not g.player.visible and cast["5"].visible)
    assert(cast["5"].position.distance_to(g.player.position)<.01)
   if idx==166:assert(report and g.actions.barrier<=70.)
   for frame in 800:
    if not g.actions.waiting() and g.actions.clips.is_empty():break
    g.actions.tick(.025)
    if idx>=175:assert(not g.player.visible)
    if idx==175 and cast["5"].visible and cast["5"].position.z>49:exit_seen=true
    if idx in [187,211] and cast["3"].visible and cast["3"].position.z>49:second_exit=true
   assert(not g.actions.waiting(),"blocked "+str(idx))
   if idx>=175:assert(not cast["5"].visible and not g.player.visible)
   if idx>=134:assert(cast["2"].visible==(branch==1))
   assert(cast["4"].visible==(branch==1 and idx>=39))
   if branch and idx>=39:
    var spirit=cast["4"].get_child(1)
    assert(spirit.is_visible_in_tree() and spirit.modulate.a==1. and spirit.texture!=null)
    if idx in [166,167,178]:
     g.dialogue.sync(g)
     g.dialogue.tick(g,5.)
     await photo("live-island-"+str(idx))
    if idx in [44,178,195]:
     # Re-enter a dialogue with the entrance already consumed and a stale pose.
     var saved=g.actions.snapshot()
     saved[0]["4"][5]=0
     g.actions.restore(saved)
     assert(not cast["4"].visible)
     g.track.frame()
     assert(cast["4"].visible and spirit.modulate.a==1. and cast["4"].position==Vector3(18.5,0,34.5))
     g.until=0
     g.camera(true)
     g.dialogue.sync(g)
     g.dialogue.tick(g,5.)
     await photo("island-yuyuko-"+str(idx))
   if idx>=175:assert(cast["3"].visible==(idx<(187 if branch else 211)))
   if idx in [186,210]:
    g.until=0
    g.dialogue.sync(g)
    g.dialogue.tick(g,5.)
    await photo("island-exit-"+str(branch))
   if idx==235:assert(not branch)
   g.advance()
  assert(not g.sys.show_minimap())
  g.cut.active=false
  g.cut.hide()
  print("Island ",branch," ",g.ix," ",report," ",exit_seen," ",second_exit)
  assert(g.ix==236 and report and exit_seen and second_exit)
 g.queue_free()
 await create_timer(.5).timeout
 quit()

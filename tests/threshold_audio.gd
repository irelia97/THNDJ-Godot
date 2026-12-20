extends "res://tests/chapter_audio.gd"
# Run with -- --test-sound --test-doors
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://threshold_"+str(Time.get_ticks_usec())
 root.add_child(g)
 g.set_process(false)
 g.muted=false
 g.title.hide()
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"ChapterProbe")
 AudioServer.add_bus_effect(bus,capture)
 for setup in [[7,6,0],[34,24,1]]:
  g.combat.reset()
  g.town.init_state()
  g.combat.state.variables={"25":setup[1],"41":0}
  g.combat.state.flags["3"]=1
  g.enter(setup[0])
  g.mode="field"
  g.combat.state.flags["2"]=setup[2]
  for inside in [7,10,4,6,8,17,18,19]:
   var outside=3 if inside<17 else 5
   var cue="curtain_lift" if inside in [7,4,6,8,18] else "door_open"
   g.town.place(outside,10,14)
   for dest in [inside,outside]:
    var gate=g.town.exits.find_custom(func(a):return a[1][2]==dest)
    var tag="%s %s to %s %s"%[setup[1],g.map_id,dest,cue]
    assert(gate>=0,tag)
    g.town.through(gate)
    assert(g.cut.active and g.effect_players.size()>0,tag)
    var channel=g.effect_players.back()
    assert(channel.get_meta("cue")==cue,tag)
    if inside in [7,10]:await listen(channel,tag)
    else:
     assert(channel.playing and channel.stream,tag)
     channel.stop()
    channel.queue_free()
    for i in 20:
     if g.cut.active:g.cut.tick(.2)
    assert(g.map_id==dest,tag)
    await process_frame
 print("Threshold sounds OK ",checked.size())
 # First chapter surprise (56) and M calling the party (52) have their own RGSS cues.
 for case in [["002/17/1",49,false,"se_008-System08"],["010/19/1",9,true,"se_015-Jump01"]]:
  g.actions.reset()
  g.actions.dialogue_reactions(case[0],case[1],case[2])
  assert(g.actions.emotes.size()==1)
  g.actions.tick(.45)
  var player=g.effect_players.back()
  assert(player.get_meta("cue")==case[3])
  await listen(player,case[3])
  g.actions.tick(2.)
  assert(g.actions.elapsed>40.)
 g.player.get_child(1).frame=12
 g.party[1].get_child(1).frame=4
 g.train.face_leader(g)
 assert(g.party[1].get_child(1).frame==12 and g.train.trail[1][1]==3)
 print("Original reactions and facing OK")
 quit()

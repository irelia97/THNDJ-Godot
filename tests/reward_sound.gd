extends "res://tests/network_shop.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://reward-audio-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 g.town.place(30,14,32,8)
 open_pc(0)
 g.combat.state.gold=5000
 g.town.cursor=g.kit.wares().find_custom(func(r):return r.id==194)
 next()
 next()
 next(KEY_ESCAPE)
 until("pick")
 g.sel=0
 var capture=AudioEffectCapture.new()
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"Rewards")
 AudioServer.add_bus_effect(bus,capture)
 g.muted=false
 var seen=[]
 for step in 80:
  if g.mode=="field":break
  var previous=g.effect_players.duplicate()
  next()
  for player in g.effect_players:
   if player in previous or not is_instance_valid(player):continue
   var cue=player.get_meta("cue")
   if cue not in ["event_loss","event_gain"]:continue
   seen.append(cue)
   assert(player.playing)
   player.bus="Rewards"
   capture.clear_buffer()
   var peak=0.
   for tick in 20:
    await create_timer(.025).timeout
    for frame in capture.get_buffer(capture.get_frames_available()):
     peak=maxf(peak,frame.length())
    if peak>.001:break
   print("PCM ",cue," ",peak," card ",g.kit.count("特别的存储卡 -b"))
   assert(peak>.001)
  await process_frame
 assert(seen==["event_loss","event_gain"],str(seen))
 assert(g.kit.count("特别的存储卡 -b")==1)
 for code in range(125,129):
  await process_frame
  var key=str(code-115)
  g.combat.state.flags[key]=1
  var prev=g.effect_players.duplicate()
  g.event_sound(code,1)
  g.combat.state.flags[key]=0
  g.muted=true
  g.event_sound(code,1)
  g.muted=false
  g.event_sound(code,1,true)
  g.event_sound(code,0)
  assert(g.effect_players==prev)
  g.event_sound(code,1)
  assert(g.effect_players.back().get_meta("cue")=="event_gain")
  var first=g.effect_players.back()
  g.event_sound(code,1)
  assert(g.effect_players.back()==first)
  g.event_sound(code,-1)
  assert(g.effect_players.back().get_meta("cue")=="event_loss")
 var prev_task=g.effect_players.duplicate()
 g.combat.state.flags["999"]=1
 g.accept_task("test1")
 g.combat.state.flags["999"]=0
 g.accept_task("test2",true)
 g.accept_task("test1")
 assert(g.effect_players==prev_task)
 g.accept_task("test3")
 assert(g.effect_players.back().get_meta("cue")=="se_008-System08")
 # Two mutually exclusive branches each show the journal before and after the grant.
 for choice in 2:
  g.enter(g.route.find_custom(func(r):return r[5]=="003/34/1"),true)
  var task=str(4+choice)
  g.combat.state.tasks=[]
  g.combat.state.history={}
  g.answers["174"]=choice
  g.ix=[42,34][choice]
  assert(not g.commands() and g.combat.state.tasks.is_empty())
  g.ix=[34,42][choice]
  assert(g.commands() and g.mode=="task_intro" and g.combat.state.tasks.is_empty())
  assert(g.commands() and g.mode=="task_intro" and g.combat.state.tasks==[task])
  assert(not g.commands() and g.combat.state.tasks==[task])
 print("Reward sounds OK")
 quit()

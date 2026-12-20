extends SceneTree

var capture=AudioEffectCapture.new()
var checked={}
var g
func _initialize():
 run.call_deferred()

func listen(player,label):
 assert(player.stream and player.playing,label)
 player.bus="ChapterProbe"
 await create_timer(.04).timeout
 capture.clear_buffer()
 var peak=0.
 for i in 32:
  await create_timer(.05).timeout
  for frame in capture.get_buffer(capture.get_frames_available()):
   peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
  if peak>.0001:break
 print("PCM ",label," pitch ",player.pitch_scale," peak ",peak)
 assert(peak>.0001,label)
 checked[label]=true
 player.stop()
 player.bus="Master"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://audio-test.json"
 root.add_child(g)
 g.set_process(false)
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 g.muted=false
 var bus=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"ChapterProbe")
 AudioServer.add_bus_effect(bus,capture)
 assert(g.map_id==29 and g.song==20 and g.ambience<0)
 g.audio(-1)
 g.audio(20)
 await listen(g.music,"029 music box")
 for id in [1,7,9,360,362,363,364]+g.second.songs.values():
  g.audio(id)
  assert(g.music.stream.loop)
  await listen(g.music,g.media.audio.tracks[str(int(id))].file)
 for id in [8,11,361,365,366,367,368]:
  g.ambient(id)
  assert(g.bg.stream.loop)
  await listen(g.bg,g.media.audio.tracks[str(id)].file)
 g.audio(-1)
 g.ambient(-1)
 for row in [[3,1,11,1.],[10,1,-1,1.],[20,1,-1,1.],[11,2,367,.75],[15,2,367,.7],[24,1,368,.9]]:
  g.town.place(row[0],1,1)
  assert(g.song==row[1] and g.ambience==row[2] and is_equal_approx(g.ambient_gain,row[3]),str(row))
 g.town.place(30,10,20,8)
 for x in [10,19]:
  var cell=x+19*int(g.m.w)
  g.combat.state.self_switches["030/%d/A"%(1 if x==10 else 2)]=0
  for pitch in [1.,.84]:
   assert(g.passages.door(g,cell))
   var cloth=g.effect_players.back()
   assert(cloth.get_meta("cue")=="curtain_lift" and is_equal_approx(cloth.pitch_scale,pitch))
   await listen(cloth,"Curtain %d %s"%[x,pitch])
 g.combat.state.variables["25"]=25
 g.town.place(36,35,28,8)
 assert(g.song==360 and g.ambience==361)
 assert(is_equal_approx(g.music.pitch_scale,.9))
 for letter in ["A","B","C"]:
  assert(g.events.interact(35+27*int(g.m.w)) and g.mode=="recovery")
  g.events.recover(true)
  assert(g.effect_players.back().get_meta("cue")=="rest_me")
  for step in 80:
   if g.mode=="field":break
   g._process(.1)
  assert(g.mode=="field" and g.combat.state.self_switches["036/32/"+letter]==1)
 assert(g.events.interact(35+27*int(g.m.w)) and g.mode=="field")
 g.combat.state.variables["25"]=39
 g.town.place(36,13,39,8)
 assert(g.npcs.any(func(n):return n[2].visible and n[2].has_node("Prism")))
 print("Home curtains, desert recovery and return crystal OK")
 var effects=g.second.sound.fx.keys()+["me_011-Item02","rest_me","me_015-Mystery01","me_013-Gag02","me_002-Victory02","se_028-Door05","ch2_mirror","ruin_trap","room_mirror","rescue_blast","se_067-Animal02","chapter"]
 for key in g.media.audio.effects:
  if key.begins_with("pc-"):effects.append(key)
 for key in effects:
  var p=g.effect(key)
  assert(is_instance_valid(p),key)
  await listen(p,key)
  p.queue_free()
 g.combat.state.variables["25"]=36
 g.town.place(60,3,3)
 g.second.start("060/85/1")
 assert(g.mode=="trap")
 g._process(.03)
 assert(g.actions.sound.stream!=null)
 await listen(g.actions.sound,"060/85/1 switch before transfer")
 for i in 20:
  if g.mode!="trap":break
  g._process(.05)
 assert(g.map_id==54)
 g.town.place(64,3,3)
 g.second.start("064/16/1")
 var earth=g.effect_players.back()
 assert(earth.get_meta("cue")=="se_130-Earth02")
 await listen(earth,"064/16/1 Earth02")
 g.audio(360)
 var me=g.effect("me_淡入",1.,1.,true)
 assert(g.music.stream_paused)
 await me.finished
 await process_frame
 assert(g.music.playing and not g.music.stream_paused)
 var battles=0
 for troop in range(29,52)+[211]:
  g.item=["fight",null,null,troop]
  g.start_battle_music()
  var cue=g.second.sound.battle.get(str(troop),[])
  if cue.is_empty():
   assert(g.song==-1 and not g.music.playing)
  else:
   var song_id=362 if troop<35 else g.second.songs[cue[0]]
   assert(g.song==song_id and g.music.playing and g.music.stream.loop,str(troop))
   assert(is_equal_approx(g.music_gain,cue[1]/100.) and is_equal_approx(g.music.pitch_scale,cue[2]/100.))
  var bed={34:8,51:365}.get(troop,-1)
  assert(g.ambience==bed and g.bg.playing==(bed>=0))
  battles+=1
 print("Battle audio routing OK ",battles)
 print("Chapter audio PCM OK ",checked.size())
 g.queue_free()
 await process_frame
 AudioServer.remove_bus(bus)
 quit()

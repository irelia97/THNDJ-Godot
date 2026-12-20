extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://music_check_"+str(Time.get_ticks_usec())
 root.add_child(g)
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 b=g.combat
 setup(10,9)
 g.muted=false
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0].duplicate()
 assert(int(g.item[3])==15)
 g.audio(2)
 g.fight()
 assert(g.song==22 and g.music.playing and g.ambience==-1)
 var vol=g.music.volume_db
 g.toggle_audio()
 g.toggle_audio()
 assert(is_equal_approx(vol,g.music.volume_db))
 g.mode="win"
 g.events.outcome="escape"
 g.key(KEY_ENTER)
 assert(g.song==2 and g.music.playing)
 var expected={1:4,2:8,15:22,16:3,17:16,18:18,19:4,20:18,27:17,28:19,118:18,210:23}
 g.item=["fight","","",0]
 for key in b.db.groups:
  var id=int(key)
  g.item[3]=id
  if id in [34,51,211] or g.second.sound.battle.has(key):
   g.start_battle_music()
   if id in [34,51,211]:
    assert(not g.music.playing and g.song==-1,key)
    assert(g.ambience=={34:8,51:365,211:-1}[id],key)
    if id!=211:assert(g.bg.playing and g.bg.stream.loop)
   else:
    var source=g.second.sound.battle[key]
    var file=g.second.db.songs[source[0]][0]
    assert(g.music.playing and g.music.stream.loop and g.ambience==-1,key)
    assert(is_equal_approx(g.music.pitch_scale,source[2]/100.),key)
    assert(absf(g.music.volume_db-(-15.+linear_to_db(source[1]/100.)))<.001,key)
    assert(g.music.stream.data==FileAccess.get_file_as_bytes("res://assets/"+file),key)
   continue
  var bed=id in [2,17] or (id>=21 and id<=26)
  var track=expected.get(id,24 if bed else 4)
  g.start_battle_music()
  var channel=g.bg if bed else g.music
  assert(channel.playing and channel.stream.loop and is_equal_approx(channel.pitch_scale,1.),key)
  assert(not (g.music if bed else g.bg).playing,key)
  assert((g.ambience if bed else g.song)==track,key)
  assert(channel.stream.data==FileAccess.get_file_as_bytes("res://assets/%d.mp3"%track),key)
  var gain=.8 if id==15 else .9 if track in [4,24] or id==18 else 1.
  assert(absf(channel.volume_db-(-15.+linear_to_db(gain)))<.001,key)
  var stream=channel.stream
  g.start_battle_music()
  assert(channel.stream==stream and absf(channel.volume_db-(-15.+linear_to_db(gain)))<.001,key)
 g.audio(20)
 g.ambient(361)
 g.second.sound_commands("067/2/1",22,true)
 g.audio(-1)
 g.second.sound_commands("067/2/1",23,true)
 assert(g.ambience==-1)
 g.second.sound_commands("067/2/1",35,true)
 assert(g.bg.playing and g.ambience==8)
 g.second.sound_commands("067/2/1",117,true)
 assert(g.ambience==361 and g.song==20)
 g.second.sound_commands("065/2/1",1,true)
 assert(is_equal_approx(g.ambient_gain,.8))
 g.second.sound_commands("072/1/1",1,true)
 assert(g.bg.playing and g.ambience==365)
 g.item[3]=51
 var song=g.bg.stream
 g.start_battle_music()
 assert(g.bg.stream==song and g.song==-1)
 print("Battle music OK ",b.db.groups.size()," groups")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 g.queue_free()
 await create_timer(.4).timeout
 quit()

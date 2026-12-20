extends "res://tests/ring_check.gd"

# A random enemy opener may still own an animation track after the lethal hit.
func finish_tracks():
 for frame in 400:
  if not b.ring.busy():break
  assert(g.music.playing and g.fanfare==null and g.defeat_pending)
  g._process(.025)
 assert(not b.ring.busy() and b.defeat_ready())

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://defeat_check_"+str(Time.get_ticks_usec())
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
 g.title.start=true
 g.title.ticks=88
 g.title.choice=0
 await photo("title-clean")
 g.title.hide()
 setup(10,9)
 for id in b.members():b.set_level(id,6)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 b.ring.tick(12.)
 g.events.scene=""
 g.muted=false
 var song=g.song
 assert(song>=0 and g.music.playing)
 # Schedule the lethal blow before the HUD has shown it.
 var hp=b.state.team[0].hp
 for actor in b.state.team:actor.hp=0
 b.events=[[-1,b.elapsed+1.,hp,0,hp,0]]
 b.schedule()
 assert(g.mode=="lost" and b.shown_hp(-1)==hp)
 g.sync_defeat()
 assert(g.music.playing and g.song==song and g.fanfare==null)
 g._process(1.)
 assert(b.shown_hp(-1)==0 and g.music.playing and g.fanfare==null)
 g._process(b.NUMBER_END+.01)
 finish_tracks()
 assert(not g.music.playing and g.song==-1)
 assert(g.fanfare.playing and g.fanfare.get_meta("cue")=="defeat")
 var loss=g.fanfare
 g.sync_defeat()
 assert(g.fanfare==loss)
 assert(loss.stream.loop_mode==AudioStreamWAV.LOOP_DISABLED)
 g.events.after()
 assert(g.fanfare==loss)
 g.fight()
 assert(g.fanfare==null and not loss.playing and g.song==song and g.music.playing)
 # Scripted losses pass through lost and continue in win before the final hit.
 var encounter=g.item
 g.item=encounter.duplicate()
 g.item[3]=16
 g.events.scene=""
 b.ring.tick(12.)
 hp=b.state.team[0].hp
 for actor in b.state.team:actor.hp=0
 b.events=[[-1,b.elapsed+1.,hp,0,hp,0]]
 b.schedule()
 g.events.after()
 assert(g.mode=="win" and g.events.outcome=="defeat")
 g._process(.5)
 assert(g.music.playing and g.fanfare==null)
 g._process(1.+b.NUMBER_END)
 finish_tracks()
 assert(not g.music.playing and g.fanfare.get_meta("cue")=="defeat")
 g.item=encounter
 g.fight()
 g.mode="lost"
 b.ring.steps.clear()
 b.events.clear()
 g.sync_defeat()
 assert(g.music.playing and g.fanfare==null)
 b.retry_choice=1
 g.key(KEY_ENTER)
 assert(g.mode=="title" and g.fanfare==null and not g.defeat_pending)
 print("Defeat music and retry OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

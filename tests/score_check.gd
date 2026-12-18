extends SceneTree
var gains=[]
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://rating_audio_check.json"
 root.add_child(g)
 g.vm.score_gained.connect(func(n):gains.append(n))
 var player=g.score_sound
 for i in 3:
  g.combat.reset()
  g.town.init_state()
  g.enter(0)
  g.advance(true)
  assert(g.mode=="pick")
  g.sel=i
  g.key(KEY_ENTER)
  var points=[1,0,2][i]
  assert(g.combat.state.variables["41"]==points)
  assert(player.playing==(points>0))
  if points>0:assert(player.stream==player.melody(points))
  player.stop()
  g.save_game()
  g.restore()
  assert(not player.playing)
 assert(gains==[1,2])
 var s=g.combat.state
 g.vm.pages["test"]=[[122,0,[41,41,2,0,1]],[122,0,[41,41,1,0,0]],[122,0,[49,49,1,0,2]]]
 g.vm.tick(g.vm.cursor("test"),s,0)
 assert(not player.playing and gains==[1,2] and s.variables["41"]==1)
 g.vm.pages["test"]=[[122,0,[41,41,1,0,1]]]
 g.vm.tick(g.vm.cursor("test"),s,0)
 assert(player.playing and gains==[1,2,1])
 assert(player.melody(1).get_length()<player.melody(2).get_length())
 for n in [1,2]:
  var clip=player.melody(n)
  assert(clip.data.count(0)<clip.data.size()/2)
  print("Score +",n," seconds ",clip.get_length())
 g.key(KEY_F8)
 g.vm.write_variable(s,41,3)
 assert(not player.playing)
 print("Score audio OK")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.4).timeout
 g.queue_free()
 await process_frame
 quit()

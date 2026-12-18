extends "res://tests/scene_cut_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://chest_review_"+str(Time.get_ticks_usec())
 root.add_child(g)
 g.muted=true
 g.set_process(false)
 b=g.combat
 setup(4,2)
 g.town.place(11,1,13)
 assert(not g.take_chest())
 b.state.variables["25"]=4
 for row in [[11,1,13,1,"011/22/1",800],[26,25,3,2,"026/5/1",2000]]:
  g.town.place(row[0],row[1],row[2])
  g.player.get_child(1).frame=row[3]*4
  var before=b.state.gold
  g.key(KEY_SPACE)
  assert(b.state.opened.has(row[4]) and b.state.gold==before+row[5])
  assert(g.save_game())
  g.key(KEY_F9)
  assert(b.state.gold==before+row[5] and not g.take_chest())
  assert(b.state.opened.has(row[4]))
  print("Gold chest OK ",row[4])
 g.town.place(20,10,5)
 g.player.get_child(1).frame=4
 g.key(KEY_SPACE)
 assert(b.state.opened.has("020/3/1") and not b.state.opened.has("020/2/1"))
 g.key(KEY_SPACE)
 assert(not b.state.opened.has("020/2/1"))
 g.player.get_child(1).frame=8
 g.key(KEY_SPACE)
 assert(b.state.opened.has("020/2/1"))
 print("Facing chest OK")
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45,true,false,true).timeout
 g.queue_free()
 await create_timer(.7,true,false,true).timeout
 quit()

extends "res://tests/room_visits.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://oldcity-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var s=g.combat.state
 s.variables["25"]=39
 for branch in [0,1]:
  s.flags["53"]=branch
  s.flags["54"]=1-branch
  g.town.place(29,17,50,8)
  g.key(KEY_ENTER)
  print("Old city branch ",branch," ",g.map_id," ",g.mode)
  if not branch:
   assert(g.map_id==29)
   continue
  assert(g.map_id==73 and g.cell==10+18*g.m.w and g.song==20)
  speak(7,12,"073/7/1")
  assert(finish_lines()==5 and s.variables["24"]==2)
  speak(9,9,"073/9/1")
  assert(g.save_game())
  g.restore()
  assert(g.map_id==73 and g.mode=="talk" and g.song==20)
  assert(finish_lines()==8)
  assert(g.npcs.any(func(a):return a[1]=="073/8/1" and a[2].visible))
  approach(10,9)
  g.key(KEY_ENTER)
  assert(g.kit.count("小火苗")==mini(99,g.combat.item_limit()))
  approach(10,18)
  g.key(KEY_ENTER)
  assert(g.map_id==29 and g.cell==17+50*g.m.w and g.song==20)
 for suffix in ["",".auto",".chronicle"]:
  if FileAccess.file_exists(g.SAVE+suffix):DirAccess.remove_absolute(g.SAVE+suffix)
 print("Old city visit OK")
 g.queue_free()
 await process_frame
 quit()

extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://trap-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var b=g.combat
 b.state.variables["25"]=34
 var count=0
 for row in g.second.db.routes:
  if not row[4].any(func(a):return not a[0] is String and a[0]==311):continue
  if g.map_id!=row[0]:g.town.place(int(row[0]),0,0)
  b.recover(0)
  var original=[g.kit.actor(0).hp,g.kit.actor(1).hp]
  g.cell=int(row[2]+row[3]*g.m.w)
  g.train.reset(g)
  assert(g.second.interact(g.cell),row[5])
  assert(g.mode=="trap" and not g.effect_players.is_empty())
  assert(g.effect_players.back().stream.data==g.content.audio("fx_a攻击-剑-重-001.wav").data)
  g.key(KEY_ENTER)
  g._process(.1)
  assert(g.mode=="trap" and g.kit.actor(0).hp==original[0])
  for i in 20:
   if g.mode!="trap":break
   g._process(.05)
  assert(g.mode=="field")
  for i in 2:assert(g.kit.actor(i).hp==maxi(0,original[i]-1000))
  count+=1
  await process_frame
 assert(count==52)
 print("Castle traps OK ",count)
 DirAccess.remove_absolute(g.SAVE)
 g.queue_free()
 await process_frame
 quit()

extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://nao-balloon-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var s=g.combat.state
 s.variables["25"]=29
 g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.CONTEST),true)
 g.ix=g.seq.size()
 g.town.place(45,15,17,8)
 g.goal=26+10*35
 assert(not g.search_path(g.passages.occupancy(g)))
 assert(not g.town.exits.any(func(r):return r[1][2]==48))
 print("Balloon not reachable from contest plaza")
 s.variables["25"]=38
 g.town.place(45,28,15,8)
 g.key(KEY_ENTER)
 for dest in [[48,11,4],[49,9,16],[45,26,10]]:
  settle_map_change(g)
  assert(g.map_id==dest[0])
  g.goal=int(dest[1]+dest[2]*g.m.w)
  assert(g.search_path(g.passages.occupancy(g)))
  for k in g.walk:
   assert(g.passages.can_walk(g,g.cell,k,g.passages.occupancy(g)))
   g.cell=k
  g.walk.clear()
  g.train.reset(g)
  if g.map_id!=45:assert(g.passages.contact(g,g.cell))
 g.face_guide_stop()
 var original=g.cell
 var money=s.gold
 for decline in [true,false]:
  g.key(KEY_ENTER)
  assert(g.mode=="talk" and g.route[g.stage][5]=="045/31/1")
  g.key(KEY_ENTER)
  assert(g.mode=="pick")
  if decline:
   g.key(KEY_ESCAPE)
   assert(g.mode=="field" and g.map_id==45 and g.cell==original and not g.cinema.active)
   assert(s.flags["3"]==1)
   continue
  assert(g.save_game())
  g.restore()
  assert(g.mode=="pick" and g.cell==original)
  g.key(KEY_ENTER)
  assert(g.cinema.active and g.map_id==45)
  g._process(.5)
  assert(is_equal_approx(g.cinema.cover.a,.5))
  g._process(.5)
  assert(g.cinema.cover.a==1. and g.map_id==45)
  assert(g.cinema.tone_layer.visible and is_equal_approx(g.cinema.tone_layer.color.b,238./255.))
  g._process(.99)
  assert(g.map_id==45)
  g._process(.02)
  print("Landing ",g.map_id," ",g.cell," ",g.mode," cover ",g.cinema.cover.a)
  assert(g.map_id==35 and g.cell==13+7*80 and g.cinema.cover.a==1.)
  g._process(.5)
  assert(is_equal_approx(g.cinema.cover.a,.5))
  g._process(.51)
  assert(g.mode=="field" and not g.cinema.active and g.cinema.cover.a==0.)
  assert(g.combat.state.flags["3"]==1 and g.combat.state.gold==money)
 for dest in [[35,13,4,51],[51,10,38,35],[35,79,4,36],[36,64,0,37],[37,29,0,45]]:
  settle_map_change(g)
  assert(g.map_id==dest[0])
  g.goal=int(dest[1]+dest[2]*g.m.w)
  print("Route ",dest)
  assert(g.search_path(g.passages.occupancy(g)))
  g.cell=g.guide_stop
  g.walk.clear()
  g.train.reset(g)
  assert(g.passages.contact(g,g.cell))
  settle_map_change(g)
  assert(g.map_id==dest[3])
 assert(g.combat.state.variables["25"]==38)
 DirAccess.remove_absolute(g.SAVE)
 print("Nao balloon OK")
 g.queue_free()
 await process_frame
 quit()

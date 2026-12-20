extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://nao-"+str(OS.get_process_id())+".json"
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var s=g.combat.state
 s.variables["25"]=26
 s.variables["51"]=7
 s.tasks.push_front("11")
 g.enter(g.route.find_custom(func(r):return r[5]==g.interlude.TOWN),true)
 g.ix=g.seq.size()
 for mid in [38,39,40,41,42,50,46,47,48,49]:
  var outside=37 if mid in [38,39,40,41,42,50] else 45
  s.variables["25"]=26 if outside==37 else 29
  var row=g.interlude.rooms.links[str(outside)].filter(func(a):return a[2]==mid)[0]
  if mid==48:
   g.town.place(45,28,15,8)
   g.key(KEY_ENTER)
   assert(g.mode=="read" and g.reading_event=="045/18/1")
   g.key(KEY_ESCAPE)
   s.variables["25"]=38
  g.town.place(outside,row[0],row[1]+1,8)
  assert(g.song==360 and g.ambience==361)
  g.key(KEY_ENTER)
  settle_map_change(g)
  print("Enter ",mid," -> ",g.map_id," ",g.mode," ",g.cell)
  assert(g.map_id==mid and g.cell==row[3]+row[4]*g.m.w and g.mode=="field")
  assert(g.song==360 and g.ambience==-1)
  assert(g.save_game())
  g.restore()
  s=g.combat.state
  assert(g.map_id==mid and g.cell==row[3]+row[4]*g.m.w)
  for npc in g.npcs:
   if not npc[2].visible:continue
   var graphic=npc[2].get_child(1).texture
   if npc[1] in ["039/2/1","040/1/1","041/1/1","042/1/1","047/1/1","048/1/1","048/2/1","050/1/1"]:
    assert(graphic.get_image().get_height()>=960)
  for cell in g.m.zone:
   assert(int(g.interlude.detail.rooms[str(mid)].kinds[int(cell)]) in [1,3])
  if mid==41:
   g.cell=292
   g.train.reset(g)
   assert(g.passages.attempt(g,-1,0)==291)
   g.cell=291
   assert(g.passages.attempt(g,0,1)==291)
   g.cell=288
   g.train.reset(g)
   var actor=g.npcs.filter(func(n):return n[1]=="041/4/1")[0][2]
   var direction=actor.get_child(1).frame
   g.player.get_child(1).frame=12
   g.key(KEY_ENTER)
   assert(g.mode=="read" and actor.get_child(1).frame==direction)
   g.hud.skin.bind(g.hud)
   assert(g.hud.skin.speaker("顾客A")==actor)
   g.key(KEY_ENTER)
   var other=g.npcs.filter(func(n):return n[1]=="041/3/1")[0][2]
   assert(g.hud.skin.speaker("顾客B")==other)
   g.key(KEY_ESCAPE)
  if mid in [38,39,40]:
   var a=g.npcs[0]
   g.goal=a[0]
   assert(g.search_path(g.passages.occupancy(g)))
   g.cell=g.guide_stop
   g.walk.clear()
   g.face_guide_stop()
   g.goal=g.town.exits[0][0]
   g.key(KEY_ENTER)
   assert(g.mode=="read" and g.reading_event==a[1])
   g.key(KEY_ESCAPE)
  if mid in [41,42,50]:
   var v=g.interlude.rooms.vendors[str(mid)]
   g.goal=int(v[0]+(v[1]+2)*g.m.w)
   assert(g.search_path(g.passages.occupancy(g)))
   g.walk.clear()
   if mid==42:
    if not s.has("goods"):s.goods={}
    s.goods["6"]={}
    for item in g.interlude.rooms.stores["42"]:
     g.town.change_stock(s,["shop_change",6,0,item.id,-item.stock])
   s.gold=99999
   for visit in 2:
    g.town.place(mid,v[0],v[1]+2,8)
    g.key(KEY_ENTER)
    assert(g.mode=="read" and g.reading_event=="0%d/1/%d"%[mid,visit+1])
    for i in 16:
     if g.mode!="read":break
     g.key(KEY_ENTER)
    assert(g.mode=="shop")
    var goods=g.kit.wares()
    print("Store ",mid," visit ",visit," ",goods.size())
    assert(goods.size()=={41:19,42:6,50:9}[mid])
    var r=goods[0]
    var before=g.kit.remaining(r)
    var gold=s.gold
    var old=g.kit.count(r.name)
    g.key(KEY_ENTER)
    g.key(KEY_ENTER)
    assert(g.kit.count(r.name)==old+1 and s.gold==gold-r.price)
    g.key(KEY_ESCAPE)
    for i in 16:
     if g.mode!="read":break
     g.key(KEY_ENTER)
    assert(g.mode=="field" and g.save_game())
    g.restore()
    s=g.combat.state
    assert(g.kit.remaining(r)==(-1 if before<0 else before-1))
  if mid in [48,49]:
   var stairs=g.interlude.rooms.links[str(mid)].filter(func(a):return int(a[2]) in [48,49])[0]
   if mid==48:
    var mayor=g.npcs.filter(func(a):return a[1]=="048/2/1")[0]
    g.goal=mayor[0]
    assert(g.search_path(g.passages.occupancy(g)))
    g.cell=g.guide_stop
    g.walk.clear()
    g.face_guide_stop()
    g.goal=g.town.exits[0][0]
    g.key(KEY_ENTER)
    assert(g.reading_event=="048/2/1")
    for i in 30:
     if g.mode!="read":break
     g.key(KEY_ENTER)
    assert(s.variables["24"]==1)
   g.goal=int(stairs[0]+stairs[1]*g.m.w)
   assert(g.search_path(g.passages.occupancy(g)))
   g.town.place(mid,stairs[0],stairs[1],8)
   assert(g.passages.contact(g,g.cell))
   settle_map_change(g)
   if mid==48:assert(s.flags.get("35",0)==1)
   assert(g.map_id==stairs[2] and g.cell==stairs[3]+stairs[4]*g.m.w)
  g.town.place(mid,row[3],row[4],2)
  assert(g.passages.contact(g,g.cell))
  settle_map_change(g)
  assert(g.map_id==outside and g.cell==row[0]+(row[1]+1)*g.m.w)
 s.variables["25"]=38
 g.town.place(45,28,15,8)
 for dest in [[48,11,4],[49,9,16]]:
  if dest[0]==48:g.key(KEY_ENTER)
  settle_map_change(g)
  assert(g.map_id==dest[0])
  g.goal=int(dest[1]+dest[2]*g.m.w)
  assert(g.search_path(g.passages.occupancy(g)))
  for k in g.walk:
   assert(g.passages.can_walk(g,g.cell,k,g.passages.occupancy(g)))
   g.cell=k
  assert(g.passages.contact(g,g.cell))
  settle_map_change(g)
 assert(g.map_id==45 and g.cell==30+9*35)
 for chest in g.chests:
  g.goal=chest[0]
  assert(g.search_path(g.passages.occupancy(g)))
  assert(g.at(g.guide_stop).distance_to(g.at(g.goal))==1)
  g.cell=g.guide_stop
  g.walk.clear()
  g.face_guide_stop()
  assert(g.take_chest())
 assert(g.chests.size()==3)
 DirAccess.remove_absolute(g.SAVE)
 g.town.place(35,79,5,4)
 assert(g.ambience==361)
 print("Nao rooms OK")
 g.queue_free()
 await process_frame
 quit()

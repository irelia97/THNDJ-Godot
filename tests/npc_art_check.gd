extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://hd_check_"+str(Time.get_ticks_usec())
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
 g.title.hide()
 setup(4,4)
 g.mode="field"
 var seen={}
 for id in [3,4,5,6,7,8,10,17,18,19,20,21,22,166,173]:
  g.town.place(id,5,7)
  var occupied=g.passages.occupancy(g)
  for npc in g.npcs:
   var node=npc[2]
   if not node.visible or g.passages.decorations.has(npc[1]):continue
   var k=int(npc[0])
   assert(node.position.is_equal_approx(g.at(k)))
   if g.data.book.has(npc[1]):
    var adjacent=[]
    for off in [-1,1,int(g.m.w),-int(g.m.w)]:
     var spot=k+off
     if float(spot) not in g.m.zone:continue
     if abs(off)==1 and int(spot)/int(g.m.w)!=k/int(g.m.w):continue
     for prev in g.m.edges[spot]:
      if int(prev)!=k and g.passages.can_walk(g,int(prev),spot,occupied):
       adjacent.append(spot)
       break
    assert(not adjacent.is_empty(),npc[1])
    print("Dialogue ",npc[1]," ",node.position," adjacent ",adjacent.size())
  if id==3:
   assert(not g.media.visual.street.has("paths"))
   for i in 300:g.street.tick(g,.1)
  if id==10:
   assert(g.street.patrols.size()==1)
   var maid=g.street.patrols[0].actor
   for i in 650:
    g.street.tick(g,.05)
    seen[maid[0]]=true
    var p=g.at(maid[0])
    for obj in g.field_art.detail.props:
     if obj[0]=="rooms" and obj[1]==8:assert(abs(obj[2].x-p.x)>=.88 or abs(obj[2].y-.72-p.z)>=.73)
   print("Server route ",seen.keys())
   assert(seen.size()>=8)
 for key in ["6","7","8","13","14","2"]:
  setup(4,4)
  g.mode="field"
  var id=int(key) if int(key)>=6 and int(key)<=8 else int(g.sys.db.vendors[key][0])
  g.town.place(id,7,9)
  g.cell=g.town.vendor if id in [6,7,8] else g.sys.stalls[key]
  g.train.reset(g)
  g.camera(true)
  var loc=g.town.db.vendors[key] if id in [6,7,8] else g.sys.db.vendors[key].slice(1)
  var actor_cell=int(loc[0]+loc[1]*g.m.w)
  assert(g.cell!=actor_cell and float(g.cell) in g.m.zone)
  assert(g.m.edges[g.cell].any(func(prev):return g.passages.can_walk(g,int(prev),g.cell,g.passages.occupancy(g))))
  print("Service ",key," ",g.at(g.cell)," ",g.cell in g.m.zone or float(g.cell) in g.m.zone)
  await photo("npc69-shop"+key)
  g.key(KEY_ENTER)
  print("Opened ",key," ",g.mode," ",g.reading_event)
  assert(g.mode=="read" and g.reading_event.begins_with("%03d/"%id))
 setup(4,4)
 g.mode="field"
 for pt in [[3,50,34],[3,65,15],[3,42,28],[4,10,6],[10,22,10],[17,12,10],[166,9,11],[166,6,18],[173,12,11]]:
  g.town.place(pt[0],pt[1],pt[2])
  await photo("npc69-"+str(pt[0])+"x"+str(pt[1]))
  if pt[0]==3 and pt[1]==50:
   g.key(KEY_ENTER)
   print("Washer ",g.mode," ",g.reading_event)
   assert(g.reading_event.begins_with("003/17/"))
   g.key(KEY_ESCAPE)
   g.mode="field"
 print("NPC ART OK")
 quit()

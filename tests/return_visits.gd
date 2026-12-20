extends "res://tests/network_shop.gd"

func visit_event(x,y,key):
 approach(x,y)
 print("Visit ",key," ",g.at(g.cell)," ",g.second.progress()," ",g.mode)
 next()
 assert(g.route[g.stage][5]==key and g.mode=="talk",str([key,g.mode,g.route[g.stage][5]]))
 var saved=false
 for step in 340:
  if g.mode=="field":break
  if g.mode=="task_intro":next(KEY_ESCAPE)
  elif g.mode=="talk":
   if not saved:
    assert(g.save_game())
    g.restore()
    assert(g.mode=="talk" and g.route[g.stage][5]==key)
    saved=true
   next()
  else:g._process(.2)
 assert(g.mode=="field" and g.combat.state.flags["3"]==1)
 if g.second.progress()==24:assert(g.interlude.unlocked(g))

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://island-test-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 for i in 312:g.backlog.append(g,["","",str(i)])
 assert(g.combat.state.dialogue_log.size()==300 and g.combat.state.dialogue_log[0][2]=="12")
 for i in 20:g.combat.state.dialogue_log.append(["","",str(i+312)])
 assert(g.save_game())
 g.restore()
 assert(g.combat.state.dialogue_log.size()==300 and g.combat.state.dialogue_log[0][2]=="32")
 var checked=0
 for r in g.kit.rules.goods.values():
  if r.kind==2 and int(r.id) in [106,115]:continue
  assert(r.icon!="" and g.artwork(r.icon)!=null,r.name)
  checked+=1
 print("Goods ",checked)
 var w=60
 for span in [[13,11,15],[46,17,20],[46,38,44],[46,49,58],[6,54,58],[9,45,47]]:
  for y in range(span[1]-1,span[2]+1):
   var k=y*w+span[0]
   var occupied=g.passages.occupancy(g)
   assert(g.passages.can_walk(g,k,k+w,occupied) and g.passages.can_walk(g,k+w,k,occupied),str([span,k]))
 g.muted=false
 approach(42,60)
 var effects=g.effect_players.size()
 next()
 print("Door players ",effects," ",g.effect_players.size())
 assert(g.map_id==30 and g.effect_players.size()>effects)
 g.muted=true
 w=30
 for xy in [[13,20],[14,20],[21,20],[22,21],[9,11],[20,11],[17,11],[18,11],[6,11],[12,11],[13,11],[15,11]]:
  var k=xy[0]+xy[1]*w
  assert(g.passages.rim(g,k),str(xy))
 var visited=0
 for x in [11,22]:
  for y in [11,12]:
   var k=x+y*w
   for dir in 4:
    var step=[w,-1,1,-w][dir]
    var pos=k-step
    if g.passages.rim(g,pos) or g.passages.maps["30"].masks[pos]==15:continue
    approach(pos%w,pos/w)
    if g.cell!=pos:continue
    g.player.get_child(1).frame=dir*4
    g.key(KEY_ENTER)
    assert(g.mode=="read" and g.bed.key==("030/5/1" if x==11 else "030/6/1"),str([x,y,dir,g.mode]))
    for i in g.reading.size():g.key(KEY_ENTER)
    assert(g.mode=="bed_choice")
    g.key(KEY_ESCAPE)
    g.key(KEY_ESCAPE)
    assert(g.mode=="field")
    visited+=1
 print("Bed edges ",visited)
 assert(visited>=5)
 g.town.place(10,8,18,8)
 visit_event(24,12,"010/19/1")
 assert(g.kit.count("特别的手稿 -b")==1 and g.combat.state.flags["257"]==1)
 g.town.place(20,9,18,8)
 visit_event(8,7,"020/5/1")
 assert(g.combat.state.self_switches["020/5/A"]==1)
 visit_event(8,7,"020/5/2")
 g.combat.state.variables["25"]=39
 g.town.place(20,9,18,8)
 visit_event(8,7,"020/5/3")
 assert(g.combat.state.variables["61"]==1 and "17" in g.combat.state.tasks)
 g.town.place(37,28,44,8)
 visit_event(19,35,"037/24/1")
 assert(g.kit.count("纪梨乃的包裹")==1)
 g.town.place(20,9,18,8)
 visit_event(8,7,"020/5/4")
 assert(g.combat.state.variables["61"]==2 and g.kit.count("纪梨乃的包裹")==0)
 print("Return visits OK")
 g.queue_free()
 await process_frame
 quit()



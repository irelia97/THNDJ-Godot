extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://ruin-roam-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 var rows=JSON.parse_string(FileAccess.get_file_as_string("res://assets/chapter_patrols.json"))
 var maps={}
 for key in rows:maps[int(key.get_slice("/",0))]=true
 var total=0
 for mid in maps:
  g.combat.state.variables["25"]=29 if mid==35 else 34
  g.town.place(mid,0,0)
  g.events.rng.seed=812
  g.events.grace=100.
  var seen={}
  var moved={}
  for tick in 300:
   g._process(.05)
   assert(g.mode=="field",str([mid,g.mode]))
   var occupied={}
   for a in g.npcs:
    if not rows.has(a[1]) or not a[2].visible:continue
    var k=int(a[0])
    assert(not occupied.has(k) and k!=g.cell)
    occupied[k]=true
    if seen.has(a[1]) and seen[a[1]]!=k:
     var prev=seen[a[1]]
     assert(g.at(prev).distance_to(g.at(k))==1)
     moved[a[1]]=true
    seen[a[1]]=k
  print("Roaming ",mid," moved ",moved.size()," active ",seen.size())
  assert(moved.size()==seen.size() and not moved.is_empty())
  total+=seen.size()
  if mid==64:
   var before=g.street.snapshot()
   assert(g.save_game())
   g.restore()
   for name in before:assert(g.street.snapshot()[name][0]==before[name][0],name)
   var contact=false
   for a in g.npcs:
    if not moved.has(a[1]):continue
    var pos=g.at(a[0])
    var key=a[1]
    var original=a[2].get_meta("origin_cell")
    if original==a[0]:continue
    var old=g.second.page_at(int(original))
    assert(old==null or old.id!=key)
    var w=int(g.m.w)
    var steps=[w,-1,1,-w]
    for delta in steps:
     var tile=int(a[0])-delta
     if not g.passages.can_walk(g,a[0],tile,g.passages.occupancy(g)):continue
     g.cell=tile
     g.train.reset(g)
     g.events.grace=0
     g.passages.attempt(g,delta if abs(delta)==1 else 0,int(delta/w))
     contact=true
     break
    if not contact:continue
    assert(g.route[g.stage][5]==key and g.mode in ["battle","lost"])
    print("Mobile contact OK ",key," ",pos)
    break
   assert(contact)
   break
 assert(total==rows.size())
 print("Roaming verified ",total)
 for suffix in ["",".auto",".chronicle"]:
  if FileAccess.file_exists(g.SAVE+suffix):DirAccess.remove_absolute(g.SAVE+suffix)
 g.queue_free()
 await process_frame
 quit()

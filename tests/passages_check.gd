extends SceneTree
func _initialize():
 run.call_deferred()
func find_event(map,key):
 for entries in map.cells.values():
  for event in entries:
   if event.key==key:return event
 return null
func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://p1-movement-test.json"
 root.add_child(g)
 g.muted=true
 g.town.init_state()
 var nav=g.passages
 var first_maps=JSON.parse_string(FileAccess.get_file_as_string("res://assets/passages.json"))
 var first_total=0
 var first_pages=0
 var total=0
 var pages=0
 for id in nav.maps:
  var m=g.data.maps[id]
  var map=nav.maps[id]
  var w=int(m.w)
  var before=pages
  for entries in map.cells.values():
   for event in entries:pages+=event.pages.size()
  if first_maps.has(id):
   first_total+=4*map.masks.size()
   first_pages+=pages-before
  for k in map.masks.size():
   for row in 4:
    var dest=k+[w,-1,1,-w][row]
    var valid=dest>=0 and dest<map.masks.size() and abs(dest%w-k%w)<=1
    var ok=valid and not (int(map.masks[k])&(1<<row)) and not (int(map.masks[dest])&(8>>row))
    assert(ok==(float(dest) in m.edges[k]),str([id,k,row]))
    total+=1
 assert(first_total==170540 and first_pages==1102)
 assert(total==392728 and pages==2514)
 var s=g.combat.state
 var ev=find_event(nav.maps["11"],"011/28")
 s.variables["25"]=17
 assert(nav.page(ev,s)==ev.pages[0])
 s.self_switches={"011/28/A":1}
 assert(nav.page(ev,s)==ev.pages[1])
 s.variables["25"]=22
 assert(nav.page(ev,s)==ev.pages[2])
 ev=find_event(nav.maps["3"],"003/39")
 s.flags["186"]=1
 assert(nav.page(ev,s)!=ev.pages.back())
 s.flags["187"]=1
 assert(nav.page(ev,s)==ev.pages.back())
 g.load_map(4,11,8)
 g.cell=411
 var door=g.npcs.filter(func(a):return a[1]=="004/4/1")[0]
 assert(door[2].get_child(1).frame==0)
 g.train.reset(g)
 g.actions.command(209,[-1,[[4,[]],[0,[]]],false])
 g.actions.command(210,[])
 g.actions.tick(.4)
 assert(g.actions.blocked and g.player.position==g.at(411))
 var audio="--test-sound" in OS.get_cmdline_user_args()
 g.muted=not audio
 var prior=g.effect_players.size()
 assert(nav.door(g,386) and door[1]=="004/4/2" and door[2].get_child(1).frame==8)
 assert(g.notice!=g.texts.ui("door_open"))
 assert(not nav.door(g,386,true))
 if audio:
  assert(g.effect_players.size()==prior+1 and g.effect_players.back().playing)
 g.muted=true
 g.actions.tick(.2)
 assert(not g.actions.waiting() and g.player.position==g.at(386))
 g.actions.reset()
 assert(nav.door(g,386) and door[2].get_child(1).frame==0)
 print("Page refresh and retry OK")
 g.cell=411
 assert(nav.attempt(g,0,-1)==411)
 assert(nav.door(g,386) and nav.attempt(g,0,-1)==386)
 assert(nav.door(g,386) and nav.attempt(g,0,-1)==411)
 s.flags["186"]=0
 g.enter(4)
 g.town.place(3,72,21)
 s.variables["25"]=3
 g.cell=int(72+21*g.m.w)
 assert(nav.contact(g,g.cell) and g.mode=="read" and g.reading_event=="003/33/1" and s.flags["3"]==0)
 g.key(KEY_ESCAPE)
 assert(g.mode=="field" and s.flags["3"]==1)
 s.variables["25"]=4
 assert(nav.contact(g,g.cell) and g.reading_event=="003/33/2")
 g.key(KEY_ESCAPE)
 s.flags["51"]=1
 g.cell-=1
 g.train.reset(g)
 g.delay=0
 g.controls.active["test"]="right"
 g._process(.02)
 g.controls.active.erase("test")
 assert(nav.pending==72+21*g.m.w and g.map_id==3)
 g._process(.21)
 assert(g.map_id==5 and g.player.get_child(1).frame==8 and nav.pending==-1)
 s.flags["51"]=0
 s.variables["25"]=6
 g.enter(6)
 g.town.place(3,8,28)
 g.cell=2052
 assert(nav.contact(g,g.cell) and g.map_id==11 and s.flags["21"]==1)
 g.cell=1182
 assert(nav.contact(g,g.cell) and g.map_id==3 and s.flags["21"]==0)
 print("Touch transfer OK")
 s.variables["25"]=8
 g.town.place(12,9,9)
 g.cell=int(9+10*g.m.w)
 g.train.reset(g)
 nav.attempt(g,0,-1)
 assert(g.mode=="crossing")
 g._process(.61)
 assert(g.mode=="field" and g.cell==9+7*g.m.w and g.player.position==g.at(g.cell))
 print("Touch pages and crossing OK")
 s.variables["25"]=3
 g.enter(0)
 g.cell=0
 assert(nav.attempt(g,-1,0)==0 and g.player.get_child(1).frame/4==1)
 assert(nav.attempt(g,0,-1)==0 and g.player.get_child(1).frame/4==3)
 g.cell=1083
 var mob=g.events.field.filter(func(o):return o[1].key=="Map002/27/1")[0]
 assert(nav.attempt(g,1,0)==1083 and g.player.get_child(1).frame/4==2)
 mob[0]=1085
 assert(nav.attempt(g,1,0)==1084)
 mob[0]=1084
 g.events.grace=0
 assert(nav.attempt(g,1,0)==1083 and g.mode=="battle" and g.events.active==mob[1].key)
 print("Passages OK ",total," directions ",pages," pages")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.4).timeout
 g.queue_free()
 await process_frame
 quit()

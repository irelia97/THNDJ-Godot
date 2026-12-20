extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://forest_portal_"+str(Time.get_ticks_usec())
 root.add_child(g)
 root.mode=Window.MODE_WINDOWED
 g.set_process(false)
 g.muted=true
 b=g.combat
 g.title.hide()
 # Validate the actual loaded event lists, including later maps and returns.
 var pairs=0
 for mid in g.passages.maps:
  var land=g.data.maps[mid]
  var cells=g.passages.maps[mid].cells
  for cell in cells:
   for event in cells[cell]:
    if event.pages[0].graphic[0]!="199-Support07":continue
    var above=str(int(cell)-int(land.w))
    var gems=cells.get(above,[]).filter(func(e):return e.pages[0].graphic[0]=="198-Support06")
    if gems.is_empty():continue
    for entry in [event,gems[0]]:
     var matches=land.npcs.filter(func(row):return row[3]==entry.pages[0].id)
     assert(matches.size()==1,entry.key)
     var row=matches[0]
     assert(row[2]==g.passages.images[entry.pages[0].graphic[0]],entry.key)
     assert(int(row[0]+land.w*row[1])==int(cell if entry==event else above),entry.key)
    pairs+=1
 assert(pairs>=6)
 print("Portal pairs ",pairs)
 setup(34,24)
 g.mode="field"
 g.town.place(2,36,31,8)
 g.camera(true)
 var seal=g.npcs.filter(func(n):return n[1]=="002/34/1")[0][2]
 var crystal=g.npcs.filter(func(n):return n[1]=="002/35/1")[0][2]
 assert(seal.visible and crystal.visible and crystal.has_node("Prism"))
 assert(seal.get_child(1).billboard==BaseMaterial3D.BILLBOARD_DISABLED)
 assert(g.passages.can_walk(g,1316,1276,g.passages.occupancy(g)))
 assert(not g.passages.can_walk(g,1276,1236,g.passages.occupancy(g)))
 await photo("forest-portal")
 b.state.flags["186"]=1
 g.passages.refresh(g)
 assert(not seal.visible and not crystal.visible)
 b.state.flags["186"]=0
 g.passages.refresh(g)
 assert(seal.visible and crystal.visible)
 g.town.place(2,36,32,8)
 g.camera(true)
 await photo("forest-crystal")
 print("FOREST PORTAL OK")
 quit()

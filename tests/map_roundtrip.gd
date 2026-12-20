extends "res://tests/scene_cut_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://map_roundtrip_"+str(Time.get_ticks_usec())
 root.add_child(g)
 b=g.combat
 g.muted=true
 g.set_process(false)
 # Stage 15 now starts automatically on Map023. Use a free-roam stage.
 setup(13,13)
 b.state.flags["51"]=1
 var opened=0
 var links=0
 var closed=0
 var npcs=0
 for key in g.data.maps:
  var id=int(key)
  g.town.place(id,10,10)
  var m=g.m
  for row in g.npcs:
   if not row[2].visible:continue
   assert(row[2].get_child(1).texture!=null)
   npcs+=1
  if id==36:assert(g.chests.is_empty() and g.events.field.is_empty())
  for box in m.chests:
   if id==36:continue # V25=25 tested by desert.gd
   var k=int(box[0]+box[1]*m.w)
   var around=[k-int(m.w),k+1,k-1,k+int(m.w)]
   var side=around.find_custom(func(c):return (float(c) in m.zone or c in m.zone) and not g.passages.rim(g,c) and g.at(c).distance_to(g.at(k))==1)
   if side<0 and id==45:
    # The rooftop is a separate connected component entered from Map049.
    side=around.find_custom(func(c):return c>=0 and g.passages.maps[key].masks[c]!=15 and g.at(c).distance_to(g.at(k))==1)
   if side<0:
    assert(box[3]=="030/16/1" and g.chests.is_empty())
    print("Off-map conditional event ",box[3])
    continue
   g.cell=around[side]
   g.train.reset(g)
   g.player.get_child(1).frame=side*4
   g.key(KEY_ENTER)
   if not b.state.opened.has(box[3]):
    assert(false,box[3])
   opened+=1
   assert(not g.take_chest())
  assert(g.save_game())
  var saved=g.cell
  g.key(KEY_F9)
  assert(g.cell==saved and g.map_id==id and b.state.opened.size()==opened)
  for row in g.town.db.links[key]:
   g.town.place(id,row[0],row[1])
   var index=g.town.exits.find_custom(func(e):return e[1]==row)
   if index<0:
    print("Closed ",key," ",row)
    closed+=1
    continue
   var target=Vector2i(row[3],row[4])
   var origin=int(row[0]+row[1]*m.w)
   for event in g.passages.maps[key].cells.get(str(origin),[]):
    var page=g.passages.page(event,b.state)
    if page!=null and g.cut.doors.pages.has(page.id):
     var dest=g.cut.doors.pages[page.id][1]
     if dest[0]==row[2]:
      target=Vector2i(dest[1],dest[2])
      if target!=Vector2i(row[3],row[4]):print("Door override ",page.id," ",target)
   g.town.through(index)
   for frame in 300:
    if not g.cut.active:break
    g._process(.1)
   assert(g.mode=="field" and g.map_id==row[2] and not g.passages.rim(g,g.cell))
   assert(g.cell==target.x+target.y*int(g.m.w))
   links+=1
  print("Map ",key," ",m.name," checked ",opened," ",links)
  await process_frame
 print("Roundtrip counts ",opened," ",links," ",closed," ",npcs)
 assert(opened==48 and links==62 and closed==46)
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await create_timer(.8).timeout
 print("Map roundtrip OK")
 quit()

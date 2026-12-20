extends "res://tests/ring_check.gd"

func shot(label):
 if DisplayServer.get_name()=="headless":return
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 img.save_png("res://verification/reports/"+label+".png")

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://frontier-test-"+str(OS.get_process_id())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 g.set_process(false)
 g.title.hide()
 g.muted=true
 b=g.combat
 setup(3,35)
 g.mode="field"
 g.stage=g.route.find_custom(func(r):return r[5]==g.interlude.DESERT)
 for loc in [[35,13,7],[35,24,15],[36,35,28],[67,15,10],[68,12,9],[71,12,9],[36,53,30]]:
  var mid=loc[0]
  b.state.variables["25"]=38 if loc[1]==53 else 29
  g.town.place(mid,loc[1],loc[2],8)
  g.update_mask()
  g.camera(true)
  g.hud.hide()
  var map=g.passages.maps[str(mid)]
  var data=g.field_art.frontier.layout[str(mid)]
  var w=int(g.m.w)
  var cells=0
  for i in map.masks.size():
   if map.masks[i]!=15:continue
   assert(int(data.surface[i]) in [4,5,8] or data.obstacles.has(str(i)),str(i))
   cells+=1
  assert(g.field_art.solids.is_empty())
  print(mid," terrain ",cells," objects ",data.obstacles.size())
  await shot("collision-%s-%s"%[mid,loc[1]])
  if mid==35 and loc[1]==24:continue
  if mid==35:
   var entrance=13+4*w
   assert(g.passages.can_walk(g,entrance+w,entrance,g.passages.occupancy(g)))
   assert(not g.passages.can_walk(g,entrance+2*w,entrance+2*w+1,g.passages.occupancy(g)))
  if mid==36 and loc[1]==35:
   assert(not g.passages.can_walk(g,33+26*w,33+25*w,g.passages.occupancy(g)))
   continue
  if mid!=36 and mid!=35:continue
  for progress in range(25,40):
   b.state.variables["25"]=progress
   g.town.place(mid,loc[1],loc[2],8)
   g.passages.refresh(g)
   var occ=g.passages.occupancy(g)
   for k in map.cells:
    for ev in map.cells[k]:
     var page=g.passages.page(ev,b.state)
     if page==null or not page.solid or page.through or occ[0].has("Map"+ev.key):continue
     if g.npcs.any(func(a):return a[0]==int(k) and a[2].visible and a[1]==page.id):continue
     if g.chests.any(func(a):return a[0]==int(k)):continue
     assert(false,"Missing %s at %s progress %d"%[page.id,k,progress])
   if mid!=36:
    await process_frame
    continue
   var target=53+30*w
   for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
    g.cell=target-direction.x-direction.y*w
    assert(g.passages.can_walk(g,g.cell,target,occ))
    assert(g.passages.attempt(g,direction.x,direction.y)==target)
   g.goal=target
   assert(g.search_path(occ) and g.guide_stop==target)
   g.walk.clear()
   if progress in [25,37,38]:
    var mirror=13+37*w
    assert(g.npcs.any(func(a):return a[0]==mirror and a[2].visible)==(progress>=37))
    assert(g.passages.can_walk(g,mirror+w,mirror,occ)==(progress<37))
   await process_frame
 g.queue_free()
 await process_frame
 await process_frame
 print("Desert collision OK")
 quit()


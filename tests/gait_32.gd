extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://gait32_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(7,6)
 g.town.place(3,47,16)
 g.mode="field"
 g.camera(true)
 var walk=g.field_art.people.walk
 for n in walk.ROWS:
  g.field_sheet(n)
  var atlases=walk.sheets[n].map(func(t):return t.get_image())
  for d in 4:
   var poses={}
   for k in 20:
    var leg=atlases[k%5].get_region(Rect2i(k/5*160,d*240+165,160,75))
    assert(leg.get_used_rect().end.y==61,n)
    poses[hash(leg.get_data())]=true
   print(n," ",d," poses ",poses.size())
   assert(poses.size()>=9)
 var people=g.field_art.people
 for list in g.events.db.mobs.values():
  for m in list:assert(m.img in people.FOES)
 for file in people.FOES:
  var sheet=g.field_sheet(file,false,"011/28/1" if file=="c鱼.png" else "")
  var size=Image.load_from_file("res://assets/"+file).get_size()
  var im=sheet.get_image()
  assert(Vector2i(sheet.get_size())==size and im.get_size()==size*4)
  for d in 4:
   var seen={}
   for k in 4:
    var part=im.get_region(Rect2i(Vector2i(k,d)*size,size))
    var bounds=part.get_used_rect()
    assert(bounds.has_area())
    assert(bounds.position.x>0 and bounds.position.y>0 and bounds.end.x<size.x and bounds.end.y<size.y,file)
    seen[hash(part.get_data())]=true
   assert(seen.size()>=3,file)
 print("Field enemies OK")
 var unit=g.party[0]
 var sprite=unit.get_child(1)
 var start=unit.position
 var poses={}
 for cell in 5:
  g.train.step(g,g.cell+1,2)
  for f in 12:
   g.clock+=1./60.
   g.train.tick(g,1./60.)
   poses[[sprite.texture,sprite.frame]]=true
 assert(poses.size()>=16 and absf(unit.position.x-start.x-5.)<.001)
 for f in 18:
  g.clock+=1./60.
  g.train.tick(g,1./60.)
 assert(sprite.texture==walk.idle_sheets[sprite.texture.get_meta("walk_name")])
 g.camera(true)
 await photo("gait32-hud")
 g.train.cycle_leader(g)
 assert(g.train.shown==1)
 b.state.vitals={}
 b.state.vitals[str(b.members()[1])]=[1,0,{}]
 assert(g.kit.actor(1).hp==1)
 g.sys.minimap_visible=false
 await photo("gait32-leader")
 setup(14,14)
 g.mode="field"
 g.camera(true)
 await photo("gait32-three")
 if "--preview" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  await preview()
 print("Gait and party HUD OK")
 quit()

func preview():
 setup(7,6)
 g.town.place(3,47,16)
 g.mode="field"
 g.camera(true)
 root.size=Vector2i(1280,720)
 var grid=Control.new()
 g.hud.add_child(grid)
 var art=g.field_art.people
 var time=[0]
 grid.draw.connect(func():
  if time[0]<120:return
  grid.draw_rect(Rect2(0,0,1280,720),Color("202437"))
  var dir=[0,1,3,2][(time[0]-120)/36]
  for j in 15:
   var file=art.FOES[j]
   var sheet=g.field_sheet(file,false,"011/28/1" if file=="c鱼.png" else "")
   var size=sheet.get_size()/4.
   var box=size*minf(162./size.x,155./size.y)
   grid.draw_texture_rect_region(sheet,Rect2(Vector2(128+256*(j%5),91+171*(j/5))-box*.5,box),Rect2(Vector2(int(time[0]*7./30.)%4,dir)*size,size))
  for j in 5:
   var file=art.walk.ROWS.keys()[j]
   var k=int(time[0]*3.6*art.walk.RATE[j]*5/30.)%20
   grid.draw_texture_rect_region(art.walk.sheets[file][k%5],Rect2(64+256*j,521,128,192),Rect2(k/5*32,dir*48,32,48))
 )
 for f in 264:
  time[0]=f
  if f<120:
   if f%6==0 and f<108:g.train.step(g,g.cell+(1 if f<54 else -1),2 if f<54 else 1)
   g.clock+=1./30.
   g.train.tick(g,1./30.)
   g.camera(true)
  grid.queue_redraw()
  g.hud.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_jpg("res://verification/reports/gait32-%03d.jpg"%f,.96)==OK)

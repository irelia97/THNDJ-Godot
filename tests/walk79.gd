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
 setup(7,6)
 g.town.place(3,47,16)
 g.mode="field"
 g.camera(true)
 await photo("shops79")
 g.town.place(3,62,33)
 g.camera(true)
 await photo("wide79")
 var grid=Control.new()
 g.hud.add_child(grid)
 var sheets=[]
 for n in ["c辉夜.png","c辉夜-幻想乡（2）.png","c妹红.png","c妹红-幻想乡.png","c妖梦.png"]:
  g.field_sheet(n)
  var pair=g.field_art.people.walk.sheets[n]
  sheets.append(pair)
  for texture in pair:
   var atlas=texture.get_image()
   for k in 16:
    var r=atlas.get_region(Rect2i(k%4*160,k/4*240,160,240)).get_used_rect()
    assert(r.has_area() and r.end.y==226)
 for d in [0,1,3]:
  var draw=func():
   grid.draw_rect(Rect2(0,0,1280,720),Color("38434f"))
   for j in 5:
    for i in 8:
     grid.draw_texture_rect_region(sheets[j][i%2],Rect2(32+160*i,144*j,96,144),Rect2(i/2*32,d*48,32,48))
  grid.draw.connect(draw)
  grid.queue_redraw()
  await photo("walk79-"+str(d))
  grid.draw.disconnect(draw)
 var baseline=load("res://scripts/party_walk.gd").new()
 baseline.head_scale=1.
 var compare=[]
 for n in ["c辉夜.png","c辉夜-幻想乡（2）.png","c妹红.png","c妹红-幻想乡.png","c妖梦.png"]:
  compare.append(baseline.build(n))
 grid.draw.connect(func():
  grid.draw_rect(Rect2(0,0,1280,720),Color("34333e"))
  for j in 5:
   for i in 2:
    for d in 3:
     var tex=compare[j] if i==0 else sheets[j][0]
     var src=[Vector2(0,0),Vector2(32,48),Vector2(0,144)][d]
     grid.draw_texture_rect_region(tex,Rect2(8+256*j+i*120,240*d,144,216),Rect2(src,Vector2(32,48)))
 )
 grid.queue_redraw()
 await photo("compare79")
 grid.free()
 var board=Control.new()
 g.hud.add_child(board)
 var poses=[]
 for file in ["c妹红动作1.png","c辉夜动作1.png"]:
  poses.append(g.field_sheet(file))
 board.draw.connect(func():
  board.draw_rect(Rect2(0,0,1280,720),Color("393842"))
  var rows=[[3,0,1,4],[1,0,1],[0,5,2,12],[4,4,6,5]]
  for j in rows.size():
   var row=rows[j]
   board.draw_texture_rect_region(sheets[row[0]][0],Rect2(85,180*j+12,96,144),Rect2(0,0,32,48))
   for i in range(1,row.size()):
    var k=row[i]
    var small=j==0 or (j==2 and i==1)
    var cell=Vector2(32,48) if small else Vector2(64,64)
    board.draw_texture_rect_region(poses[0 if small else 1],Rect2(Vector2(130+280*i,148+j*180)-Vector2(cell.x*1.5,132),cell*3),Rect2(Vector2(k%4,k/4)*cell,cell))
 )
 await photo("poses79")
 board.free()
 setup(5,5)
 g.mode="talk"
 g.ix=1
 g.item=g.seq[0]
 g.track.frame()
 g.dialogue.sync(g)
 g.camera(true)
 await photo("dinner79")
 setup(7,6)
 root.size=Vector2i(1920,1080)
 g.town.place(3,43,29)
 g.mode="field"
 for x in [44,45,46]:assert(g.passages.rim(g,x+30*73))
 g.train.reset(g)
 g.train.trail[1][0]=g.cell-1
 g.train.tick(g,1.)
 g.camera(true)
 for j in 12:
  var dx=1 if j%6<3 else -1
  assert(g.passages.can_walk(g,g.cell,g.cell+dx,g.passages.occupancy(g)))
  g.train.step(g,g.cell+dx,2 if dx>0 else 1)
  for i in 12:
   g.clock+=1./60.
   g.train.tick(g,1./60.)
   g.camera()
   await process_frame
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   var p=g.cam.unproject_position(g.player.global_position)
   var k=Vector2(im.get_size())/Vector2(1280,720)
   var frame=im.get_region(Rect2i(Vector2i((p-Vector2(212,106))*k),Vector2i(Vector2(352,132)*k)))
   assert(frame.save_png("res://verification/reports/motion79-%03d.png"%(j*12+i))==OK)
 await photo("street79")
 print("Walk OK")
 g.queue_free()
 await process_frame
 await create_timer(.35).timeout
 quit()

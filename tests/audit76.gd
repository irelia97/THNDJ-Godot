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
 var grid=Control.new()
 g.hud.add_child(grid)
 var cells={}
 var total=0
 for stage in g.track.db:
  for line in stage[1].values():
   for row in line[1].values():
    total+=1
    var file=g.media.animation.scene_images.get(row[2],row[2])
    var key=file+" "+str(int(row[3]))
    if cells.has(key):continue
    var t=g.field_sheet(file)
    var im=t.get_image()
    var size=im.get_size()/4
    var loc=Vector2i(int(row[3])%4,int(row[3])/4)
    var area=im.get_region(Rect2i(loc*size,size)).get_used_rect()
    print(cells.size()," ",key," ",size," ",area)
    assert(area.has_area())
    cells[key]=[t,Rect2(Vector2(loc)*t.get_size()/4,t.get_size()/4)]
 var entries=cells.values()
 print("Audit ",total," roles ",entries.size()," poses")
 grid.draw.connect(func():
  grid.draw_rect(Rect2(0,0,1280,720),Color("475461"))
  for j in entries.size():
   var dest=Rect2(j%12*106,int(j/12)*100,104,98)
   var f=entries[j][1].size
   var size=f*minf(104/f.x,98/f.y)
   grid.draw_texture_rect_region(entries[j][0],Rect2(dest.get_center()-size/2,size),entries[j][1])
 )
 await photo("audit76")
 g.queue_free()
 await process_frame
 quit()

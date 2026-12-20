extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://interior_review_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(7,6)
 var used=[]
 for id in [17,19,20,21,23,22]:
  g.town.place(id,9,9,8)
  for prop in g.field_art.detail.props:
   if prop[0]=="scrolls":
    assert(prop[1] not in used)
    used.append(prop[1])
   if id==22 and prop[0]=="rooms":
    assert(prop[1]!=4)
    if prop[1]==10:assert(prop[2].x==9.5)
  if id in [20,22]:
   g.camera(true)
   await photo("room-"+str(id))
 assert(used.size()==12)
 g.cell=151
 assert(g.passages.attempt(g,0,-1)==131)
 g.cell=148
 assert(g.passages.attempt(g,0,-1)==148)
 var atlas=g.field_art.picture("scrolls").get_image()
 atlas.clear_mipmaps()
 atlas.resize(640,640)
 atlas.save_png("res://verification/reports/scroll-designs.png")
 b.set_level(4,5)
 g.sys.open("能力增强")
 g.sys.actor=1
 g.field_menu.focus=g.field_menu.CONTENT
 g.sys.index=4
 g.field_menu.pointer(g,Vector2(688,472))
 assert(g.sys.pending[4]==1)
 g.player_key(KEY_RIGHT)
 g.player_key(KEY_1)
 await photo("growth")
 var walk=g.field_art.people.walk
 var name="c幽幽子.png"
 g.field_art.people.sheet(name)
 var contact=Image.create(800,480,false,Image.FORMAT_RGBA8)
 for d in 4:
  for i in 10:
   var frame=walk.sheets[name][2*i%5].get_image().get_region(Rect2i(int(i*2/5)*160,d*240,160,240))
   frame.resize(80,120)
   contact.blit_rect(frame,Rect2i(0,0,80,120),Vector2i(i*80,d*120))
 contact.save_png("res://verification/reports/director-walk.png")
 print("Interior, scrolls and growth OK")
 g.queue_free()
 await process_frame
 quit()

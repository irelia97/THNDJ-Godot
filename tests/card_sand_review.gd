extends "res://tests/ring_check.gd"

class Grid extends Node2D:
 var g

func shot(label):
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
 for loc in [[35,54,10],[36,51,20]]:
  g.stage=g.route.find_custom(func(r):return r[5]==g.interlude.DESERT)
  g.town.place(loc[0],loc[1],loc[2],2)
  g.update_mask()
  g.camera(true)
  g.hud.queue_redraw()
  await shot("sand-"+str(loc[0]))
 g.combat.state.variables["25"]=26
 g.stage=g.route.find_custom(func(r):return r[5]==g.interlude.TOWN)
 g.town.place(37,9,37,4)
 g.update_mask()
 g.camera(true)
 g.hud.queue_redraw()
 await shot("shard-37")
 for key in ["002/12/1","034/1/1"]:
  var c=g.chapter
  c.flow={"key":key}
  c.images.clear()
  c.child.hide()
  c.show()
  for row in g.vm.pages[key]:
   if row[0]==231:
    c.media(231,row[2])
    var panel=c.images[int(row[2][0])]
    panel.alpha=1.
    panel.pos=Vector2.ZERO
  c.queue_redraw()
  await shot("heading-"+key.left(3))
 g.chapter.hide()
 b.ring.reset(g)
 var units={}
 for group in b.db.groups.values():
  for u in group:units[int(u.id)]=u
 for u in units.values():print(u.id," ",u.img)
 var grid=Grid.new()
 grid.g=g
 g.hud.add_child(grid)
 grid.draw.connect(func():
  grid.draw_rect(Rect2(0,0,1280,720),Color("211d38"))
  for i in units.size():
   var u=units.values()[i]
   var p=Vector2(55+i%10*127,48+floori(i/10.)*116)
   assert(b.ring.enemy_face(grid,u,p,41,true))
   assert(b.ring.enemy_face(grid,u,p+Vector2(55,24),20,false))
   grid.draw_string(g.hud.font,p+Vector2(-51,60),str(int(u.id))+u.name,HORIZONTAL_ALIGNMENT_CENTER,120,14)
  for i in 10:
   var a={"id":i+1,"hp":100,"maxhp":100}
   b.ring.face(grid,a,Vector2(61+125*i,645),44)
 )
 print("Roster ",units.size())
 await shot("portrait-grid")
 grid.hide()
 var art=Grid.new()
 g.hud.add_child(art)
 art.draw.connect(func():
  art.draw_rect(Rect2(0,0,1280,720),Color("211d38"))
  for n in g.portraits.PANELS:
   var id=g.portraits.PANELS[n]
   var rect=Rect2([0,-104,306,539,1010][id],36,576,432)
   art.draw_texture_rect(g.artwork(n),rect,false)
  var j=0
  for n in g.portraits.heads:
   var t=g.artwork(n)
   assert(t.get_width()>=300,n)
   art.draw_texture_rect(t,Rect2(j%22*58,515+int(j/22)*66,58,58),false)
   j+=1
 )
 await shot("chapter-portraits")
 art.hide()
 g.hud.hide()
 g.cinema.show()
 g.cinema.active=true
 g.cinema.pics={1:[g.tex("p莲子立体绘.png"),Vector3(0,0,255),Color.WHITE],2:[g.tex("p梅莉立体绘.png"),Vector3(0,0,255),Color.WHITE]}
 g.cinema.queue_redraw()
 await shot("traveller-scene")
 print("Cards and sand rendered")
 quit()

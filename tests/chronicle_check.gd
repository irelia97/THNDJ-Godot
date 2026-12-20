extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://chronicle_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true

 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.start=true
 g.title.ticks=88
 g.title.choice=3
 g.key(KEY_ENTER)
 g.title.hide()
 var c=g.chronicle
 assert(g.mode=="chronicle" and c.rows.is_empty() and g.music.stream!=null)
 await photo("chronicle")
 g.key(KEY_ENTER)
 assert(c.line==-1)
 g.key(KEY_ESCAPE)
 assert(g.mode=="title")
 b.state.titles={"31":true}
 for row in c.catalog:b.state.titles[row.id]=true
 g.key(KEY_ENTER)
 assert(c.rows.size()==15)
 await photo("wings")
 for row in c.rows:
  assert(c.rows[c.index]==row)
  g.key(KEY_ENTER)
  assert(c.line==0)
  if row.id=="161":await photo("chronicle-read")
  g.key(KEY_ESCAPE)
  for role in row.roles:assert(c.texture(role)!=null)
  assert(c.texture(row.banner)!=null)
  g.key(KEY_DOWN)
 g.key(KEY_ESCAPE)
 b.state.titles={}
 g.key(KEY_ENTER)
 assert(c.rows.size()==15)
 DirAccess.remove_absolute(g.SAVE+".chronicle")
 var out="res://verification/reports/"
 var sheet=g.tex("c八云紫.png").get_image()
 assert(sheet.get_size()==Vector2i(640,960))
 sheet.save_png(out+"yukari_walk.png")
 var panel=g.tex("p八云紫立体绘.png").get_image()
 assert(panel.get_width()==2048)
 var faces=Image.create(3740,1240,false,Image.FORMAT_RGBA8)
 var i=0
 for suffix in ["","happy","happy2","angry","sup","think","think2","em","em2","em3"]:
  var face=g.tex("hyukari"+suffix+".png").get_image()
  assert(face.get_size()==Vector2i(748,620))
  face.convert(Image.FORMAT_RGBA8)
  faces.blit_rect(face,Rect2i(0,0,748,620),Vector2i(i%5*748,i/5*620))
  i+=1
 faces.resize(935,310,Image.INTERPOLATE_LANCZOS)
 faces.save_png(out+"yukari_faces.png")
 print("OK chronicle and Yukari")
 quit()

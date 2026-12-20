extends "res://tests/network_shop.gd"

func shot(label):
 g.camera(true)
 g.dialogue.sync(g)
 g.dialogue.reveal(g)
 g.hud.skin.bind(g.hud)
 var node=g.hud.skin.speaker(g.item[1][0])
 var anchor=g.hud.skin.anchor(g.item[1][0])
 print(label," ",g.ix," ",g.item[1][0]," ",node," ",anchor)
 assert(not anchor.is_empty())
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 print("box ",g.hud.skin.last_box," tip ",g.hud.skin.last_tip)
 assert(g.hud.skin.last_box.end.y<anchor[0].y)
 assert(root.get_texture().get_image().save_png("res://verification/reports/visitor-"+label+".png")==OK)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://visitors-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 g.town.place(30,14,32,8)
 for page in ["030/4/2","030/4/3"]:
  for name in ["电脑S","电脑M"]:
   assert(g.visitors.portrait(page,name)=="")
 assert(g.visitors.portrait("030/4/2","乖巧的少女")!="")
 var body=g.visitors.get_art("bS娘.png").get_image()
 assert(body.get_pixel(170,172).r>body.get_pixel(74,172).r)
 assert(body.get_height()==575)
 var crop=g.combat.ring.VISITOR_FACE
 var radius=roundi(g.combat.ring.ENEMY_RADIUS*crop[3])
 var face_image=g.visitors.get_art("hVisitorS.png").get_image()
 var preview=face_image.get_region(Rect2i(crop[1]-radius,crop[2]-radius,radius*2,radius*2))
 for y in preview.get_height():
  for x in preview.get_width():
   if Vector2(x-radius,y-radius).length()>radius:preview.set_pixel(x,y,Color.TRANSPARENT)
 preview.resize(112,112,Image.INTERPOLATE_LANCZOS)
 assert(preview.save_png("res://verification/reports/visitor-S-ring.png")==OK)
 open_pc(0)
 g.combat.state.gold=5000
 var rows=g.kit.wares()
 g.town.cursor=rows.find_custom(func(r):return r.id==194)
 next()
 next()
 next(KEY_ESCAPE)
 for i in 110:
  if g.mode=="talk" and g.item[1][0]=="乖巧的少女":break
  next()
 assert(g.mode=="talk" and g.item[1][0]=="乖巧的少女")
 await shot("S")
 assert(g.save_game())
 g.restore()
 g.until=0
 await shot("reload")
 for n in 28:
  if g.mode=="talk" and "你们买走的吧" in g.item[1][1]:break
  next()
 assert(g.mode=="talk" and g.item[1][1].ends_with("吧|||"))
 await shot("S-line")
 for page in ["010/19/1","043/12/1"]:
  var data=g.second.db.places[page]
  g.mode="field"
  g.combat.state.variables["25"]=24 if data[0]==10 else 39
  g.town.place(int(data[0]),data[1]+1,data[2],4)
  g.until=0
  g.second.start(page)
  settle()
  until("talk")
  await shot("M"+str(int(data[0])))
  if data[0]==10:
   assert(g.item[1][1]=="可恶啊！！！")
   assert(g.visitors.portrait(page,g.item[1][0],g.item[1][1])=="hVisitorM0.png")
 for letter in ["M","S"]:
  for i in 4:
   var face=g.visitors.get_art("hVisitor"+letter+str(i)+".png")
   print(letter,i," ",face.get_size())
   assert(face.get_height()>600 and face.get_height()<710)
 g.town.place(32,15,29,8)
 var count=0
 for a in g.npcs:
  var sp=a[2].get_child(1)
  if a[1]=="032/2/2":
   assert(sp.texture==g.field_art.images["hall_desert"] and sp.hframes==1)
   count+=1
  elif int(a[1].get_slice("/",1)) in [1,3,4,5,6,7,8,12]:
   assert(sp.texture==g.field_art.picture("hall_relics") and sp.hframes==3)
   count+=1
 assert(count==9)
 print("Visitors OK")
 quit()

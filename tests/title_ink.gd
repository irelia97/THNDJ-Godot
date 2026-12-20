extends "res://tests/interlude_save.gd"

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://title-ink-"+str(OS.get_process_id())
 root.add_child(g)
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 g.set_process(false)
 g.muted=true
 g.title.hide()
 g.hud.hide()
 g.cinema.g=g
 g.chapter.child.hide()
 var n=0
 for name in g.TitleInk.TITLES.keys()+g.TitleInk.SHOP:
  var shop=name in g.TitleInk.SHOP
  var tex=g.artwork("p"+name if shop else name)
  assert(tex.get_size()==Vector2(640,480))
  assert(tex.get_image().get_width()==2560)
  if shop:assert(g.tex("cine_pictures_"+name)==tex)
  g.chapter.visible=not shop
  g.cinema.visible=shop
  if shop:
   g.cinema.pics[1]=[tex,Vector3(0,0,255),Color.WHITE]
   g.cinema.queue_redraw()
  else:
   g.chapter.flow={"key":g.interlude.TITLE if n==2 else "002/12/1"}
   g.chapter.images={1:{"tex":tex,"pos":Vector2.ZERO,"alpha":1.}}
   if n in [1,2]:
    g.chapter.images[2]={"tex":tex,"pos":Vector2.ZERO,"alpha":1.}
    if n==2:g.chapter.images[3]=g.chapter.images[2]
   g.chapter.queue_redraw()
  if DisplayServer.get_name()!="headless":
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://verification/reports/title-ink-%d.png"%n)
  n+=1
 print("Title ink OK ",n)
 quit()

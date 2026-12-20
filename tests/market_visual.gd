extends "res://tests/ring_check.gd"

const LINE="您尝尝这瓣橘子。酸不酸？"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://market-visual-%d.json"%OS.get_process_id()
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 g.set_process(false)
 g.title.hide()
 g.muted=true
 for c in LINE:assert(g.dialogue.glyphs.has(c),c)
 var sheet=g.tex("c八云紫.png").get_image()
 assert(sheet.get_size()==Vector2i(640,960))
 sheet.clear_mipmaps()
 for i in 16:
  var count=0
  for y in range(153,208):
   for x in range(160):
    var c=sheet.get_pixel(i%4*160+x,i/4*240+y)
    if c.a>.8 and c.b-c.r>.12:count+=1
  assert(count>350,str([i,count]))
 assert(sheet.save_png("res://verification/reports/yukari-walk.png")==OK)
 g.hud.draw.connect(func():
  g.hud.box(0,0,1280,720,Color("122338"))
  g.dialogue.draw(g.hud,LINE,100,360,1080,48,Color.WHITE,false,true))
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var line=root.get_texture().get_image()
 var size=line.get_size()
 assert(line.get_region(Rect2i(0,size.y*2/5,size.x,size.y/5)).save_png("res://verification/reports/market-line.png")==OK)
 print("Market dialogue and 16 walk frames OK")
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
  channel.stream=null
 g.queue_free()
 await create_timer(.5,true,false,true).timeout
 quit()

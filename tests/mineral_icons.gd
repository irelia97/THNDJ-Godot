extends "res://tests/ring_check.gd"

const NAMES=["铁矿石","银矿石","矿石","石灰石1","黄金1","黑曜石板1","钻石1","绿宝石1","珍珠1","神秘水晶","境界石","星界琉璃","德布罗意残片"]
var sheet=Node2D.new()

func draw_icons():
 sheet.draw_rect(Rect2(0,0,1280,720),Color("101c30"))
 for i in NAMES.size():
  var p=Vector2(52+170*(i%7),55+300*(i/7))
  var tex=g.artwork("i"+NAMES[i]+".png")
  sheet.draw_texture_rect(tex,Rect2(p,Vector2(128,128)),false)
  sheet.draw_string(g.hud.font,p+Vector2(0,166),NAMES[i].trim_suffix("1"),1,128,20,Color("fff2d4"))
  for size in [24,44]:
   sheet.draw_texture_rect(tex,Rect2(p+Vector2(20 if size==24 else 66,236-size),Vector2(size,size)),false)

func capture(label):
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im.save_png("res://verification/reports/mineral-"+label+".png")==OK)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://mineral_test_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(15,13)
 for item in NAMES:
  var key="i"+item+".png"
  var tex=g.artwork(key)
  assert(tex.get_size()==Vector2(24,24))
  assert(tex.get_image().get_size()==Vector2i(256,256))
  assert(g.source_image(key).get_size()==Vector2i(192,192))
 assert(g.kit.reward_icon("31")=="i铁矿石.png")
 print("13 vector textures and HD fallbacks OK")
 if DisplayServer.get_name()!="headless":
  g.mode="field"
  g.hud.achievements=["31"]
  g.hud.achievement_age=2.
  g.hud.queue_redraw()
  await capture("reward")
  g.hud.hide()
  var preview=CanvasLayer.new()
  preview.layer=110
  root.add_child(preview)
  preview.add_child(sheet)
  sheet.draw.connect(draw_icons)
  sheet.queue_redraw()
  await capture("items")
 sheet.free()
 g.content.stop()
 g.queue_free()
 await create_timer(.4).timeout
 print("Mineral review OK")
 quit()


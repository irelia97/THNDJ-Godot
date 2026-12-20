extends "res://tests/mineral_icons.gd"

const KEYS=["i合体技能.png","i灵-魔法.png","i物理-月.png","i物理-水.png","i物理-金.png","i丝绸.png","i人参.png","i六一式.png","i天然气1.png","i奶粉1.png","i寒月优昙花.png","i怨念紫瓶.png","i新鲜草莓.png","i猫盒.png","i甜蜜蛋糕.png","i番薯1.png","i称号-ASSIST_ROLE_ID.png","i称号-COMMON_EVENT.png","i称号-GOLD.png","i称号-LEVEL_UP_POINT.png","i称号-RECIPE_ID.png","i称号-TALENT_POINT.png","i红色染料.png","i蓝火1.png","i蓬莱人形.png","i蔷薇调料.png","i香水.png","i高级洋酒1.png","i魂体.png","i鱼籽酱.png","i黑暗魔导书.png","i鼠儿果.png"]
const LABELS=["合体技能","灵·魔法","物理·月","物理·水","物理·金","丝绸","人参","六一式","天然气","奶粉","寒月优昙花","怨念紫瓶","新鲜草莓","猫盒","甜蜜蛋糕","番薯","援助角色","公共事件","金钱","属性点","食谱","天赋点","红色染料","蓝火","蓬莱人形","蔷薇调料","香水","高级洋酒","魂体","鱼籽酱","黑暗魔导书","鼠儿果"]

func draw_icons():
 sheet.draw_rect(Rect2(0,0,1280,720),Color("101c30"))
 for i in KEYS.size():
  var p=Vector2(16+158*(i%8),16+176*(i/8))
  var tex=g.artwork(KEYS[i])
  sheet.draw_texture_rect(tex,Rect2(p+Vector2(23,0),Vector2(96,96)),false)
  sheet.draw_string(g.hud.font,p+Vector2(0,119),LABELS[i],1,142,17,Color("fff2d4"))
  for side in [24,36]:
   sheet.draw_texture_rect(tex,Rect2(p+Vector2(32 if side==24 else 75,162-side),Vector2(side,side)),false)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://icons_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 var indexed=0
 var extra=0
 for file in DirAccess.get_files_at("res://art/ink"):
  if not file.begins_with("i") or not file.ends_with(".svg"):continue
  var key=file.get_basename()+".png"
  var tex=g.artwork(key)
  var im=tex.get_image()
  assert(im.has_mipmaps() and im.get_used_rect().has_area(),key)
  if g.hd.has(key):
   var row=g.hd[key]
   assert(row[4]=="svg" and row[3]==8,key)
   assert(tex.get_size()==Vector2(row[1],row[2]),key)
   assert(g.source_image(key).get_size()==Vector2i(row[1]*8,row[2]*8),key)
   if key in KEYS:
    assert(im.get_size()==Vector2i(row[1]*32/3,row[2]*32/3),key)
    assert(im.get_pixel(0,0).a==0.,key)
   indexed+=1
  else:extra+=1
 assert(indexed>=232 and extra>=15)
 print("SVG checks OK ",indexed," indexed + ",extra," direct")
 if DisplayServer.get_name()!="headless":
  g.hud.hide()
  var preview=CanvasLayer.new()
  preview.layer=110
  root.add_child(preview)
  preview.add_child(sheet)
  sheet.draw.connect(draw_icons)
  sheet.queue_redraw()
  await capture("remaining")
 sheet.free()
 g.content.stop()
 g.queue_free()
 await create_timer(.4).timeout
 print("Item review OK")
 quit()

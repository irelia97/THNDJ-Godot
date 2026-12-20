extends "res://tests/ring_check.gd"

func shot(label):
 if DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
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
 var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
 f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
 f.close()
 g.restore()
 b.state.variables["25"]=27
 g.stage=g.route.find_custom(func(r):return r[5]==g.interlude.CONTEST)
 for loc in [[37,23,23],[45,15,17]]:
  g.town.place(loc[0],loc[1],loc[2],8)
  g.mode="field"
  var wind=g.world.get_node("SandGust")
  wind.set_process(false)
  assert(wind.in_town and wind.pause>=30. and wind.pause<=35.)
  wind._process(wind.pause+.01)
  wind._process(wind.duration*.5)
  assert(wind.visible and wind.material.get_shader_parameter("strength")>.4)
  wind._process(wind.duration-wind.age+.01)
  assert(not wind.visible and wind.age+wind.pause>=30. and wind.age+wind.pause<=35.)
 var c=g.cinema
 c.g=g
 for name in ["p比那名居天子立体绘.png","p永江衣玖立体绘.png"]:
  c.reset()
  c.queue=[[1,231,[1,name,0,0,0,0,100,100,255,0],[]],[2,222,["t010-Random02.png",20],[]],[3,106,[100],[]],[4,235,[1],[]],[5,222,["t010-Random02.png",20],[]],[6,106,[5],[]]]
  c.tick(0.)
  assert(c.pics[1][1].z==0.)
  c.tick(.5)
  assert(is_equal_approx(c.pics[1][1].z,127.5))
  c.tick(4.5)
  assert(c.pics[1][1].z==255.)
  c.tick(.5)
  assert(is_equal_approx(c.pics[1][1].z,127.5))
  c.tick(.5)
  assert(c.pics.is_empty() and c.panels.is_empty())
 c.reset()
 var face=g.artwork("htenshicry.png").get_image()
 var calm=g.artwork("htenshi.png").get_image()
 assert(face.get_size()==calm.get_size())
 assert(face.get_pixel(187,162)==calm.get_pixel(187,163))
 assert(face.get_pixel(155,178)!=calm.get_pixel(155,178))
 for file in ["htenshicry.png","hmeili2.png","hK2.png","hM2.png","hiku.png"]:
  var skin=g.hud.skin
  skin.bind(g.hud)
  var rect=skin.portrait_rect(file,600.,400.,212.)
  print(file," ",rect," edge ",skin.portrait_bounds[file])
  assert(absf(rect.position.y+rect.size.y*skin.portrait_bounds[file]-400.)<.01)
 g.mode="read"
 g.reading=[["？？？","身上散发着一种独特的感觉，这是什么感觉呢，所谓的灵力场是不是就是这个呢？","hmeili2.png"]]
 g.line_no=0
 g.source="test"
 g.dialogue.reveal(g)
 await shot("dialogue-edge")
 g.reading=[["天子","……","htenshicry.png"]]
 g.dialogue.reveal(g)
 await shot("dialogue-tenshi-cry")
 print("Chapter staging OK")
 quit()



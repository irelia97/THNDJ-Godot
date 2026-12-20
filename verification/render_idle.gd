extends "res://tests/ring_check.gd"
var pane=Node2D.new()
var seconds=0.
var early=false
var font=SystemFont.new()
func lineup():
 var h=pane
 var positions=[224.,640.,1056.]
 h.draw_rect(Rect2(0,0,1280,720),Color("171522"))
 for i in 3:
  var id=([2,1,5] if early else [4,3,5])[i]
  var foot=Vector2(positions[i],568)
  var c=[Color("edbbc6"),Color("ffa684"),Color("b1ccf5")][i]
  var x=foot.x
  h.draw_rect(Rect2(x-196,34,392,652),Color("272533"))
  for j in 70:
   h.draw_circle(Vector2(x,422),260-j*2,Color(c,.0018))
  h.draw_line(Vector2(x-155,568),Vector2(x+155,568),Color(c,.19),1.5,true)
  h.draw_set_transform(foot+Vector2(0,1),0.,Vector2(1.,.13))
  for j in 24:
   h.draw_circle(Vector2.ZERO,95-j*2,Color(0,0,0,.05))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  h.draw_string(font,Vector2(x-150,99),["蓬莱山辉夜","藤原妹红","魂魄妖梦"][i],HORIZONTAL_ALIGNMENT_CENTER,300,32,c)
  b.idle.paint(b,h,id,foot,385.,seconds,Color.TRANSPARENT)
  h.draw_string(font,Vector2(x-180,642),["花枝与袖摆","握拳与重心转换","扶刀与屈膝"][i],HORIZONTAL_ALIGNMENT_CENTER,360,22,Color("dbd7e1"))

func run():
 seed(813)
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://idle_preview_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.title.hide()
 setup(14,13)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.fight()
 g.events.scene=""
 g.clear_curtain()
 for unit in b.state.team:
  unit.hp=unit.maxhp
  print(unit.id," ",unit.name)
 root.content_scale_size=Vector2i(1280,720)
 root.size=root.content_scale_size
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 font.font_names=["Microsoft YaHei UI","Microsoft YaHei"]
 var layer=CanvasLayer.new()
 layer.layer=120
 root.add_child(layer)
 layer.add_child(pane)
 pane.draw.connect(lineup)
 var out=OS.get_environment("TH_PREVIEW_DIR")
 DirAccess.make_dir_recursive_absolute(out)
 var quick="--quick" in OS.get_cmdline_user_args()
 for segment in 3:
  early=segment==1
  pane.visible=segment!=2
  for i in (4 if quick else 240):
   seconds=i*(.22 if quick else .025)
   g.idle_seconds=seconds
   g.clock=seconds
   b.elapsed=seconds
   g.hud.queue_redraw()
   pane.queue_redraw()
   await RenderingServer.frame_post_draw
   var pic=root.get_texture().get_image()
   var file=out.path_join("%d-%04d.jpg"%[segment,i])
   assert(pic.save_jpg(file,.97)==OK)
  print("segment ",segment," frames done")
 g.music.stop()
 g.bg.stop()
 g.queue_free()
 layer.queue_free()
 await create_timer(.5).timeout
 print("Idle preview OK")
 quit()

extends SceneTree
var frames=preload("res://scripts/action_frames.gd").new()
var font=SystemFont.new()
var panel=Node2D.new()
var poses=[[16,17,20,24],[16,17,18,23],[16,17,20,23]]
var cues=[["捏诀","提膝","出拳","力竭"],["凝神","举枝","施令","力竭"],["静心","拔刀","斩击","收刀"]]
func _initialize():
 run.call_deferred()

func run():
 root.content_scale_size=Vector2i(1440,1080)
 root.size=root.content_scale_size
 font.font_names=["Microsoft YaHei UI","Microsoft YaHei"]
 root.add_child(panel)
 panel.draw.connect(paint)
 await RenderingServer.frame_post_draw
 var path=OS.get_environment("TH_PREVIEW_DIR").path_join("三人动作表情.png")
 assert(root.get_texture().get_image().save_png(path)==OK)
 quit()

func paint():
 panel.draw_rect(Rect2(0,0,1440,1080),Color("181824"))
 for row in 3:
  for col in 4:
   var index=poses[row][col]
   var foot=Vector2(180+360*col,309+360*row)
   panel.draw_rect(Rect2(foot-Vector2(173,302),Vector2(346,347)),Color(["392835","31283d","272c40"][row]))
   panel.draw_set_transform(foot,0.,Vector2(1.,.12))
   panel.draw_circle(Vector2.ZERO,94.,Color("120f1a91"),true,-1,true)
   panel.draw_set_transform_matrix(Transform2D.IDENTITY)
   frames.draw(panel,row+3,index,foot+Vector2(25 if row==2 and col==2 else 0,0),285.)
   panel.draw_string(font,foot+Vector2(-150,31),["妹红","辉夜","妖梦"][row]+"   /   "+cues[row][col],HORIZONTAL_ALIGNMENT_CENTER,300,20,Color("ffe2b9"))

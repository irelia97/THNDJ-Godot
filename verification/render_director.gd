extends SceneTree
var frames=preload("res://scripts/director_fx.gd").new()
var font=SystemFont.new()
var panel=Node2D.new()
var idle=preload("res://scripts/trio_guard.gd").new()
var poses=[[0,-1,2,6],[3,4,5,9],[10,7,8,2]]
var cues=[["幽幽子","妖梦","压身","引蝶"],["举刀","横斩","下斩","入鞘"],["收刀","受击","浮空","反向压身"]]
func _initialize():
 run.call_deferred()

func run():
 root.content_scale_size=Vector2i(1440,1080)
 root.size=root.content_scale_size
 font.font_names=["Microsoft YaHei UI","Microsoft YaHei"]
 panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 root.add_child(panel)
 panel.draw.connect(paint)
 await RenderingServer.frame_post_draw
 var path=OS.get_environment("TH_PREVIEW_DIR").path_join("幽幽子动作表情.png")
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
   var pos=foot+Vector2(-23 if index==4 else 0,-113 if index==8 else 0)
   if index==-1:idle.paint(null,panel,5,pos,285.,0.,Color.TRANSPARENT)
   else:frames.frame(panel,index,pos,285.,-1. if row==2 and col==3 else 1.)
   panel.draw_string(font,foot+Vector2(-150,31),cues[row][col],HORIZONTAL_ALIGNMENT_CENTER,300,20,Color("ffe2b9"))

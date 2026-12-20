extends SceneTree
var frames=preload("res://scripts/dojo_opponents.gd").new()
var font=SystemFont.new()
var panel=Node2D.new()
var units=[{"id":10},{"id":11},{"id":22}]
var poses=[[0,1,3,7,8],[6,2,5,7,8],[0,2,5,7,8]]
var cues=[["珠姬","前踏","横斩","受击","浮空"],["纪梨乃","举刀","跃斩","受击","浮空"],["黑衣人1","引光","施法","受击","浮空"]]
func _initialize():
 run.call_deferred()

func run():
 root.content_scale_size=Vector2i(1800,1080)
 root.size=root.content_scale_size
 font.font_names=["Microsoft YaHei UI","Microsoft YaHei"]
 panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 root.add_child(panel)
 panel.draw.connect(paint)
 await RenderingServer.frame_post_draw
 var path=OS.get_environment("TH_PREVIEW_DIR").path_join("道场三敌动作.png")
 assert(root.get_texture().get_image().save_png(path)==OK)
 quit()

func paint():
 panel.draw_rect(Rect2(0,0,1800,1080),Color("181824"))
 for row in 3:
  for col in 5:
   var index=poses[row][col]
   var foot=Vector2(180+360*col,309+360*row)
   panel.draw_rect(Rect2(foot-Vector2(173,302),Vector2(346,347)),Color(["392835","31283d","272c40"][row]))
   panel.draw_set_transform(foot,0.,Vector2(1.,.12))
   panel.draw_circle(Vector2.ZERO,94.,Color("120f1a91"),true,-1,true)
   panel.draw_set_transform_matrix(Transform2D.IDENTITY)
   var unit=units[row]
   var height=278. if row==2 else 259.
   var pose=frames.sample(unit,index,height)
   var pos=foot+Vector2(pose[1].x*(pose[2]-.5),-94. if index==8 else 0.)
   frames.draw(panel,unit,index,pos,height)
   panel.draw_string(font,foot+Vector2(-150,31),cues[row][col],HORIZONTAL_ALIGNMENT_CENTER,300,20,Color("ffe2b9"))

extends SceneTree
const Q=preload("res://scripts/q_sprites.gd")
var opponents=preload("res://scripts/dojo_opponents.gd").new()
var frames=preload("res://scripts/action_frames.gd").new()
var director=preload("res://scripts/director_fx.gd").new()
var actor_poses=preload("res://scripts/battle_poses.gd").new()
var sheet=Node2D.new()
var page=0
func _initialize():
 run.call_deferred()

func run():
 root.content_scale_size=Vector2i(1440,900)
 root.size=Vector2i(1440,900)
 root.add_child(sheet)
 sheet.draw.connect(paint)
 for i in 5:
  page=i
  sheet.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  assert(im.save_png("res://verification/reports/q-poses-%d.png"%i)==OK)
 print("Q sprite gallery OK")
 quit()

func paint():
 sheet.draw_rect(Rect2(0,0,1440,900),Color("354054"))
 for j in 6:
  sheet.draw_line(Vector2(0,140+j*150),Vector2(1440,140+j*150),Color("64708a"))
  for k in 8:
   var n=j*8+k
   var pos=Vector2(k*180+90,j*150+140)
   var s
   if page==0:
    if n<16:s=Q.blade(n,112.,false)
    elif n<32:s=Q.spell(n-16,112.,false)
    else:s=director.sample(n-32,112.)
   elif page==1:
    var id=[2,10,11,22][int(n/12)]
    s=opponents.sample({"id":id},n%12,112.)
   elif page==2:
    if j<5:
     if k<3:s=Q.hit(j+1,k,112.,false)
     elif k<6:s=Q.hit(j+1,k-3,112.,true)
     elif j>=2:s=frames.frame(j+1,frames.STANCES[j+1][k-6],112.)
     else:continue
    elif k==0:s=opponents.sample({"id":2},12,112.)
    else:continue
   else:
    var idx=n%40
    var tex=actor_poses.pose(actor_poses.SHEETS[int(idx/8)],idx%8+(8 if page==4 else 0))
    s=Q.sample(tex,112./294.,.5,idx in [13,14,15,24,25,26,27,29,30,31])
   assert(s[1].x>0. and s[1].y>0.)
   var box=Rect2(pos-s[1]*Vector2(s[2],1.),s[1])
   if s[3]:box.size.x*=-1.
   sheet.draw_texture_rect_region(s[0],box,s[4])

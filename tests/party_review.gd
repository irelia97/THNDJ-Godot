extends "res://tests/ring_check.gd"

func preview():
 var h=g.hud
 h.draw_set_transform_matrix(h.get_global_transform_with_canvas().affine_inverse())
 h.draw_rect(Rect2(0,0,1280,720),Color("142137"))
 var old=b.ring.center
 # The two story states of Merry share their portrait and crest.
 for i in 9:
  var a={"id":i+1,"hp":100,"maxhp":100}
  var p=Vector2(130+i*253,120) if i<5 else Vector2(110+(i-5)*212,405)
  b.ring.face(h,a,p,98)
  b.ring.center=p+Vector2(0,139)
  b.ring.crest(h,a)
 b.ring.center=old
 for u in b.db.groups["49"]:
  var p=Vector2(958 if u.img=="b萃香.png" else 1170,405)
  assert(b.ring.enemy_face(h,u,p,98,false))
  assert(b.ring.enemy_face(h,u,p+Vector2(0,139),24,true))
 var small=b.db.groups["50"][0]
 assert(small.img=="b小萃香.png")
 assert(b.ring.ONI_HEADS[small.img]==b.ring.ONI_HEADS["b萃香.png"])
 var walk=g.field_art.people.sheet("c莲子.png")
 for i in 4:
  h.draw_texture_rect_region(walk,Rect2(400+124*i,566,96,144),Rect2([0,0,1,0][i]*32,[0,1,1,3][i]*48,32,48))

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://party-review-"+str(OS.get_process_id())
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 g.title.hide()
 root.position=Vector2i(9000,9000)
 root.size=Vector2i(1280,720)
 root.content_scale_size=root.size
 b=g.combat
 b.ring.reset(g)
 g.hud.draw.connect(preview)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var frame=root.get_texture().get_image()
 print(frame.get_size())
 assert(frame.get_region(Rect2i(0,0,1280,720)).save_png("res://verification/reports/party-review.png")==OK)
 for channel in g.find_children("*","AudioStreamPlayer",true,false):
  channel.stop()
  channel.stream=null
 g.queue_free()
 await create_timer(.65,true,false,true).timeout
 quit()

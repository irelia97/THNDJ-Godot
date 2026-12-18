extends "E:/THNDJ/TH813HD/tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://hd_check_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true

 g.set_process(false)
 g.set_process_unhandled_input(false)
 if original:assert(g.hd.is_empty() and g.dialogue.atlas_factor==1)
 else:assert(g.hd.size()>=525 and g.dialogue.atlas_factor==2)
 g.title.hide()
 setup(7,6)
 g.town.place(3,43,29)
 g.mode="field"
 g.hud.hide()
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1920,1080)
 var width=int(g.m.w)
 var best=[]
 var occ=g.passages.occupancy(g)
 for start in g.m.zone:
  var pos=int(start)
  if pos/width<9 or pos/width>int(g.m.h)-15:continue
  var route=[]
  for i in 11:
   if not g.passages.can_walk(g,pos,pos+width,occ) or g.passages.maps["3"].cells.has(str(pos+width)):break
   route.append(pos)
   pos+=width
  if route.size()>best.size():best=route
  if best.size()>=10:break
 print("Lane ",best)
 assert(best.size()>=7)
 g.cell=best[1]
 g.train.reset(g)
 g.train.trail[1][0]=best[0]
 g.train.tick(g,2.)
 g.camera(true)
 g.controls.active[123]="down"
 print("Walk rate ",g.media.motion.walk_frame_rate," speed ",g.train.speed)
 var changes=[0,0]
 var poses=[[],[]]
 var speed=[]
 for i in 60:
  var prev=g.player.position
  g._process(1./60.)
  for j in 2:
   var sprite=g.party[j].get_child(1)
   var pose=[sprite.texture,sprite.frame]
   if i>0 and poses[j]!=pose:changes[j]+=1
   poses[j]=pose
  speed.append(snappedf(g.player.position.z-prev.z,.0001))
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  var p=g.cam.unproject_position(g.party[1].global_position)
  var k=Vector2(im.get_size())/Vector2(1280,720)
  var frame=im.get_region(Rect2i(Vector2i((p-Vector2(100,101))*k),Vector2i(Vector2(200,172)*k)))
  assert(frame.save_png("E:/THNDJ/TH813HD/verification/reports/pkg-down81-%03d.png"%i)==OK)
 print("Changes ",changes," Travel ",speed)
 g.queue_free()
 await process_frame
 quit()



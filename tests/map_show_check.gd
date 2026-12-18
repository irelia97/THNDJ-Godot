extends SceneTree
var g
var b
func _initialize():
 run.call_deferred()

func setup(stage,progress):
 b.reset()
 g.town.init_state()
 b.state.variables={"25":progress,"41":0}
 b.state.flags["3"]=1
 g.enter(stage)

var capture="--capture-map_show" in OS.get_cmdline_user_args()
func snapshot(label):
 if not capture:return
 g.platform.apply(root,Vector2i(1280,720))
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png("res://verification/reports/map-"+label+".png")==OK)
func run():
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 b=g.combat
 g.muted=true
 g.SAVE="user://map_show_capture_only.json" if capture else "user://map_show_check_only.json"
 seed(824)
 g.set_process(false)
 setup(39,6)
 g.town.place(15,5,31)
 assert(not g.party[1].visible)
 var start=g.cell
 b.state.flags["20"]=1
 g.train.step(g,start-1,1)
 g.train.tick(g,.2)
 assert(not g.party[1].visible)
 b.state.flags["20"]=0
 g.train.step(g,start-1-int(g.m.w),3)
 g.train.tick(g,.2)
 assert(g.party[1].visible and g.party[1].position==g.at(start-1))
 assert(g.save_game())
 g.restore()
 assert(g.party[1].position==g.at(start-1))
 print("Train OK")
 g.town.place(15,5,31)
 g.advance()
 assert(g.actions.barrier==32 and g.cell==3+29*g.m.w)
 g.actions.tick(.2)
 assert(g.player.position==g.at(start-1))
 g.actions.finish()
 assert(g.actions.poses["11"][0]==3 and g.actions.poses["11"][1]==29)
 setup(9,8)
 g.town.place(15,3,26)
 g.advance()
 for alpha in [40,80,120,160,200,255]:
  g.actions.tick(.15 if alpha==40 else .1)
  assert(is_equal_approx(g.track.cast["12"].get_child(1).modulate.a,alpha/255.))
 assert(not g.actions.waiting())
 setup(31,22)
 g.town.place(11,19,36)
 for i in 5:g.advance()
 g.actions.finish()
 var p=g.actions.poses["12"]
 assert(p[0]==21 and p[1]==35 and p[2]=="c辉夜.png" and p[3]==6)
 print("Movement OK")
 setup(11,10)
 var jump=g.route[11][7]["7"].filter(func(op):return op[1]==209)[0]
 g.actions.command(209,jump[2])
 g.actions.tick(.1)
 assert(is_equal_approx(g.player.position.y,.25))
 g.actions.finish()
 assert(g.player.position==g.at(g.cell))
 var blocked=-1
 var w=int(g.m.w)
 for k in g.m.zone:
  if int(k)%w<w-1 and not g.passages.can_walk(g,int(k),int(k)+1,g.passages.occupancy(g)):
   blocked=int(k)
   break
 assert(blocked>=0)
 g.actions.reset()
 g.cell=blocked
 g.train.reset(g)
 var skippable=g.route[3][7]["27"].filter(func(op):return op[1]==209 and op[2][2])[0][2]
 g.actions.command(209,skippable)
 assert(g.cell==blocked)
 g.actions.command(209,[-1,[[37,[]],[3,[]],[0,[]]],true])
 assert(g.cell==blocked+1)
 print("Blocked and through OK")
 setup(25,16)
 g.until=0
 for id in [25,26,27]:
  g.town.place(id,12,12)
  g.fog.tick(g,1.)
  assert(g.fog.visible and g.fog.drift==Vector2(-10,-55))
  if id==25:await snapshot("fog")
 print("Fog OK")
 setup(33,22)
 g.town.place(30,14,32)
 assert(not g.fog.visible)
 g.advance()
 g.actions.tick(1.6)
 assert(g.actions.waiting() and g.actions.pan==Vector2(0,-5))
 g.actions.tick(1.5)
 assert(g.actions.pan==Vector2(0,-10))
 g.camera(true)
 await snapshot("camera")
 assert(g.save_game())
 g.actions.tick(1.)
 assert(g.actions.pan==Vector2(0,-5))
 g.actions.tick(2.)
 assert(not g.actions.waiting() and g.actions.pan==Vector2.ZERO)
 g.restore()
 assert(g.actions.pan==Vector2.ZERO and g.cell==14+29*g.m.w and not g.actions.waiting())
 print("Camera OK")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.4,true,false,true).timeout
 g.queue_free()
 await create_timer(.65,true,false,true).timeout
 await process_frame
 quit()

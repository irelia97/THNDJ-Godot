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
 g.update_mask()
 g.until=0

var original="--original-art" in OS.get_cmdline_user_args()
func photo(label):
 if DisplayServer.get_name()=="headless":return
 if original:label="base-"+label
 for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
  root.content_scale_size=Vector2i(800,600) if label=="scroll" else Vector2i(1280,720)
  root.size=size
  g.hud.queue_redraw()
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  print(label," ",im.get_size())
  assert(im.get_size()==(Vector2i(size.y*4/3,size.y) if label=="scroll" else size))
  assert(im.save_png("E:/THNDJ/TH813HD/verification/reports/"+label+"-"+str(size.y)+".png")==OK)
func settle_ui():
 b.elapsed=100.
 b.ring.tick(100.)

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://punch_capture_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 cfg.save(g.SAVE+".device")
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 root.size=Vector2i(1280,720)
 g.set_process_unhandled_input(false)
 root.content_scale_size=Vector2i(1280,720)
 root.size=Vector2i(1920,1080)
 g.hud.skin.bind(g.hud)
 g.hud.moon.bind(g.hud)
 for r in g.route:
  assert(not g.texts.chapter(r).begins_with("EV"))
  assert(g.texts.text("journal/"+r[5])!="")
 for id in g.data.maps:
  assert(g.hud.moon.travel_area(int(id))!="")
 setup(7,6)
 g.town.place(11,9,4)
 assert(g.town.next_gate>=0)
 var goal=g.goal
 assert(g.hud.moon.travel_direction(g.cell)=="就在脚下")
 assert(g.hud.moon.travel_direction(goal)=="东南")
 g.open_section(9)
 assert(g.sys.index==0 and g.mode=="systems")
 await photo("066-journal")
 g.player_key(KEY_DOWN)
 assert(g.sys.index==1 and g.goal==goal)
 await photo("066-next")
 g.player_key(KEY_ENTER)
 assert(g.mode=="field" and g.goal==goal)
 print("Journal OK ",g.route.size())
 for troop in [24,25,3,4,5,18]:
  setup(7,6)
  g.item=g.events.field[0][1].fight.duplicate(true)
  g.item[3]=troop
  g.item[4]="b室江镇树林.jpg"
  g.fight()
  g.events.scene=""
  b.start_clock()
  settle_ui()
  b.state.who=0
  b.events.clear()
  b.tracks.clear()
  b.stationary.clear()
  b.hide_fx()
  b.elapsed=0.
  b.ring.reset(g)
  var unit=b.state.team[0]
  var mob=b.state.foes[0]
  var height=b.party_rect(0).size.y
  var measured={}
  for enemy in b.state.foes:
   var idle=b.foe_scale(enemy)*g.artwork(enemy.img).get_height()
   measured[enemy.img]=idle
   if enemy.img=="b小蜜蜂.png":assert(idle<height*.4)
   if enemy.img=="b拟态门徒.png":assert(idle>height and idle<height*1.4)
  if troop==18:assert(measured["b蜂后.png"]>measured["b小蜜蜂.png"]*1.3)
  print("Scale ",troop," ",height," ",measured)
  if troop in [24,3,18,25]:await photo("066-lineup-"+str(troop))
  if troop not in [24,3]:continue
  mob.effects["28"]=2
  b.sequence(mob,[unit],null)
  var captured=false
  for tick in b.next_tick()+1:
   b.elapsed=(tick+.1)/40.
   b.update_fx(g.hud)
   for sprite in b.slots:
    if not sprite.visible or sprite.texture!=b.poses.enemy(mob.img,2):continue
    assert(is_equal_approx(sprite.scale.x,b.foe_scale(mob)))
    if not captured and sprite.position.x>550:
     await photo("066-attack-"+str(troop))
     captured=true
  assert(captured)
 print("Enemy proportions OK")
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()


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
 var path="E:/THNDJ/TH813HD/verification/reports/preview66/"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
 var frame=0
 for troop in [24,3,18,6]:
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
  var combo=troop==6 and frame>0
  var idle=64 if not frame else 42
  if troop==24:
   b.state.team[1].casting={"rate":10}
   b.state.team[1].rt=10
   b.state.team[1].rtp=20
  for tick in range(-idle,230):
   if tick==0:
    if combo:
     unit.effects["28"]=2
     mob.maxhp=99999
     mob.hp=mob.maxhp
     b.sequence(unit,[mob],b.db.skills["2"],true)
    else:
     mob.effects["28"]=2
     b.sequence(mob,[unit],null)
   if tick>=0:
    var end=0
    for track in b.tracks:end=maxi(end,track.end_tick)
    if tick>maxi(end,40)+12:break
    b.elapsed=tick/40.
   g.clock+=.025
   b.update_fx(g.hud)
   g.hud.queue_redraw()
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_jpg(path+"%04d.jpg"%frame,.96)==OK)
   frame+=1
  print("Preview ",troop," ",frame)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await process_frame
 quit()


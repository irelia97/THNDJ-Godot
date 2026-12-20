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
 g.until=0

var capture="--capture-contact" in OS.get_cmdline_user_args()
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
 g.SAVE="user://contact_capture_only.json" if capture else "user://contact_check_only.json"
 seed(824)
 g.set_process(false)
 for i in 6:assert(g.sys.click(Vector2(1160,252+i*44))==KEY_ENTER)
 for i in 5:assert(g.sys.click(Vector2(253+i*190,646))==KEY_ENTER)
 assert(g.sys.click(Vector2(1172,111))==KEY_M)
 assert(g.sys.click(Vector2(970,551))==KEY_ENTER)
 g.hud.skin.bind(g.hud)
 var count=0
 for route in g.route:
  for entry in route[4]:
   if not entry[0] is String or entry[0]!="say":continue
   var text=entry[1][1]
   var info=g.hud.skin.layout(text,entry[1][2]!="",entry[1][0])
   var width=info[0]
   var z=info[2]
   var pen=0.
   var rows=1
   for c in text:
    var dx=g.dialogue.width(c,z)
    if c=="\n" or pen+dx>width:
     pen=0.
     rows+=1
    if c!="\n":pen+=dx
   assert(rows==info[3] and rows*roundi(z*1.36)<=info[1] and info[1]<210)
   count+=1
 print("Dialogue layout OK ",count)
 var skin=g.hud.skin
 assert(skin.hint_alpha(0)==1 and skin.hint_alpha(5000)==1)
 assert(skin.hint_alpha(5350)>0 and skin.hint_alpha(5350)<1 and skin.hint_alpha(5800)==0)
 assert(skin.chapter_alpha("a",0)==1 and skin.chapter_alpha("a",10000)==1)
 assert(is_equal_approx(skin.chapter_alpha("a",10400),.5))
 assert(skin.chapter_alpha("a",11000)==0 and skin.chapter_alpha("a",25000)==0)
 assert(skin.chapter_alpha("b",25001)==1)
 skin.map_key=-1
 assert(skin.map_alpha(10,0)==1 and skin.map_alpha(10,5000)==1)
 assert(is_equal_approx(skin.map_alpha(10,5400),.5))
 assert(skin.map_alpha(10,5800)==0 and skin.map_alpha(10,25000)==0)
 assert(skin.map_alpha(7,25001)==1 and skin.chapter_alpha("b",37000)==0)
 print("Map timing OK")
 var previous_mode=g.mode
 var heading=skin.chapter_label()
 var expired=Time.get_ticks_msec()-12000
 skin.chapter_alpha(heading,expired)
 for mode in ["field","talk","field"]:
  g.mode=mode
  assert(skin.chapter()==0. and skin.chapter_start==expired)
 g.mode=previous_mode
 skin.chapter_start=-1
 print("Chapter timing OK")
 var pose=g.actor("c辉夜动作1.png",g.cell).get_child(1)
 for i in [0,1]:
  pose.frame=i
  g.ground_pose(pose,"c辉夜动作1.png")
  var contact=[42,41][i]
  assert(abs((pose.position.y-.024)/sqrt(1.36)-(contact-32)*pose.pixel_size)<.001)
 pose.texture=g.tex("c辉夜-幻想乡（2）.png")
 g.ground_pose(pose,"c辉夜-幻想乡（2）.png")
 assert(is_equal_approx(pose.position.y,pose.texture.get_height()*.0051))
 pose.get_parent().free()
 print("Pose contacts OK")
 var total=0
 for id in g.dialogue.styles:
  var row=g.dialogue.styles[id]
  var plain=g.dialogue.format_line(id,g.texts.text(id,""),g.media.visual.hud_theme.line_palette)
  assert(plain==row[0])
  for mark in row[1]:
   if mark[1]!=0:
    assert(g.dialogue.inks.has(int(mark[0])))
    total+=1
 assert(total==115)
 assert(g.dialogue.format_line("",r"A\C[2]B\C[0]C",g.media.visual.hud_theme.line_palette)=="ABC")
 assert(g.dialogue.inks.keys()==[1])
 print("Color spans and hint OK ",total)
 setup(18,15)
 g.town.place(4,11,16)
 g.camera(true)
 await snapshot("closed")
 assert(g.passages.door(g,386))
 await snapshot("open")
 setup(4,3)
 g.town.place(3,72,21)
 g.cell=int(72+21*g.m.w)
 g.train.reset(g)
 assert(g.passages.contact(g,g.cell))
 g.dialogue.sync(g)
 g.dialogue.tick(g,3.)
 g.camera(true)
 await snapshot("contact")
 print("Contact display OK")
 g.music.stop()
 g.bg.stop()
 await create_timer(.4).timeout
 g.queue_free()
 await process_frame
 quit()

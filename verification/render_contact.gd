extends SceneTree
const LIB=preload("res://scripts/contact_fx.gd")
const CUES=[[15,[46,52,56,62,66],"辉耀的龙玉","88fadd"],[35,[58],"火焰连击","ffa276"],[37,[70,74,78,110],"现世斩","a4dfff"]]
var fx=LIB.new()
var canvas=Node2D.new()
var font=SystemFont.new()
var backdrop
var cue
var tick=0.
var contacts=[]
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat.json"))
func _initialize():
 run.call_deferred()

func paint():
 var h=canvas
 var tint=Color(cue[3])
 var hits=cue[1]
 var p=Vector2(408,337)
 var source=Vector2(890,337)
 h.draw_texture_rect(backdrop,Rect2(0,0,1280,720),false,Color(.44,.46,.55))
 h.draw_rect(Rect2(0,0,1280,720),Color(.017,.022,.067,.32))
 for mark in [p,source]:
  h.draw_set_transform(mark+Vector2(0,66),0,Vector2(1.,.23))
  h.draw_circle(Vector2.ZERO,64.,Color("110f1eb0"))
  h.draw_arc(Vector2.ZERO,62.,0,TAU,72,Color(tint,.55),2.,true)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 for j in 4:
  var axis=Vector2.from_angle(j*PI*.5)
  var q=p+axis*39.
  h.draw_line(q,q+axis*10.,Color("fff1cba0"),1.6,true)
 fx.draw(h,cue[0],source,p,hits,tick,contacts)
 h.draw_rect(Rect2(0,0,1280,102),Color("100f1af4"))
 h.draw_rect(Rect2(0,589,1280,131),Color("100f1af4"))
 h.draw_string(font,Vector2(66,65),cue[2],HORIZONTAL_ALIGNMENT_LEFT,660,34,Color("fff9e6"))
 h.draw_string(font,Vector2(680,62),"第一章    /    特效预览     ·     %03d"%cue[0],HORIZONTAL_ALIGNMENT_RIGHT,530,21,tint)
 h.draw_string(font,Vector2(80,488),"目标",HORIZONTAL_ALIGNMENT_CENTER,656,18,Color("d1d0dd"))
 h.draw_string(font,Vector2(650,488),"出招位置",HORIZONTAL_ALIGNMENT_CENTER,480,18,Color("d1d0dd"))
 var end=hits[-1]+25.
 var progress=clampf(tick/end,0.,1.)
 h.draw_line(Vector2(74,656),Vector2(1206,656),Color("535060"),3.)
 h.draw_line(Vector2(74,656),Vector2(74+progress*1132,656),tint,3.)
 var count=0
 for v in hits:
  var x=74+1132*v/end
  if tick>=v:count+=1
  h.draw_circle(Vector2(x,656),6.,tint if tick>=v else Color.WHITE,true,-1,true)
  h.draw_string(font,Vector2(x-32,689),str(v),HORIZONTAL_ALIGNMENT_CENTER,64,17)
 h.draw_string(font,Vector2(74,631),"命中  %d / %d"%[count,hits.size()],HORIZONTAL_ALIGNMENT_LEFT,450,19,tint)
 h.draw_string(font,Vector2(700,631),"第 %03d 帧     /     40 帧每秒"%int(tick),HORIZONTAL_ALIGNMENT_RIGHT,506,19,Color("d1d0dd"))

func run():
 root.size=Vector2i(1280,720)
 root.content_scale_size=root.size
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 font.font_names=["Microsoft YaHei UI","Microsoft YaHei"]
 backdrop=ImageTexture.create_from_image(Image.load_from_file("res://art/battle/dojo_hd.png"))
 root.add_child(canvas)
 canvas.draw.connect(paint)
 var folder=OS.get_environment("TH_PREVIEW_DIR")
 DirAccess.make_dir_recursive_absolute(folder)
 var frame=0
 for data in CUES:
  cue=data
  var hits=db.skills[str(cue[0])].hits
  contacts=[]
  for i in hits.size():
   assert(cue[1][i]-cue[1][0]==int(hits[i][0]-hits[0][0])*2)
   contacts.append([0])
  for i in cue[1][-1]+26:
   tick=i
   canvas.queue_redraw()
   await RenderingServer.frame_post_draw
   var pic=root.get_texture().get_image()
   assert(pic.save_jpg(folder.path_join("%04d.jpg"%frame),.98)==OK)
   frame+=1
  print("Rendered ",cue[0]," through ",frame)
  for i in contacts.size():contacts[i]=[]
  tick=cue[1][0]+2
  canvas.queue_redraw()
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(folder.path_join("miss-%d.jpg"%cue[0]),.96)
 print("Contact preview OK")
 quit()

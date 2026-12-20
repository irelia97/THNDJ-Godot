extends Node2D
var g
var track=JSON.parse_string(FileAccess.get_file_as_string("res://assets/timeline.json"))
var layers={}
var snow:ShaderMaterial
var snow_time=0.
var sound=AudioStreamPlayer.new()
var ticks=0.0
var start=false
var choice=0
var hover=0.0
var last=-1
var font=SystemFont.new()
var origins=[]
var focus=[]
var wide
var roman=SystemFont.new()
func vector_layer(box,key,at,factor,ink):
 var image=Image.new()
 var svg=FileAccess.get_file_as_string("res://config/logo/"+key+".svg")
 if image.load_svg_from_string(svg,4.)!=OK:return false
 var node=Sprite2D.new()
 node.texture=ImageTexture.create_from_image(image)
 node.centered=false
 node.position=at
 node.scale=Vector2.ONE*factor/4.
 if ink:
  node.material=ShaderMaterial.new()
  node.material.shader=preload("res://shaders/title_letters.gdshader")
 box.add_child(node)
 return true

func logo_text(c):
 for cn in [true,false]:
  if cn and g.texts.text("menu/logo/cn")=="双姬蓬莱物语":continue
  var f=font if cn else roman
  var s=g.texts.text("menu/logo/cn" if cn else "menu/logo/en")
  var size=100 if cn else 49
  var width=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
  var factor=minf(.302,(184. if cn else 199.)/maxf(1.,width))
  c.draw_set_transform(Vector2(387.,207. if cn else 222.),0.,Vector2.ONE*factor)
  var p=Vector2(-width*.5,0)
  var stroke=8 if cn else 5
  c.draw_string_outline(f,p+Vector2(3,5),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke+2,Color("39132161"))
  c.draw_string_outline(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke,Color("fff4d6"))
  for i in 8:
   c.draw_string(f,p+Vector2.from_angle(TAU*i/8.)*(5.2 if cn else 2.9),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("fff3d6"))
  if cn:c.draw_string_outline(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color("48151a"))
  c.draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color.RED if cn else Color("48191b"))
 c.draw_set_transform(Vector2.ZERO)
func sample_frame():
 var index=int(ticks)
 var frame=track[index]
 var weight=ticks-index
 if weight<=0 or index+1>=track.size():return frame
 var result={}
 var next=track[index+1]
 for key in frame:
  var a=frame[key]
  if not next.has(key):
   result[key]=a
   continue
  var b=next[key]
  var v=[]
  for j in 7:v.append(lerpf(a[j],b[j],weight))
  result[key]=v
 return result
func _ready():
 wide=g.media.title.wide
 scale=Vector2.ONE*1.2
 position=Vector2(160,0)
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 for xy in g.media.title.origins:
  origins.append(Vector2(xy[0]+wide.menu_shift,xy[1]))
  focus.append(0.)
 add_child(sound)
 font.font_names=["SimSun","Microsoft YaHei"]
 roman.font_weight=400
 roman.font_names=["Georgia","Times New Roman"]
 choice=int(g.slots.scan(g))
 for depth in [1,2,4,6,11,12,14,15]:
  var box=Node2D.new()
  add_child(box)
  layers[str(depth)]=box
  var cm=CanvasItemMaterial.new()
  cm.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD if float(depth) in g.media.title.additive else CanvasItemMaterial.BLEND_MODE_MIX
  if depth in [2,4]:
   var v=VideoStreamPlayer.new()
   var clip=VideoStreamTheora.new()
   clip.file=g.pack_path(g.media.title.videos[str(depth)])
   v.stream=clip
   v.loop=true
   v.expand=true
   v.size=Vector2(800,600)
   v.material=cm
   box.add_child(v)
   v.play()
  elif depth==11:
   var white=ColorRect.new()
   white.size=Vector2(800,600)
   box.add_child(white)
  else:
   var s=Sprite2D.new()
   s.centered=false
   s.material=cm
   var original_bg=depth==1 and "--original-art" in OS.get_cmdline_user_args() and not ProjectSettings.get_setting("application/config/hd_demo",false)
   s.texture=g.artwork("menu1.jpg" if original_bg else g.media.title.images[str(depth)])
   if depth==1 and not original_bg:
    s.scale=Vector2(800,600)/s.texture.get_size()
    if g.media.title.snow.enabled:
     snow=ShaderMaterial.new()
     snow.shader=preload("res://shaders/title_snow.gdshader")
     for key in ["spacing","fall","breeze","opacity","snow_cap","snow_seed","snow_cover"]:
      snow.set_shader_parameter(key,g.media.title.snow[key])
     s.material=snow
   if depth==6 and g.media.title.ripples.enabled:
    var water=ShaderMaterial.new()
    water.shader=preload("res://shaders/mirror.gdshader")
    for k in ["interval","strength","speed"]:water.set_shader_parameter(k,g.media.title.ripples[k])
    var points=PackedVector2Array()
    for point in g.media.title.ripples.origins.slice(0,8):
     points.append(Vector2(point[0],point[1]))
    water.set_shader_parameter("point_count",maxi(1,points.size()))
    points.resize(8)
    water.set_shader_parameter("origins",points)
    s.material=water
   if depth==15:
    s.scale=Vector2(.4,.4)
    var glow=ShaderMaterial.new()
    glow.shader=Shader.new()
    glow.shader.code="shader_type canvas_item; render_mode blend_add; uniform float strength; uniform float inner; uniform float outer; void fragment(){ COLOR.a *= (1.0-smoothstep(inner,outer,distance(UV,vec2(.5))))*strength; }"
    glow.set_shader_parameter("strength",g.media.visual.glow_strength)
    glow.set_shader_parameter("inner",g.media.visual.glow_inner)
    glow.set_shader_parameter("outer",g.media.visual.glow_outer)
    s.material=glow
   box.add_child(s)
   if depth==14 and g.media.title.vector_logo and g.media.title.images["14"]=="menu16.png" and g.content.art("menu16.png")=="" and not "--original-art" in OS.get_cmdline_user_args():
    var group=Node2D.new()
    box.add_child(group)
    var valid=vector_layer(group,"seal",Vector2.ZERO,1.,false) and vector_layer(group,"title",Vector2.ZERO,1.,true)
    if g.texts.text("menu/logo/cn")=="双姬蓬莱物语":
     valid=valid and vector_layer(group,"subtitle",Vector2(300,179),.272,true)
    if not valid:
     group.free()
     continue
    s.hide()
    var label=Node2D.new()
    label.material=ShaderMaterial.new()
    label.material.shader=preload("res://shaders/title_letters.gdshader")
    label.draw.connect(logo_text.bind(label))
    box.add_child(label)
 var controls=Node2D.new()
 controls.draw.connect(draw_buttons.bind(controls))
 add_child(controls)
 layers.buttons=controls

func se(i):
 if g.muted:return
 g.media.sound(sound,g.content,g.media.audio.title_sounds[i])

func _process(dt):
 if visible!=(g.mode=="title"):
  visible=g.mode=="title"
  for k in ["2","4"]:
   if layers.has(k):layers[k].get_child(0).paused=not visible
 if not visible:return
 if snow:
  snow_time+=dt/Engine.time_scale
  snow.set_shader_parameter("seconds",snow_time)
 ticks=minf(88,ticks+dt*g.media.motion.title_fps)
 if not start:ticks=minf(ticks,29)
 var frame=sample_frame()
 for k in layers:
  if k=="buttons":continue
  var ob=layers[k]
  ob.visible=frame.has(k) and frame[k][6]>0
  if k in ["2","4"]:ob.get_child(0).paused=not ob.visible
  if not ob.visible:continue
  var v=frame[k]
  ob.transform=Transform2D(Vector2(v[0],v[2]),Vector2(v[3],v[1]),Vector2(v[4],v[5]))
  if k in ["1","2","4","11"]:
   ob.transform=Transform2D(Vector2(4./3.,0),Vector2(0,4./3.),Vector2(-400./3.,-100))*ob.transform
  else:
   ob.position.x+=wide.scene_shift*smoothstep(30.,69.,ticks)
  if k in ["14","15"]:ob.position.y-=26*smoothstep(30.,69.,ticks)
  ob.modulate.a=v[6]
  if k=="12":ob.modulate.a*=g.media.motion.title_glow_base+g.media.motion.title_glow_amount*cos(g.clock*g.media.motion.title_glow_speed)
 if choice!=last:
  hover=0
  last=choice
 hover+=dt
 for i in focus.size():
  focus[i]=move_toward(focus[i],1. if choice==i else 0.,dt/maxf(.01,wide.select_seconds))
 layers.buttons.queue_redraw()

func magatama(c,o,on,alpha,amount):
 var cfg=g.media.title.jade
 var center=o+Vector2(cfg.center[0],cfg.center[1])
 var rim=Color(cfg.active_edge if on else cfg.edge,alpha)
 var body=Color(cfg.gold if on else cfg.silver,alpha)
 var shape=PackedVector2Array()
 var path=Curve2D.new()
 path.add_point(Vector2(-7,-10),Vector2(3,-4),Vector2(-6,5))
 path.add_point(Vector2(6,12),Vector2(-13,0),Vector2(-5,-4))
 path.add_point(Vector2(3,2),Vector2(-2,3),Vector2(10,-2))
 path.add_point(Vector2(-7,-10),Vector2(7,-6))
 for p in path.tessellate(5,3.):shape.append(p)
 c.draw_set_transform(center,-.36+amount*.45,Vector2.ONE*(.92+.08*amount))
 c.draw_colored_polygon(shape,body)
 c.draw_polyline(shape,rim,1.55,true)
 c.draw_circle(Vector2(-.6,-5.2),2.9,rim,true,-1,true)
 c.draw_arc(Vector2(-.6,-5.2),5.2,3.5,5.3,12,Color(1,1,1,alpha*.94),1.4,true)
 c.draw_set_transform(Vector2.ZERO)
func draw_buttons(c):
 var frame=sample_frame()
 if not frame.has("17"):return
 var color=Color(1,1,1,frame["17"][6])
 for i in 5:
  var o=origins[i]+Vector2.RIGHT*wide.select_offset*smoothstep(0.,1.,focus[i])
  var on=i==choice
  var button=g.media.title.buttons[i]
  if on:
   var accent=Color("8f233a",color.a*focus[i])
   var edge=o+Vector2(212,117)
   c.draw_line(edge,edge+Vector2(135.*focus[i],0),accent,1.4,true)
   c.draw_circle(edge+Vector2(135.*focus[i],0),2.6,accent,true,-1,true)
  c.draw_texture(g.artwork(g.media.title.button_on if on else g.media.title.button_off),o,color)
  magatama(c,o,on,color.a,focus[i])
  if g.texts.replaced("title",i):
   var ink=Color("ba1827" if on else "822435",color.a)
   g.texts.label(c,g.hud.serif,g.texts.menu("title",i),Rect2(o+Vector2(220,70),Vector2(190,42)),31 if on else 28,ink,Color(1,.98,.84,color.a))
  else:c.draw_texture(g.artwork(button.selected if on else button.normal),o+(Vector2(220,70) if on else Vector2(225,72)),color)
  if on and g.texts.replaced("subtitle",i):
   var alpha=color.a*minf(1,hover*g.media.motion.title_hover_rate)
   g.texts.label(c,g.hud.font,g.texts.menu("subtitle",i),Rect2(o+Vector2(196,128),Vector2(350,29)),16,Color(1,.94,.76,alpha),Color(0,0,0,alpha))
  elif on:
   var sub=g.artwork(button.subtitle)
   var area=Rect2(0,0,sub.get_width()*minf(1,hover*g.media.motion.title_hover_rate),29)
   if area.size.x>0:c.draw_texture_rect_region(sub,Rect2(o+Vector2(196,128),area.size),area,color)
 if ticks>=69:
  if not g.controls.touch and choice==1 and not g.slots.title_has_save:
   c.draw_string(g.hud.font,Vector2(222,584),"暂无存档",1,356,15,Color("472539"))
  for j in 2:
   var p=Vector2(-115,585)+Vector2.ONE*(1-j)
   var ink=Color.WHITE if not j else Color.BLACK
   c.draw_string(font,p,"Copyright 2012 Orangechime All right reserved",HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
   c.draw_string(font,p+Vector2(955,0),"Ver 1.05",HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)

func pointer(p):
 p=transform.affine_inverse()*p
 if ticks<69:return false
 for i in 5:
  if Rect2(origins[i]+Vector2(148,55),Vector2(265,75)).has_point(p):
   if choice!=i:se(1)
   choice=i
   return true
 return false

func choose(step,ok):
 if not start:
  if ok:
   se(0)
   start=true
   ticks=30
  return
 if ticks<69:
  if ok:ticks=88
  return
 if step:
  choice=posmod(choice+step,5)
  se(1)
 if not ok:return
 if choice==1 and not g.slots.title_has_save:
  se(3)
  g.notice=g.texts.ui("no_save")
  g.until=g.clock+1.6
  return
 se(2)
 match choice:
  0:
   g.difficulty.open(g)
  1:g.slots.open(g,false)
  2:g.menu("rewards")
  3:g.chronicle.open(g)
  4:get_tree().quit()

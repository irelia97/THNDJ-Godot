extends Node2D
# Map002/12/1. Source coordinates are relative to the 640x480 play area.
var g
var flow={}
var images={}
var tone=0.
var darken=0.
var wipe=0.
var closing=false
var music_left=0.
var child=TextureRect.new()
var music=AudioStreamPlayer.new()
var figures=Node2D.new()
func _ready():
 figures.material=ShaderMaterial.new()
 figures.material.shader=preload("res://shaders/chapter_ink.gdshader")
 figures.draw.connect(draw_figures)
 add_child(figures)
 hide()
 add_child(music)
 add_child(child)
 child.texture=g.artwork(g.media.animation.chapter_wipe)
 child.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 child.size=Vector2(1280,720)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/blind.gdshader")
 mat.set_shader_parameter("softness",g.media.visual.wipe_softness)
 child.material=mat
var verse=""
var cue={}
var voices={}
var narrating=false
var font:Font
func read_voices(commands):
 var result={}
 for j in commands.size():
  if commands[j][0]!=355:continue
  var source=str(commands[j][2][0])
  if not source.begins_with('show_text("'):continue
  var k=j+1
  while k<commands.size() and commands[k][0]==655:
   source+="\n"+commands[k][2][0]
   k+=1
  var entry=g.intro.voice_cue(source.get_slice('"',1))
  entry.next=k
  result[j]=entry
 return result
func narration(active):
 if active==narrating:return
 narrating=active
 g.hud.z_index=101 if active else 0
 g.intro.held=0.
 g.intro.hint=g.media.motion.hint_seconds if active else 0.
 if active:
  g.intro.skipping=false
  g.intro.reset_stars()
func advance_voice(dt):
 var intro=g.intro
 intro.warp_time+=dt*Engine.time_scale
 if intro.warp_exit>0:intro.warp_exit+=dt*Engine.time_scale
 intro.hint=maxf(0.,intro.hint-dt)
 intro.held=intro.held+dt if g.controls.cancel_down() and get_window().has_focus() else 0.
 if intro.held<intro.HOLD_SECONDS or intro.warp_exit>0:return
 for j in voices:
  if j>=flow.pc:
   for line in voices[j].text.split("\n"):g.backlog.append(g,["独白","",line])
   flow.pc=voices[j].next
 flow.wait=0.
 flow.erase("voice")
 verse=""
 intro.held=0.
 intro.hint=0.
var verse_time=0.
func begin(key="002/12/1"):
 flow=g.vm.cursor(key)
 flow.chapter_card=true
 font=g.intro.font
 voices=read_voices(g.vm.pages[key])
 verse=""
 if key==g.interlude.TITLE:
  g.fade_audio(g.music,2.)
  g.fade_audio(g.bg,2.)
  flow.wait=2.75
 g.town.auto=true
 g.walk=[]
 g.mode="chapter_card"
 images.clear()
 wipe=0.
 closing=false
 music_left=0.
 music.stop()
 child.hide()
 tone=0.
 if key==g.interlude.TITLE:darken=.75
 show()
 tick(0.)
func media(code,p):
 match code:
  223:
   darken=p[1]/20.
   if darken==0:tone=clampf(-p[0][0]/255.,0,1)
  241:
   if not voices.is_empty():narration(true)
   g.audio(7)
  242:
   if narrating:g.intro.warp_exit=.001
   g.fade_audio(g.music,p[0])
  246:g.fade_audio(g.bg,p[0])
  221:
   narration(false)
   closing=not images.is_empty()
  222:
   wipe=1.
   child.show()
   child.material.set_shader_parameter("closing",closing)
   child.material.set_shader_parameter("progress",0.)
  249:
   if p[0].name=="淡入":
    g.effect("me_淡入",1.,1.,true)
    return
   g.media.setup(music,g.content,g.media.audio.effects.chapter,p[0].pitch/100.,1.,g.muted)
   if music.stream:
    music_left=music.stream.get_length()/music.pitch_scale
    if not g.muted:music.play()
  231:
   images[int(p[0])]={"tex":g.artwork(p[1]),"pos":Vector2(p[4],p[5]),"alpha":p[8]/255.,"time":0.}
  232:
   var img=images[int(p[0])]
   img.time=p[1]/g.media.motion.overlay_fps
   img.dest=Vector2(p[4],p[5])
   img.opacity=p[8]/255.
  235:pass # Retain frozen images through the closing wipe.
func tick(dt):
 if narrating:
  advance_voice(dt)
  dt*=Engine.time_scale
 if darken>0:
  tone=lerpf(tone,1.,minf(1.,dt/darken))
  darken-=dt
 for img in images.values():
  if img.time>0:
   var step=minf(1.,dt/img.time)
   img.pos=img.pos.lerp(img.dest,step)
   img.alpha=lerpf(img.alpha,img.opacity,step)
   img.time-=dt
 if wipe>0:
  wipe=maxf(0.,wipe-dt/maxf(.01,g.media.motion.chapter_wipe_seconds))
  child.material.set_shader_parameter("progress",1.-wipe)
  if wipe==0:
   child.hide()
   if closing:images.clear()
 music_left=maxf(0.,music_left-dt)
 # Hold the composed card before the closing wipe, never on a black transfer frame.
 if flow.key=="002/12/1" and images.size()==2 and not closing and (music_left>0 or (music.playing and (DisplayServer.get_name()!="headless" or "--test-sound" in OS.get_cmdline_user_args()))):
  flow.wait=maxf(flow.wait,dt+.001)
 if flow.has("voice"):
  verse_time+=dt
  var duration=cue.frames/float(g.intro.script_data[2].fps)
  if verse_time+.000001<duration:
   queue_redraw()
   return
  dt=maxf(0.,verse_time-duration)
  verse=""
  flow.erase("voice")
 g.vm.tick(flow,g.combat.state,dt,media)
 if flow.has("voice"):
  verse_time=0.
  narration(true)
  cue=voices[int(flow.voice)]
  verse=cue.text
  for line in verse.split("\n"):g.backlog.append(g,["独白","",line])
 queue_redraw()
 if flow.transfer.is_empty():return
 var dest=flow.transfer
 flow.transfer=[]
 g.vm.tick(flow,g.combat.state,0.,media)
 narration(false)
 hide()
 g.town.auto=false
 g.mode="field"
 if flow.key==g.interlude.TITLE:
  g.interlude.desert(g,dest)
  return
 g.town.place(int(dest[0]),dest[1],dest[2])
func _draw():
 draw_rect(Rect2(0,0,1280,720),Color(0,0,0,tone))
 if narrating:
  draw_rect(Rect2(0,0,1280,720),Color.BLACK)
  draw_set_transform(Vector2(160,0),0.,Vector2(1.2,1.2))
  g.intro.draw_stars(self,1.2)
  if not verse.is_empty():g.intro.draw_voice(self,verse,cue,verse_time)
  draw_set_transform_matrix(Transform2D.IDENTITY)
 figures.visible=not g.hd.is_empty() and images.has(1) and flow.key in ["002/12/1",g.interlude.TITLE]
 for layer in images:
  if figures.visible and layer!=1:continue
  var img=images[layer]
  draw_texture_rect(img.tex,Rect2(img.pos*Vector2(2,1.5),Vector2(1280,720)),false,Color(1,1,1,img.alpha))
 if figures.visible:figures.queue_redraw()

var silhouettes
func draw_figures():
 if not figures.visible:return
 if not silhouettes:
  var sheet=preload("res://scripts/hd_image.gd").art("res://art/dialogue/shadows.png")
  sheet.generate_mipmaps()
  silhouettes=ImageTexture.create_from_image(sheet)
 for layer in images:
  if layer==1:continue
  var img=images[layer]
  var index=int(layer)-1 if flow.key==g.interlude.TITLE else 0
  var src=[Rect2(40,63,778,733),Rect2(901,10,407,790),Rect2(1434,34,430,766)][index]
  var size=src.size*(530./src.size.y)
  var pos=Vector2([820,526,852][index]-size.x*.5,165)+img.pos*1.35
  figures.draw_texture_rect_region(silhouettes,Rect2(pos,size),src,Color(1,1,1,img.alpha))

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
func _ready():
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
func begin():
 flow=g.vm.cursor("002/12/1")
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
 show()
 tick(0.)
func media(code,p):
 match code:
  223:
   darken=p[1]/20.
   if darken==0:tone=clampf(-p[0][0]/255.,0,1)
  242:g.fade_audio(g.music,p[0])
  246:g.fade_audio(g.bg,p[0])
  221:closing=not images.is_empty()
  222:
   wipe=1.
   child.show()
   child.material.set_shader_parameter("closing",closing)
   child.material.set_shader_parameter("progress",0.)
  249:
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
 if images.size()==2 and not closing and (music_left>0 or (music.playing and DisplayServer.get_name()!="headless")):
  flow.wait=maxf(flow.wait,dt+.001)
 g.vm.tick(flow,g.combat.state,dt,media)
 queue_redraw()
 if flow.transfer.is_empty():return
 var dest=flow.transfer
 flow.transfer=[]
 g.vm.tick(flow,g.combat.state,0.,media)
 hide()
 g.town.auto=false
 g.mode="field"
 g.town.place(int(dest[0]),dest[1],dest[2])
func _draw():
 draw_rect(Rect2(0,0,1280,720),Color(0,0,0,tone))
 for img in images.values():
  draw_texture_rect(img.tex,Rect2(img.pos*Vector2(2,1.5),Vector2(1280,720)),false,Color(1,1,1,img.alpha))

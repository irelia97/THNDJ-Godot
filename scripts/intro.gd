extends Node2D
var g
var script_data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/intro.json"))
var flow={}
var monologue={}
var cue={}
var layers={}
var light=0.
var page=-1
var logged_pages=0
var timer=0.
var font=SystemFont.new()
var se=AudioStreamPlayer.new()
func _ready():
 hide()
 font.font_names=["KaiTi","SimSun"]
 add_child(se)
const HOLD_SECONDS=1.0
var held=0.
var hint=0.
var skipping=false
var wait_release=false
var warp_time=0.
var warp_exit=0.
var stars=[]
var old_aspect
func layout():
 position=(get_viewport_rect().size-Vector2(800,600))*.5

func draw_stars(canvas,scale_factor=1.):
 var cfg=g.media.motion.monologue_stars
 var center=Vector2(400,300)
 var span=get_viewport_rect().size*.56/scale_factor
 var fade=smoothstep(0.,1.2,warp_time)*cfg.opacity*(1.-smoothstep(0.,1.1,warp_exit))
 for star in stars:
  var t=fposmod(star[0]+warp_time*cfg.speed*star[1],1.)
  var angle=star[2]+.08*t
  var ray=Vector2.from_angle(angle)*span
  var radius=.055+.99*t*t*t
  var p=center+radius*ray
  var a=fade*smoothstep(.08,.68,t)*(1.-smoothstep(.89,1.,t))
  a*=.14+.86*smoothstep(.27,.69,radius*Vector2(cos(angle),.82*sin(angle)).length())
  if a<.012:continue
  var ink=Color(star[3])
  ink.a=a
  var width=.4+t*t*star[1]
  var tail=p-ray*cfg.trail*pow(t,5.)*star[1]
  canvas.draw_line(tail,p,Color(ink,a*.52),width,true)
  canvas.draw_circle(p,width*2.6,Color(ink,a*.09),true,-1.,true)
  canvas.draw_circle(p,width*.82,ink,true,-1.,true)
func remind_skip():
 if not visible or skipping or wait_release:return
 hint=g.media.motion.hint_seconds
 g.hud.queue_redraw()

func hold_skip(down,seconds):
 if not visible or skipping:return
 hint=maxf(0.,hint-seconds)
 if wait_release:
  wait_release=down
  return
 if down and held==0.:remind_skip()
 held=held+seconds if down else 0.
 if held<HOLD_SECONDS:return
 wait_release=true
 held=0.
 hint=0.
 clear()
 light=0.
 se.stop()
 if monologue.is_empty():
  # Map001 label immediately before the transfer to Map009.
  flow.pc=g.vm.pages[flow.key].find_custom(func(c):return c[0]==118 and c[2][0]=="跳过")
  flow.wait=0.
  pump(0.)
 else:
  skipping=true
  for i in range(logged_pages,script_data[1].size()):
   g.backlog.append(g,["独白","intro/"+str(i),script_data[1][i]])
  # Keep Map009's closing switches, fade and transfer.
  page=-1
  monologue.erase("voice")
  monologue.pc=28
  monologue.wait=0.
  pump_voice(0.)
func draw_hint(h):
 if g.controls.touch or (not visible and not g.chapter.narrating) or skipping or (hint<=0 and held<=0):return
 var alpha=1. if held>0 else minf(1.,hint*2.)
 var left=h.get_viewport_rect().size.x-246.
 h.box(left,14,230,43,Color(.04,.07,.12,.83*alpha))
 var center=Vector2(left+25.,35.5)
 var start=-PI*.5
 var end=start+TAU*clampf(held/HOLD_SECONDS,0.,1.)
 var gold=Color(1.,.85,.5,alpha)
 h.draw_arc(center,13.,0.,TAU,64,Color(1.,.94,.78,.32*alpha),2.,true)
 if held>0.:
  h.draw_arc(center,13.,start,end,64,gold,3.,true)
  h.draw_circle(center+Vector2.from_angle(end)*13.,2.,gold,true,-1.,true)
 h.draw_line(center,center+Vector2.from_angle(end)*10.,gold,1.6,true)
 h.draw_circle(center,2.,gold,true,-1.,true)
 h.txt(left+50.,42,("按住 B 跳过" if g.controls.pad else "按住 ESC 跳过")+("动画" if monologue.is_empty() and not g.chapter.narrating else "独白"),18,Color(1,.96,.87,alpha))
func reset_stars():
 warp_time=0.
 warp_exit=0.
 stars.clear()
 var rng=RandomNumberGenerator.new()
 rng.seed=813
 var cfg=g.media.motion.monologue_stars
 for i in int(cfg.count):
  stars.append([rng.randf(),rng.randf_range(.62,1.45),rng.randf()*TAU,Color(cfg.colors[i%cfg.colors.size()])])
func begin():
 g.town.init_state()
 monologue={}
 cue={}
 held=0.
 hint=g.media.motion.hint_seconds
 skipping=false
 wait_release=false
 g.mode="intro"
 old_aspect=get_window().content_scale_aspect
 get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
 layout()
 reset_stars()
 # Picture IDs such as 49 and 50 set the canvas Z, above ordinary HUD drawing.
 g.hud.z_index=101
 g.audio(-1)
 flow=g.vm.cursor("001/2/1")
 g.combat.state.flags["678"]=0
 g.combat.state.can_jump=false
 logged_pages=0
 page=-1
 light=0
 clear()
 show()
 # Retain setup through S676, bypass the obsolete global preference dialogue.
 g.vm.tick(flow,g.combat.state,0.,media)
 flow.wait=0.
 flow.pc=4
 g.vm.tick(flow,g.combat.state,0.,media)
 flow.erase("prompt")
 flow.pc=21
 pump(0.)
func clear():
 for obj in layers.values():obj.free()
 layers.clear()
func sound(file,pitch):
 if g.muted:return
 g.media.sound(se,g.content,file,pitch)
func next():
 if monologue.is_empty():
  clear()
  monologue=g.vm.cursor("009/1/1")
  wait_release=wait_release or held>0.
  held=0.
  hint=g.media.motion.hint_seconds
 else:
  monologue.erase("voice")
 page=-1
 timer=0.
 pump_voice(0.)

func pump_voice(dt):
 g.vm.tick(monologue,g.combat.state,dt,media)
 if monologue.has("voice"):
  cue=script_data[3][str(int(monologue.voice))]
  page=int(cue.page)
  logged_pages=maxi(logged_pages,page+1)
  timer=0.
  g.dialogue.sync(g)
 elif monologue.transfer.size():
  if monologue.transfer.slice(0,3).map(func(n):return int(n))!=[2,15,5]:
   g.vm.fault(monologue,monologue.pc-1,201,"unexpected destination")
   return
  hide()
  get_window().content_scale_aspect=old_aspect
  g.hud.z_index=0
  g.hud.queue_redraw()
  se.stop()
  g.dialogue.sync(g)
  g.combat.state.teach_pending=true
  g.enter(0)
  g.advance()
  g.cut.open_forest(g)
func duration():
 return cue.frames/script_data[2].fps
func _process(dt):
 if not visible:return
 layout()
 if not monologue.is_empty():
  warp_time+=dt
  if monologue.pc>=28 and page<0:warp_exit+=dt
 queue_redraw()
 hold_skip(g.controls.cancel_down() and get_window().has_focus(),dt/Engine.time_scale)
 if page>=0:
  timer+=dt
  if timer+0.000001>=duration():
   var extra=maxf(0.,timer-duration())
   next()
   if extra>0 and visible and page<0:pump_voice(extra)
  return
 if not monologue.is_empty():
  pump_voice(dt)
  return
 dt=dt/Engine.time_scale*g.media.motion.opening_rate
 light=maxf(0,light-dt*g.media.motion.intro_flash_decay)
 pump(dt)
func pump(dt):
 g.vm.tick(flow,g.combat.state,dt,media)
 if flow.transfer.size():
  if int(flow.transfer[0])!=9:
   g.vm.fault(flow,flow.pc-1,201,"unexpected destination")
   return
  next()
func media(code,p):
  var id=p[0]
  match code:
   231:
    if layers.has(id):layers[id].free()
    var s=Sprite2D.new()
    s.texture=g.artwork(g.media.animation.intro_images.get(p[1],p[1]))
    s.centered=false
    if id==49:s.offset.y=-g.media.motion.scroll_lift
    s.position=Vector2(p[4],p[5])
    s.scale=Vector2(p[6],p[7])/100
    s.modulate.a=p[8]/255.
    s.z_index=int(id)
    if p[9]==1:
     s.material=CanvasItemMaterial.new()
     s.material.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
    layers[id]=s
    add_child(s)
   232:
    if layers.has(id):
     var s=layers[id]
     var tw=s.create_tween().set_parallel().set_ignore_time_scale(true).set_speed_scale(g.media.motion.opening_rate)
     tw.tween_property(s,"position",Vector2(p[4],p[5]),p[1]/g.media.motion.overlay_fps)
     tw.tween_property(s,"modulate:a",p[8]/255.,p[1]/g.media.motion.overlay_fps)
     tw.tween_property(s,"scale",Vector2(p[6],p[7])/100,p[1]/g.media.motion.overlay_fps)
   235:
    if layers.has(id):
     layers[id].free()
     layers.erase(id)
   241:
    g.audio(int(g.media.audio.intro.get(id.name,g.media.audio.intro.default)))
    g.music.pitch_scale=g.media.audio.tracks[str(int(g.song))].pitch*id.pitch/100.
   242:g.fade_audio(g.music,p[0])
   249:sound("fade",1)
   250:sound("start",id.pitch/100.)
   223:clear()
   224:light=g.media.motion.intro_flash_strength
func _draw():
 draw_rect(Rect2(-position,get_viewport_rect().size),Color.BLACK)
 if not monologue.is_empty():draw_stars(self)
 if page>=0:
  var s=g.texts.text("intro/"+str(page),script_data[1][page])
  draw_voice(self,s,cue,timer)

func draw_voice(canvas,s,timing,seconds):
 var frame=seconds*script_data[2].fps
 var size=int(script_data[2].MES_FONT_SIZE)
 var y=300-roundi(size*1.36)*s.split("\n").size()/2+size
 var alpha=clampf((timing.frames-frame)/timing.fade,0,1) if timing.fade>0 else 1.
 g.dialogue.sync(g)
 g.dialogue.draw(canvas,s,0,y,800,size,Color(1,1,1,alpha),true,true)

# Use Map009's measured closing delay after the final punctuation pause.
func voice_cue(raw):
 var cfg=script_data[2]
 var step=int(cfg.MES_SPEED)+1
 var fade=0
 var end=RegEx.create_from_string(r"\\+(t|f\[(\d+)\])$").search(raw)
 if end:
  fade=int(end.get_string(2))
  raw=raw.left(end.get_start())
 var text=""
 var points=[]
 var frames=0
 var escaped=false
 for c in raw.strip_edges():
  if c=="\\":
   escaped=true
   continue
  points.append(frames)
  text+=c
  frames+=step
  if escaped and c in ["。","，"]:
   frames+=step*(1+int(cfg.PERIOD_PAUSE if c=="。" else cfg.COMMA_PAUSE))
  escaped=false
 var ref=script_data[3]["19" if fade>0 else "9"]
 frames+=int(ref.frames-ref.points.back()-ref.fade)-step*(2+int(cfg.PERIOD_PAUSE))+fade
 return {"text":text,"points":points,"frames":frames,"fade":fade}

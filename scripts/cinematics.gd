extends Node2D
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/cinematics.json"))
var g
var active=false
var stamp=""
var pics={}
var moves={}
var panels={}
var queue=[]
var delay=0.
var duration=0.
var mask=TextureRect.new()
var closing=false
var erase=[]
var dark=0.
# Chapter event tones live behind dialogue, including the meal result prompt.
var tone_layer=ColorRect.new()
var cover=Color(0,0,0,0):
 set(value):
  cover=value
  tone_layer.color=value
  tone_layer.visible=value.a>0.
var cover_target=Color(0,0,0,0)
var cover_left=0.
var cue_index=-1

func chapter_cue(game,rows):
 if cue_index==game.ix:
  cue_index=-1
  return false
 if rows.is_empty() or not game.cut.enabled():return false
 g=game
 cue_index=g.ix
 queue=rows.duplicate()
 active=true
 g.stop_repeat()
 g.mode="crossing"
 tick(0.)
 return true

var shade=0.
var gray=0.
var gray_left=0.
var gray_target=0.
var poem=[]
var sakura:Texture2D
var memory=Sprite2D.new()
var score=[]
var score_time=0.
var shaking=[]
var music=0.
var current=-1
var report_audio=[]
func _ready():
 memory.centered=false
 memory.show_behind_parent=true
 memory.material=ShaderMaterial.new()
 memory.material.shader=preload("res://shaders/sakura_memory.gdshader")
 memory.hide()
 add_child(memory)
 mask.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 mask.position=Vector2(160,0)
 mask.size=Vector2(960,720)
 mask.material=ShaderMaterial.new()
 mask.material.shader=preload("res://shaders/blind.gdshader")
 mask.material.set_shader_parameter("softness",.12)
 add_child(mask)
 mask.hide()
 # MOD command 223 subtracts RGB offsets from the scene before drawing dialogue.
 tone_layer.size=Vector2(1280,720)
 tone_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var tone_material=CanvasItemMaterial.new()
 tone_material.blend_mode=CanvasItemMaterial.BLEND_MODE_SUB
 tone_layer.material=tone_material
 tone_layer.hide()
 add_child(tone_layer)

func room_flash(seconds,color=Color.WHITE):
 var pane=ColorRect.new()
 pane.color=color
 pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
 pane.size=Vector2(1280,720)
 add_child(pane)
 var fade=pane.create_tween()
 fade.tween_property(pane,"modulate:a",0.,seconds)
 fade.tween_callback(pane.queue_free)

func reset():
 memory.hide()
 if not shaking.is_empty():g.cam.h_offset=shaking[0]
 shaking=[]
 if gray>0.:g.fx.set_shader_parameter("scene_gray",0.)
 gray=0.
 gray_target=0.
 gray_left=0.
 stamp=""
 active=false
 pics.clear()
 moves.clear()
 panels.clear()
 erase=[]
 queue=[]
 score=[]
 report_audio=[]
 poem=[]
 music=0.
 delay=0.
 dark=0.
 cover=Color(0,0,0,0)
 cover_target=cover
 cover_left=0.
 cue_index=-1
 shade=0.
 mask.hide()
 queue_redraw()

func owns(game,k):
 if stamp!=str(game.stage)+"/"+str(game.ix):return false
 for row in db[game.route[game.stage][5]][str(game.ix)]:
  if row[0]==k:return true
 return false

func begin(game):
 if not game.cut.enabled():return false
 var rows=db.get(game.route[game.stage][5],{}).get(str(game.ix),[])
 var id=str(game.stage)+"/"+str(game.ix)
 if rows.is_empty() or stamp==id:return false
 g=game
 g.combat.hide_fx()
 stamp=id
 queue=rows.duplicate()
 active=true
 if game.stage==30 and game.ix==166:
  # Map029 commands 247/248 save and restore both channels around the grade.
  report_audio=[g.song,g.music_position(),g.ambience,g.bg.get_playback_position()]
 if game.stage==30 and game.ix in [166,236]:g.cues(game.ix)
 g.stop_repeat()
 g.mode="crossing"
 return true

func tick(dt):
 if cue_index>=0:
  g.actions.tick(dt)
  if cover_left>0.:
   cover=cover.lerp(cover_target,minf(1.,dt/cover_left))
   cover_left=maxf(0.,cover_left-dt)
 score_time+=dt
 music=maxf(0.,music-dt)
 var step=dt
 delay=maxf(0.,delay-step)
 shade=maxf(0.,shade-dt)
 if gray_left>0.:
  gray=lerpf(gray,gray_target,minf(1.,dt/gray_left))
  gray_left=maxf(0.,gray_left-dt)
  g.fx.set_shader_parameter("scene_gray",gray)
 for n in moves.keys():
  var move=moves[n]
  move[2]=minf(1.,move[2]+dt/move[3])
  pics[n][1]=move[0].lerp(move[1],move[2])
  if move[2]>=1.:moves.erase(n)
 queue_redraw()
 if mask.visible:
  mask.material.set_shader_parameter("progress",1.-delay/duration)
 if not shaking.is_empty():g.cam.h_offset=shaking[0]+sin(delay*shaking[2])*shaking[1]
 if delay>0.:return
 if not shaking.is_empty():
  g.cam.h_offset=shaking[0]
  shaking=[]
 if mask.visible:
  mask.hide()
  if closing:
   for n in erase:pics.erase(n)
   erase=[]
   score=[]
   if current==818 and not report_audio.is_empty():
    g.audio(report_audio[0],report_audio[1])
    g.ambient(report_audio[2])
    if g.bg.playing:g.bg.seek(report_audio[3])
    report_audio=[]
 poem=[]
 while not queue.is_empty():
  var r=queue.pop_front()
  if not g.passes(r[3]):continue
  current=int(r[0])
  var v=r[2]
  match int(r[1]):
   106:delay=v[0]/20.
   223:
    if cue_index>=0:
     if v[0]==255:cover=Color(1,1,1,0)
     elif v[0]==-255:
      cover=Color(0,0,0,0) if g.route[g.stage][5]=="030/3/2" else Color(1,1,-v[2]/255.,0.)
     cover_target=Color(cover,1. if abs(v[0])==255 else 0.)
     cover_left=v[4]/20.
     continue
    gray_target=v[3]/255.
    gray_left=maxf(.001,v[4]/20.)
    if v[0]==-255:
     dark=1.
     shade=v[4]/20.
   225:
    shaking=[g.cam.h_offset,v[0]*.014,v[1]*4.]
    delay=v[2]/20.
   231:
    if v[1]=="cine_pictures_妖梦独白背景.jpg" and not g.hd.is_empty():
     if sakura==null:
      var im=preload("res://scripts/hd_image.gd").art("res://art/sakura_memory.png")
      im.generate_mipmaps()
      sakura=ImageTexture.create_from_image(im)
     pics[int(v[0])]=[sakura,Vector3(v[4],v[5],v[8]),Color.WHITE]
    else:pics[int(v[0])]=[g.tex(v[1]),Vector3(v[4],v[5],v[8]),Color.WHITE]
    if v[1] in g.portraits.PANELS:
     var slot=int(v[0])
     panels[slot]=true
     # Iku and Tenshi appear at full opacity in the event data. The
     # travelling pair and Meiling already have explicit movement curves.
     if v[8]==255:
      var target=pics[slot][1]
      pics[slot][1].z=0.
      moves[slot]=[pics[slot][1],target,0.,g.media.motion.reveal_fade_seconds]
   232:
    var n=int(v[0])
    moves[n]=[pics[n][1],Vector3(v[4],v[5],v[8]),0.,v[1]/20.]
   234:
    pics[int(v[0])][2]=Color(1.+v[1]/255.,1.+v[2]/255.,1.+v[3]/255.)
   235:
    var slot=int(v[0])
    if panels.has(slot):
     if pics[slot][1].z>.01:
      var target=pics[slot][1]
      target.z=0.
      delay=g.media.motion.reveal_fade_seconds
      moves[slot]=[pics[slot][1],target,0.,delay]
      queue.push_front(r)
      duration=delay
      return
     panels.erase(slot)
     moves.erase(slot)
     pics.erase(slot)
     continue
    if g.stage<g.second.initial_stage and g.route[g.stage][5]!=g.interlude.CAR and not queue.is_empty() and int(queue[0][1]) in [235,222]:erase.append(int(v[0]))
    else:pics.erase(int(v[0]))
   222:
    if g.route[g.stage][5]==g.interlude.CONTEST:continue
    closing=not erase.is_empty()
    if closing and current==818:g.track.resume_report()
    mask.texture=g.tex(v[0])
    mask.material.set_shader_parameter("closing",closing)
    mask.material.set_shader_parameter("progress",0.)
    mask.show()
    delay=v[1]/40.
   249,250:
    g.effect(v[0],v[2]/100.,v[1]/100.,r[1]==249)
    if current==1187 and is_instance_valid(g.fanfare) and g.fanfare.stream:
     music=g.fanfare.stream.get_length()/g.fanfare.pitch_scale
   355:
    score=v
    score_time=0.
   655:
    poem=v
    delay=3.+.135*"".join(v).length()+.38*v.size()
  if current==1193:delay=maxf(delay,music)
  if delay>0.:
   duration=delay
   return
 active=false
 g.advance()

func _draw():
 memory.visible=sakura!=null and pics.has(1) and pics[1][0]==sakura
 if dark>0. and not memory.visible:draw_rect(Rect2(0,0,1280,720),Color(0,0,0,clampf(1.-shade,0.,1.)))
 if pics.is_empty():return
 if not memory.visible:
  var opacity=1.
  if not panels.is_empty():
   opacity=0.
   for slot in panels:opacity=maxf(opacity,pics[slot][1].z/255.)
  draw_rect(Rect2(0,0,1280,720),Color(0,0,0,opacity))
 for n in [1,2,3]:
  if not pics.has(n):continue
  var p=pics[n]
  if p[0]==sakura:
   memory.texture=sakura
   memory.scale=Vector2(1280,720)/sakura.get_size()
   memory.modulate=p[2]*Color(1,1,1,p[1].z/255.)
   continue
  if n==2 and pics.has(1) and pics[1][0]==sakura:
   draw_rect(Rect2(0,0,1280,720),Color(.19,.095,.025,.28*p[1].z/255.))
   continue
  draw_texture_rect(p[0],Rect2(Vector2(160,0)+Vector2(p[1].x,p[1].y)*1.5,p[0].get_size()*1.5),false,p[2]*Color(1,1,1,p[1].z/255.))
 if not score.is_empty() and ((current>=763 and current<=818) or (g.map_id==33 and pics.has(1))):
  # MOD Window_Var (66RPG), numS, five palettes, WIDTH + 12.
  var target=int(g.combat.state.variables.get(str(int(score[0])),0))
  var value=signi(target)*mini(absi(target),int(score_time*40.))
  var pos=Vector2(160,0)+Vector2(score[1],score[2])*1.5
  for digit in str(value):
   var minus=digit=="-"
   var atlas=g.tex(score[6] if minus else score[5])
   var size=atlas.get_size()/Vector2(1 if minus else 10,5)
   var offset=Vector2(0,size.y*.75 if minus else 0.)
   draw_texture_rect_region(atlas,Rect2(pos+offset,size*1.5),Rect2(Vector2(0 if minus else int(digit),score[3])*size,size))
   pos.x+=score[4]*1.5
 var elapsed=duration-delay
 var start=0.
 for i in poem.size():
  var line=poem[i]
  var font=g.hud.serif
  var pos=Vector2(640.-font.get_string_size(line,0,-1,30).x*.5,380-23*poem.size()+46*i)
  for j in line.length():
   var a=smoothstep(0.,.26,elapsed-start)*smoothstep(0.,.6,delay)
   if a>0.:
    draw_string_outline(font,pos,line[j],0,-1,30,4,Color(.12,.07,.13,.84*a))
    draw_string(font,pos,line[j],0,-1,30,Color(1.,.98,.94,a))
   pos.x+=font.get_string_size(line[j],0,-1,30).x
   start+=.135
  start+=.38

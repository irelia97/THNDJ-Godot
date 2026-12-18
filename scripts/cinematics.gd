extends Node2D
var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/cinematics.json"))
var g
var active=false
var stamp=""
var pics={}
var moves={}
var queue=[]
var delay=0.
var duration=0.
var mask=TextureRect.new()
var closing=false
var erase=[]
var dark=0.
var shade=0.
var gray=0.
var gray_left=0.
var gray_target=0.
var poem=[]
var score=[]
var score_time=0.
var shaking=[]
var music=0.
var current=-1
func _ready():
 mask.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 mask.position=Vector2(160,0)
 mask.size=Vector2(960,720)
 mask.material=ShaderMaterial.new()
 mask.material.shader=preload("res://shaders/blind.gdshader")
 mask.material.set_shader_parameter("softness",.12)
 add_child(mask)
 mask.hide()

func reset():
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
 erase=[]
 queue=[]
 score=[]
 poem=[]
 music=0.
 delay=0.
 dark=0.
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
 if game.stage==30 and game.ix in [166,236]:g.cues(game.ix)
 g.stop_repeat()
 g.mode="crossing"
 return true

func tick(dt):
 score_time+=dt
 music=maxf(0.,music-dt)
 var step=dt if poem.is_empty() else dt*Engine.time_scale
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
 poem=[]
 while not queue.is_empty():
  var r=queue.pop_front()
  if not g.passes(r[3]):continue
  current=int(r[0])
  var v=r[2]
  match int(r[1]):
   106:delay=v[0]/20.
   223:
    gray_target=v[3]/255.
    gray_left=maxf(.001,v[4]/20.)
    if v[0]==-255:
     dark=1.
     shade=v[4]/20.
   225:
    shaking=[g.cam.h_offset,v[0]*.014,v[1]*4.]
    delay=v[2]/20.
   231:
    pics[int(v[0])]=[g.tex(v[1]),Vector3(v[4],v[5],v[8]),Color.WHITE]
   232:
    var n=int(v[0])
    moves[n]=[pics[n][1],Vector3(v[4],v[5],v[8]),0.,v[1]/20.]
   234:
    pics[int(v[0])][2]=Color(1.+v[1]/255.,1.+v[2]/255.,1.+v[3]/255.)
   235:
    if not queue.is_empty() and queue[0][1] in [235,222]:erase.append(int(v[0]))
    else:pics.erase(int(v[0]))
   222:
    closing=not erase.is_empty()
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
    delay=2.+.095*"".join(v).length()
  if current==1193:delay=maxf(delay,music)
  if delay>0.:
   duration=delay
   return
 active=false
 g.advance()

func _draw():
 if dark>0.:draw_rect(Rect2(0,0,1280,720),Color(0,0,0,clampf(1.-shade,0.,1.)))
 if pics.is_empty():return
 draw_rect(Rect2(0,0,1280,720),Color.BLACK)
 for n in [1,2,3]:
  if not pics.has(n):continue
  var p=pics[n]
  draw_texture_rect(p[0],Rect2(Vector2(160,0)+Vector2(p[1].x,p[1].y)*1.5,p[0].get_size()*1.5),false,p[2]*Color(1,1,1,p[1].z/255.))
 if not score.is_empty():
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
 for i in poem.size():
  var a=smoothstep(0.,.45,elapsed-i*(duration-2.)/poem.size())*smoothstep(0.,.5,delay)
  var pos=Vector2(160,380-23*poem.size()+46*i)
  draw_string_outline(g.hud.font,pos,poem[i],HORIZONTAL_ALIGNMENT_CENTER,960,29,4,Color(.12,.07,.13,.84*a))
  draw_string(g.hud.font,pos,poem[i],HORIZONTAL_ALIGNMENT_CENTER,960,29,Color(1,1,1,a))

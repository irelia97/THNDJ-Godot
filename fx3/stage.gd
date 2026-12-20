extends Node2D
const L=preload("layers.gd").DATA
const COLORS=[Color("69bdff"),Color("75eaff"),Color("90ffed"),Color("ffb377"),Color("fa8fc3"),Color("ffb456")]
# Source prefab mapping
const PROFILES=[["LightningAttack","LightningBolt","LightningHit"],["FrostDebuff"],[],["SlimeTargetRing"],["StinkHit","StinkTargetRing"],["SlimeTargetRing"]]
@export var kind:=0
@export var auto_play:=true
var t=0.
var centers=[]
var times=[]
var skill=0
var mat=ShaderMaterial.new()
var rng=RandomNumberGenerator.new()
var alpha=0.
var hue
var back=Node2D.new()
var glow
var noise=FastNoiseLite.new()
func _ready():
 hue=COLORS[kind]
 noise.frequency=.19
 var grad=Gradient.new()
 grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.32),Color(1,1,1,0)])
 grad.offsets=PackedFloat32Array([0.,.32,1.])
 glow=GradientTexture2D.new()
 glow.gradient=grad
 glow.fill=GradientTexture2D.FILL_RADIAL
 glow.fill_from=Vector2(.5,.5)
 glow.fill_to=Vector2(1.,.5)
 glow.width=128
 glow.height=128
 back.draw.connect(under)
 add_child(back)
 var field=ColorRect.new()
 field.size=Vector2(1280,650)
 field.position=Vector2(-640,-460)
 field.mouse_filter=Control.MOUSE_FILTER_IGNORE
 mat.shader=preload("field.gdshader")
 mat.set_shader_parameter("kind",kind)
 field.material=mat
 add_child(field)
 var front=Node2D.new()
 add_child(front)
 front.draw.connect(paint.bind(front))
 seek(t)
func _process(dt):
 if auto_play and t<4.:seek(minf(t+dt,4.))
func seek(v):
 t=v
 alpha=smoothstep(0.,.65,t)*(1.-smoothstep(2.84,3.96,t))
 mat.set_shader_parameter("t",t)
 if kind==5:mat.set_shader_parameter("t",-1.)
 back.queue_redraw()
 get_child(2).queue_redraw()
func radius():
 return 122.*smoothstep(.04,1.18,t)*(1.-smoothstep(2.7,3.57,t))
func under():
 if kind==3:
  back.draw_circle(Vector2(0,-160),radius(),Color(.012,.006,.035,alpha))
func lit(n,p,r,c,k):
 n.draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(c,clampf(k*alpha,0.,1.)))
func randf2(a,b):return rng.randf_range(a,b)
func ring(n,p,r,col,w,tilt=.25,rot=0.):
 n.draw_set_transform(p,rot,Vector2(1,tilt))
 n.draw_arc(Vector2.ZERO,maxf(r,.01),0.,TAU,144,col,w,true)
 n.draw_set_transform(Vector2.ZERO)
func spark(n,p,l,c):
 n.draw_line(p-l,p+l,c,1.4,true)
 n.draw_line(p-l.orthogonal()*.44,p+l.orthogonal()*.44,c,1.,true)
func bolt(n,p,q,depth,k,seed_id):
 var count=[60,18,8][depth]
 var path=PackedVector2Array()
 var side=(q-p).normalized().orthogonal()
 for i in count+1:
  var u=i/float(count)
  var offset=(noise.get_noise_2d(i*.39,seed_id)+.32*noise.get_noise_2d(i*1.42,seed_id)+.12*noise.get_noise_2d(i*4.1,seed_id))*(q-p).length()*.25*sin(u*PI)
  path.append(p.lerp(q,u)+side*offset)
 var w=[4.,1.45,.7][depth]
 for j in 4:
  n.draw_polyline(path,Color(Color.WHITE if j==3 else hue,k*[.067,.17,.58,1.][j]),w*[10.,4.,1.9,.72][j],true)
 if depth<2:
  for i in range(4,count-2,4):
   if rng.randf()<.49:
    var a=path[i]
    bolt(n,a,a+(q-p).rotated(randf2(-1.3,1.3))*randf2(.19,.52),depth+1,k*.72,seed_id+17*i)
func emit_layers(n,profile,origin,dt,seed_id):
 rng.seed=seed_id
 for m in L[profile]:
  var starts=[]
  for b in m.bursts:
   for z in int(b[1]):starts.append(b[0])
  for i in int(m.rate*minf(2.7,m.life+1.)):
   starts.append(float(i)/m.rate)
  for born in starts:
   var age=dt-born
   var u=age/m.life
   var angle=randf2(0,TAU)
   var power=randf2(.24,1.)
   var dir=Vector2.from_angle(angle)
   if u<=0 or u>=1:continue
   var k=sin(PI*u)*alpha
   var v=dir*m.speed*power*47.
   var pos=origin+v*age
   if profile.ends_with("Ring"):
    var rr=(1.-pow(1.-u,3.))*440.
    ring(n,origin,rr,Color(hue,k*.36),3.,.27)
   elif profile=="StinkHit":
    pos=origin+Vector2(dir.x*power*600.,dir.y*100.-u*140.)+Vector2(sin(angle+t*3.)*46.,0.)
    if m.name=="StinkHit":lit(n,pos,128.*m.size,hue,.19*k)
    else:spark(n,pos,Vector2(0,6.*power),Color(hue,k))
   elif "Mist" in m.name or "Smoke" in m.name or "Glow" in m.name:
    lit(n,origin+Vector2(v.x*age,-abs(v.y*age)*.4),m.size*67.,hue,.27*k)
   else:
    if profile=="LightningAttack":pos=origin+dir*(1.-u)*300.
    if profile=="LightningBolt":pos=origin+Vector2(dir.x*80.,-u*440.)
    n.draw_line(pos,pos-dir*maxf(m.size*9.,v.length()*.046),Color(hue,k),2.,true)
func paint(n):
 if alpha<.001:return
 rng.seed=810+kind
 for i in 155:
  var p=Vector2(randf2(-614.,614.),randf2(-394.,99.))
  var h=randf2(10.,51.)
  p.y-=h*t*.45
  p.x+=31.*sin(i+t*1.4)
  var k=alpha*pow(.5+.5*sin(i+t*h*.081),3.)
  if kind==3 and p.distance_to(Vector2(0,-160))<radius():continue
  spark(n,p,Vector2(0,h*.13),Color(hue,k*.88))
 match kind:
  0:
   emit_layers(n,"LightningAttack",Vector2(0,-270),t,122)
   emit_layers(n,"LightningBolt",Vector2.ZERO,t-1.9,413)
   for j in times.size():
    var p=centers[j]
    var dt=t-times[j]
    if dt<-.8 or dt>1.:continue
    var k=alpha*smoothstep(-.77,-.12,dt)*(1.-smoothstep(0.,.5,dt))
    ring(n,p,108.+26.*sin(t*6.),Color(hue,k),3.)
    lit(n,p,170.,hue,k*.85)
    if dt>=0:
     emit_layers(n,"LightningHit",p,dt,200+j)
     if dt<.43:
      rng.seed=701+j
      bolt(n,p+Vector2(randf2(-240,240),-640),p,0,k*(.68 if times.size()>6 else 1.),38*j+int(dt*9.))
      lit(n,p,285.,Color.WHITE,k*exp(-dt*6.))
  1:
   emit_layers(n,"FrostDebuff",Vector2.ZERO,t-.86,171)
   for i in 17:
    var x=(i-8)*59.
    var dt=t-.66-abs(i-8)*.135
    var h=randf2(160.,340.)*(1.-abs(x)*.00085)
    if i==8:h=394.
    var p=Vector2(x,randf2(-34.,48.))
    var w=randf2(28.,65.)
    var sh=t-2.65-abs(i-8)*.044
    var v=smoothstep(0.,.24,dt)*(1.-smoothstep(.0,.17,sh))
    var axis=Vector2(x*.24+randf2(-30.,30.),-h)
    if sh>0.:
     var state=rng.state
     lit(n,p+axis*.45,180.,hue,exp(-sh*6.))
     for z in 18:
      var q=p+axis*randf2(.05,.97)+Vector2(randf2(-245.,245.),randf2(-186.,62.))*sh+Vector2(0,433.)*sh*sh
      var d=Vector2.from_angle(z+sh*6.)*randf2(6.,31.)
      if q.y<65.:
       n.draw_colored_polygon([q-d,q+d,q+d.orthogonal()*.43],Color(hue,alpha*exp(-sh*2.)))
       n.draw_line(q-d,q+d,Color(1,1,1,alpha*exp(-sh*2.)),1.25,true)
     rng.state=state
    if v<.01:continue
    var tip=p+axis*v
    var b=p.lerp(tip,.79)
    var l=b-Vector2(w*.65,0)*v
    var r=b+Vector2(w*.65,0)*v
    var a=p-Vector2(w,0)*v
    var c=p+Vector2(w,0)*v
    lit(n,tip,80.,hue,.69)
    n.draw_polygon([a,l,tip,b,p],PackedColorArray([Color("234992"),hue,Color.WHITE,Color("5991cf"),Color("133759")]))
    n.draw_polygon([p,b,tip,r,c],PackedColorArray([Color("3973be"),Color("2862a3"),Color.WHITE,hue,Color("86f5ff")]))
    n.draw_polyline([a,l,tip,r,c],Color(.78,1.,1.,alpha),1.65,true)
    n.draw_line(tip,p,Color(1,1,1,.6),1.,true)
    lit(n,p,128.,hue,.66)
  2:
   for i in 265:
    var h=fmod(randf2(0,1)+t*randf2(.25,.57),1.)
    var phi=randf2(0,TAU)+t*7.
    var r=(47.+h*h*350.)*randf2(.82,1.42)
    var x=58.*sin(h*4.+t*3.)*h
    var points=PackedVector2Array()
    for j in 14:
     var a=phi+j*.033
     points.append(Vector2(x+cos(a)*r,-h*481.+sin(a)*r*.17-j*.8))
    var k=alpha*sin(h*PI)*(.57+.38*sin(phi))
    n.draw_polyline(points,Color(hue,k),randf2(.7,3.),true)
    if i%3==0:n.draw_circle(points[-1],randf2(1.,5.),Color(.83,1.,1.,k))
   ring(n,Vector2.ZERO,245.+sin(t*4.)*55.,Color(hue,alpha*.7),5.)
  3:
   emit_layers(n,"SlimeTargetRing",Vector2.ZERO,t-.24,55)
   for i in 310:
    var u=fmod(randf2(0,1)+t*randf2(.18,.51),1.)
    var phi=i*2.4+t*1.32+u*u*3.
    var r=radius()+660.*pow(1.-u,2.)
    var p=Vector2(0,-160)+Vector2.from_angle(phi)*r
    var k=alpha*sin(PI*u)*(1.-smoothstep(3.14,3.58,t))
    n.draw_line(p,p+Vector2.from_angle(phi+2.)*u*22.,Color(hue,k),1.4,true)
  4:
   emit_layers(n,"StinkHit",Vector2(0,-26),t-.26,729)
   emit_layers(n,"StinkTargetRing",Vector2.ZERO,t-.42,733)
   for i in (52 if skill==357 else 0):
    var u=fmod(t*.43+randf2(0.,1.),1.)
    var p=Vector2(randf2(-510.,510.)+sin(t*2.+i)*57.,-u*360.+41.)
    var k=alpha*sin(PI*u)
    var r=randf2(5.,22.)
    lit(n,p,r*2.,hue,.37*k)
    var path=PackedVector2Array()
    for j in 9:
     path.append(p+Vector2(sin(t*6.+i+j*.45)*j*.91,-j*r*.23))
    n.draw_polyline(path,Color(hue,.38*k),2.1,true)
    lit(n,p,r*.83,Color("ffe7ea"),k)
    n.draw_circle(p,r*.12,Color(1.,.91,.86,k))
  5:
   for j in times.size():
    var dt=t-times[j]
    var p=centers[j]
    if dt<0:continue
    if skill!=348 or j==2:emit_layers(n,"SlimeTargetRing",p,dt,645+j)
    rng.seed=321+j
    for i in (4 if skill==348 and j<2 else 12):
     var a=i*TAU/12.+randf2(-.15,.15)
     var last=p
     var fade=alpha*(1.-smoothstep(.5,1.57,dt))
     for z in 10:
      var seg=Vector2.from_angle(a+randf2(-.68,.68))*randf2(12.,46.)*(1.+j*.32)
      var end=last+seg*Vector2(1.,.32)*smoothstep(0.,.22,dt)
      var width=(1.-z/10.)*6.
      n.draw_line(last,end,Color(.09,.025,.02,fade),width+2.,true)
      n.draw_line(last,end,Color(hue,fade*.89),width*.5,true)
      last=end
    for i in 38:
     var dir=randf2(-1.,1.)
     var cloud=p+Vector2(dir*(271.+j*85.)*(1.-exp(-dt*3.)),-randf2(35.,176.)*dt)
     lit(n,cloud,randf2(41.,140.)*smoothstep(0.,.23,dt),Color("ec9a5a"),.39*exp(-dt*1.9))
    rng.seed=271+j
    for i in (22 if skill==348 and j<2 else 76):
     var v=Vector2(randf2(-482.,482.),randf2(-744.,-148.))*(.7+j*.17)
     var q=p+v*dt+Vector2(0,688.*dt*dt)
     var w=randf2(3.,18.)*(1.-smoothstep(.54,1.18,dt))
     if q.y>68. or w<.1:continue
     var d=Vector2.from_angle(i+t*4.)*w
     n.draw_colored_polygon([q+d,q+d.orthogonal()*.61,q-d*.86,q-d.orthogonal()*.82],Color("3c252b"))
     n.draw_polyline([q+d,q+d.orthogonal()*.61,q-d*.86],Color(hue,alpha),2.,true)
     n.draw_line(q,q-v*.034,Color(hue,.47*alpha),1.6,true)

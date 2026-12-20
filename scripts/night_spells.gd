extends RefCounted

const CENTER=Vector2(640,360)
const VIOLET=Color("9b79ff")

func caster(b,h,f,t,home):
 var height=b.foe_height(f.actor)
 var first=f.hits[0]
 var open=smoothstep(0. if f.id==331 else 6.,26.,t)*(1.-smoothstep(f.hits[-1]+4.,f.end-f.start-1.,t))
 var standing=f.id==331
 var p=home if standing else home-Vector2(0,(58.+5.*sin(t*.12))*open)
 h.draw_set_transform(home,0.,Vector2(1.,.23))
 h.draw_circle(Vector2.ZERO,31. if standing else 31.-9.*open,Color(.04,.02,.09,.43))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 var index=0
 if open>.02:
  index=1 if open<.42 else 2 if standing else 4 if f.id==332 or t<first-20. else 5
 var rim=Color.WHITE if f.id==333 else VIOLET
 h.skin.glow(p.x,p.y-height*.64,height*.84,Color(rim,.36*open))
 if open>0. and open<.32:index=b.opponents.LOAD_POSE if t<first else b.opponents.FINISH
 b.opponents.draw(h,f.actor,index,p,height)
 var glow=Color("ffe8ad") if standing else VIOLET if f.id==332 else Color.WHITE
 var hands={2:[Vector2(100,-235)],4:[Vector2(-145,-223),Vector2(139,-223)],5:[Vector2(145,-240)]}
 for offset in hands.get(index,[]):
  var q=p+offset*height/392.
  h.skin.glow(q.x,q.y,37.,Color(glow,open))
  h.draw_circle(q,2.6*open,Color.WHITE,true,-1,true)

func wave(h,f,t):
 var hit=f.hits[0]
 var u=clampf((t-6.)/(hit-6.),0.,1.)
 var a=smoothstep(6.,13.,t)*(1.-smoothstep(hit,hit+16.,t))
 if a<.005:return
 for band in 3:
  var curve=PackedVector2Array()
  var colors=PackedColorArray()
  for k in 49:
   var v=(k-24.)/24.
   var q=f.origin.lerp(Vector2(872,396),u)+Vector2(-v*v*126.*u+(t-hit if t>hit else 0.)*14.-band*43.*u,v*(24.+u*215.))
   curve.append(q)
   colors.append(Color(VIOLET.lerp(Color("68dbff"),band*.4),a*(1.-v*v)))
  for layer in 3:
   h.draw_polyline_colors(curve,colors,[41.,24.,11.][layer]*(1.-band*.18),true)
   for k in colors.size():colors[k]=colors[k].lightened(.38) if layer else colors[k].darkened(.64)
  for k in range(4,46,3):
   var pos=curve[k]
   h.draw_line(pos,pos-Vector2(27.+17.*sin(k+t*.3),sin(k)*9.),colors[k],2.,true)

func punch(h,f,p,age,i):
 if age< -15. or age>5.:return
 var a=1.-smoothstep(0.,5.,age)
 var u=clampf(1.+age/11.,0.,1.)
 if u<=0.:return
 var origin=f.origin+Vector2(61,-4)
 var q=origin.lerp(p,u)+Vector2(0,(-1. if i%2 else 1.)*(68.+i%3*47.)*sin(PI*u))
 var axis=(p-origin).angle()
 h.skin.glow(q.x,q.y,83.,Color(.47,.21,.85,a))
 h.draw_set_transform(q,axis,Vector2.ONE*(.89+.4*u))
 for k in 15:
  var y=(k-7)*3.
  var tail=Vector2(-u*(118.+69.*sin(k*8.+i)),y*1.5)
  h.draw_line(tail,Vector2(0,y),Color(.055,.018,.104,a),6.,true)
  if k%4==0:h.draw_line(tail,Vector2(-18,y),Color(.48,.2,.71,a),1.6,true)
 h.draw_line(Vector2(-66,0),Vector2(-5,0),Color(.05,.02,.08,a),32.,true)
 h.draw_line(Vector2(-67,15),Vector2(-7,18),Color(.49,.29,.78,a),2.,true)
 h.draw_line(Vector2(-75,-14),Vector2(-7,-19),Color(.67,.45,.97,a),2.,true)
 var ink=Color(.025,.009,.05,a)
 var rim=Color(.52,.33,.73,a)
 h.draw_circle(Vector2(-4,0),24.,ink)
 for k in 4:
  var at=Vector2(14.-absf(k-1)*2.,k*11.-17.)
  h.draw_line(at-Vector2(15,1),at,rim,13.,true)
  h.draw_circle(at,7.,rim,true,-1,true)
  h.draw_line(at-Vector2(16,1),at,ink,10.,true)
  h.draw_circle(at,5.8,ink,true,-1,true)
 h.draw_line(Vector2(-13,12),Vector2(6,3),rim,14.,true)
 h.draw_line(Vector2(-14,12),Vector2(6,3),ink,11.,true)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

# Aim through a reflected copy of the victim. Each leg folds back at a screen edge.
func fold_point(p):
 return Vector2(1280.,720.)-(Vector2(fposmod(p.x,2560.),fposmod(p.y,1440.))-Vector2(1280,720)).abs()

# Cached density fields keep the vapor continuous without using the combat RNG.
var clouds=[]
func prepare_clouds():
 if not clouds.is_empty():return
 var noise=FastNoiseLite.new()
 noise.seed=733
 noise.frequency=.034
 noise.fractal_octaves=4
 for tile in 4:
  var img=Image.create(112,112,false,Image.FORMAT_RGBA8)
  for y in 112:
   for x in 112:
    var r=Vector2(x-55.5,y-55.5).length()/55.
    var v=noise.get_noise_2d(x+tile*141,y)
    var density=pow(maxf(0.,1.-r*r),2.)*smoothstep(-.54,.52,v+.18-.23*r)
    if tile==3:density=exp(-6.*r*r)*maxf(0.,1.-r*r)
    img.set_pixel(x,y,Color(1.,1.,1.,density))
  img.generate_mipmaps()
  clouds.append(ImageTexture.create_from_image(img))

func mist(h,p,r,rotation,depth,tile,opacity):
 if opacity<.004 or r<.2:return
 h.draw_set_transform(p,rotation,Vector2(1.,depth))
 h.draw_texture_rect(clouds[tile],Rect2(-r,-r,2.*r,2.*r),false,Color(1.,1.,1.,opacity))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func scatter(h,f,t):
 prepare_clouds()
 var flash=f.hits[0]-17.
 var u=smoothstep(6.,flash,t)
 var a=1.-smoothstep(flash,flash+24.,t)
 if a>.001 and u>0.:
  var size=4.+12.*u+121.*(1.-a)
  mist(h,CENTER,size*9.,0.,1.,3,u*a)
  for i in 12:
   var d=Vector2.from_angle(i*2.4+t*.055)
   mist(h,CENTER+d*size*1.8,size*3.8,i-t*.046,.7,i%3,u*a*.49)
  h.draw_circle(CENTER,size,Color(1.,1.,1.,u*a),true,-1,true)
  for i in 82:
   var d=Vector2.from_angle(i*2.4+t*.022)
   var q=CENTER+d*(size+fposmod(i*35.+51.*sin(i*5.72)-t*4.,184.))
   h.draw_circle(q,.5+1.6*absf(sin(i+t*.11)),Color(1.,1.,1.,u*a*.86),true,-1,true)
 if t<flash:return
 h.draw_rect(Rect2(0,0,1280,720),Color(1.,1.,1.,.58*(1.-smoothstep(flash,flash+7.,t))))
 for i in f.hits.size():
  var age=t-f.hits[i]
  if age< -17. or age>25.:continue
  var fade=1.-smoothstep(6.,25.,age)
  for j in f.points.size():
   var p=f.points[j][0]
   var image=Vector2(p.x if (i+j)%2 else 2560.-p.x,-p.y if (i+j)%3 else 1440.-p.y)
   if i%3==1:image.x=-p.x
   # Emit hot vapor in the wake. Older puffs swell, curl and cool.
   for k in range(32,-1,-1):
    var life=k/32.
    var v=1.+(age-life*9.)/17.
    if v<0.:continue
    var q=fold_point(CENTER.lerp(image,v))
    var dir=(q-fold_point(CENTER.lerp(image,v-.001))).normalized()
    var seed_angle=i*8.+j*2.4+v*28.
    var n=dir.orthogonal()
    var flow=sin(seed_angle+t*.15)+.44*sin(2.7*seed_angle-t*.11)
    var center=q+n*flow*(4.+life*30.)
    var alpha=fade*(1.-life)
    var crossing=smoothstep(0.,.13,absf(v-1.))
    alpha*=lerpf(.47,1.,crossing)
    mist(h,center,66.+life*56.,seed_angle+t*.05,.62,(i+j)%3,alpha*.38)
    mist(h,q+n*flow*4.,57.+flow*9.,dir.angle(),.56+.17*sin(seed_angle),3,alpha*.79)
    for m in 3:
     var phase=seed_angle*2.3+m*2.4
     var spark=center+n*sin(phase)*(19.+life*51.)+dir*cos(phase)*21.
     h.draw_circle(spark,.65+1.65*absf(sin(phase+t*.21)),Color(1.,1.,1.,alpha),true,-1,true)
    if k==0:
     mist(h,q,88.,0.,1.,3,alpha)
     mist(h,q,35.,0.,1.,3,alpha)

func draw(fx,h,f,t):
 if f.id==325:wave(h,f,t)
 if f.id==333:scatter(h,f,t)
 for i in f.hits.size():
  var age=t-f.hits[i]
  if f.id==330:punch(h,f,f.points[0][0],age,i)
  if age<0. or age>=11.:continue
  for j in f.contacts[i]:
   var p=f.points[j][0]
   if f.id==333:
    var fade=1.-age/11.
    mist(h,p,119.,age*.08,.83,i%3,fade*.55)
    for k in 24:
     var d=Vector2.from_angle(k*2.4+i)
     h.draw_circle(p+d*(age*(3.+k%7)),2.6*fade,Color(1.,1.,1.,fade),true,-1,true)
   else:fx.director.burst(h,p,VIOLET,93.,1.-age/11.)

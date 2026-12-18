extends RefCounted

const CENTER=Vector2(640,360)
const VIOLET=Color("9b79ff")

func arm(h,tr,cloth,shoulder,elbow,wrist,angle,mode):
 var shadow=Color("191221")
 h.draw_circle(shoulder,21.,shadow,true,-1,true)
 h.draw_circle(elbow,19.,shadow,true,-1,true)
 for part in 2:
  var start=shoulder if part==0 else elbow
  var end=elbow if part==0 else wrist
  var size=start.distance_to(end)
  if size<1.:continue
  h.draw_set_transform_matrix(tr*Transform2D((end-start).angle(),start))
  h.draw_line(Vector2(-3,0),Vector2(size,0),shadow,36.,true)
  var src=Rect2(207,92,43,31) if part==0 else Rect2(224,91,51,33)
  h.draw_texture_rect_region(cloth,Rect2(-6,-19,size+9.,38.),src)
  if part==1:
   h.draw_texture_rect_region(cloth,Rect2(size-26,-18,29,36),Rect2(250,89,26,35))
  h.draw_set_transform_matrix(tr)
  if part==0:
   h.draw_circle(shoulder,18.,Color("342c3f"),true,-1,true)
   h.draw_texture_rect_region(cloth,Rect2(shoulder-Vector2(16,15),Vector2(33,30)),Rect2(213,94,31,28))
   h.draw_arc(shoulder,17.,3.45,5.29,12,Color("877789"),2.,true)
 h.draw_set_transform_matrix(tr*Transform2D(angle,wrist))
 h.draw_circle(Vector2(9,0),17.,Color("17111e"),true,-1,true)
 h.draw_circle(Vector2(9,-1),14.,Color("4e435a"),true,-1,true)
 for i in 4:
  var d=Vector2.from_angle((i-1.5)*(.26 if mode==0 else .075))
  var base=Vector2(13,(i-1.5)*6.)
  var length=[17.,23.,21.,15.][i] if mode==0 else (30. if i==1 or (mode==2 and i==2) else 3.)
  var tip=base+d*length
  h.draw_line(base,tip,Color("160f20"),9.,true)
  h.draw_line(base,tip,Color("81718c"),5.,true)
 h.draw_line(Vector2(5,11),Vector2(19,19),Color("665877"),8.,true)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func caster(b,h,f,t,home):
 var scale=b.foe_scale(f.actor)
 var first=f.hits[0]
 var open=smoothstep(0. if f.id==331 else 6.,26.,t)*(1.-smoothstep(f.hits[-1]+4.,f.end-f.start-1.,t))
 var push=smoothstep(first-29.,first-17.,t)
 var standing=f.id==331
 var p=home if standing else home-Vector2(0,(58.+5.*sin(t*.12))*open)
 h.draw_set_transform(home,0.,Vector2(1.,.23))
 h.draw_circle(Vector2.ZERO,31. if standing else 31.-9.*open,Color(.04,.02,.09,.43))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 var tex=b.poses.enemy(f.actor.img,0)
 var cloth=b.poses.enemy(f.actor.img,2)
 var tr=Transform2D(0.,p).scaled_local(Vector2.ONE*scale).translated_local(-Vector2(85,270))
 if open<.01:
  h.draw_set_transform_matrix(tr)
  h.draw_texture(tex,Vector2.ZERO)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  return
 var ether=f.id==332
 var left=Vector2(146,191).lerp(Vector2(167,213) if ether else Vector2(182,142),open)
 var right=Vector2(99,188).lerp(Vector2(104,143) if standing else Vector2(131,141),open)
 if f.id==333:right=Vector2(99,188).lerp(Vector2(57,168).lerp(Vector2(246,139),push),open)
 var tint=Color("ffe8ad") if standing else Color("c596ff") if ether else Color.WHITE
 if not ether:
  var finger=tr*(left-Vector2(0,34))
  h.skin.glow(finger.x,finger.y,33.,Color(tint,open))
 h.draw_set_transform_matrix(tr)
 var far_elbow=Vector2(148,163).lerp(Vector2(156,178) if ether else Vector2(178,184),open)
 arm(h,tr,cloth,Vector2(129,141),far_elbow,left,1.41 if ether else -1.56,0 if ether else 2)
 h.draw_set_transform_matrix(tr)
 h.draw_texture(tex,Vector2.ZERO)
 # Cover the resting glove with a folded panel of the cloak.
 h.draw_colored_polygon(PackedVector2Array([Vector2(95,144),Vector2(114,160),Vector2(120,207),Vector2(85,222)]),Color("302738"))
 h.draw_line(Vector2(98,154),Vector2(89,219),Color("574361"),5.,true)
 var elbow=Vector2(99,167).lerp(Vector2(59,190),open)
 if f.id==333:elbow=Vector2(99,167).lerp(Vector2(51,185).lerp(Vector2(163,148),push),open)
 arm(h,tr,cloth,Vector2(83,143),elbow,right,lerpf(2.86,0.,push) if f.id==333 else -1.48,1 if f.id==333 else 2)
 if f.id!=333:
  var tip=tr*(right-Vector2(0,34))
  h.skin.glow(tip.x,tip.y,40.,Color(tint,open))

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

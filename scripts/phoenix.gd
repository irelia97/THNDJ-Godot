extends RefCounted

# Per-frame sole and palm anchors in sheet pixels. Scale stays fixed through takeoff.
const SOLES=[Vector2(207,372),Vector2(606,369),Vector2(1032,369),
 Vector2(219,790),Vector2(616,780),Vector2(1020,780),
 Vector2(206,1204),Vector2(599,1206),Vector2(1025,1225)]
const HAND=[Vector2(184,196),Vector2(589,205),Vector2(944,174),
 Vector2(134,585),Vector2(522,531),Vector2(932,487),
 Vector2(99,970),Vector2(515,1071),Vector2(957,1117)]
const BREAST=[Vector2(130,301),Vector2(642,301),Vector2(1154,301),
 Vector2(130,762),Vector2(642,762),Vector2(1154,762)]
var poses=[]
var early=[]
var birds=[]
var flame
var blasts=[]

func load_atlas(file,anchors,top,width,target):
 var sheet=preload("res://scripts/hd_image.gd").art("res://art/battle/phoenix_"+file+".png")
 for i in anchors.size():
  var row=int(i/3)
  var rect=Rect2i((i%3)*width,top[row],width,top[row+1]-top[row])
  var tile=sheet.get_region(rect)
  tile.fix_alpha_edges()
  tile.generate_mipmaps()
  target.append([ImageTexture.create_from_image(tile),anchors[i]-Vector2(rect.position)])

func prepare(b):
 if not poses.is_empty():return
 load_atlas("pose",SOLES,[0,396,818,1254],418,poses)
 load_atlas("fire",BREAST,[0,490,1024],512,birds)
 # The source flame cells were painted for additive blending on black.
 var img=b.g.artwork("a妹红出招火焰.jpg").get_image()
 img.convert(Image.FORMAT_RGBA8)
 var cell=Vector2i(img.get_width()/5,img.get_height()/10)
 flame=[]
 for i in range(6,22):
  var tile=img.get_region(Rect2i(Vector2i(i%5,int(i/5))*cell,cell))
  var data=tile.get_data()
  for j in range(0,data.size(),4):
   data[j+3]=mini(data[j+3],data[j])
  tile=Image.create_from_data(cell.x,cell.y,false,Image.FORMAT_RGBA8,data)
  tile.generate_mipmaps()
  flame.append(ImageTexture.create_from_image(tile))

 prepare_blast(b)

func prepare_blast(b):
 if not blasts.is_empty():return
 b.lights.eruption.prepare()
 var sheet=Image.load_from_file("res://assets/a核爆.jpg")
 sheet.convert(Image.FORMAT_RGBA8)
 var side=sheet.get_width()/5
 for k in [4,6,8,10,12,14,16,20,26,33,40,46,50,54,57,60,64,68,72,75,78]:
  var cell=sheet.get_region(Rect2i(k%5*side,k/5*side,side,side))
  var pixels=cell.get_data()
  for i in range(0,pixels.size(),4):
   var xy=Vector2(i/4%side,i/4/side)/side-Vector2(.5,.5)
   pixels[i+3]=roundi(pixels[i]*(1.-smoothstep(.28,.5,xy.length())))
  cell.set_data(side,side,false,Image.FORMAT_RGBA8,pixels)
  cell.generate_mipmaps()
  blasts.append(ImageTexture.create_from_image(cell))

func sprite(h,entry,p,scale,angle=0.,opacity=1.,bank=1.):
 if scale<=0. or opacity<=0.:return
 h.draw_set_transform(p,angle,Vector2(1.,bank)*scale)
 h.draw_texture(entry[0],-entry[1],Color(1,1,1,opacity))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func fire(h,p,t,size,alpha):
 if alpha<=0.:return
 var tex=flame[int(t*.63)%flame.size()]
 h.skin.glow(p.x,p.y,size*.72,Color(1,.27,.035,alpha))
 h.draw_texture_rect(tex,Rect2(p-Vector2(size*.5,size*.79),Vector2.ONE*size),false,Color(1,1,1,alpha))

func wind(h,p,t,front,a):
 if a<=0.:return
 for j in 4:
  var line=PackedVector2Array()
  var colors=PackedColorArray()
  for i in 41:
   var theta=PI*(i/40.+(0. if front else 1.))
   var phase=fposmod(t*.034+j*.26-theta/TAU,1.)
   var r=46.+j*6.+4.*sin(t*.17+j)
   var offset=Vector2(r*cos(theta),sin(theta)*r*.25).rotated(sin(j+t*.08)*.24)
   line.append(p+offset-Vector2(0,j*22.+9.+6.*sin(theta+t*.12)))
   colors.append(Color(1,.81+j*.05,.59+j*.11,a*pow(1.-phase,3.)*.8))
  h.draw_polyline_colors(line,colors,2.2,true)
 for i in 26:
  var theta=t*.17+i*2.4
  if (sin(theta)>0.)!=front:continue
  var v=fposmod(t*.021+i*.618,1.)
  var pos=p+Vector2(62.*cos(theta)*(1.-v*.57),-106.*v+sin(theta)*13.)
  h.draw_circle(pos,1.+i%2,Color(1,.72,.22,a*sin(PI*v)),true,-1,true)

# 40 Hz. Join the rear tangent of the enemy formation, complete a lap,
# then peel upward and turn into the dive. All points track the beak.
const EXTRA_FLIGHT=64
const LAUNCH=84.
const TRAVEL=28.+EXTRA_FLIGHT
const DIVE=80.
func dive_tick(first):
 return LAUNCH+(first-LAUNCH)*DIVE/TRAVEL

func altitude(t,first):
 var drop=dive_tick(first)
 return smoothstep(17.,60.,t)*(1.-smoothstep(drop,first+13.,t))

func flight(origin,goal,radius,t):
 var rx=clampf(radius.x+32.,174.,maxf(174.,goal.x-52.))
 var ry=clampf(radius.y+34.,102.,178.)
 ry=maxf(55.,minf(ry,minf(649.-goal.y,goal.y-145.)))
 var center=goal-Vector2(0,45)
 var rear=center-Vector2(0,ry)
 if t<20.:
  return origin.bezier_interpolate(origin+Vector2(-154,-26),rear+Vector2(rx*.85,0),rear,t/20.)
 if t<64.:
  var angle=TAU*(t-20.)/44.
  return center-Vector2(rx*sin(angle),ry*cos(angle))
 var apex=Vector2(goal.x-52.,43.)
 if t<DIVE:
  return rear.bezier_interpolate(rear-Vector2(rx*.72,0),apex-Vector2(108,0),apex,(t-64.)/16.)
 return apex.bezier_interpolate(apex+Vector2(79,0),goal-Vector2(0,goal.y*.64),goal,(t-DIVE)/(TRAVEL-DIVE))

func impact(b,h,f,t):
 var p=f.ground
 var age=t-f.hits[0]
 var blast=t-f.hits[2]
 var fade=1.-smoothstep(f.hits[3]+4.,f.end-f.start-1.,t)
 if age<0. or fade<=0.:return
 # Two ground shocks followed by the core detonation and the expanding fire front.
 for i in 4:
  var dt=t-f.hits[i]
  if dt<0. or dt>=14.:continue
  var u=dt/14.
  var r=lerpf(16.,f.radius.x*(.72 if i<2 else 1.15),1.-pow(1.-u,2.))
  h.draw_set_transform(p,0.,Vector2(1.,f.radius.y/f.radius.x))
  h.draw_arc(Vector2.ZERO,r,0,TAU,80,Color(1.,.29,.025,.55*(1.-u)),16.*(1.-u)+.1,true)
  h.draw_arc(Vector2.ZERO,r,0,TAU,80,Color(1.,.9,.42,.95*(1.-u)),4.*(1.-u)+.1,true)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  h.skin.glow(p.x,p.y-16.,(125. if i<2 else 268.)*(1.+u),Color(1.,.61,.09,.96*(1.-u)))
  for j in 28:
   var v=Vector2.from_angle(j*2.4+i)*Vector2(1.,.32)
   var q=p+v*r-Vector2(0,(38.+j%6*19.)*sin(PI*u))
   h.draw_line(q,q-v*16.*(1.-u),Color(1.,.55+.4*(j%2),.17,1.-u),2.6*(1.-u)+.1,true)
 var atlas=b.lights.eruption.atlas
 var crack=Vector2(f.radius.x*1.95,128.)*smoothstep(-2.,7.,age)
 h.draw_texture_rect(atlas[3],Rect2(p-crack*.5,crack),false,Color(1,1,1,fade))
 var spread=1.-pow(1.-clampf((blast+1.)/11.,0.,1.),2.)
 var core=1.-smoothstep(4.,16.,blast)
 for i in 11:
  var angle=lerpf(-1.43,1.43,i/10.)+.12*sin(i*28.+age*.14)
  var length=(94.+68.*sin(i*8.3)+spread*183.)*core
  if length<1.:continue
  var size=Vector2(length*.44,length)
  h.draw_set_transform(p,angle,Vector2.ONE)
  h.draw_texture_rect(atlas[(i+int(age/2.))%3],Rect2(-size*Vector2(.5,.96),size),false,Color(1,.85,.64,core*.84))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 if blast>=0.:
  var dim=Vector2(2.43*f.radius.x,maxf(275.,f.radius.y*2.3))*(.36+.64*spread)
  var center=p-Vector2(0,dim.y*.23+blast*2.)
  var tex=blasts[mini(int(blast),blasts.size()-1)]
  h.draw_texture_rect(tex,Rect2(center-dim*.5,dim),false,Color(1.,.64,.27,fade*.84))
  h.skin.glow(p.x,p.y-54.,235.,Color(1.,.85,.4,1.-smoothstep(0.,8.,blast)))
 # Use the same four contact lists as the damage numbers, including evasion.
 for i in 4:
  var elapsed=t-f.hits[i]
  if elapsed<0. or elapsed>=7.:continue
  for j in f.contacts[i]:
   var q=f.points[j][0]
   h.skin.glow(q.x,q.y,70.,Color(1.,.49,.07,.83*(1.-elapsed/7.)))

func draw(b,h,f,home,height):
 prepare(b)
 var first=float(f.hits[0])
 var tick=b.elapsed*40.-f.start
 var t=tick
 var drop=dive_tick(first)
 var swing_age=t-drop
 var rise=altitude(t,first)
 var lift=minf(91.,maxf(48.,home.y-202.))
 var foot=home-Vector2(0,lift*rise)
 var pose=8 if t>=first+10. else 7
 var scale=height/350.
 var hand=foot+(HAND[pose]-SOLES[pose])*scale
 var breeze=smoothstep(12.,28.,t)*(1.-smoothstep(58.,82.,t))
 h.draw_set_transform(home,0.,Vector2(1.,.25))
 h.draw_circle(Vector2.ZERO,37.,Color(.08,.03,.05,.4-.19*rise))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 wind(h,foot,t,false,breeze)
 var frames=poses
 if int(f.actor.id)==1:
  if early.is_empty():load_atlas("early",SOLES,[0,396,818,1254],418,early)
  frames=early
 if t<LAUNCH:
  var seal=b.gesture(f.actor,1)
  var unit=height/b.pose_reference(f.actor,true)
  var origin=foot-Vector2(seal.size.x*.5,seal.size.y)*unit
  hand=origin+Vector2(63,215)*unit
  h.draw_texture_rect_region(b.gesture_sheet,Rect2(origin,seal.size*unit),seal)
 elif swing_age< -6.:
  # Keep the raised palm above the formation through the orbit.
  sprite(h,frames[5],foot,scale,.027*sin((t-LAUNCH)*.12))
 elif swing_age<10.:
  var press=smoothstep(0.,7.,swing_age)
  var pivot=foot-Vector2(0,height*.5)
  var tilt=.12-.74*press
  var thrust=Vector2(-10.*smoothstep(-6.,1.,swing_age),0)
  if int(f.actor.id)==3:
   var palms=b.drawings.Q.spell(12,height,false)
   h.draw_set_transform(pivot+thrust,tilt)
   b.drawings.Q.draw(h,palms,Vector2(0,height*.5))
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
  else:
   var arm=frames[6]
   var anchor=arm[1]-Vector2(0,175)
   h.draw_set_transform(pivot+thrust,tilt,Vector2.ONE*scale)
   h.draw_texture(arm[0],-anchor)
   # Near arm leads the far palm in the opening costume.
   var shape=PackedVector2Array([Vector2(77,134),Vector2(103,134),Vector2(121,153),Vector2(153,155),Vector2(175,160),Vector2(175,189),Vector2(130,189),Vector2(119,176),Vector2(77,166)])
   var uv=PackedVector2Array()
   for i in shape.size():
    uv.append(shape[i]/arm[0].get_size())
    shape[i]+=Vector2(40,19)-anchor
   h.draw_polygon(shape,PackedColorArray([Color.WHITE]),uv,arm[0])
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
  var spark=pivot+thrust+Vector2(-height*.41,0).rotated(tilt)
  h.skin.glow(spark.x,spark.y,37.,Color(1,.44,.04,smoothstep(-5.,0.,swing_age)*(1.-smoothstep(2.,10.,swing_age))))
 else:
  sprite(h,frames[pose],foot,scale)
 wind(h,foot,t,true,breeze)
 var ignition=smoothstep(28.,52.,t)*(1.-smoothstep(61.,71.,t))
 # Build the flame just beyond the fingers so the seal remains visible.
 var spark_size=height*(.2+.39*smoothstep(28.,61.,t))
 hand+=Vector2(-.46,-.12)*spark_size
 fire(h,hand,t,spark_size,ignition)
 for i in 31:
  var k=fposmod(t*.031+i*.617,1.)
  var ember=hand+Vector2.from_angle(i*2.4+t*.051)*k*56.-Vector2(0,12.)
  h.draw_circle(ember,1.6,Color(1,.79,.19,ignition*sin(k*PI)))
 var start=home-Vector2(48,lift+78.)
 if t<=53. or f.points.is_empty():return
 if tick>=first:impact(b,h,f,tick)
 if tick>=f.hits[1]+2.:return
 var launch=start+Vector2(-154.,-21.)
 var charge=smoothstep(53.,77.,t)
 var travel=clampf((tick-LAUNCH)*TRAVEL/(first-LAUNCH),0.,TRAVEL)
 var beak=flight(launch,f.ground,f.radius,travel)
 if t<LAUNCH:beak=start.lerp(launch,charge)-Vector2(0.,sin(charge*PI)*9.)
 var direction=(flight(launch,f.ground,f.radius,travel+.01)-flight(launch,f.ground,f.radius,travel-.01)).normalized()
 var pitch=(-direction).angle()-.325
 var hatch=smoothstep(53.,78.,t)
 var alpha=1.-smoothstep(first+1.,f.hits[1]+2.,tick)
 var depth=sin(PI*clampf((travel-20.)/44.,0.,1.))
 var size=hatch*(.49+.12*depth-.13*smoothstep(64.,80.,travel)+.32*smoothstep(80.,92.,travel))
 # Sparks linger on the actual curved path, including the ascent.
 for j in range(1,31):
  var delay=j*.38
  if travel<delay:break
  var q=flight(launch,f.ground,f.radius,travel-delay)
  q+=Vector2(sin(j*7.+t*.35),cos(j*5.+t*.27))*delay*1.6
  h.draw_circle(q,4.-j*.115,Color(1,.47+.32*sin(j),.06,alpha*(1.-j/31.)),true,-1,true)
 var big=beak-Vector2(-117.,-40.).rotated(pitch)*size
 var col=[2,1,0,5,0,1,2,3,2][int(t/2.)%9] if travel<81. else 2
 h.skin.glow(big.x,big.y,144.,Color(1,.28,.03,hatch*alpha*.81))
 sprite(h,birds[col],big,size,pitch,alpha)
 for i in 48:
  var life=fposmod(i*.617+t*.051,1.)
  var mote=big+Vector2(355.*life,90.*sin(i*2.4)-128.*life).rotated(pitch)*size
  h.draw_circle(mote,(1.-life)*3.,Color(1,.54+.4*life,.12,alpha*hatch*sin(PI*life)),true,-1,true)

var curse_frames=[]
const SEAL_FEET=[Vector2(248,490),Vector2(754,490),Vector2(1257,490),
 Vector2(248,1004),Vector2(754,1004),Vector2(1257,1004)]
const GRIP=26.

# Draw a sprite layer in atlas coordinates, keeping the source textures intact.
func layer_piece(h,tex,outline,offset,scale):
 var uv=PackedVector2Array()
 var vertices=PackedVector2Array()
 for p in outline:
  vertices.append(offset+p*scale)
  uv.append(p/tex.get_size())
 h.draw_polygon(vertices,PackedColorArray([Color.WHITE]),uv,tex)

func curse_pose(b,h,a,home,height,t,first,pointing=false):
 if curse_frames.is_empty():load_atlas("curse",SEAL_FEET,[0,512,1024],512,curse_frames)
 var age=t-first
 var pose=0 if t<first*.32 else 1 if age< -GRIP else 2
 var push=smoothstep(first*.28,first*.36,t)
 var pull=smoothstep(-GRIP,-GRIP+5.,age)
 if pointing:
  pose=0 if age< -52. else 1
  push=smoothstep(-55.,-49.,age)
  pull=0.
 var pos=home+Vector2(-5.*push+5.*pull,0)
 if int(a.id)==3:
  b.drawings.draw(h,3,[16,12,13][pose],pos,height)
  return
 var frame=curse_frames[pose+(3 if int(a.id)==1 else 0)]
 var grip=pose==2
 var early=int(a.id)==1
 var head=b.poses.pose("mokou_combo",(0 if early else 8)+(2 if grip else 0))
 var neck=[Vector2(239,207),Vector2(232,207),Vector2(202,217)][pose]
 var anchor=Vector2(103,153) if grip else Vector2(75,148)
 # The head comes from the same atlas as the standing punch pose.
 var head_scale=height/b.poses.MOKOU_HEIGHT
 var zoom=(height-148.*head_scale)/283.
 # Keep the ribbon, fringe, eyes and jaw from the combat stance and strike.
 var outline=[Vector2(0,0),Vector2(head.get_width(),0),Vector2(head.get_width(),290),
  Vector2(139 if early else 119,290),Vector2(143,245),Vector2(137,214),Vector2(116,180),Vector2(98,149),
  Vector2(79,151),Vector2(46,152),Vector2(0,140)]
 if grip:
  outline=[Vector2(0,0),Vector2(head.get_width(),0),Vector2(head.get_width(),286),
   Vector2(210,261),Vector2(201,205),Vector2(171,190),Vector2(151,158),
   Vector2(128,143),Vector2(104,154),Vector2(80,155),Vector2(60,150),Vector2(0,137)]
 layer_piece(h,head,outline,pos+(neck-frame[1])*zoom-anchor*head_scale,head_scale)
 var top=[
  [Vector2(0,144),Vector2(165,144),Vector2(192,207),Vector2(222,207),Vector2(250,193),Vector2(267,195),Vector2(281,211),Vector2(308,228),Vector2(318,293)],
  [Vector2(0,142),Vector2(121,142),Vector2(154,195),Vector2(178,200),Vector2(202,209),Vector2(231,208),Vector2(239,194),Vector2(252,197),Vector2(265,214),Vector2(296,225),Vector2(310,292)],
  [Vector2(0,177),Vector2(105,177),Vector2(130,210),Vector2(174,214),Vector2(206,219),Vector2(220,199),Vector2(233,198),Vector2(244,210),Vector2(277,211),Vector2(299,240),Vector2(296,286)]
 ][pose]
 if pointing and pose==1:
  # Retain the sleeve and replace the spread palm with a pointing index.
  top[0]=Vector2(88,142)
  top.append_array([Vector2(284,309),Vector2(312,377),Vector2(421,512),Vector2(0,512),Vector2(0,263),Vector2(88,263)])
  h.draw_set_transform(pos-frame[1]*zoom,0.,Vector2.ONE*zoom)
  var hand=PackedVector2Array([Vector2(101,206),Vector2(78,206),Vector2(66,196),Vector2(13,196),Vector2(8,202),Vector2(12,209),Vector2(47,211),Vector2(48,230),Vector2(56,237),Vector2(72,234),Vector2(81,225),Vector2(101,226),Vector2(101,206)])
  h.draw_colored_polygon(hand,Color("ffdab2"))
  h.draw_polyline(hand,Color("522834"),4.,true)
  h.draw_line(Vector2(50,216),Vector2(66,215),Color("bd735a"),3.,true)
  h.draw_line(Vector2(51,225),Vector2(65,224),Color("bd735a"),3.,true)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 else:
  top.append_array([Vector2(284,309),Vector2(312,377),Vector2(421,512),Vector2(0,512)])
 layer_piece(h,frame[0],top,pos-frame[1]*zoom,zoom)

func curse_fire(b,h,f,t,front):
 prepare(b)
 var first=float(f.hits[0])
 var age=t-first
 var seal=smoothstep(-GRIP,-7.,age)
 var growth=smoothstep(first*.32,first*.74,t)
 if growth<=0.:return
 for point in f.points:
  var p:Vector2=point[0]
  if age<0.:
   var radius=lerpf(103.,0.,seal)
   var base=p+Vector2(0,38.*(1.-seal))
   for i in 24:
    var angle=TAU*i/24.+t*.037+seal*1.3
    if (sin(angle)>0.)!=front:continue
    var ignition=smoothstep(0.,.24,growth-.74*minf(i,24-i)/12.)
    var q=base+Vector2(cos(angle),sin(angle)*.39)*radius
    var size=(62.+18.*sin(i*2.4+t*.21)+26.*growth+9.*cos(i*3.1-t*.34))*ignition
    fire(h,q,t+i*3,size*(1.-.81*seal),ignition*(.72-.55*seal))
    for j in 2:
     var k=fposmod(i*.617+j*.51+t*.033,1.)
     var ember=q+Vector2(12.*sin(k*4.+i),-104.*k)*ignition*(1.-seal)
     h.draw_circle(ember,1.8*(1.-k),Color(1,.76,.19,ignition*sin(k*PI)))
   if front:h.skin.glow(p.x,p.y,85.,Color(1,.75,.24,seal))
  elif front and point[1] and age<10.:
   var u=age/10.
   var fade=1.-smoothstep(.28,1.,u)
   h.skin.glow(p.x,p.y,151.,Color(1,.85,.39,fade))
   for i in 32:
    var dir=Vector2.from_angle(i*2.4+.21*sin(i*13.))
    var speed=fposmod(i*.414,1.)
    var k=clampf(u*(1.+.53*speed),0.,1.)
    var q=p+dir*(38.+speed*127.)*(1.-pow(1.-u,2.6))-Vector2(0,u*u*48.)
    fire(h,q,t+i*5,(124.-speed*57.)*(1.-k),fade*(1.-k)*.93)
    var spark=q+dir*age*5.
    h.draw_circle(spark,2.3*fade,Color(1,.84,.37,fade))
   fire(h,p,t,183.*fade,fade)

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
const SWING=[Vector2(255,480),Vector2(746,486),Vector2(1245,491),
 Vector2(255,992),Vector2(746,998),Vector2(1245,1003)]
var swing=[]
var poses=[]
var early=[]
var birds=[]
var flame

func load_atlas(file,anchors,top,width,target):
 var sheet=Image.load_from_file("res://art/battle/phoenix_"+file+".png")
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
 load_atlas("swing",SWING,[0,510,1024],512,swing)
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

func draw(b,h,f,home,height):
 prepare(b)
 var first=float(f.hits[0])
 var clock=(b.elapsed*40.-f.start)*168./first
 var t=clock-clampf(clock-72.,0.,65.)+9.*smoothstep(153.,176.,clock)
 var end=(f.end-f.start)*168./first-56.
 var rise=smoothstep(17.,60.,t)
 var descent=smoothstep(87.,end-4.,t)
 var lift=minf(91.,maxf(48.,home.y-202.))
 var foot=home-Vector2(0,lift*rise*(1.-descent))
 var pose=0
 for key in [[12.,1],[18.,2],[27.,3],[38.,4],[50.,5],[91.,7],[end-6.,8]]:
  if t>=key[0]:pose=key[1]
 var scale=height/350.
 var hand=foot+(HAND[pose]-SOLES[pose])*scale
 var breeze=smoothstep(12.,28.,t)*(1.-smoothstep(58.,82.,t))
 h.draw_set_transform(home,0.,Vector2(1.,.25))
 h.draw_circle(Vector2.ZERO,37.,Color(.08,.03,.05,.4-.19*rise*(1.-descent)))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 wind(h,foot,t,false,breeze)
 var frames=poses
 if int(f.actor.id)==1:
  if early.is_empty():load_atlas("early",SOLES,[0,396,818,1254],418,early)
  frames=early
 if t>=73. and t<103.:
  var phase=0 if t<84. else 1 if t<87. else 2
  var idx=phase+(3 if int(f.actor.id)==1 else 0)
  var push=smoothstep(83.,88.,t)*(1.-smoothstep(94.,103.,t))
  var tension=smoothstep(73.,81.,t)*(1.-smoothstep(83.,86.,t))
  var pos=foot+Vector2(5.,-5.)*tension+Vector2(-13.,9.)*push
  sprite(h,swing[idx],pos,height/462.)
  if t>=84. and t<93.:
   var k=smoothstep(84.,90.,t)
   var spark=pos+Vector2(-39.,lerpf(-57.,-21.,k))
   h.skin.glow(spark.x,spark.y,48.,Color(1,.44,.04,1.-smoothstep(87.,93.,t)))
 else:
  sprite(h,frames[pose],foot,scale)
 wind(h,foot,t,true,breeze)
 var ignition=smoothstep(28.,52.,t)*(1.-smoothstep(61.,71.,t))
 fire(h,hand,t,33.+61.*smoothstep(28.,61.,t),ignition)
 for i in 31:
  var k=fposmod(t*.031+i*.617,1.)
  var ember=hand+Vector2.from_angle(i*2.4+t*.051)*k*56.-Vector2(0,12.)
  h.draw_circle(ember,1.6,Color(1,.79,.19,ignition*sin(k*PI)))
 var start=home-Vector2(24,lift+83.)
 if clock<=53. or clock>=170. or f.points.is_empty():return
 var bounds=Rect2(f.points[0][0],Vector2.ZERO)
 for point in f.points:bounds=bounds.expand(point[0])
 var center=bounds.get_center()
 var radius=bounds.size*.5+Vector2(101.,85.)
 radius.x=clampf(radius.x,55.,maxf(55.,center.x-58.))
 radius.y=clampf(radius.y,45.,maxf(45.,minf(center.y-155.,562.-center.y)))
 var apex=Vector2(center.x+radius.x*.48,148.)
 var theta=-.60
 var entry=center+radius*Vector2.from_angle(theta)
 var tangent=radius*Vector2(sin(theta),-cos(theta))*TAU/54.
 var big:Vector2
 var velocity:Vector2
 if clock<70.:
  var v=clampf((clock-55.)/15.,0.,1.)
  var c1=start+Vector2(-72.,71.)
  var c2=entry-tangent*4.
  big=start.bezier_interpolate(c1,c2,entry,v)
  velocity=start.bezier_derivative(c1,c2,entry,v)
 elif clock<124.:
  theta-=TAU*(clock-70.)/54.
  big=center+radius*Vector2.from_angle(theta)
  velocity=radius*Vector2(sin(theta),-cos(theta))
 else:
  var v=clampf((clock-124.)/15.,0.,1.)
  var c1=entry+tangent*5.
  big=entry.bezier_interpolate(c1,apex,apex,v)
  velocity=entry.bezier_derivative(c1,apex,apex,minf(v,.999))
 var hatch=smoothstep(55.,68.,clock)
 var fork=smoothstep(138.,147.,clock)
 var axis=Vector2(-.62,1.)
 var dive_angle=(-axis).angle()
 var pitch=lerp_angle((-velocity).angle(),dive_angle,smoothstep(132.,140.,clock))
 var bank=1.-2.*smoothstep(-.24,.24,velocity.normalized().x) if clock>=70. and clock<124. else 1.
 if absf(bank)<.78:bank=-.78 if bank<0. else .78
 var burst=sin(PI*smoothstep(53.,68.,clock))
 h.skin.glow(big.x,big.y,130.,Color(1,.76,.23,burst))
 if clock<147.:
  var col=[2,1,0,5,0,1,2,3,2][int(clock/2.45)%9]
  if absf(velocity.normalized().x)<.35 or clock>=133.:col=4
  var alpha=1.-fork
  var depth=smoothstep(-1.,1.,sin(theta))
  var size=hatch*lerpf(lerpf(.42,.54,depth),.225,smoothstep(133.,147.,clock))
  h.skin.glow(big.x,big.y,123.,Color(1,.28,.03,hatch*alpha*.87))
  for layer in [2,1]:
   var flicker=Vector2(sin(clock*.55+layer)*4.+4.,-6.+cos(clock*.38)*3.)*layer
   sprite(h,birds[col],big+flicker,size*1.03,pitch,.19*alpha,bank)
  sprite(h,birds[col],big,size,pitch,.89*alpha,bank)
  for i in 32:
   var u=fposmod(i*.617+clock*.044,1.)
   var mote=big+Vector2(333.*u,71.*sin(i*2.4)-145.*u).rotated(pitch)*size
   h.draw_circle(mote,(1.-u)*2.4,Color(1,.54+.4*u,.12,alpha*hatch*sin(PI*u)),true,-1,true)
 if clock<=138.:return
 # Spread along the crest before diving. Every lane uses the same axis.
 var spread=smoothstep(138.,149.,clock)
 var progress=maxf(0.,(clock-149.)/19.)
 var strength=fork*(1.-smoothstep(166.,170.,clock))
 var wing=[4,2,1,0,1,2,4][clampi(int((clock-139.)/4.),0,6)]
 for point in f.points:
  var goal:Vector2=point[0]
  var travel=axis*(goal.y-apex.y)
  var lane=apex.lerp(goal-travel,spread)
  var q=lane+travel*progress*progress
  h.skin.glow(q.x,q.y,79.,Color(1,.49,.05,strength*.63))
  for k in range(5,0,-1):
   var dt=maxf(0.,progress-k*.03)
   fire(h,lane+travel*dt*dt,clock+k,48.-k*4.,.26*(1.-k*.13)*strength*minf(progress*4.,1.))
  sprite(h,birds[wing],q,.225,dive_angle,strength)

var curse_frames=[]
const SEAL_FEET=[Vector2(248,490),Vector2(754,490),Vector2(1257,490),
 Vector2(248,1004),Vector2(754,1004),Vector2(1257,1004)]
const GRIP=17.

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
 var seal=smoothstep(-GRIP,-2.,age)
 var growth=smoothstep(first*.32,first*.74,t)
 if growth<=0.:return
 for point in f.points:
  var p:Vector2=point[0]
  if age<0.:
   var radius=lerpf(103.,6.,seal)
   var base=p+Vector2(0,38.*(1.-seal))
   for i in 24:
    var angle=TAU*i/24.+t*.037+seal*1.3
    if (sin(angle)>0.)!=front:continue
    var ignition=smoothstep(0.,.24,growth-.74*minf(i,24-i)/12.)
    var q=base+Vector2(cos(angle),sin(angle)*.39)*radius
    var size=(62.+18.*sin(i*2.4+t*.21)+26.*growth+9.*cos(i*3.1-t*.34))*ignition
    fire(h,q,t+i*3,size,ignition*(.72-.36*seal))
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

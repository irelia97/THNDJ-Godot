extends "res://scripts/review_motion.gd"
const REDO={35:3,16:4,39:5,58:7}
const ICE=Color("92ebff")
const GOLD=Color("fff0b6")
const STORM=Color("8476fe")
const HOT=Color("ff5017")

func stage(b,h,f,t,a):
 if f.id!=311 and not REDO.has(f.id):super.stage(b,h,f,t,a);return
 var home=b.body_foot(f.actor)
 var dark={35:.24,16:.69,39:.48,311:.48,58:.49}[f.id]
 h.draw_rect(Rect2(0,0,1280,720),Color(.014,.018,.089,a*dark))
 match f.id:
  35:reflection(h,home,HOT,166.,a*.7)
  16:nightfall(b,h,f,t,a)
  39,311:
   var first=f.hits[0]
   var active=smoothstep(first-12.,first,t)*(1.-smoothstep(f.hits[-1],f.hits[-1]+15.,t))
   for k in 36:
    var u=fposmod(k*.618+t*.038,1.)
    var q=Vector2(1210.-u*1160.,107.+fposmod(k*82.13,449.))
    facet(h,q,Vector2(24.+k%7*9.,-5.),.85,Color(ICE,.29*active*sin(PI*u)))
   reflection(h,b.body_foot(f.targets[0]),ICE,188.,.58*active)
  58:clouds(b,h,f,t,a)

func cast(b,h,f,t):
 match f.id:
  35:recover_sp(b,h,f,t)
  16:branch(b,h,f,t)
  39,311:crosscut(b,h,f,t)
  58:thunder(b,h,f,t)
  _:super.cast(b,h,f,t)

func recover_sp(b,h,f,t):
 var foot=b.body_foot(f.actor)
 var height=b.body_height(f.actor)
 var age=t-f.hits[0]
 var fade=1.-smoothstep(1.,9.,age)
 var breath=smoothstep(1.,12.,t)*fade
 var close=smoothstep(-14.,0.,age)
 var center=foot-Vector2(0,height*.53)
 var pose=path_rig.sample(3,[[0,0],[13,15,11],[47,0,8]],t)
 reflection(h,foot,HOT,105.,breath)
 ripple(h,foot,61.-close*29.,Color("ffb653"),breath,t)
 halo(h,center,104.,HOT,breath*.63)
 for k in 30:
  var u=fposmod(k*.618+t*.022,1.)
  var q=foot+Vector2(cos(k*2.4+t*.03)*(66.-32.*u),-u*height*1.29)
  var a=sin(PI*u)*breath
  halo(h,q,12.,HOT,a*.72)
  facet(h,q,Vector2(1.,-4.),1.8,Color("ffce65",a))
 # Flames circle the caster, then fold inward on the SP cue.
 for layer in 2:
  if layer==1:
   path_rig.draw(b,h,3,pose,foot,height,.045*breath*sin(t*.16))
  for k in 3:
   var theta=k*TAU/3.+t*.137
   if (sin(theta)>0.)!=(layer==1):continue
   for j in 13:
    var angle=theta-j*.068
    var q=center+Vector2(cos(angle)*(68.-close*59.),sin(angle)*14.+23.-close*20.+j*.74)
    var a=breath*(1.-j/13.)
    halo(h,q,18.-j*.63,HOT,a*.91)
    halo(h,q,9.-j*.54,GOLD,a)
    if j==0:feather(h,q,Vector2(.26,-1.),19.,Color("ffaf36"),a)
 if age>=0.:
  glint(h,center,26.,GOLD,fade)
  for k in 10:
   var q=foot+Vector2(sin(k*7.2)*49.,-age*(6.+k%5)-k*5.)
   glint(h,q,5.+k%4,GOLD,fade,k)

const ORB=Vector2(565,188)
func nightfall(b,h,f,t,a):
 var first=f.hits[0]
 var phase=smoothstep(8.,55.,t)
 var open=smoothstep(39.,first-4.,t)
 var strength=a*phase
 var moon=ORB+Vector2(0,64.*(1.-phase))
 var r=91.
 halo(h,moon,276.,Color("6579ff"),strength*.71)
 for k in 60:
  var q=Vector2(60.+fposmod(k*273.31,1150.),64.+fposmod(k*111.6-t*.21,381.))
  glint(h,q,2.+k%5,Color("c4d7ff"),a*(.44+.38*sin(t*.13+k)),k)
 if strength>.01:
  h.draw_circle(moon,r,Color("242346",strength),true,-1,true)
  var rim=PackedVector2Array()
  for k in 130:
   var theta=((k if k<65 else 129-k)/64.-.5)*PI
   var scale=1. if k<65 else -.92+open*1.57
   rim.append(moon+Vector2(-cos(theta)*scale,sin(theta)).rotated(-.47)*r)
  h.draw_colored_polygon(rim,Color("fff4ce",strength))
  # The maria stay on the visible side of the terminator.
  for k in 97:
   var v=Vector2(sin(k*7.46)*.92,cos(k*1.112)*.89)
   if v.length_squared()>.84:continue
   var limit=(.92-open*1.57)*sqrt(1.-v.y*v.y)
   if v.x>limit-.12:continue
   var spot=moon+v.rotated(-.47)*r
   var size=minf((limit-v.x)*57.,6.+fposmod(k*7.61,22.))
   halo(h,spot,size,Color("bc915a"),strength*.31)
   halo(h,spot+Vector2(0,size*.35),size*.72,Color("fffaf1"),strength*.48)
  h.draw_arc(moon,r+3.,1.28,3.99,82,Color("ffdea0",strength*.22),6.,true)
  h.draw_arc(moon,r,0,TAU,100,Color(GOLD,strength*.65),1.6,true)
  for k in 12:
   var q=moon+Vector2(sin(8.7*k+t*.021)*192.,24.+k*6.)
   facet(h,q,Vector2(87.+k%4*32.,0),5.+k%4,Color("9ca9dc",strength*.19))
 for j in f.points.size():
  var foot=b.body_foot(f.targets[j])
  var pond=a*smoothstep(24.,67.,t)
  reflection(h,foot,Color("8385ff"),210.,pond*.78)
  for k in 22:
   var u=k/22.
   var q=foot+Vector2(39.*sin(k*3.71+t*.083),u*65.-9.)
   facet(h,q,Vector2(19.+27.*sin(PI*u),0),1.37,Color(GOLD,pond*.43*sin(u*PI)))
  for i in f.hits.size():
   var age=t-f.hits[i]
   if age< -17. or age>14.:continue
   var target=f.points[j][0]
   var hit=j in f.contacts[i]
   if not hit:target+=Vector2(-92,-38)
   var s=clampf((age+17.)/17.,0.,1.)
   var end=moon.lerp(target,s*s)+Vector2(71.*sin(PI*s)*(1. if i%2 else -1.),0)
   var fade=a*smoothstep(-17.,-12.,age)*(1.-smoothstep(0.,9.,age))
   if age<=0.:
    halo(h,end,63.,GOLD,fade*.48)
    sweep(h,end,2.43+.42*sin(age*.21),39.+17.*s,11.,2.48,GOLD,fade)
    for k in 9:
     var u=maxf(0.,s-k*.022)
     var q=moon.lerp(target,u*u)+Vector2(71.*sin(PI*u)*(1. if i%2 else -1.),0)
     halo(h,q,22.-k,Color("b9ccff"),fade*.59)
   elif hit:
    ripple(h,foot,28.+age*7.,GOLD,fade,t)
    halo(h,target,88.,GOLD,.67*fade)
    sparks(h,target,age,GOLD,16,-1.57,1.37,9.,.32)

func branch(b,h,f,t):
 var home=b.body_foot(f.actor)
 var height=b.body_height(f.actor)
 var first=f.hits[0]
 var land=smoothstep(f.hits[-1]-2.,f.end-f.start-1.,t)
 var rise=smoothstep(7.,46.,t)*(1.-land)
 var foot=home+Vector2(-98.-sin(t*.083)*9.,-58.-7.*sin(t*.123))*rise
 var pose=path_rig.sample(4,[[0,0],[9,4,7],[22,5,11],[33,6,9],[46,7,10],[58,1,9],[70,2,10],[79,3,8],[99,2,7],[105,6,6],[112,0,7]],t)
 var tip=path_rig.tip(4,pose,foot,height)
 var power=smoothstep(6.,22.,t)*(1.-land)
 reflection(h,home,Color("998fff"),106.,power)
 for k in 19:
  var u=fposmod(k*.618+t*.017,1.)
  var q=tip.lerp(ORB,u)+Vector2(28.*sin(u*8.+k),-89.*sin(PI*u))
  glint(h,q,3.+k%6,GOLD,power*sin(PI*u),k+t*.03)
 path_rig.draw(b,h,4,pose,foot,height)
 glint(h,tip,19.,GOLD,power,t*.065)

# Draw the two articulated legs under the existing sheathed torso.
# Local coordinates use the 310 px pose sheet and a hip origin.
func kick_leg(h,knee,ankle,angle):
 var ink=Color("392e47")
 var start=Vector2.ZERO
 for joint in [knee,ankle]:
  h.draw_line(start,joint,ink,38.,true)
  h.draw_circle(joint,19.,ink,true,-1,true)
  start=joint
 start=Vector2.ZERO
 for joint in [knee,ankle]:
  h.draw_line(start,joint,Color("c7bbd3"),31.,true)
  h.draw_line(start-Vector2(0,6),joint-Vector2(0,6),Color("f3efff"),14.,true)
  h.draw_circle(joint,15.,Color("d9cfe7"),true,-1,true)
  start=joint
 var shoe=PackedVector2Array()
 for v in [Vector2(-38,-9),Vector2(-23,-16),Vector2(11,-15),Vector2(19,-8),Vector2(18,16),Vector2(-33,17),Vector2(-43,10),Vector2(-43,0)]:
  shoe.append(ankle+v.rotated(angle))
 h.draw_colored_polygon(shoe,ink)
 h.draw_line(ankle+Vector2(-34,0).rotated(angle),ankle+Vector2(13,0).rotated(angle),Color("a494b5"),19.,true)
 h.draw_line(ankle+Vector2(-30,-4).rotated(angle),ankle+Vector2(-9,-4).rotated(angle),Color("fcfbff"),10.,true)

func rising_kick(b,h,base,height,age,hit,sign_x):
 # Uncoil with the blade sheathed. The striking leg leads the rotation.
 var extend=smoothstep(-5.,-.25,age)*(1.-smoothstep(.4,3.8,age))
 var takeoff=smoothstep(-7.,.5,age)
 var roll=clampf(age/5.,0.,1.)
 var angle=-1.08*takeoff-(TAU-1.08)*(.52*roll+.48*smoothstep(0.,1.,roll))
 var hip=base+Vector2(-86.+44.*takeoff-41.*sin(PI*roll),-height*(.26+.09*takeoff)-88.*roll-27.*sin(PI*roll))
 var scale=height/310.
 hip.x=base.x+(hip.x-base.x)*sign_x
 angle*=sign_x
 var facing=Vector2(-sign_x,1.)
 var knee=Vector2(-59.,-22.+49.*extend)
 var ankle=knee+Vector2(-77.,0.).rotated(-1.79+1.06*extend)
 var point=hip+((ankle+Vector2(-20.,7.))*facing*scale).rotated(angle)
 if age>=-4.:
  sweep(h,hip,(PI if sign_x<0. else 0.)+sign_x*(1.48-1.19*extend-1.05*takeoff-3.1*roll),160.*scale,12.,1.58,ICE,extend*.8)
 if hit and age>=0.:
  var hit_point=base+Vector2(0,-height*.57)
  sparks(h,hit_point,age,ICE,16,-1.53,.74,14.,.26)
  glint(h,hit_point,25.,ICE,1.-smoothstep(0.,3.,age))
 halo(h,point,18.,ICE,.59*extend)
 h.draw_set_transform(hip,angle,facing*scale)
 var tuck=sin(PI*roll)
 kick_leg(h,Vector2(-9.-38.*tuck,51.),Vector2(62.-31.*tuck,77.),-.68)
 kick_leg(h,knee,ankle,.8*extend)
 var frame=b.drawings.Q.blade(0,310.,false)
 h.draw_texture_rect_region(frame[0],Rect2(-94,-230,188,290),Rect2(0,0,188,290))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func crosscut(b,h,f,t):
 var home=b.body_foot(f.actor)
 var base=b.body_foot(f.targets[0])
 var height=b.body_height(f.actor)
 var first=f.hits[0]
 var last=f.hits[-1]
 var lift_y=lift(f,0,t)
 var target=base-Vector2(0,lift_y)
 var center=f.points[0][0]-Vector2(0,lift_y)
 var age=t-first
 var end=t-last
 var foot=home
 var face=1.
 var key=0
 var tilt=0.
 var cut=clampi(floori((age+3.)/6.),0,7)
 var delta=t-f.hits[cut]
 var pos=[Vector2(-86,0),Vector2(-64,-8),Vector2(101,14),Vector2(-116,24),Vector2(86,-48),Vector2(-95,14),Vector2(126,-20),Vector2(-89,31),Vector2(61,-58)]
 var sign_x=1. if f.actor.actor else -1.
 for i in pos.size():pos[i].x*=sign_x
 var behind=base+pos[0]
 var blink=age+30.
 var pose=[]
 if blink<0.:
  pose=path_rig.sample(5,[[0,0],[6,1,5],[10,2,4],[14,3,4]],t)
  foot.x+=sign_x*9.*smoothstep(3.,11.,t)
  glint(h,foot+Vector2(-29,-38),29.,ICE,smoothstep(4.,11.,t),.18)
 elif age< -7.:
  face=-1.
  foot=behind
  pose=path_rig.sample(5,[[0,2],[4,1,4],[8,0,4],[21,1,4],[23,0,2]],blink)
  reflection(h,foot,ICE,78.,.67*(1.-smoothstep(1.,10.,blink)))
  if blink<8.:
   var fade=1.-smoothstep(0.,8.,blink)
   b.motion.paint(h,b.drawings.Q.blade(3,height,sign_x<0.),home,Color(ICE,.47*fade))
   for at in [home,behind]:
    var q=at-Vector2(0,height*.48)
    facet(h,q,Vector2(8.,-89.)*fade,6.*fade,Color(ICE,.73*fade))
    halo(h,q,77.,ICE,.48*fade)
    sparks(h,q,blink,ICE,12,-PI*.5,PI,7.,.13)
 elif age<5.:
  rising_kick(b,h,base,height,age,0 in f.contacts[0],sign_x)
  return
 elif end>=-3.:
  # Cut down from the far shoulder. Keep the feet on the same falling plane.
  var impact=0 in f.contacts[-1]
  var gather=smoothstep(-3.,0.,end)
  var landing=base+Vector2(-71.*sign_x,0.)
  face=-1.
  if end<11.:
   foot=target+Vector2(sign_x*lerpf(-89.,-71.,gather),-39.*(1.-gather))
   key=4 if end<-.5 else 7 if end<1. else 5 if end<3. else 6
   tilt=-.26*sin(PI*gather)
   if end>=-2. and end<8.:
    var fall=smoothstep(-2.,3.,end)
    var power=smoothstep(-2.,-.2,end)*(1.-smoothstep(2.,8.,end))
    sweep(h,foot-Vector2(0,height*.46),(PI if sign_x<0. else 0.)+sign_x*(-1.23+1.97*fall),93.,17.,1.77,ICE,power)
    if impact:
     edge(h,center,end,PI*.5,104.,8.,ICE,0.)
     if end>=0.:sparks(h,center,end,ICE,14,PI*.5,.61,12.,.17)
  elif end<14.:
   var load=smoothstep(11.,14.,end)
   foot=landing+Vector2(-sign_x*6.,4.)*load
   tilt=-.13*load
   key=6
  elif end<21.:
   var retreat=smoothstep(14.,21.,end)
   foot=(landing+Vector2(-sign_x*6.,4.)).lerp(home,retreat)-Vector2(0,36.*sin(PI*retreat))
   tilt=-.13*(1.-retreat)+.23*sin(TAU*retreat)
   key=6 if retreat<.05 else 8 if retreat<.47 else 4 if retreat<.78 else 2
   if retreat>=.78:face=1.
  else:
   face=1.
   pose=path_rig.sample(5,[[0,2],[22,12,1],[24,13,2]],end)
  if impact and end>=11.:
   var age_floor=end-11.
   var fade_floor=1.-smoothstep(1.,11.,age_floor)
   ripple(h,base,21.+age_floor*9.,ICE,fade_floor,t)
   reflection(h,base,ICE,127.,.7*fade_floor)
   for dir in [-1.,1.]:
    sparks(h,base,age_floor,ICE,13,-PI*.5+dir*1.19,.36,12.,.36)
 else:
  var u=smoothstep(-1. if cut==1 else -2.58,2. if cut==1 else 1.72,delta)
  face=-1. if cut%2==1 else 1.
  foot=target+pos[cut].lerp(pos[cut+1],u)
  foot.y-=24.*sin(PI*u)
  if cut<7:
   var turn=smoothstep(1.65,3.,delta)
   foot.x-=sign_x*face*13.*sin(turn*PI)
   foot.y-=8.*turn
  if cut>1:foot.y-=8.*(1.-smoothstep(-3.,-.8,delta))
  # Follow the cut through to a front-facing guard before changing sides.
  var entry=[3,8,8,4,3,8,4,3][cut]
  var contact=[9,9,10,6,9,10,6,7][cut]
  key=entry if u<.27 else contact if u<.90 else 11 if cut<7 else 7
  if cut<7 and delta>2.24:
   key=5
   face=1.
  if cut>1 and delta< -2.42:
   key=5
   face=1.
  tilt=[-.14,.17,-.08,.2,-.13,.12,.23,-.26][cut]*face*sin(PI*u)
  var tangent=(pos[cut]-pos[cut+1]).normalized()
  for j in [2,1]:
   var ghost=b.drawings.Q.blade(key,height,face*sign_x<0.)
   b.motion.paint(h,ghost,foot+tangent*24.*j,Color(ICE,.2*sin(PI*u)/j))
 for i in range(1,f.hits.size()-1):
  var dt=t-f.hits[i]
  if dt< -2. or dt>=10.:continue
  var hit=0 in f.contacts[i]
  var path=pos[i+1]-pos[i]
  var angle=path.angle()
  var q=center if hit else center-Vector2(0,69)
  var color=Color("93c4ff") if i%2 else ICE
  edge(h,q,dt*1.44,angle,129.,(-1. if i%2 else 1.)*31.,color,0.)
  if dt>=0. and hit:
   sparks(h,q,dt,color,8,angle,.79,14.,.19)
 face*=sign_x
 tilt*=sign_x
 if not pose.is_empty():
  path_rig.draw(b,h,5,pose,foot,height,tilt,face)
  return
 h.draw_set_transform(foot,tilt,Vector2(face,1))
 b.drawings.Q.draw(h,b.drawings.Q.blade(key,height,false),Vector2.ZERO)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func clouds(b,h,f,t,a):
 var first=f.hits[0]
 for j in f.points.size():
  var foot=b.body_foot(f.targets[j])
  var sky=foot-Vector2(0,249)
  var charge=smoothstep(0.,first-6.,t)*a
  var flash=0.
  for beat in f.hits:flash=maxf(flash,1.-smoothstep(0.,5.,absf(t-beat)))
  for k in 34:
   var q=sky+Vector2(sin(k*2.4+t*.033)*156.,cos(k*1.43+t*.043)*27.)
   halo(h,q,85.+k%5*7.,Color("27214d"),charge*.83)
   halo(h,q-Vector2(0,22.),46.+k%7*6.,Color("14142b"),charge*.59)
   halo(h,q+Vector2(0,23),54.,STORM,charge*(.09+flash*.22))
  reflection(h,foot,STORM,196.,charge*(.44+.52*flash))
  for k in 47:
   var u=fposmod(k*.618+t*.055,1.)
   var q=sky+Vector2(155.*sin(k*2.4)-64.*u,u*258.)
   facet(h,q,Vector2(-2.,10.),.76,Color("b5d8ff",charge*.57*sin(u*PI)))

func thunder(b,h,f,t):
 var home=b.body_foot(f.actor)
 var height=b.body_height(f.actor)
 var first=f.hits[0]
 var last=f.hits[-1]
 var foot=home
 var phase=path_rig.sample(7,[[0,0],[9,7,8],[20,1,10],[first-17.,7,8],[first-12.,8,5],[last+9.,7,8],[last+16.,0,7]],t)
 var tip=path_rig.perform(b,h,f,t,phase,foot,height)
 var power=smoothstep(4.,24.,t)*(1.-smoothstep(last,last+10.,t))
 for k in 2:
  var line=PackedVector2Array()
  for j in 31:
   var u=j/30.
   var theta=t*.31+k*PI+u*3.3
   var q=foot+Vector2(cos(theta)*(41.+u*42.),-21.-u*72.+17.*sin(theta))
   line.append(q)
  h.draw_polyline(line,Color("ed4456",power*.87),4.,true)
  h.draw_polyline(line,Color("ffb287",power),1.,true)

 tip.x-=4.*power
 f.preview_tip=tip
 glint(h,tip,19.,ICE,.83*power,t*.25)
 for k in 3:
  var v=Vector2.from_angle(k*TAU/3.+t*.27)
  var arc=PackedVector2Array()
  for j in 8:
   var u=j/7.
   var q=tip+v*34.*u+v.orthogonal()*sin(k*13.+j*67.+floorf(t*.39))*7.*u
   q.x=minf(q.x,tip.x+11.)
   arc.append(q)
  h.draw_polyline(arc,Color(ICE,.76*power),1.6,true)
 for j in f.points.size():
  var foot2=b.body_foot(f.targets[j])
  var p=f.points[j][0]
  var sky=foot2-Vector2(0,240)
  var flow=smoothstep(first-15.,first-4.,t)
  if flow>0. and t<first+4.:
   var head=Vector2.ZERO
   for k in 49:
    var u=clampf(flow-k*.0105,0.,1.)
    var q=tip.lerp(sky,u)+Vector2(0,-118.*sin(PI*u)+27.*sin(3.*PI*u))
    if k==0:head=q
    var a=(1.-k/49.)*(1.-smoothstep(first-4.,first+4.,t))
    halo(h,q,36.,STORM,a*.53)
    halo(h,q,12.,ICE,a*.9)
    if k%3==0:facet(h,q,Vector2(7.,-9.),3.,Color(ICE,a))
   glint(h,head,37.,ICE,1.-smoothstep(first-4.,first+4.,t))
  for i in f.hits.size():
   var age=t-f.hits[i]
   if age< -4. or age>12.:continue
   var hit=j in f.contacts[i]
   var landing=p if hit else p+Vector2(-96,-27)
   var a=smoothstep(-4.,-.8,age)*(1.-smoothstep(1.,9.,age))
   var origin=sky+Vector2((i-1)*89.,0)
   var point=origin.lerp(landing,smoothstep(-4.,-.2,age))
   bolt(h,origin,point,STORM,37.*i+floorf(age*.65),a)
   if age>=0. and hit:
    bolt(h,origin+Vector2(69,0),point,ICE,8.+floorf(age*.6),.72*a)
    glint(h,p,57.,ICE,a,.2)
    sparks(h,p,age,ICE,23,-1.57,1.47,13.,.43)
    for side in [-1.,1.]:
     var land=foot2+Vector2(side*(54.+age*8.),0)
     var chain=PackedVector2Array([p,foot2+Vector2(side*29.,-12.),foot2+Vector2(side*23.,0),land-Vector2(0,11),land])
     h.draw_polyline(chain,Color(STORM,a),5.,true)
     h.draw_polyline(chain,Color(ICE,a),1.7,true)


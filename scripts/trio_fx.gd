extends "res://scripts/contact_fx.gd"
# 40 Hz timeline, canvas coordinates, no game state or RNG writes.
func lift(f,j,t):
 if f==null or f.id not in [39,311]:return 0.
 var first=f.contacts.find_custom(func(group):return j in group)
 if first<0:return 0.
 var age=t-f.hits[first]
 if age<0.:return 0.
 var end=f.hits[-1]
 if f.get("review",false) and j in f.contacts[-1] and first<f.hits.size()-1:
  if t>=end:
   var fall=clampf((t-end)/11.,0.,1.)
   return 108.*(1.-fall*fall)
  var normal=89.*(1.-pow(1.-minf(1.,age/8.),3.))+9.*absf(sin(age*PI/6.))
  return lerpf(normal,108.,smoothstep(end-4.,end,t))
 var drop=maxf(2.,minf(15.,f.end-f.start-end-1.))
 return (89.*(1.-pow(1.-minf(1.,age/8.),3.))+9.*absf(sin(age*PI/6.))+33.*smoothstep(end-2.,end+3.,t))*(1.-smoothstep(end,end+drop,t))

func sweep(h,p,dir,r,w,arc,c,a):
 if a<.012 or r<2.:return
 for layer in 3:
  var band=PackedVector2Array()
  var width=minf(r*.82,w*[1.65,1.,.26][layer])
  for k in 82:
   var s=(k if k<=40 else 81-k)/40.
   var v=Vector2.from_angle(dir+arc*(s-.5))
   band.append(p+v*(r-(.015+sin(s*PI))*width*(1. if k<=40 else -.04)))
  h.draw_colored_polygon(band,Color(Color.WHITE if layer==2 else c,a*[.19,.74,.95][layer]))

func feather(h,p,d,r,c,a):
 if a<.01:return
 var n=d.orthogonal()
 var poly=PackedVector2Array()
 for k in 26:
  var u=(k if k<13 else 25-k)/12.
  var spine=p+d*u*r+n*u*u*r*.29
  poly.append(spine+n*r*(.003+sin(PI*u)*.107)*(1. if k<13 else -.84))
 h.draw_colored_polygon(poly,Color(c,a))
 facet(h,p+d*r*.4+n*r*.063,(d+n*.18)*r*.4,r*.026,Color("fff5b0",a))

func wings(h,p,t,a,r):
 if a<.01:return
 for side in [-1.,1.]:
  for k in 8:
   var v=Vector2.from_angle(-1.19+k*.182+.19*sin(t*.18+k*.15))
   v.x*=side
   var start=p+Vector2(side*(5.+k*1.8),k*3.-8.)
   var reach=r*(1.05-k*.071)
   halo(h,start+v*reach*.45,r*.46,Color("ff5711"),a*.28)
   feather(h,start,v,reach,Color("ff4214").lerp(Color("ffca42"),k/8.),a)
 glint(h,p,r*.32,Color("ffe189"),a)

func charge_field(h,f,t):
 if not f.actor.actor:return
 var start=f.hits[0]
 var a=smoothstep(-1.,minf(12.,maxf(1.,start)),t)*(1.-smoothstep(f.hits[-1],maxf(f.hits[-1]+1.,f.end-f.start),t))
 if a<=0.:return
 var p=f.origin
 var id=f.id
 if id in [16,17]:
  h.draw_rect(Rect2(0,0,1280,720),Color(.025,.025,.13,a*.43))
  var moon=MOON
  var r=74.*a
  halo(h,moon,r*2.8,Color("9784ff"),a*.74)
  # The illuminated limb and the elliptical terminator share both tips.
  if r>.1:
   var rim=PackedVector2Array()
   var phase=.85 if id==16 else lerpf(-1.,.57,smoothstep(.26,.91,t/f.hits[0]))
   for i in 65:
    var v=PI*(i/64.-.5)
    rim.append(moon+Vector2(-cos(v),sin(v)).rotated(-.54)*r)
   for i in range(63,0,-1):
    var v=PI*(i/64.-.5)
    rim.append(moon+Vector2(-phase*cos(v),sin(v)).rotated(-.54)*r)
   h.draw_colored_polygon(rim,Color("fff3c0",a))
  moonlight(h,f,t,a)
  for k in 50:
   var q=Vector2(fposmod(k*173.3,1240.)+20.,fposmod(k*89.-t*.36,478.)+58.)
   glint(h,q,2.7+k%4,Color("bfcaff"),a*(.54+.42*sin(t*.14+k)),.23)
 elif id in [1,2,3,4,5,6,7,8,9,10,11,12,13,35,48]:
  var u=smoothstep(start-35.,start-4.,t)
  if id==4:wings(h,p,t,a*(1.-smoothstep(start,start+12.,t)),44.+66.*u)
 elif id in [15,22,23,25,27,29,33]:
  var c=Color("ffc478") if id in [25,27] else Color("97fae2")
  if id==15:p.y-=jade_height(f,t)
  var spin=t*.027
  for k in 5:
   var rot=spin+TAU*k/5.
   sweep(h,p,rot,77.,6.,1.16,c,a*.76)
   glint(h,p+Vector2.from_angle(rot)*77.,10.,c,a,rot)

func counter_cut(h,src,p,t,connected):
 var a=1.-smoothstep(1.,13.,t)
 if t< -9. or a<=0.:return
 var c=Color("ade6ff")
 if t<0.:
  crest(h,src,t,c,smoothstep(-9.,-3.,t),34.)
  return
 if not connected:return
 h.draw_rect(Rect2(0,0,1280,720),Color(.013,.025,.09,.48*a))
 var center=(src+p)*.5
 var d=(p-src)*.67
 halo(h,p,135.,c,a)
 facet(h,center,d,13.*a,Color(c,.67*a))
 facet(h,center,d,4.*a,Color(Color.WHITE,a))
 for i in 6:
  var v=Vector2.from_angle(i*PI/3.+.25)
  glint(h,p+v*(24.+t*6.),19.*a,c,a,i*.5)
  sweep(h,p,i*PI/3.+t*.062,47.+t*6.,8.,.96,c,a)
  if i<3:edge(h,p,t,i*PI/3.-.21,163.-i*17.,6.,c,0.)
 sparks(h,p,t,c,34,PI,PI,11.,.15)

func accents(h,f,t):
 if not f.actor.actor:return
 var id=f.id
 var first=f.hits[0]
 var last=f.hits[-1]
 var src=f.origin
 var ice=Color("92eaff")
 if id==42:
  satellite(h,f,t)
  return
 if id in [16,17]:
  for j in f.points.size():
   var p=f.points[j][0]
   for i in f.hits.size():
    var age=t-f.hits[i]
    if age<0. or age>=12. or j not in f.contacts[i]:continue
    var power=1.-smoothstep(0.,12.,age)
    halo(h,p,84.,Color("fffadc"),power*.85)
    h.draw_arc(p,8.+age*3.,.35,2.9,32,Color("fff7d1",power),4.*power+.1,true)
    sparks(h,p,age,Color("fff0c2"),14,-PI*.5,PI,6.,.18)
  return
 if id in [37,38,39]:
  var age=t-first
  var q=f.points[0][0]
  if age>=-6. and age<7.:
   var tip=src.lerp(q+Vector2(-88,0),smoothstep(-6.,0.,age))
   var trail=src.lerp(tip,smoothstep(-1.,7.,age))
   var d=(tip-trail)*.5
   var mid=(tip+trail)*.5
   facet(h,mid,d,12.,Color(ice,.36))
   facet(h,mid,d,2.1,Color("e9ffff"))
   glint(h,tip,22.,ice,1.-smoothstep(0.,7.,age))
  if id==39 and f.contacts.any(func(group):return 0 in group):
   if 0 in f.contacts[0] and age>=0. and age<11.:sweep(h,q-Vector2(68,58),.12-age*.081,104.,23.,2.66,ice,1.-age/11.)
   var u=t-last
   if u>=-3. and u<14. and 0 in f.contacts[-1]:
    var alpha=smoothstep(-3.,0.,u)*(1.-smoothstep(1.,14.,u))
    sweep(h,q+Vector2(-94,-93),.63-smoothstep(-3.,4.,u)*1.25,136.,30.,2.61,ice,alpha)
    if u>=0. and 0 in f.contacts[-1]:sparks(h,q-Vector2(0,87),u,ice,42,-PI*.5,.68,18.,.21)
  return
 if id==41:
  var a=smoothstep(0.,14.,t)*(1.-smoothstep(last,last+16.,t))
  var radius=86.-45.*smoothstep(0.,last,t)
  for i in 26:
   var u=fposmod(t*.018+i*.618,1.)
   var q=src+Vector2.from_angle(i*2.4+t*.012)*(radius+89.*(1.-u))
   glint(h,q,6.,ice,a*sin(PI*u),i)
  for k in 6:
   var rot=k*TAU/6.+t*.019
   sweep(h,src,rot,radius,6.,.93,ice,a)
   glint(h,src+Vector2.from_angle(rot)*radius,13.,ice,a,rot)
  glint(h,src,57.,Color.WHITE,1.-smoothstep(0.,9.,absf(t-last)))
  return
 if id==40:
  var a=smoothstep(0.,7.,t)*(1.-smoothstep(last+3.,maxf(last+4.,f.end-f.start),t))
  for k in 18:
   var u=fposmod(t*.031+k*.618,1.)
   var q=src+Vector2(sin(k*2.4)*53.*(1.-u),58.-u*126.)
   glint(h,q,7.,ice,a*sin(PI*u),.78)
  return
 for j in f.points.size():
  var p=f.points[j][0]
  for i in f.hits.size():
   var age=t-f.hits[i]
   if age< -18. or age>23.:continue
   var connected=j in f.contacts[i]
   var a=1.-smoothstep(0.,15.,age)
   var finish=i==f.hits.size()-1
   if id==6 and age<0.:
    if age< -12.:continue
    var u=clampf(1.+age/12.,0.,1.)
    var d=(p-src).normalized()
    var q=(src+Vector2(-40.,-9.)).lerp(p,u)+Vector2(0.,sin(u*PI)*(-62.+i*35.))
    halo(h,q,58.,Color("ff5515"),.96)
    for v in [-.27,0.,.27]:
     feather(h,q,-d.rotated(v),74.,Color("ff7529"),.9)
    glint(h,q,26.,Color("ffef97"),1.)
   if not connected or age<0.:continue
   if id in [1,2,3,5,6,8,11,12,35,48]:
    var hot=Color("ff981d")
    for k in (7 if finish else 3):
     var dir=Vector2.from_angle(-PI*.5+sin(i+k*7.91)*1.46)
     var pos=p+dir*(12.+age*(2.+k%5))+Vector2(0,.14*age*age)
     halo(h,pos,22.,hot,a*.54)
     feather(h,pos,dir.rotated(age*.11),a*32.+1.,hot,a)
    if id in [2,6]:
     sweep(h,p,PI+.65*(i%2*2.-1.)+age*.06,26.+age*3.,12.,2.4,hot,a)
     halo(h,p,47.,hot,a)
     sparks(h,p,age,hot,14,PI,1.35,11.,.21)
   elif id==4:
    wings(h,p,t,a,85.)
   elif id in [15,22,23,25,27,29,31,33] and finish:
    var c=Color("ffc770") if id in [25,27] else Color("99ffe2")
    for k in 5:
     var ang=k*TAU/5.-age*.031
     var pos=p+Vector2.from_angle(ang)*(16.+sqrt(age)*17.)
     glint(h,pos,16.,c,a,ang)
     sweep(h,p,ang,16.+sqrt(age)*17.,5.,1.14,c,a)


const MOON=Vector2(617,173)
func jade_height(f,t):
 return 32.*smoothstep(0.,14.,t)*(1.-smoothstep(f.hits[-1],f.end-f.start,t))

# Each pulse travels through the same shaft. Original tracks 120/128 keep their own hue.
func moonlight(h,f,t,alpha):
 var start=f.hits[0]
 var power=0.
 for hit in f.hits:power=maxf(power,1.-smoothstep(0.,5.,absf(t-hit)))
 var open=smoothstep(start-28.,start-5.,t)
 var a=open*alpha
 if a<=.001:return
 var source=MOON+Vector2(-34,31)
 halo(h,source,110.,Color("fff9cf"),a*(.36+.61*power))
 for mark in f.points:
  var end=mark[0]+Vector2(0,40)
  var axis=(end-source).normalized()
  var n=axis.orthogonal()
  var reach=source.lerp(end,open)
  for layer in 9:
   var width=(86.-layer*9.)*(.85+power*.15)
   var light=Color("a2a4ff").lerp(Color("fff6cf"),layer/8.)
   var intensity=a*(.046+power*.063)
   # Feather both ends of the shaft before it reaches the floor.
   var poly=PackedVector2Array([source-n*5.,reach-n*width,reach+n*width,source+n*5.])
   var colors=PackedColorArray([Color(light,intensity*.46),Color(light,intensity),Color(light,intensity),Color(light,intensity*.46)])
   var middle=source.lerp(reach,.77)
   var w=width*.77
   var tail=reach+axis*44.*open
   h.draw_polygon(PackedVector2Array([poly[0],middle-n*w,middle+n*w,poly[3]]),colors)
   var clear=Color(light,0.)
   h.draw_polygon(PackedVector2Array([middle-n*w,tail-n*width,tail+n*width,middle+n*w]),PackedColorArray([colors[1],clear,clear,colors[2]]))
  h.draw_set_transform(end,0.,Vector2(1.,.25))
  halo(h,Vector2.ZERO,122.,Color("fff3c8"),a*(.5+power*.47))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  for k in 20:
   var u=fposmod(t*.022+k*.618,1.)
   var q=source.lerp(reach,u)+n*sin(2.41*k+t*.04)*u*54.
   glint(h,q,2.+k%4,Color("fff9de"),sin(u*PI)*a,k)

# A cutting front, a recessed indigo body, and a short broken wake.
# Scatter soft light along an open, breaking pressure front. The wake
# lags behind the leading filaments and evaporates at different speeds.
func wave(h,point,dir,r,alpha,sign_y,t):
 if alpha<.01:return
 h.draw_set_transform(point,dir.angle(),Vector2.ONE)
 for k in 73:
  var v=k/36.-1.
  var fade=pow(maxf(0.,1.-v*v),1.32)*alpha
  var x=-r*(.38*v*v+.28*v)
  var y=-r*v*sign_y
  var flow=.5+.5*sin(13.*v-t*.39+sin(23.*v+t*.23))
  var w=r*(.18+.45*flow)
  h.draw_texture_rect(glow_tex,Rect2(x-w*1.7,y-r*.24,w*2.,r*.48),false,Color(.28,.77,1.,fade*.085))
  halo(h,Vector2(x,y),r*.15,Color("78eaff"),fade*(.18+.12*flow))
  halo(h,Vector2(x,y),r*.042,Color.WHITE,fade*(.4+.55*flow))
 for k in 46:
  var u=fposmod(k*.618+t*.071,1.)
  var v=sin(k*3.74)*.98
  var x=-r*(.38*v*v+.28*v+u*u*(.58+.72*sin(k)*sin(k)))
  var y=-r*(v+.14*u*sin(6.*v+t*.21))*sign_y
  var w=r*(.08+.5*u)
  var height=r*(.013+.07*u*u)
  h.draw_texture_rect(glow_tex,Rect2(x-w,y-height,2.*w,2.*height),false,Color(.78,.95,1.,alpha*sin(u*PI)*.59))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

const Frames=preload("res://scripts/action_frames.gd")
const TRAVEL=12.
func satellite_pose(hits,t):
 var launch=hits[0]-TRAVEL
 if t<launch-14.:return 0
 if t<launch-6.:return 17
 for i in hits.size():
  var age=t-hits[i]+TRAVEL
  if age< -2.:return Frames.LOAD_POSE
  if age<4.:
   if i%2==0:return 19 if age<0. else 6 if age<2. else Frames.SETTLE
   return 11 if age<0. else 20 if age<2. else Frames.RELEASE
 if t<hits[-1]:return Frames.SETTLE
 return -1 if t<hits[-1]+16. else 0

func satellite(h,f,t):
 var ice=Color("95ebff")
 for i in f.hits.size():
  var age=t-f.hits[i]
  if age< -TRAVEL or age>12.:continue
  var final=i==f.hits.size()-1
  var side=1. if i%2==0 else -1.
  var horizontal=i%2==1
  var head=f.origin+Vector2(-78.,1. if horizontal else 14.)
  var count=f.points.size()
  # One broad sweep per beat. Split the damage flash by actual contact.
  var center=Vector2.ZERO
  for item in f.points:center+=item[0]
  center/=count
  var dir=(center-head).normalized()
  var u=clampf((age+TRAVEL)/TRAVEL,0.,1.)
  var p=head.lerp(center,u)+dir.orthogonal()*side*sin(PI*u)*58.
  if age>0.:p+=dir*age*24.
  var a=smoothstep(-TRAVEL,-TRAVEL+2.,age)*(1.-smoothstep(0.,5.,age))
  var heading=Vector2.from_angle(PI*.5+.12*sin(u*PI)) if horizontal else dir.rotated(.21*cos(u*PI))
  var r=lerpf(37.,138. if final else 98.,u)
  wave(h,p,heading,r,a,side,t+i*7.)
  for j in count:
   if age< -2. or age>10. or j not in f.contacts[i]:continue
   var q=f.points[j][0]
   var hit=1.-smoothstep(0.,9.,age)
   var cut=Vector2.from_angle(.06 if horizontal else PI*.5-.14)
   var span=126. if final else 86.
   h.draw_set_transform(q+cut*age*7.,cut.angle(),Vector2.ONE)
   for width in [16.,3.]:
    h.draw_texture_rect(glow_tex,Rect2(-span,-width,span*2.,width*2.),false,Color(ice if width>3. else Color.WHITE,hit*.84))
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
   if age>=0.:
    halo(h,q,64.,ice,hit*.54)
    halo(h,q,(54. if final else 25.),ice,hit)
    sparks(h,q,age,ice,19 if final else 7,dir.angle(),1.04,13.,.15)

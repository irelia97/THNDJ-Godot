extends "res://scripts/trio_fx.gd"

var path_rig=preload("res://scripts/pose_path.gd").new()
const CAST={71:6,58:7,84:8,91:10}
const LIGHT={71:"ff7847",58:"9386ff",84:"55ceff",91:"ffa949"}

func reflection(h,p,c,r,a):
 if a<.003:return
 h.draw_set_transform(p,0.,Vector2(1.,.23))
 halo(h,Vector2.ZERO,r,c,a)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func ripple(h,foot,r,c,a,t):
 if a<.01:return
 h.draw_set_transform(foot,0.,Vector2(1.,.26))
 for j in 3:
  sweep(h,Vector2.ZERO,t*.045+j*TAU/3.,r,4.,1.88,c,a)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func tide(h,f,t,a):
 var center=MOON
 var pearl=Color("fff0bd")
 var turn=smoothstep(4.,f.hits[0]-8.,t)
 for k in 3:
  sweep(h,center,2.58+k*.27+turn*1.94,88.+k*13.,2.8-k*.6,2.32-k*.4,pearl,a*.63)
  var star=center+Vector2.from_angle(2.58+k*.27+turn*1.94-1.16+k*.2)*(88.+k*13.)
  glint(h,star,6.+k*3.,pearl,a,turn)
 for point in f.points:
  var foot=point[0]+Vector2(0,42)
  var light=smoothstep(22.,61.,t)*a
  reflection(h,foot,Color("8387ec"),142.,light*.72)
  ripple(h,foot,91.-37.*turn,pearl,light*.8,t)
  for beat in f.hits:
   var age=t-beat
   if age>=0. and age<16.:
    ripple(h,foot,38.+age*5.,pearl,light*(1.-age/16.),-t)

func kindle(b,h,f,t,home,height):
 var age=t-f.hits[0]
 var fade=1.-smoothstep(1.,f.end-f.start-f.hits[0],age)
 var draw_in=smoothstep(1.,28.,t)
 var load=draw_in*(1.-smoothstep(-7.,0.,age))
 var fire=Color("ff5916")
 var amber=Color("ffcc55")
 var foot=home+Vector2(9.*load-11.*smoothstep(-6.,0.,age)*fade,0)
 var core=foot-Vector2(0,height*.48)
 var power=fade*draw_in
 reflection(h,foot,fire,126.,power)
 ripple(h,foot,37.+39.*load+maxf(0.,age)*8.,amber,power,t)
 var open=smoothstep(-8.,1.,age)
 wings(h,core+Vector2(0,9),t,open*fade,137.+age*2.)
 for k in 34:
  var u=fposmod(k*.618+t*.029,1.)
  var d=Vector2.from_angle(k*2.4+t*.084)
  var q=core+d*(19.+(1.-u)*67.+open*62.)-Vector2(0,31.*u)
  var a=power*sin(PI*u)
  halo(h,q,14.,fire,a)
  facet(h,q,Vector2(2.5*sin(k+t*.22),-6.),2.,Color(amber,a))
 var pose=0 if t<4. or fade<.06 else 4 if t<11. else 16 if t<26. else 37 if age< -5. else 8 if age< -1. else 3 if age<5. else 7
 b.motion.paint(h,b.motion.sprite(b,f.actor,pose,height),foot,Color.WHITE)
 var fist=core+Vector2(-height*.33,-8.-load*15.)
 halo(h,fist,47.,fire,power*.93)
 glint(h,fist,23.*power,amber,power,t*.12)

func stage(b,h,f,t,a):
 var c=Color(LIGHT[f.id])
 var p=b.body_foot(f.actor)
 var wind=smoothstep(0.,f.hits[0]-7.,t)
 h.draw_rect(Rect2(0,0,1280,720),Color(.025,.015,.095,a*.22))
 reflection(h,p,c,130.,a*.74)
 for j in f.points.size():
  var foot=b.body_foot(f.targets[j])
  var pulse=0.
  for i in f.hits.size():
   if j in f.contacts[i]:pulse=maxf(pulse,1.-smoothstep(0.,8.,absf(t-f.hits[i])))
  reflection(h,foot,c,176.,a*(.25+.71*pulse))
  if f.id==58:
   var cloud=foot-Vector2(0,267)
   for k in 13:
    var q=cloud+Vector2(sin(k*34.+t*.053)*89.,19.*cos(k*3.1+t*.09))
    halo(h,q,83.,Color("504397"),a*.43)
    halo(h,q+Vector2(0,26),41.,c,a*pulse*.36)
   ripple(h,foot,112.-wind*56.,c,a,t)

func bolt(h,top,p,c,seed_id,a):
 var chain=PackedVector2Array()
 for k in 17:
  var u=k/16.
  var q=top.lerp(p,u)+Vector2(29.*sin(k*38.2+seed_id)*sin(PI*u),0)
  chain.append(q)
  halo(h,q,37.,c,a*.52)
  if k in [5,9,11]:
   var side=1. if k==9 else -1.
   var end=q+Vector2(side*64.,39.)
   h.draw_polyline(PackedVector2Array([q,q+Vector2(side*42,10),q+Vector2(side*28,26),end]),Color(c,a),2.,true)
 for layer in 3:
  h.draw_polyline(chain,Color(c if layer<2 else Color.WHITE,a*[.21,.84,1.][layer]),[27.,10.,4.][layer],true)

func cast(b,h,f,t):
 var id=int(f.actor.id)
 var c=Color(LIGHT[f.id])
 var home=b.body_foot(f.actor)
 var height=b.body_height(f.actor)
 var last=f.hits[-1]
 var remaining=f.end-f.start-t
 var fade=smoothstep(0.,8.,remaining)
 var first=f.hits[0]
 var age=t-first
 var prep=smoothstep(2.,first-13.,t)
 var strike=smoothstep(-9.,-3.,age)
 var recoil=smoothstep(-4.,-1.,age)*(1.-smoothstep(0.,9.,age))
 var foot=home
 var gun=id in [8,10]
 var length=f.end-f.start
 var keys
 if gun:
  keys=[[0,0],[14,1,12],[first-22.,2,15],[first-12.,7,9],[first-4.,8,7],[first+4.,7,6],[length-1.,0,minf(10.,length-first-5.)]]
  foot.x+=(-12.*prep+recoil*(21. if id==8 else 12.)+2.*sin(t*.16)*prep*(1.-strike))*fade
 else:
  keys=[[0,0],[16,1,12],[first-17.,7,12],[first-10.,1,6],[first-5.,8,5],[first+8.,1,7],[f.hits[1]-5.,8,6],[f.hits[1]+11.,1,9],[last-4.,8,6],[length-1.,0,10]]
  foot.x+=(12.*prep-54.*strike+23.*smoothstep(3.,16.,age)-24.*smoothstep(last-8.,last-2.,t))*fade
  var step=clampf((t-f.hits[1]+9.)/14.,0.,1.)
  foot.x-=21.*pow(sin(PI*step),2.)
 var phase=path_rig.sample(id,keys,t)
 var muzzle=path_rig.perform(b,h,f,t,phase,foot,height)
 if f.id==91:
  var lock_on=smoothstep(.16,.76,t/first)
  var opacity=smoothstep(.08,.24,t/first)*(1.-smoothstep(-5.,1.,age))
  var r=lerpf(76.,29.,lock_on)
  var aim=f.points[0][0]+Vector2(39.,-24.)*(1.-lock_on)
  for k in 4:
   var dir=Vector2.from_angle(k*PI*.5)
   var ink=Color("ff6547" if lock_on>.98 else "ffda94",opacity)
   h.draw_line(aim+dir*5.,aim+dir*(r+12.),Color(.07,.01,.06,opacity),4.,true)
   h.draw_line(aim+dir*5.,aim+dir*(r+12.),ink,2.,true)
   h.draw_arc(aim,r,k*PI*.5+.14,(k+1)*PI*.5-.14,24,ink,1.5,true)
  h.draw_circle(aim,2.8,Color(Color.WHITE,opacity))
 f.live_tip=muzzle
 if f.id==84:return
 var power=prep*fade*(1.-smoothstep(0.,6.,age))
 if id==6:
  for beat in [first,f.hits[1],last]:
   var u=t-beat
   if u>=-10. and u<4.:
    sweep(h,foot-Vector2(0,52),-1.12-2.3*smoothstep(-10.,-3.,u),114.,19.,2.18,c,1.-smoothstep(-5.,4.,u))
 if id==8 and age>=-23. and age<6.:
  var wrap=smoothstep(-23.,-12.,age)*(1.-smoothstep(-5.,6.,age))
  for k in 3:
   var theta=t*.22+k*TAU/3.
   sweep(h,muzzle,theta,39.+age*.7,5.,1.42,c,wrap)
 if id==10 and age>=-5.:
  var seconds=(age+5.)/40.
  var brass=home+Vector2(-29.+seconds*161.,-height*.5-350.*seconds+992.*seconds*seconds)
  facet(h,brass,Vector2.from_angle(seconds*29.)*6.,2.6,Color("ffda80",fade))
  for k in 5:
   var smoke=home+Vector2(-66.+k*3.+10.*sin(k+seconds*9.),-height*.47-seconds*(86.+k*31.))
   halo(h,smoke,11.+seconds*42.,Color("ffedd3"),.18*fade)
 if id==7:
  for k in 3:
   var r=46.+k*14.
   sweep(h,foot-Vector2(0,51),k*2.09+t*.18,r,5.,1.87,c,prep*fade)

 if t>=5.:
  halo(h,muzzle,61.,c,power*.86)
  glint(h,muzzle,24.+8.*sin(t*.32),c,power,t*.075)
  for k in 14:
   var u=fposmod(k*.618+t*.041,1.)
   var d=Vector2.from_angle(k*2.4+t*.061)
   facet(h,muzzle+d*(62.-53.*u),d*5.,1.5,Color(c,power*sin(u*PI)))
 for j in f.points.size():
  var p=f.points[j][0]
  if gun and age>=-5. and age<3.:
   # Projectiles share one launch, even when the cannon deals several ticks of damage.
   var start=muzzle
   var end=p if j in f.contacts[0] else p-Vector2(0,76)
   var tip=start.lerp(end,clampf((age+5.)/5.,0.,1.))
   var tail=start.lerp(end,clampf((age+2.)/5.,0.,1.))
   var mid=(tip+tail)*.5
   var axis=(tip-tail)*.5
   facet(h,mid,axis,12. if id==8 else 4.,Color(c,.81))
   facet(h,mid,axis,3. if id==8 else 1.5,Color.WHITE)
   if id==8:
    var dir=(end-start).normalized()
    var side=dir.orthogonal()
    for k in 28:
     var s=k/27.
     var q=tip.lerp(tail,s)
     var radius=sin(s*PI)*24.
     halo(h,q,42.,c,.25*(1.-s))
     for sign_y in [-1.,1.]:
      var wave=q+side*radius*sign_y*sin(s*9.-age*.77)
      halo(h,wave,11.,c,.83)
      facet(h,wave,dir*5.,1.6,Color("c5faff",1.-s))
    for k in 3:
     var u=clampf((age+5.-k)*.25,0.,1.)
     if u>0. and u<1.:
      h.draw_set_transform(start.lerp(end,u),dir.angle(),Vector2(.32,1.))
      h.draw_arc(Vector2.ZERO,22.+u*39.,0,TAU,48,Color(c,sin(PI*u)),4.,true)
      h.draw_set_transform_matrix(Transform2D.IDENTITY)
   glint(h,tip,36. if id==8 else 16.,c,1.-smoothstep(0.,3.,age))
   sparks(h,start,age+5.,c,12,PI,1.1,7.,.11)
  for i in f.hits.size():
   var u=t-f.hits[i]
   if u< -6. or u>=15.:continue
   var connected=j in f.contacts[i]
   var q=p if connected else p-Vector2(0,78)
   var a=(1.-smoothstep(0.,12.,u))*fade
   if id==6:
    var theta=[-.85,.76,-.32,1.22][i%4]
    edge(h,q,u,theta,122. if i<3 else 169.,34. if i%2 else -31.,c,0.)
   if id==7 and u>=-3. and u<6.:
    var top=p+Vector2((i-1)*62.,-217.)
    bolt(h,top,top.lerp(q,smoothstep(-3.,0.,u)),c,i*91.+floorf(u*.7),a*smoothstep(-3.,0.,u))
    if connected and u>=0.:
     bolt(h,top+Vector2(37,0),q,c,i*35.+floorf(u),a*.36)
     for k in 2:
      var ground=b.body_foot(f.targets[j])
      var dir=-1. if k==0 else 1.
      var points=PackedVector2Array([q,ground+Vector2(dir*17,-17),ground+Vector2(dir*35,0),ground+Vector2(dir*62,-12),ground+Vector2(dir*91,2)])
      h.draw_polyline(points,Color(c,a),3.,true)
      h.draw_polyline(points,Color(Color.WHITE,a),1.,true)
   if u<0. or not connected:continue
   var heavy=i==f.hits.size()-1
   var r=92. if heavy else 57.
   halo(h,p,r*1.3,c,a*.73)
   glint(h,p,r*.57,c,a,i*.7+.23)
   sparks(h,p,u,c,24 if heavy else 12,-PI*.65,2.2,13. if heavy else 9.,.37)
   if id==8 and heavy:
    for k in 17:
     var d=Vector2.from_angle(k*2.4)
     var center=p+d*(18.+u*(5.+k%5))
     halo(h,center,23.+u*2.,c,a*.37)
     facet(h,center,d*12.*a,3.*a,Color("e3ffff",a))
   if heavy or (gun and i==0):
    for k in 3:
     sweep(h,p,k*TAU/3.+u*.053,r*(.31+.92*(1.-pow(a,3.))),7.*a+.1,1.83,c,a*.8)

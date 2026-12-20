extends RefCounted

# Local animation time is measured in 40 Hz combat ticks.
const COLORS=["ff435e","ffae29","ffe451","7cdd58","4badff","8067ff","ff7dde"]
# Tapered bands of light. Samples run from the dim tail to the bright tip.
func plume(h,path,width,c,a):
 if a<.005:return
 if path[0].distance_squared_to(path[-1])<.01:return
 var points=PackedVector2Array(path)
 for layer in 3:
  var colors=PackedColorArray()
  for i in points.size():
   var u=float(i)/(points.size()-1)
   colors.append(Color(c.lerp(Color.WHITE,layer*.34),a*u*(.24+layer*.29)))
  h.draw_polyline_colors(points,colors,width*[1.9,.95,.24][layer],true)

func gem(h,p,r,c,a):
 if a<=0. or r<.1:return
 h.draw_circle(p,r*1.55,Color(c,a*.24),true,-1,true)
 h.draw_circle(p,r,Color(c,a),true,-1,true)
 h.draw_circle(p-Vector2(.13,.14)*r,r*.61,Color(c.lerp(Color.WHITE,.72),a),true,-1,true)
 h.draw_circle(p-Vector2(.29,.29)*r,r*.27,Color(1,1,1,a),true,-1,true)

func burst(h,p,c,age,r):
 if age<0. or age>=16.:return
 var k=age/16.
 h.skin.glow(p.x,p.y,r*(.66+k),Color(c,2.*(1.-k)))
 h.draw_arc(p,r*(.13+.69*k),0.,TAU,40,Color(c,1.-k),.4+4.*(1.-k),true)
 for j in 18:
  var d=Vector2.from_angle(j*2.4)
  var q=p+d*r*(.44+.59*fposmod(j*.71,1.))*k*(2.-k)
  h.draw_line(q,q+d*(4.+j%9)*(1.-k),Color(c.lerp(Color.WHITE,.42),1.-k),2.,true)

func perform(b,h,f,home,height):
 var t=b.elapsed*40.-f.start
 var first=f.hits[0]
 var last=f.hits[-1]
 var release=smoothstep(first-12.,first,t)
 var settle=smoothstep(last,f.end-f.start,t)
 var effort=0.
 for hit in f.hits:
  effort+=smoothstep(hit-8.,hit,t)*(1.-smoothstep(hit,hit+10.,t))
 var dip=0.
 var lift=0.
 var sweep=0.
 match f.id:
  22:
   dip=-.06*smoothstep(0.,first,t)
   sweep=-.38*release
  23:
   lift=10.*sin(PI*t/(f.end-f.start))
   sweep=.3*sin(t*.16)-.42*effort
  25:
   dip=-.14*effort
   sweep=.48*sin(t*.19)-.62*release
  27:
   sweep=.28*sin(t*.08)
   dip=.07*sin(PI*t/first)
  29:
   sweep=-.51*smoothstep(12.,42.,t)
   dip=-.09*sin(PI*t/last)
  33:
   focus(b,h,f.actor,home,height,smoothstep(0.,33.,t),smoothstep(21.,first,t))
   return
  31:
   lift=102.*smoothstep(0.,17.,t)*(1.-settle)
   sweep=.44*smoothstep(0.,10.,t)-1.12*smoothstep(10.,16.,t)
   home.x+=53.*smoothstep(0.,17.,t)*(1.-settle)
   if t>=16.:
    detached(b,h,f.actor,home-Vector2(0,lift),height,true)
    return
 if int(f.actor.id)==4:
  if f.id in [23,25,27,29]:
   var path=b.lights.review.path_rig
   var span=f.end-f.start
   var lead=first*.47
   var contact=3 if f.id in [25,29] else 1 if f.id==23 else 6
   var phase=path.sample(4,[[0,0],[lead,4,lead],[first-3.,contact,minf(12.,first-3.-lead)],[span-.1,0,minf(10.,span-last)]],t)
   path.draw(b,h,4,phase,home-Vector2(0,lift),height,dip*(1.-settle))
   return
  var index=16 if t<first*.3 else 17
  match f.id:
   22:index=16 if t<first else 23
   23:index=18 if effort>.48 else (17 if t>=first*.3 else 4)
   25:index=17 if release<.6 else 18
   27:index=4 if t<first*.5 else 21
   29:index=4 if t<12. else 5
   31:index=6 if t<10. else 20
  if settle>.82 and f.id!=22:index=0
  h.draw_set_transform(home-Vector2(0,lift),dip*(1.-settle),Vector2.ONE)
  b.drawings.draw(h,4,index,Vector2.ZERO,height)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  return
 var region=b.gesture(f.actor,1)
 var size=region.size*(height/b.pose_reference(f.actor,true))
 var box=Rect2(-size*Vector2(.62,1.),size)
 if f.id==22:
  var slot=b.state.team.find(f.actor)
  var ending=b.stance(f.actor,b.shown_hp(-1-slot),slot)
  var crouch=ending==3
  var drop=smoothstep(first-4.,first+7.,t)
  if crouch and t>=first+3.:
   region=b.gesture(f.actor,3)
   size=region.size*(height/b.pose_reference(f.actor,true))
   h.draw_set_transform(home-Vector2(0,3.*(1.-drop)),lerpf(-.18,0.,drop),Vector2.ONE)
   h.draw_texture_rect_region(b.gesture_sheet,Rect2(-size*Vector2(.62,1.),size),region)
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
   return
  if crouch:dip-=drop*.24
 h.draw_set_transform(home-Vector2(0,lift),dip*(1.-settle),Vector2.ONE)
 b.draw_cast(h,box,region,sweep*(1.-settle))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func draw(b,h,f,t,front):
 var home=b.body_foot(f.actor)
 var hit=f.hits[0]
 var p=f.points[0][0]
 var fade=1.-smoothstep(f.hits[-1],f.end-f.start,t)
 var power=smoothstep(0.,minf(hit*.65,18.),t)*fade
 if f.id==29:
  var rays=smoothstep(8.,34.,t)*fade
  var reach=home.y*smoothstep(8.,32.,t)
  for i in range(1 if front else 0,12,2):
   var x=home.x+sin(i*2.4+t*.046)*39.
   var y=reach*(.98+.02*cos(i*1.7+t*.15))
   var width=2.+i%4*2.
   var alpha=rays*(.48+.26*sin(i+t*.13))*(.36 if front else 1.)
   if y<2.:continue
   h.draw_polygon(PackedVector2Array([Vector2(x-width,0),Vector2(x+width,0),Vector2(x+width*.65,y),Vector2(x-width*.65,y)]),PackedColorArray([Color(1,1,1,alpha*.18),Color(1,1,1,alpha*.18),Color(1,1,1,alpha),Color(1,1,1,alpha)]))
   h.skin.star(x,fposmod(i*.37+t*.026,1.)*y,3.+i%5,Color(1,1,1,rays))
  if not front:h.skin.glow(home.x,home.y-48.,91.,Color(.86,.93,1.,rays))
 if f.id==27:
  mantle(b,h,home,t,hit,power,front)
  return
 if f.id==31:
  celestial(b,h,f,home,t,fade,front)
  return
 if not front:return
 match f.id:
  22:exchange(h,p,t,hit,power)
  23:dragon(h,f,home,t,power)
  25:bowl(b,h,f,t,power)
  29:swallow(b,h,f.actor,p,home,t,hit,power)
  33:converge(h,home,t,hit)

func exchange(h,p,t,hit,power):
 var orb=p-Vector2(0,87)
 var change=smoothstep(.39,.67,t/hit)
 var color=Color("ff2647").lerp(Color("428aff"),change)
 var energy=smoothstep(0.,.33,t/hit)*(1.-smoothstep(.67,1.,t/hit))
 h.skin.glow(p.x,p.y,68.,Color(color,power*(1.-sin(PI*minf(t/hit,1.))*.87)))
 for i in 42:
  var u=(t/hit-i*.0045)/.34
  if u>0. and u<1.:
   var q=p.lerp(orb,u)+Vector2(sin(i*2.4)*(14.+25.*sin(PI*u)),cos(i)*24.)*(1.-u)
   gem(h,q,3.+i%4,Color("ff3556"),sin(PI*u))
  var v=(t/hit-.55-i*.003)/.31
  if v>0. and v<1.:
   var q=orb+Vector2(sin(i*2.4)*42.*sin(v*PI),87.*v*v-21.*sin(PI*v))
   gem(h,q,3.+i%4,Color("469eff"),sin(PI*v))
 h.skin.glow(orb.x,orb.y,74.,Color(color,energy))
 gem(h,orb,18.*energy,color,energy)
 burst(h,p,Color("87bcff"),t-hit,52.)

func middle(f):
 var p=Vector2.ZERO
 for mark in f.points:p+=mark[0]
 return p/f.points.size()

# All rays leave the rotating rim. Stop at the first intersected body.
func disk_plan(bodies,hits):
 var center=Vector2.ZERO
 for body in bodies:center+=body[0]
 center/=bodies.size()
 for body in bodies:
  if center.distance_to(body[0])<body[1]+48.:
   center.y-=106.
   break
 var plan={"center":center,"shots":[],"contacts":{}}
 for hit in hits:
  var key=hit[0]
  plan.contacts[key]=[]
  for i in 25:
   var a=TAU*i/25.+key*2.*.106
   var radial=Vector2(cos(a),.42*sin(a))
   var origin=center+radial*44.4
   var ray=radial.normalized()
   var distance=490.
   var target=-1
   for j in bodies.size():
    var diff=bodies[j][0]-origin
    var cross_dist=diff.cross(ray)
    var chord=bodies[j][1]*bodies[j][1]-cross_dist*cross_dist
    if chord<0. or diff.dot(ray)<0.:continue
    var along=maxf(0.,diff.dot(ray)-sqrt(chord))
    if along<distance:
     target=j
     distance=along
   if target>=0 and target not in plan.contacts[key]:plan.contacts[key].append(target)
   plan.shots.append([origin,ray*distance,i%5,target])
 return plan

func dragon(h,f,home,t,power):
 var center=f.disk.center
 var radius=60.*smoothstep(0.,14.,t)*(1.-.85*smoothstep(f.hits[-1],f.end-f.start,t))
 if radius<1.:return
 h.skin.glow(center.x,center.y,136.,Color(1,.77,.36,power))
 h.draw_set_transform(center,0.,Vector2(1.,.42))
 center=Vector2.ZERO
 h.draw_circle(center,radius,Color(.17,.09,.31,power*.68),true,-1,true)
 for k in [1.,.93,.39]:h.draw_arc(center,radius*k,0,TAU,80,Color(1,.9,.62,power),1.6,true)
 for i in 5:
  var c=Color(COLORS[[0,2,3,4,5][i]])
  var theta=i*TAU/5.+(t-f.hits[0]+14.)*.106
  var point=center+Vector2.from_angle(theta)*radius*.74
  var path=[]
  for k in 21:
   var u=k/20.
   path.append(center+Vector2.from_angle(theta-1.73*(1.-u))*radius*(.23+.51*u))
  plume(h,path,12.,c,power)
  gem(h,point,13.,c,power)
  h.draw_arc(center,radius*.88,theta-.54,theta+.54,18,Color(c,power),4.,true)
 h.skin.star(0.,0.,17.*power,Color("fff3b5"))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 for n in f.hits.size():
  var age=t-f.hits[n]
  if age< -14. or age>16.:continue
  for i in 25:
   var shot=f.disk.shots[n*25+i]
   var c=Color(COLORS[[0,2,3,4,5][shot[2]]])
   var u=1.+age/14.
   if u<=1.:gem(h,shot[0]+shot[1]*u,6.,c,power*(1.-smoothstep(.71,1.,u) if shot[3]<0 else 1.))
  for j in f.contacts[n]:burst(h,f.points[j][0],Color(COLORS[n]),age,63.)

func bowl(b,h,f,t,power):
 var age=t-f.hits[0]
 var foot=b.body_foot(f.targets[0])
 var hit=0 in f.contacts[0]
 var target=foot-Vector2(0,b.body_height(f.targets[0])*.55)
 var fall=clampf((age+15.)/15.,0.,1.)
 var pos=target-Vector2(0,288.*(1.-fall*fall))
 var alpha=smoothstep(-17.,-12.,age)*(1.-smoothstep(0.,6.,age))
 var rock=h.g.tex("earth_boulder.png")
 h.draw_set_transform(foot,0.,Vector2(1.,.22))
 h.draw_circle(Vector2.ZERO,32.+fall*32.,Color(.13,.04,.09,.61*alpha))
 h.draw_set_transform(pos,.42*(fall-1.),Vector2.ONE)
 h.draw_texture_rect(rock,Rect2(-76,-74,152,148),false,Color(Color.WHITE,alpha))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 if age<0. or age>=18.:return
 if hit:burst(h,target,Color("ffcf70"),age,86.)
 var fade=1.-smoothstep(7.,18.,age)
 for i in 15:
  var v=Vector2((i%2*2-1)*(2.+i*.43),-4.-i%5*1.8)
  var point=target+v*age+Vector2(0,age*age*.62)
  point.y=minf(foot.y-4.,point.y)
  var r=5.+i%6*1.8
  h.draw_set_transform(point,i+age*.25,Vector2.ONE)
  h.draw_texture_rect(rock,Rect2(-r,-r,r*2.,r*2.),false,Color(Color.WHITE,fade))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  h.draw_circle(foot+Vector2(v.x*age,-age*(i%3)),age+4.,Color(.84,.68,.48,fade*.15))

func mantle(b,h,home,t,hit,power,front):
 var wrap=smoothstep(hit-45.,hit-8.,t)
 var opacity=power*smoothstep(hit-53.,hit-34.,t)
 if opacity>.01:
  var neck=home-Vector2(0,54.+22.*(1.-wrap))
  h.draw_set_transform(neck,0.,Vector2.ONE)
  for side in [-1,1]:
   var hem=side*(65.-35.*wrap+4.*sin(t*.21))
   var edge=side*(37.-15.*wrap)
   if not front:
    h.draw_colored_polygon(PackedVector2Array([Vector2(0,-5),Vector2(edge,0),Vector2(hem,28),Vector2(hem*.83,26),Vector2(hem*1.17,49),Vector2(hem*.56,43),Vector2(hem*.44,53),Vector2(0,44)]),Color(Color("902332"),opacity))
   if not front:
    var trim=Vector2(hem*.81,42)
    var lapel=PackedVector2Array([Vector2(0,7),Vector2(edge,-4),Vector2(hem,36),trim,Vector2(edge*.75,15),Vector2(0,12)])
    h.draw_colored_polygon(lapel,Color(Color("d64121"),opacity))
    h.draw_polyline(lapel,Color(1,.68,.21,opacity),1.6,true)
    for i in 10:
     var q=Vector2(side*i*absf(edge)/9.,7.-i*1.22+sin(i*1.7))
     h.draw_circle(q,5.-i*.18,Color(1,.84,.57,opacity),true,-1,true)
     h.draw_circle(q-Vector2(0,1),3.,Color(1,.98,.84,opacity),true,-1,true)
  if not front:gem(h,Vector2(0,9),4.,Color("ff4622"),opacity)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 power*=1.-.93*wrap
 b.lights.eruption.prepare()
 for i in 9:
  var a=i*TAU/9.+t*.165
  var radius=(89.+14.*sin(t*.11+i))*(1.-.72*smoothstep(hit-18.,hit+7.,t))
  var path=[]
  for k in 17:
   var v=a-1.49*(1.-k/16.)
   path.append(home+Vector2(radius*cos(v),-57.+sin(v)*31.+sin(v*2.+t*.08)*31.+(i%3-1)*19.))
  if (sin(a)>0.)!=front:continue
  plume(h,path,12.,Color("ff6721"),power)
  var q=path[-1]
  h.skin.glow(q.x,q.y,38.,Color(1,.29,.04,power))
  h.draw_set_transform(q,(q-path[-2]).angle()+PI*.5,Vector2.ONE)
  h.draw_texture_rect(b.lights.eruption.atlas[(i+int(t/3.))%3],Rect2(-14,-8,28,57),false,Color(1,.88,.64,power))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 if front:burst(h,home-Vector2(0,46),Color("ff8633"),t-hit,70.)

func flight(p,home,u,tip):
 var base=p+Vector2(91.,0)
 if u<.36:
  return tip.bezier_interpolate(home+Vector2(164.,-179.),base+Vector2(77.,-96.),base,u/.36)
 var orbit=clampf((u-.36)/.49,0.,1.)*TAU
 var r=1.-smoothstep(.85,1.,u)
 return p+Vector2(cos(orbit)*91.,sin(orbit)*54.+sin(orbit*2.)*21.)*r

func swallow(b,h,actor,p,home,t,hit,power):
 var u=clampf((t-9.)/(hit-9.),0.,1.)
 var r=b.gesture(actor,1)
 var tip=home+(Vector2(97,149)-r.size*Vector2(.62,1.)+b.twig_tip((b.elapsed-maxf(0.,t-9.)/40.)*3.8)).rotated(-.09*sin(PI*minf(t,9.)/hit))*b.body_height(actor)/430.
 if int(actor.id)==4:tip=home+Vector2(-.23,-.86)*b.body_height(actor)
 var q=flight(p,home,u,tip)
 for side in [-1,1]:
  var path=[]
  for k in 24:
   var v=maxf(0.,u-(23-k)*.004)
   var d=flight(p,home,v+.001,tip)-flight(p,home,v,tip)
   path.append(flight(p,home,v,tip)+d.normalized().orthogonal()*side*(23.-k)*.81)
  plume(h,path,9.,Color("ffaadd" if side<0 else "82caff"),power)
 h.skin.glow(q.x,q.y,46.,Color(.74,.85,1.,power))
 var size=smoothstep(3.,16.,t)*(1.-smoothstep(.88,1.,u))
 if size>.01:
  var heading=(flight(p,home,minf(u+.002,1.),tip)-q).angle()
  h.draw_set_transform(q,heading,Vector2.ONE*size)
  var navy=Color("293774")
  for side in [-1,1]:
   var wing=side*(22.+11.*sin(t*.56))
   var shape=PackedVector2Array([Vector2(7,0),Vector2(5,wing*.48),Vector2(-12,wing*.88),Vector2(-23,wing),Vector2(-8,wing*.46),Vector2(-6,wing*.22),Vector2(-14,0)])
   h.draw_colored_polygon(shape,navy)
   h.draw_polyline(shape,Color("a9eaff"),1.5,true)
   h.draw_colored_polygon(PackedVector2Array([Vector2(-5,side*5),Vector2(-31,side*12),Vector2(-10,0)]),navy)
  h.draw_circle(Vector2(8,0),6.,navy,true,-1,true)
  h.draw_circle(Vector2(10,-2),1.25,Color.WHITE)
  h.draw_colored_polygon(PackedVector2Array([Vector2(13,-2),Vector2(20,0),Vector2(13,2)]),Color("ffac55"))
  gem(h,Vector2(17,4),5.,Color("ffa7c5"),1.)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 gem(h,q,9.*(1.-size),Color("bedcff"),power)
 burst(h,p,Color("65ff89"),t-hit,104.)

# Use the actual flowered branch and costume cells at the original scale.
func twig(b,h,a,p,s,angle,alpha):
 var region=b.gesture(a,1)
 h.draw_set_transform(p,angle,Vector2.ONE*s)
 h.draw_texture_rect_region(b.gesture_sheet,Rect2(-60,-80,119,145),Rect2(region.position,Vector2(119,145)),Color(1,1,1,alpha))
 h.draw_line(Vector2(36,61),Vector2(54,99),Color(.35,.18,.1,alpha),10.,true)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func fingers(h,points):
 var path=PackedVector2Array(points)
 h.draw_polyline(path,Color("603039"),12.,true)
 h.draw_polyline(path,Color("ffddbf"),7.,true)

func detached(b,h,a,home,height,prayer):
 var reg=b.gesture(a,1)
 var scale=height/b.pose_reference(a,true)
 var offset=home-reg.size*Vector2(.62,1.)*scale
 h.draw_set_transform(offset,0.,Vector2.ONE*scale)
 var edge=159 if prayer else 134
 # The lower costume and face share the same anchor as the casting stance.
 for box in [Rect2(edge,0,reg.size.x-edge,194),Rect2(edge if prayer else 133,194,reg.size.x-(edge if prayer else 133),82),Rect2(0,276,reg.size.x,reg.size.y-276)]:
  h.draw_texture_rect_region(b.gesture_sheet,box,Rect2(reg.position+box.position,box.size))
 if prayer:
  var sleeve=PackedVector2Array([Vector2(186,210),Vector2(158,195),Vector2(140,203),Vector2(140,246),Vector2(146,261),Vector2(177,248),Vector2(186,210)])
  h.draw_colored_polygon(sleeve,Color("e1d7ee" if a.id==4 else "ebafcc"))
  h.draw_polyline(sleeve,Color("69394d"),3.,true)
  h.draw_line(Vector2(146,215),Vector2(149,249),Color("b35b78"),5.,true)
  fingers(h,[Vector2(146,211),Vector2(166,221),Vector2(175,206),Vector2(173,185)])
  fingers(h,[Vector2(214,228),Vector2(184,220),Vector2(179,186)])
 else:
  fingers(h,[Vector2(139,178),Vector2(116,165),Vector2(83,158)])
  fingers(h,[Vector2(136,182),Vector2(115,179),Vector2(109,168),Vector2(125,167)])
  fingers(h,[Vector2(222,230),Vector2(211,219),Vector2(208,187)])
  fingers(h,[Vector2(225,223),Vector2(219,194)])
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func focus(b,h,a,home,height,rise,energy):
 detached(b,h,a,home,height,false)
 var pos=home+Vector2(-48.-62.*rise,-79.-25.*rise)*height/96.
 h.skin.glow(pos.x,pos.y,65.,Color(1,.75,.34,energy*2.6))
 h.skin.glow(pos.x,pos.y,34.,Color(1,.91,.51,energy*2.))
 twig(b,h,a,pos,height/430.*(1.+rise*.68),.22*rise,1.)
 for i in 7:
  var q=pos+Vector2.from_angle(i*TAU/7.)*22.
  h.skin.star(q.x,q.y,5.,Color(Color(COLORS[i]),energy))

func converge(h,home,t,hit):
 var pos=home+Vector2(-110,-104)
 for i in 7:
  for j in 3:
   var u=clampf((t-24.-i*2.-j*20.)/54.,0.,1.)
   if u<=0. or u>=1.:continue
   var path=[]
   for k in 16:
    var v=clampf(u-k*.014,0.,1.)
    path.push_front(pos+Vector2.from_angle(i*TAU/7.+v*2.3)*Vector2(213,168)*(1.-v))
   plume(h,path,8.,Color(COLORS[i]),sin(PI*u))
   gem(h,path[-1],7.,Color(COLORS[i]),sin(PI*u))
 burst(h,pos,Color("fff1a9"),t-hit,70.)

# Split the orbit across the caster plane. The moons move behind her on the far arc.
func lunar_orbit(h,center,t,fade,front):
 var a=smoothstep(16.,34.,t)*fade
 if a<=.001:return
 var radius=76.*(.48+.52*a)
 var gold=Color("fff2bc")
 h.draw_set_transform(center,-.26,Vector2.ONE)
 var start=0. if front else PI
 for width in [8.,3.,1.]:
  h.draw_arc(Vector2.ZERO,radius,start,start+PI,56,Color(gold,a*.55/width),width,true)
 for i in 7:
  var angle=TAU*i/7.+t*.045
  if (sin(angle)>=0.)!=front:continue
  var q=Vector2.from_angle(angle)*radius
  h.skin.glow(q.x,q.y,31.,Color(gold,a*.5))
  for k in 22:
   var y=k-10.5
   var dx=sqrt(121.-y*y)
   var phase=cos(TAU*i/7.)
   var side=1. if i<4 else -1.
   h.draw_line(q+Vector2(-side*dx,y),q+Vector2(side*dx*phase,y),Color(gold,a),1.18,true)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func celestial(b,h,f,home,t,fade,front):
 var focus_point=home+Vector2(53.,-102.)*smoothstep(0.,17.,t)*fade-Vector2(0,b.body_height(f.actor)*.53)
 lunar_orbit(h,focus_point,t,fade,front)
 var center=middle(f)
 var first=f.hits[0]
 var spread=smoothstep(25.,first-6.,t)*fade
 if not front:
  h.draw_rect(Rect2(0,0,1280,720),Color(.015,.012,.085,.56*smoothstep(31.,46.,t)*fade))
  if spread<.01:return
  var rad=346.*spread
  center.y+=53.
  h.draw_set_transform(center,0.,Vector2(1.,.39))
  h.draw_circle(Vector2.ZERO,rad,Color(.12,.08,.32,.42*spread),true,-1,true)
  for i in 7:
   var a=TAU*i/7.+t*.015
   var c=Color(COLORS[i])
   var q=Vector2.from_angle(a)*rad
   var d=Vector2.from_angle(a+TAU*3./7.)*rad
   for r in [1.,.91,.44]:
    h.draw_arc(Vector2.ZERO,rad*r,a,a+TAU/7.,28,Color(c,spread),3.,true)
   h.draw_line(q,d,Color(c,spread*.24),10.,true)
   h.draw_line(q,d,Color(c,spread),2.,true)
   for j in 9:
    var v=Vector2.from_angle(a+j*TAU/63.)
    h.draw_line(v*.935*rad,v*.98*rad,Color(c,spread),2.,true)
   h.skin.star(q.x,q.y,17.,Color(1,1,.87,spread))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  return
 if t>=16. and t<33.:
  var u=clampf((t-16.)/11.,0.,1.)
  var p=(home-Vector2(12.,174.)).lerp(center-Vector2(0,167.),u)-Vector2(0,65.*sin(PI*u))
  twig(b,h,f.actor,p,.31+.16*u,-u*TAU,1.-smoothstep(26.,33.,t))
  burst(h,p,Color("ffeacc"),t-26.,110.)
 # Closely spaced pearl clusters arrive around each damage cue.
 for n in f.hits.size():
  var age=t-f.hits[n]
  if age< -20. or age>=16.:continue
  for j in f.points.size():
   var goal=f.points[j][0]
   for i in 7:
    var angle=i*TAU/7.+j*.31+n*.71
    var c=Color(COLORS[i])
    for k in range(-4,5):
     var u=1.+(age-k*1.1)/15.
     if u<0. or u>1.:continue
     var dir=Vector2.from_angle(angle+k*.056)
     var q=goal+dir*(590.*(1.-u))+dir.orthogonal()*k*3.
     if q.x< -12. or q.y< -12. or q.y>732.:continue
     gem(h,q,7.8-absf(k)*.74,c,fade*smoothstep(0.,.13,u))
   if j in f.contacts[n]:burst(h,goal,Color(COLORS[n%7]),age,81.)

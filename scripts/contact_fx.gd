extends RefCounted
# Effects live in battle canvas coordinates. Time is in 40 Hz ticks.
# No character atlas, game RNG, scene timers or gameplay mutations.
const GEMS=["ff4266","37c5ff","53ee82","ffda35","bb76ff"]
const STEEL=["75e8ff","a7baff","b6fff4"]
var glow_tex
func _init():
 var grad=Gradient.new()
 grad.offsets=PackedFloat32Array([0.,.12,.31,.57,.83,1.])
 grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.85),Color(1,1,1,.45),Color(1,1,1,.145),Color(1,1,1,.029),Color.TRANSPARENT])
 glow_tex=GradientTexture2D.new()
 glow_tex.fill=GradientTexture2D.FILL_RADIAL
 glow_tex.fill_from=Vector2(.5,.5)
 glow_tex.fill_to=Vector2(1.,.5)
 glow_tex.width=192
 glow_tex.height=192
 glow_tex.gradient=grad

func halo(h,p,r,c,a):
 if a>.003:h.draw_texture_rect(glow_tex,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(c,a))

func facet(h,p,d,w,c):
 if w<.095 or d.length_squared()<.04 or c.a<.01:return
 var n=d.orthogonal().normalized()*w
 h.draw_colored_polygon(PackedVector2Array([p-d,p+n,p+d,p-n]),c)

func glint(h,p,r,c,a,angle=0.):
 if a<.01 or r<.1:return
 var axis=Vector2.from_angle(angle)
 halo(h,p,r*1.6,c,a*.72)
 for d in [axis,axis.orthogonal()*.72]:
  facet(h,p,d*r,maxf(.65,r*.106),Color(c,a))
  facet(h,p,d*r*.82,maxf(.38,r*.045),Color(Color.WHITE,a))

func sparks(h,p,t,c,count,angle,spread,speed,gravity):
 for j in count:
  var life=9.+fposmod(j*9.79,13.)
  var age=t-j%3*.6
  if age<0. or age>=life:continue
  var a=1.-age/life
  var d=Vector2.from_angle(angle+spread*sin(j*8.471+.5))
  var v=d*speed*(.37+.63*fposmod(j*.719+.3,1.))
  var q=p+v*(age*(1.-.021*age)+.6)+Vector2(0,gravity*age*age)
  var axis=(v*(1.-.042*age)+Vector2(0,2.*gravity*age)).normalized()
  if axis.is_zero_approx():continue
  halo(h,q,8.+j%5,c,.62*a)
  facet(h,q,axis*(2.+(j%9)*a),(.7+j%3*.52)*a,Color(c.lerp(Color.WHITE,.18+.22*(j%3)),a))

func crest(h,p,t,c,a,r):
 if a<=.005:return
 halo(h,p,r*1.63,c,.32*a)
 for k in 2:
  var radius=r*(1.-k*.16)
  h.draw_arc(p,radius,0,TAU,80,Color(c,a*.7),1.4,true)
  for i in 6:
   var rot=t*.031*(1.-2.*k)+TAU*i/6.
   var d=Vector2.from_angle(rot)
   var q=p+d*radius
   h.draw_line(q,p+Vector2.from_angle(rot+TAU/3.)*radius,Color(c,a*.48),1.,true)
   facet(h,q,d*r*.118,r*.05,Color(Color("fffbdc"),a))
 for i in 12:
  var rot=-t*.021+i*TAU/12.
  h.draw_arc(p,r*1.09,rot,rot+.36,9,Color(c,a*.86),2.,true)

func pearl(h,p,r,c,a):
 halo(h,p,3.2*r,c,a*.95)
 h.draw_circle(p,r,Color("241549",a),true,-1,true)
 h.draw_circle(p,r*.87,Color(c,a*.88),true,-1,true)
 h.draw_arc(p,r*.97,0,TAU,30,Color("fff5cd",a),1.6,true)
 halo(h,p+Vector2(.14,.32)*r,r*.94,Color.WHITE,a*.91)
 h.draw_circle(p-Vector2(.31,.4)*r,r*.24,Color(Color.WHITE,a),true,-1,true)

func jewels(h,src,p,hits,t,contacts,target):
 var first=hits[0]
 var u=smoothstep(first-36.,first-18.,t)
 var a=u*(1.-smoothstep(hits[-1]-17.,hits[-1]-4.,t))
 if target==0:crest(h,src,t,Color("a0eeff"),a,26.+u*35.)
 for i in hits.size():
  var c=Color(GEMS[i])
  var age=t-hits[i]
  var at=Vector2.from_angle(i*TAU/5.-PI*.5)
  var start=src+at*53.
  var side=1. if i%2==0 else -1.
  if age< -17.:
   if target==0 and u>.02:pearl(h,src+at.rotated(minf(0.,t-first+17.)*.048)*53.*u,11.*u,c,u)
   continue
  if age<5.:
   var duration=17.
   var path=PackedVector2Array()
   var colors=PackedColorArray()
   for j in 25:
    var s=clampf(1.+(age-j*.2)/duration,0.,1.)
    var q=start.lerp(p,s)+Vector2(0,sin(PI*s)*side*(76.+i*17.))
    path.append(q)
    colors.append(Color(c,pow(1.-j/24.,1.6)*.78))
   if path[0].distance_to(path[-1])>.3:
    h.draw_polyline_colors(path,colors,13.,true)
    h.draw_polyline_colors(path,colors,4.,true)
   if age<0.:pearl(h,path[0],12.,c,1.)
  if age<0. or age>20. or target not in contacts[i]:continue
  var fade=1.-smoothstep(0.,14.,age)
  var r=14.+60.*(1.-pow(1.-minf(1.,age/14.),3.))
  halo(h,p,90.,c,fade*.78)
  h.draw_arc(p,r,0,TAU,56,Color(c,fade*.75),1.+fade*3.,true)
  h.draw_circle(p,11.*fade,Color(c.lerp(Color.WHITE,.55),fade))
  sparks(h,p,age,c,13,i*.8,PI,8.,.1)

func punch(h,src,p,hits,t,contacts,target):
 var age=t-hits[0]
 var c=Color("ff5918")
 var hot=Color("ffcd51")
 var origin=src.lerp(p+Vector2(57.,0.),smoothstep(-15.,0.,age))
 var wind=smoothstep(-35.,-16.,age)*(1.-smoothstep(0.,4.,age))
 if wind>.003:
  halo(h,origin,84.,c,.82*wind)
  for i in 3:
   var angle=age*.23+i*TAU/3.
   var radius=11.+(1.-smoothstep(-16.,0.,age))*31.
   var q=origin+Vector2.from_angle(angle)*radius
   for k in range(12,-1,-1):
    var s=k/13.
    var v=origin+Vector2.from_angle(angle-s*1.58)*(radius+16.*s)+Vector2(0,-s*8.)
    halo(h,v,22.*(1.-s),c,wind*.8)
    h.draw_circle(v,(1.-s)*6.8,Color(hot,wind*(1.-s)),true,-1,true)
   halo(h,q,13.,Color.WHITE,wind)
  if age>=-14.:
   for k in 24:
    var u=k/24.
    var tail=src.lerp(p+Vector2(57.,0.),smoothstep(-15.,0.,age-k*.38))
    tail.y+=sin(u*PI)*sin(u*8.+age*.34)*15.
    halo(h,tail,44.*(1.-u),c,wind*.78)
    halo(h,tail,18.*(1.-u),hot,wind*.84)
 if age<0. or age>=26. or target not in contacts[0]:return
 var alpha=1.-smoothstep(1.,17.,age)
 var reach=1.-pow(1.-minf(age/16.,1.),3.)
 halo(h,p,138.,c,alpha*.86)
 if alpha>.035:
  for i in 13:
   var ang=PI+sin(i*2.47)*.91
   var axis=Vector2.from_angle(ang)
   var span=(64.+fposmod(i*47.62,118.))*(.17+reach)
   var normal=axis.orthogonal()
   var offset=sin(i*3.81)*11.
   var root=p+normal*offset+axis*reach*age*2.
   for j in 9:
    var w=j/9.
    halo(h,root+axis*w*span,44.-w*20.,c,.52*alpha)
   for layer in 3:
    var band=PackedVector2Array()
    var length=span*[1.,.76,.46][layer]
    for j in 36:
     var u=(j if j<18 else 35-j)/17.
     var wave=sin(u*9.+i*5.-age*.61)*(6.+i%4)*u+cos(i)*u*u*age*2.
     var width=(.15+(.27+sin(PI*u))*(1.-u)*[18.,11.,6.][layer])*alpha
     band.append(root+axis*length*u+normal*(wave+(width if j<18 else -width)))
    h.draw_colored_polygon(band,Color([Color("ff4511"),Color("ff9c19"),Color("fff5aa")][layer],alpha*[.59,.81,.94][layer]))
 for i in 12:
  var drift=age*.06+i*2.14
  var smoke=p+Vector2(-age*(2.+i%6)+26.*cos(drift),sin(i*3.38)*age*4.-age*age*.11)
  halo(h,smoke,16.+age*2.,Color("b8583d"),.18*sin(PI*age/26.))
 halo(h,p,81.,hot,alpha)
 sparks(h,p,age,hot,38,PI,1.78,13.5,.32)
 for side in [-1.,1.]:
  var q=p+Vector2(side*age*4.,47.)
  halo(h,q,41.,c,alpha*.65)

func edge(h,p,age,angle,radius,bend,c,hold):
 if age< -3. or age>hold+13.:return
 var alpha=smoothstep(-3.,-1.,age)*(1.-smoothstep(hold+1.,hold+13.,age))
 if alpha<.001:return
 var sweep=smoothstep(-3.5,.6,age)
 var dir=Vector2.from_angle(angle)
 var width=.16+.84*(1.-smoothstep(1.,8.,age))
 for layer in 4:
  var band=PackedVector2Array()
  var color=[c,c,c.lerp(Color.WHITE,.51),Color.WHITE][layer]
  for k in 66:
   var u=(k if k<33 else 65-k)/32.
   var x=-1.+2.*u*sweep
   var n=(.025+sin(PI*u))*[38.,19.,8.,2.8][layer]*width*(1. if k<33 else -.15)
   band.append(p+dir*radius*x+dir.orthogonal()*(bend*x*x+n))
  h.draw_colored_polygon(band,Color(color,alpha*[.12,.38,.89,.96][layer]))
 var center=p+dir*radius*(sweep*2.-1.)+dir.orthogonal()*bend*pow(2.*sweep-1.,2.)
 halo(h,center,31.*width,c,alpha)

func draw(h,id,src,p,hits,t,contacts,target=0):
 match id:
  15:jewels(h,src,p,hits,t,contacts,target)
  35:punch(h,src,p,hits,t,contacts,target)
  37:
   var first=hits[0]
   var last=hits[-1]
   var charge=smoothstep(first-32.,first-7.,t)*(1.-smoothstep(first-6.,first,t))
   if target==0 and charge>.001:
    glint(h,src,41.*charge,Color("85eaff"),charge,.1)
    for k in 12:
     var d=Vector2.from_angle(k*2.4)
     var u=fposmod(k*.68+t*.062,1.)
     facet(h,src+d*(62.-u*56.),d*(3.+4.*u),.9,Color("acecff",charge*sin(u*PI)))
   for i in hits.size()-1:
    var age=t-hits[i]
    var c=Color(STEEL[i%3])
    var connected=target in contacts[i]
    edge(h,p+Vector2(0.,0. if connected else -61.),age,[-.81,.59,-.14][i],[132.,112.,158.][i],[40.,-48.,-19.][i],c,last-hits[i] if i==2 and connected else 0.)
    if connected and age>=0. and age<15.:
     halo(h,p,48.,c,1.-smoothstep(0.,6.,age))
     sparks(h,p,age,c,17,i*1.6,PI,10.,.14)
   var finish=t-last
   if target not in contacts[-1] or finish< -9.:return
   var seal=smoothstep(-9.,0.,finish)*(1.-smoothstep(0.,7.,finish))
   halo(h,p,88.,Color("7ecaff"),seal)
   if finish>=0.:
    for k in 3:edge(h,p,finish*1.12,k*PI/3.-.18,172.-k*23.,0.,Color(STEEL[k]),0.)
    sparks(h,p,finish,Color("cbf7ff"),37,0.,PI,14.,.18)
    halo(h,p,95.,Color("a6deff"),1.-smoothstep(0.,7.,finish))

extends RefCounted

# All positions are foot anchors. The two pose sheets each have one standing scale.
const ANGLES=[-.76,.58,-.09,1.44,-1.18,.25,1.02,-.41]
const TINT=["92d6ff","bea6ff","cef4ff","969bff","ffd4ee","a4beff","ffeac3","edfaff"]

func stance(b,h,f,foot,pose,face,tilt,tint):
 var height=b.body_height(f.actor)
 h.draw_set_transform(foot,tilt,Vector2(face,1))
 b.drawings.draw(h,5,pose,Vector2.ZERO,height,false,tint)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func flash(h,p,c,r,a):
 if a<=.001:return
 h.skin.glow(p.x,p.y,r,Color(c,a))
 h.draw_circle(p,3.*a,Color(1,1,1,a))
 for i in 13:
  var d=Vector2.from_angle(i*2.4)
  var q=p+d*r*(1.-a)*(.5+.19*(i%4))
  h.draw_circle(q,(1.+i%3)*a,Color(c.lerp(Color.WHITE,.5),a),true,-1,true)

# Local +x points towards the opponent on the director sheet and away
# on the white uniform sheet. Mirroring the entire rig preserves handedness.
func footing(progress,front):
 var slide=smoothstep(.02,.58,progress)
 var sink=smoothstep(.15,.74,progress)
 var push=smoothstep(.81,1.,progress)
 var retreat=110. if front>0. else 86.
 var depth=60. if front>0. else 47.
 var hips=Vector2(-front*retreat*(.15*slide+.27*sink-.29*push),depth*(sink-.28*push))
 return [Vector2.ZERO,Vector2(-front*retreat*slide,-4.*sin(PI*slide)),hips]

# Coordinates in the local forward/up plane of the planted right shoe.
# A bent leg projects the knee in front of the ankle, even while the hip
# moves backwards. Keep the shin and the thigh visible under the pleats.
func right_leg(hips,front):
 var bend=smoothstep(0.,60. if front>0. else 47.,hips.y)
 var ankle=Vector2(88. if front>0. else 92.,-31.)
 var hip=Vector2(34.+hips.x*front,-171.+hips.y)
 var knee=Vector2(68.+57.*bend,-97.+18.*bend)
 return [hip,knee,ankle,bend]

func knee_fold(h,tex,pivot,front,leg):
 var u=leg[3]
 if u<.01:return
 var hip=leg[0]
 var knee=leg[1]
 var ankle=leg[2]
 var edge=PackedVector2Array([hip+Vector2(0,6),knee+Vector2(-12,-23),knee+Vector2(12,-17),knee+Vector2(18,-4),ankle+Vector2(24,-5),ankle+Vector2(-28,-3),hip+Vector2(1,56)])
 var sample=[Vector2(7,-139),Vector2(50,-124),Vector2(69,-116),Vector2(76,-103),Vector2(80,-64),Vector2(44,-62),Vector2(9,-81)]
 var uv=PackedVector2Array()
 var opacity=smoothstep(.06,.67,u)
 var facing=Vector2(front,1)
 for i in edge.size():
  edge[i]*=facing
  uv.append((pivot+sample[i]*facing)/tex.get_size())
 h.draw_polygon(edge,PackedColorArray([Color(1,1,1,opacity)]),uv,tex)
 var ink=Color("352139" if front>0. else "483b50")
 h.draw_polyline(edge.slice(0,5),Color(ink,.88*opacity),4.,true)
 # Tension folds at the knee follow the thigh, then turn down the calf.
 for i in 3:
  var point=knee+Vector2(9.-i*8.,-12.+i*7.)
  var fold=PackedVector2Array([point*facing,(hip+Vector2(9,15+i*12))*facing,(point+Vector2(-19,5))*facing,(ankle+Vector2(12-i*12,-7))*facing])
  h.draw_colored_polygon(fold,Color(ink,.38*opacity))
  h.draw_line(point*facing,(hip+Vector2(10,13+i*12))*facing,Color(1,.91,1,.25*opacity),2.,true)

# Separate the gripping hand and the sheath at the guard, leaving the
# shoulders and belt attached. All positions below are in sheet pixels.
func upper(h,tex,origin,front,pull):
 var w=tex.get_width()
 var bottom=tex.get_height()-138
 var guard=Vector2(146,353) if front>0. else Vector2(225,318)
 var xs=[0.,guard.x-4.,guard.x+4.,float(w)]
 var ys=[0.,guard.y-76.,guard.y-27.,guard.y+21.,float(bottom)]
 for row in 4:
  for col in 3:
   var uv=PackedVector2Array()
   var pts=PackedVector2Array()
   for v in 4:
    var i=col+int(v==1 or v==2)
    var j=row+int(v>=2)
    var src=Vector2(xs[i],ys[j])
    var reach=(48. if (i>=2)==(front>0.) else -19.)*pull if j in [2,3] else 0.
    pts.append(origin+src+Vector2(front*reach,-reach*.18))
    uv.append(src/tex.get_size())
   h.draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,tex)
 if pull>.01:
  var base=origin+guard
  var a=base+Vector2(-front*18.,3.)*pull
  var b=base+Vector2(front*46.,-8.)*pull
  h.draw_line(a,b,Color("536986"),17.,true)
  h.draw_line(a,b,Color("c8eaff"),12.,true)
  h.draw_line(a-Vector2(0,5),b-Vector2(0,5),Color.WHITE,3.,true)

func lower(h,tex,pivot,front,progress,pull=0.):
 var feet=footing(progress,front)
 var hips=feet[2]
 var width=tex.get_width()
 var height=tex.get_height()
 var middle=roundf(width*.5)
 var waist=height-138.
 var cuff=height-52.
 # Draw the feet rigidly. Only the rear foot travels during the draw.
 for side in [-1,1]:
  var offset=feet[0 if front==side else 1]
  var x=0. if side<0 else middle
  var boot=Rect2(x,cuff,middle,52.)
  h.draw_texture_rect_region(tex,Rect2(boot.position-pivot+offset,boot.size),boot)
 # Keep hands, head, sheath and belt in a single rigid frame.
 upper(h,tex,hips-pivot,front,pull)
 # Bend the two halves of the hakama separately over the advancing knee
 # and trailing shin. Shared inner vertices keep the pleats joined.
 var bend=smoothstep(0.,45.,hips.y)
 var leg=right_leg(hips,front)
 for side in [-1,1]:
  var foot=feet[0 if side==front else 1]
  var knee=hips.lerp(foot,.55)+Vector2(front*12.*bend,0)
  if side==front:knee.x=front*leg[3]*39.
  var rows=[waist,waist+39.,cuff+5.]
  var center=[hips,hips+Vector2(front*11.*bend,-hips.y*.36),Vector2(hips.x,hips.y*.18)]
  var outside=[hips,knee,foot+Vector2(0,hips.y*.12)]
  for row in 2:
   var uv=PackedVector2Array()
   var poly=PackedVector2Array()
   for v in 4:
    var j=row+int(v>=2)
    var outer=v==1 or v==2
    var src=Vector2(middle+(side*middle if outer else 0.),rows[j])
    uv.append(src/tex.get_size())
    poly.append(src-pivot+(outside[j] if outer else center[j]))
   h.draw_polygon(poly,PackedColorArray([Color.WHITE]),uv,tex)
 knee_fold(h,tex,pivot,front,leg)
 return hips

func grip(b,h,f,home,amount,glint,face,progress):
 var height=b.body_height(f.actor)
 var frame=16 if progress<.28 else (17 if amount<.52 else 18)
 b.drawings.draw(h,5,frame,home,height,face<0.)
 if glint<=.001:return
 var mark=home+Vector2(-face*.09,-.37)*height
 flash(h,mark,Color("a4dcff"),74.,glint)

func charge(b,h,f,t,home,first):
 var energy=smoothstep(0.,first-9.,t)
 if f.id in [39,311]:
  for i in 40:
   var u=fposmod(t*.043+i*.618,1.)
   var a=i*2.4+t*.13
   var q=home+Vector2(cos(a)*(63.-31.*u),sin(a)*17.-u*128.)
   var alpha=sin(PI*u)*energy
   h.skin.glow(q.x,q.y,18.+12.*u,Color(.54,.56,1.,alpha*.72))
   h.skin.star(q.x,q.y,2.+3.*u,Color(.93,.94,1.,alpha))
 var pull=smoothstep(first-23.,first-14.,t)
 var glint=smoothstep(first-16.,first-11.,t)*(1.-smoothstep(first-11.,first-4.,t))
 grip(b,h,f,home,pull,glint,1. if f.actor.actor else -1.,clampf(t/(first-5.),0.,1.))
 if t>first-9.:flash(h,home-Vector2(0,48),Color("859fff"),92.,smoothstep(first-9.,first-5.,t)*.76)

# A tapered crescent with a moving white edge, coloured penumbra and dislodged sparks.
func slash(h,p,angle,c,age,r,bend,hold=0.,impact=true,dust=false):
 if age< -2. or age>=11.+hold:return
 var a=1.-smoothstep(1.+hold,11.+hold,age)
 var sweep=smoothstep(-2.5,1.,age)
 var strength=.36+.64*(1.-smoothstep(1.,6.,age))
 h.draw_set_transform(p,angle,Vector2.ONE)
 for layer in 4:
  var band=PackedVector2Array()
  var width=[31.,17.,8.,2.8][layer]*strength
  for k in 42:
   var u=(k if k<=20 else 41-k)*.05
   var x=(2.*u-1.)*sweep-(1.-sweep)
   var y=bend*x*x+(1. if k<21 else -.36)*width*(.04+sin(PI*u))
   band.append(Vector2(r*x,y))
  h.draw_colored_polygon(band,Color(c.lerp(Color.WHITE,[0.,.12,.47,1.][layer]),a*[.14,.38,.85,1.][layer]))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 var d=Vector2.from_angle(angle)
 var normal=Vector2(-d.y,d.x)
 for i in 7:
  var x=i/3.-1.
  var q=p+d*(r*x)+normal*bend*x*x
  h.skin.glow(q.x,q.y,46.,Color(c,a*strength*.48*sweep))
 if age<0.:return
 if not impact or (hold>0. and age>5.):
  for i in 9:
   var x=fposmod(i*.32+age*.047,1.)*2.-1.
   var q=p+d*r*x+normal*bend*x*x
   if dust:h.draw_circle(q,1.8*a,Color(.99,.9,1.,a),true,-1,true)
   else:h.skin.star(q.x,q.y,5.*a,Color(.91,.94,1.,a))
  return
 flash(h,p,c,r*.78,maxf(0.,1.-age/8.))
 for i in 26:
  var x=sin(i*8.81)*.84
  var q=p+d*(x*(r*.65+age*4.))+normal*(bend*x*x+sin(i*2.4)*age*(2.+i%5)+age*age*.18)
  h.skin.star(q.x,q.y,(2.+i%5)*a,Color(c.lerp(Color.WHITE,.58),a))

func draw(b,h,f,t):
 var home=b.body_foot(f.actor)
 var first=f.hits[0]
 var last=f.hits[-1]
 var side=1. if f.actor.actor else -1.
 var single=f.id in [37,309]
 var delayed=f.id not in [39,311]
 var count=f.hits.size()-int(delayed)
 var leave=f.hits[count-1]+5.
 if t<first-5.:
  charge(b,h,f,t,home,first)
 elif t>=leave:
  var age=t-leave
  var seat=last-1. if delayed else leave+7.
  var settle=smoothstep(leave,seat,t)
  if f.id==39 and age<8.:
   var dest=b.body_foot(f.targets[0])+Vector2(38,-24.-b.lights.contact_fx.lift(f,0,leave))
   var u=smoothstep(0.,8.,age)
   var pivot=dest.lerp(home,u)-Vector2(0,52.*sin(u*PI))
   stance(b,h,f,pivot,10 if age<3. else b.drawings.SETTLE,side,-.14*(1.-u),Color.WHITE)
  elif t>=f.end-f.start-4.:
   stance(b,h,f,home,0,side,0.,Color.WHITE)
  else:
   if not single and age<3.:stance(b,h,f,home,b.drawings.SETTLE,side,0.,Color.WHITE)
   else:b.drawings.sheathe(h,home,b.body_height(f.actor),single,side<0.,settle)
   flash(h,home+Vector2(-side*.04,-.52)*b.body_height(f.actor),Color("a4dcff"),48.,.5*maxf(0.,1.-absf(t-seat)/4.))
  flash(h,home-Vector2(0,42),Color("c2dfff"),91.,maxf(0.,1.-absf(age-(8. if f.id==39 else 0.))/7.))
 for i in count:
  var age=t-f.hits[i]
  if age< -5.:break
  var active=t<leave and (i==count-1 or t<f.hits[i+1]-2.)
  if i>0 and age< -2.:active=false
  for j in f.points.size():
   var main=j==i%f.points.size()
   var mark=f.points[j][0]
   var foot=b.body_foot(f.targets[j])
   if f.id in [39,311]:
    var rise=b.lights.contact_fx.lift(f,j,t)
    mark.y-=rise
    foot.y-=rise
   var face=side if single or (i+j)%2==0 else -side
   var pose=[5,20,21,19,8,7,22,10][i]
   var tint=Color(TINT[i])
   var pos=foot+Vector2(face*(63.-clampf(age,-3.,4.)*3.),[-2.,-7.,3.,-29.,-13.,5.,-23.,0.][i])
   if f.id in [39,311] and i==count-1:pos=foot+Vector2(side*38.,86.-smoothstep(-2.,4.,age)*110.)
   if active:
    if age< -1. and i==0:pose=4
    if f.id==39:
     # Carry the cut into the next stance, with a short hold on contact.
     var drive=smoothstep(-2.,0.,age)+.42*smoothstep(1.,4.,age)
     if i<count-1:pos+=Vector2(face*(27.-26.*drive+age*3.),(1.-drive)*(-17. if i%2 else 16.))
     var path=Vector2(face*19.,(-13. if i%2 else 12.)) if i<count-1 else Vector2(0,24.)
     var fade=1.-smoothstep(.2,3.5,age)
     for k in [2,1]:
      if fade>.01:stance(b,h,f,pos+path*k,pose,face,0.,Color(tint,fade*.22/k))
     stance(b,h,f,pos,pose,face,face*[.02,-.08,-.12,.16,.08,-.04,.18,-.15][i],Color.WHITE)
     if age>=0. and age<5. and j in f.contacts[i]:
      b.lights.contact_fx.sparks(h,mark,age,tint,9,ANGLES[i]+PI,.53,11.,.15)
    for k in ([] if f.id==39 else [2,1,0]):
     var alpha=(1. if main else .42)*[1.,.32,.14][k]
     stance(b,h,f,pos+Vector2(k*16.*face,0),pose,face,face*[.02,-.08,-.12,.16,.08,-.04,.18,-.15][i],Color(Color.WHITE if k==0 and main else tint,alpha))
    flash(h,pos-Vector2(0,43),tint,61.,maxf(0.,1.-absf(age+2.)/4.)*.64)
   if f.id==37:continue
   if j not in f.contacts[i]:
    # A dodged swing still passes by, without a hit flash on the body.
    if age>=-2. and age<4.:
     var q=mark+Vector2(face*17.,-46.)
     var u=(age+2.)/6.
     for k in 12:
      var s=u-k*.024
      var pt=q+Vector2.from_angle(ANGLES[i])*(s-.5)*140.
      h.skin.glow(pt.x,pt.y,14.-k*.7,Color(tint,(1.-u)*.52))
    continue
   var hold=last-f.hits[i]-4. if delayed and i==count-1 else 0.
   slash(h,mark,ANGLES[i]+j*.18,tint,age,[98.,79.,116.,90.,111.,105.,93.,127.][i],[36.,-44.,9.,27.,-29.,52.,-16.,-48.][i],hold)
 if f.id==37:
  for j in f.points.size():
   b.lights.contact_fx.draw(h,37,home-Vector2(12.,b.body_height(f.actor)*.39),f.points[j][0],f.hits,t,f.contacts,j)
  return
 if delayed:
  for j in f.contacts[-1]:
   var mark=f.points[j][0]
   var age=t-last
   if age<0.:continue
   flash(h,mark,Color("a1c5ff"),155.,maxf(0.,1.-age/10.))
   for i in 3:slash(h,mark,i*PI/3.-.12,Color(TINT[i]),age*1.25,149.-i*24.,i*13.-9.)

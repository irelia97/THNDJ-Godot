extends "res://scripts/second_review.gd"

# Family, color, strength. Existing contact clocks and target-specific misses
# are authoritative even for multi-target and repeat attacks.
const STYLES={
 "embers":[[1,2,3,5,6,8,11,12,48,301,347,349,359],"ff823d"],
 "soul":[[4,7,9,10,13,22,27,29,33,35,40,41,60,61,62,73,82,83,89,96,97,300,321,322,355,356,1385],"85efcf"],
 "moon":[[15,16,17,23,31,42,325,331,357],"c2cfff"],
 "blade":[[37,38,39,309,310,311,312,313,326,328,329,341,343,1048],"9eeeff"],
 "petal":[[314,315,316,317,318,319],"ffabc6"],
 "stone":[[25,70,71,72,75,76,85,302,304,327,340,342,348,350,352,354,358,433,1310],"ffba72"],
 "storm":[[57,58,59,63,337,338,339],"a798ff"],
 "shot":[[84,91,92,93,94,95,478,964,927],"80dfff"],
 "boundary":[[98,99,100,308,330,332,344,345,346,351,353,294,925,926,1065],"b699ff"],
 "pollen":[[303,320,334,335,336,390,392,616,617],"cde483"],
 "spray":[[305,306,307,323,324,393,430,431,432],"95eaff"],
 "white":[[333],"ffffff"]}
var choreo=preload("res://scripts/chapter_choreo.gd").new()
const HEAVY=[301,327,340,342,346,348,351,352,354,358,433,1310]
const CLOSE=[334,335,340,341,343,348,353,354,358]
const DARK=[89,96,97,98,99,100,345,346,347,353,357,294]
const ART_CASTERS=[6,7,8,10]

func arrange(b,f,first,skill,targets):
 f.victims=targets
 f.friendly=int(skill.scope) in [3,4,5,6,7]
 f.style="boundary"
 for group in STYLES:
  if f.id in STYLES[group][0]:
   f.style=group
   break
 f.tone=Color(STYLES[f.style][1])
 if f.id in [70,71,72,73,75,76]:f.tone=Color("ff8741")
 if f.id in [91,92]:f.tone=Color("ffbf6e")
 if f.id in [98,99,100]:f.tone=Color("ddaaff")
 if f.id in [10,35,27]:f.tone=Color("ffad52")
 if f.id==311 and not f.actor.actor and int(f.actor.id)==9:
  f.review=true
 if f.get("review",false):return
 var exposure={12:.67,13:.25,57:.74,60:.72,63:.74,73:.84,76:.63,82:.8,99:.64,320:.68,331:.54,337:.73,346:.77,357:.56,478:.32,616:.68,617:.72,927:.33,964:.32,1065:.44}
 for k in range(first,b.tracks.size()):
  b.tracks[k].exposure=exposure.get(f.id,1.)
  var tr=b.tracks[k]
  if f.id in [63,70,72,73,75,76,89,93,96,97,98,99,100]:tr.custom_impact=true
  if tr.id in ["187","264"]:tr.custom_impact=true
  if tr.id in ["882","883","210","209","211","243","241","270","121","117"]:tr.dim_fx=true
 if f.actor.actor and f.id==85:
  f.vehicle=true
  for k in range(first,b.tracks.size()):
   if b.tracks[k].id in ["254","256"]:b.tracks[k].custom_impact=true
 if f.actor.actor and int(f.actor.id) in ART_CASTERS:
  f.solo=true
  for k in range(first,b.tracks.size()):
   var tr=b.tracks[k]
   # Keep environmental sheets; replace only the original low-res actor.
   if tr.has("chapter_poses"):tr.performed=true
   if tr.id in ["259","263","890"]:tr.custom_impact=true
 elif not f.actor.actor:
  if int(f.actor.id) in choreo.ACTORS:f.articulated=true
  for k in range(first,b.tracks.size()):
   var tr=b.tracks[k]
   if f.get("articulated",false) and tr.has("enemy_cells"):tr.performed=true
   if tr.id in ["246","249","266","244"]:tr.custom_impact=true
   if tr.id=="268":tr.strip_giant=true

func breath(f,t):
 var first=f.hits[0]
 var age=t-first
 var length=f.end-f.start
 var envelope=smoothstep(0.,minf(11.,maxf(1.,first*.55)),t)*smoothstep(0.,9.,length-t)
 var push=0.
 for beat in f.hits:
  var u=t-beat
  if u>=-7. and u<12.:push=maxf(push,smoothstep(-7.,0.,u)*(1.-smoothstep(1.,12.,u)))
 return Vector3(envelope,smoothstep(0.,maxf(1.,first-5.),t)*(1.-smoothstep(-6.,1.,age)),push)

func floor_light(b,h,f,t):
 if f.get("vehicle",false) or f.get("articulated",false):return
 if f.get("review",false) or f.id in [330,332,333]:return
 var p=b.body_foot(f.actor)
 var size=b.body_height(f.actor)
 var a=breath(f,t)
 var c=f.tone
 var r=clampf(size*.78,62.,139.)
 var load=a.x*(.17+.26*a.y+.17*a.z)
 reflection(h,p,c,r*1.32,load)
 if f.friendly or f.id in DARK or f.style in ["storm","soul","moon"]:
  ripple(h,p,r*(.95-.25*a.y),c,load,t if f.actor.actor else -t)
 if f.id in DARK:
  h.draw_rect(Rect2(0,0,1280,720),Color(.026,.012,.089,a.x*.16))
 if f.id==333 or a.y<.01:return
 var source=p-Vector2(0,size*.48)
 var facing=-1. if f.actor.actor else 1.
 var power=a.y*a.x
 var kcount=12 if f.actor.actor else 19
 for k in kcount:
  var u=fposmod(t*(.017+.002*(k%4))+k*.618,1.)
  var d=Vector2.from_angle(k*2.4+t*.047)
  var q=source+d*r*(1.32-u*.79)
  var strength=power*sin(u*PI)*.76
  match f.style:
   "petal":b.lights.director.petal(h,q,t*.16+k,4.,strength)
   "embers","stone":
    q=p+Vector2((k%2*2.-1.)*(r*.69+13.*d.x)-facing*u*17.,-u*r*1.46)
    halo(h,q,10.,c,strength)
    facet(h,q,Vector2(2.*d.x,-4.),1.6,Color(c,strength))
   "spray","pollen":
    q.y-=u*31.
    halo(h,q,9.,c,strength*.52)
    h.draw_arc(q,1.5+k%4,0,TAU,10,Color(c,strength),1.,true)
   "blade","shot":
    facet(h,q,d*(4.+u*4.),1.2,Color(c,strength))
   _:glint(h,q,3.+k%4,c,strength,k)
 if f.style=="storm":
  for k in 2:
   var path=PackedVector2Array()
   for j in 14:
    var u=j/13.
    path.append(source+Vector2.from_angle(PI*k+u*1.8+t*.1)*(r*.87+sin(j*78.1+floorf(t*.41))*8.))
   h.draw_polyline(path,Color(c,power*.68),2.,true)

func cast_party(b,h,f,t):
 if f.id==72:
  path_rig.combination(b,h,f,t,self)
  return
 var id=int(f.actor.id)
 var first=float(f.hits[0])
 var last=float(f.hits[-1])
 var duration=float(f.end-f.start)
 var height=b.body_height(f.actor)
 var p=b.body_foot(f.actor)
 var c=f.tone
 var support=f.friendly
 var a=breath(f,t)
 var age=t-first
 var keys=[]
 var tilt=0.
 match id:
  6:
   var finish=1 if support else 8
   keys=[[0,0],[first*.37,1,first*.31],[first-18.,7,12],[first-11.,1,7],[first-4.,finish,7]]
   if not support:
    var lean=smoothstep(first-13.,first-4.,t)*smoothstep(0.,minf(16.,duration-last),duration-t)
    p.x+=8.*a.y-lean*21.
    tilt=-.053*lean
    for beat in [] if f.id==76 else ([first,last] if last-first>9. else [first]):
     var u=t-beat
     if u>=-10. and u<4.:
      sweep(h,p-Vector2(0,height*.49),-1.4-2.14*smoothstep(-10.,-3.,u),height*1.04,13.,2.1,c,smoothstep(-10.,-6.,u)*(1.-smoothstep(-3.,4.,u)))
  7:
   keys=[[0,0],[10,7,9],[first*.57,1,12],[first-10.,7,8],[first-4.,1 if support else 8,6]]
   tilt=-.037*a.z
  8:
   keys=[[0,0],[first*.42,1,13],[first-10.,2,13],[first-3.,7,6]]
   tilt=-.056*a.y
  10:
   keys=[[0,0],[first*.28,1,13],[first-20.,2,14],[first-11.,7,9]]
   if not support:
    keys.append([first-3.,8,6])
    if last-first>14.:keys.append([first+6.,7,7])
    p.x+=11.*a.z-10.*a.y
   else:tilt=-.034*a.y
 # The weapon follows a distinct path for thrust, guard, lift, and aimed fire.
 match f.id:
  70:keys=[[0,0],[21,1,18],[43,7,18],[61,1,16],[69,8,8]]
  73:keys=[[0,0],[17,1,13],[38,7,16],[50,1,11]]
  75:keys=[[0,0],[22,1,18],[47,7,19],[60,8,11],[92,1,19],[119,7,18],[127,8,8]]
  76:keys=[[0,0],[32,1,23],[72,7,29],[134,1,31],[155,8,17],[211,1,25],[266,7,26],[286,8,16]]
  57:keys=[[0,0],[13,7,10],[31,1,15],[44,8,10]]
  59:keys=[[0,0],[19,1,15],[58,7,25],[84,8,17],[130,1,21],[170,7,22],[200,8,19],[229,1,19]]
  60:keys=[[0,0],[20,7,16],[42,1,19]]
  61:keys=[[0,0],[24,1,18],[46,7,16],[61,1,13]]
  62:keys=[[0,0],[25,7,20],[60,1,25],[87,7,19]]
  63:keys=[[0,0],[17,7,14],[40,1,17],[63,8,14],[106,7,19],[148,1,24],[199,8,17]]
  82:keys=[[0,0],[20,1,17],[47,2,17],[68,7,16]]
  83:keys=[[0,0],[18,2,16],[36,7,12],[50,2,11]]
  89:keys=[[0,0],[31,1,22],[74,2,23],[115,7,20]]
  92:keys=[[0,0],[22,1,16],[50,2,21],[66,7,13],[74,8,8],[82,7,6],[90,8,7]]
  93:keys=[[0,0],[25,1,20],[69,2,23],[103,7,18],[121,8,14],[131,7,9],[138,8,6],[164,2,16]]
  94:keys=[[0,0],[26,1,18],[57,7,19],[72,8,12],[122,7,18],[165,8,12],[228,7,25],[271,8,19],[291,2,15]]
  95:keys=[[0,0],[41,2,25],[92,1,21],[112,7,15],[128,8,14],[163,7,18],[209,8,18],[235,2,18]]
  96:keys=[[0,0],[51,2,35],[116,1,38],[191,7,38],[256,2,44],[316,1,43],[339,7,20]]
  97:keys=[[0,0],[27,1,20],[64,2,22],[93,7,17]]
  98:keys=[[0,0],[33,1,22],[66,2,21],[87,7,14],[98,8,10],[115,2,13]]
  99:keys=[[0,0],[23,2,16],[45,7,14],[60,8,12],[129,1,30],[187,2,23],[229,7,22],[249,8,16],[281,2,18]]
  100:keys=[[0,0],[32,1,22],[63,7,19],[80,8,15],[143,2,31],[201,1,27],[241,7,23],[261,8,15]]
 if f.id in [76,93]:
  keys=[[0,0],[first*.42,1,first*.38],[first-10.,2 if id==10 else 1,10],[first-3.,8,7]]
 if support and id==10:
  keys=[[0,0],[first*.42,2,first*.36],[first*.86,1,first*.41],[last,2,first*.14]]
  p.y-=a.x*(7.+3.*sin(t*.12))
 var tail=minf(13.,maxf(4.,duration-last-1.))
 keys.append([duration-.2,0,tail])
 # Trim overlapping blends so the next transition always starts at its source pose.
 for i in range(1,keys.size()):
  keys[i][2]=minf(keys[i][2],maxf(0.,keys[i][0]-keys[i-1][0]))
 tilt*=f.force
 if id==10 and not support:p.x+=6.*a.z*f.force
 if id==7:tilt+=.024*a.y*sin(f.axis)
 var phase=path_rig.sample(id,keys,t)
 var tip_pos=path_rig.perform(b,h,f,t,phase,p,height,tilt)
 var power=(.68*a.y+.55*a.z)*a.x
 f.live_tip=tip_pos
 if f.id not in [72,76,93,98,99,100]:hand_fx(b,h,f,t,tip_pos)
 if support:
  for k in 5:
   var u=fposmod(k*.2+t*.019,1.)
   var q=p+Vector2(sin(t*.079+k*2.4)*51.,-height*u)
   glint(h,q,6.,c,sin(PI*u)*a.x,k)
 else:
  glint(h,tip_pos,15.+a.z*14.,c,power,t*.085)
  if id==7:
   for k in 2:
    var axis=Vector2.from_angle(t*.19+PI*k)
    facet(h,tip_pos+axis*19.,axis.orthogonal()*7.,1.4,Color(ICE,power))
  if id==10 and a.z>.4:
   halo(h,tip_pos,35.,c,power*.87)

# Boss casts with no separate body atlas use the same foot as the idle art.
# Only move the caster. Never move the attack's destination or the turn ring.
func foe_shift(b,f,t):
 var a=breath(f,t)
 var size=b.foe_height(f.actor)
 var first=f.hits[0]
 var last=f.hits[-1]
 var stride=smoothstep(first-15.,first-1.,t)*smoothstep(0.,minf(18.,maxf(3.,f.end-f.start-last)),f.end-f.start-t)
 var travel=Vector2.ZERO
 var lean=0.
 if f.id in CLOSE and not f.friendly:
  var p=b.body_foot(f.actor)
  var dest=b.body_foot(f.victims[0])-Vector2(maxf(65.,size*.54),0)
  travel=(dest-p)*stride
  travel.y-=sin(PI*stride)*(16. if f.id in [348,358] else 47.)
  lean=.13*stride-.08*a.y
 elif f.id in HEAVY:
  travel.x+=size*(.14*a.z-.065*a.y)
  lean=.09*a.z-.042*a.y
 elif f.style in ["pollen","storm","spray","boundary"]:
  travel.y=-minf(41.,size*.19)*a.y-6.*a.x*sin(t*.096)
  lean=.057*a.z-.045*a.y
 else:
  lean=(.035*sin(t*.095)-.053*a.y+.06*a.z)*a.x
 var thrust=(a.z-.58*a.y)*a.x
 if f.id in [348,358]:
  travel.x+=14.*thrust
  travel.y-=9.*a.z*(1.-a.z)*4.
 elif f.id in [341,343,353]:
  travel.x+=21.*thrust
  travel.y-=16.*a.z
 elif f.id in [351,352,354,355]:
  travel.y+=7.*a.y-12.*a.z
 else:
  travel+=Vector2.from_angle(f.axis)*thrust*7.*f.force
 return Vector3(travel.x,travel.y,lean*f.force)

func accents_all(b,h,f,t):
 if f.get("review",false) or f.id in [63,70,72,73,75,76,93,98,99,100,330,331,332,333]:return
 var c=f.tone
 var duration=f.end-f.start
 if f.id in [94,345]:
  var caster=b.body_foot(f.actor)
  var from=caster+Vector2(-55.,-58.) if f.id==94 else caster+Vector2(52.,-98.)
  for j in f.victims.size():
   var dest=b.body_foot(f.victims[j])-Vector2(0,b.body_height(f.victims[j])*.48)
   for i in f.hits.size():
    var dt=t-f.hits[i]
    if dt< -18. or dt>6.:continue
    var strike=j in f.contacts[i]
    var end=dest if strike else dest-Vector2(0,85.)
    var u=clampf((dt+18.)/18.,0.,1.)
    var power=smoothstep(-18.,-14.,dt)*(1.-smoothstep(0.,6.,dt))
    var d=(end-from).normalized()
    if f.id==345:
     for k in 5:
      var q=from.lerp(end,u)+Vector2(0,(k-2)*43.*sin(PI*u))
      halo(h,q,29.,Color("9a75ec"),power*.58)
      feather(h,q,-d.rotated((k-2)*.17),38.,Color("392269"),power)
    else:
     var point=from.lerp(end,u*u)
     var point2=from.lerp(end,pow(clampf((dt+15.)/18.,0.,1.),2.))
     halo(h,point,40.,Color("ffe9aa"),power)
     facet(h,(point+point2)*.5,(point-point2)*.5,5.,Color(GOLD,power))
     glint(h,point,21.,GOLD,power)
 for i in f.hits.size():
  var age=t-f.hits[i]
  if age<0. or age>=15. or i>=f.contacts.size():continue
  if i>0 and f.hits[i-1]==f.hits[i]:continue
  var final=i==f.hits.size()-1
  var a=(1.-smoothstep(0.,14.,age))*smoothstep(0.,5.,duration-t)
  for j in f.contacts[i]:
   var unit=f.victims[j]
   var foot=b.body_foot(unit)
   var p=foot-Vector2(0,b.body_height(unit)*.47)
   if f.id==311:p.y-=lift(f,j,t)
   if f.friendly:
    if i>0 and not final:continue
    ripple(h,foot,34.+age*3.7,c,a*.86,t)
    for k in 7:
     var q=foot+Vector2(45.*sin(k*2.4),-age*(3.+k%4)-k%3*8.)
     glint(h,q,8.-k*.4,c,a,k)
    continue
   var count=11 if final else 5
   if f.style in ["stone","embers","shot"]:
    reflection(h,foot,c,96.,a*.68)
    if f.id in HEAVY or f.id in [70,75,76,85]:
     for k in count:
      var v=Vector2.from_angle(-.3-2.55*fposmod(k*.618,1.))*(3.+k%5)
      var q=foot+v*age+Vector2(0,.24*age*age)
      facet(h,q,Vector2.from_angle(k+age*.2)*6.,2.9,Color(c.lerp(Color("603d4b"),.38),a))
     ripple(h,foot,27.+age*6.,c,a,t)
    else:sparks(h,p,age,c,count,PI if f.actor.actor else 0.,1.15,9.,.22)
   elif f.style=="storm":
    if age<6.:bolt(h,p-Vector2(35.*sin(i*4.8),121.),p,c,i+floorf(age*.65),a*.54)
   elif f.style in ["blade","petal"]:
    if final:sparks(h,p,age,c,10,-.9+i,1.2,8.,.25)
   elif f.style=="boundary":
    for k in 2:sweep(h,p,k*PI+age*.14,29.+age*3.,5.,1.79,c,.68*a)
   else:
    for k in count:
     var v=Vector2.from_angle(k*2.4)
     var q=p+v*(12.+age*(2.+k%4))
     halo(h,q,10.,c,a*.47)
     facet(h,q,v*4.,1.45,Color(c,a))

# Compose around the real recipient. All distances are canvas pixels.
func signature(b,h,f,t):
 if f.get("vehicle",false) or f.id in [1,63,70,72,73,75,76,84,93,98,99,100]:return
 var c=f.tone
 var first=f.hits[0]
 var m=f.motif
 var axis=f.axis
 var foot=b.body_foot(f.actor)
 if f.get("articulated",false):
  var stance=choreo.state(b,f,t)
  foot=stance[0]-Vector2(0,stance[1])
 var source=foot-Vector2(0,b.body_height(f.actor)*.52)
 var life=smoothstep(0.,5.,t)*smoothstep(0.,6.,f.end-f.start-t)
 var load=smoothstep(0.,maxf(1.,first-3.),t)*(1.-smoothstep(first-3.,first+3.,t))*life
 if load>.01 and f.id not in [37,38,39,309,310,311,312,313,326,348,358]:
  var r=clampf(b.body_height(f.actor)*.64,48.,110.)
  if m in ["wing","petal","cinder"]:
   for side in [-1.,1.]:
    for k in 5:
     var v=Vector2(side,0).rotated(side*(.42-k*.22-.6*load+.08*sin(t*.14)+axis*.28))
     feather(h,source+v*r*.47,v,r*(.59+.36*load+k*.076),c,load*(.54-.05*k))
  elif m in ["gate","seal","gear","focus","orbit","bloom"]:
   var n=5 if f.id==61 else (8 if m=="gear" else 6)
   for k in n:
    var d=Vector2.from_angle(axis+k*TAU/n+t*.037)
    var q=source+d*r*(1.34-.34*load)
    facet(h,q,d*(4.+7.*load),2.8,Color(c,load))
    if m!="focus":h.draw_line(q,source+d.rotated(TAU/n)*r*(1.34-.34*load),Color(c,.38*load),1.35,true)
  elif m in ["rain","fan","shard","fang","slash"]:
   for k in 5:
    var v=Vector2.from_angle((PI if f.actor.actor else 0.)+axis*.45+(k-2)*.31)
    facet(h,source+v*r*(1.48-.51*load),v*(8.+14.*load),2.8,Color(c,load*.74))
  elif m in ["mist","dust","quake","pollen","tide"]:
   for k in 9:
    var u=fposmod(k*.618+t*.024,1.)
    var q=foot+Vector2(sin(2.4*k+axis+u)*r*1.24,-r*u*.55)
    halo(h,q,r*(.34+u*.42),c,load*.34*sin(PI*u))
 for index in f.hits.size():
  if index>=f.contacts.size() or (index>0 and f.hits[index]==f.hits[index-1]):continue
  var age=t-f.hits[index]
  var last=index==f.hits.size()-1
  if f.id in [39,311]:
   if not last:continue
   age-=11.
  if age<0. or age>18.:continue
  var u=age/18.
  var a=life*(1.-smoothstep(.06,1.,u))*(.84 if last else .46)
  var reach=(1.-pow(1.-u,3.))*f.force
  var angle=axis+index*.38
  var v=Vector2.from_angle(angle)
  for j in f.contacts[index]:
   var unit=f.victims[j]
   var base=b.body_foot(unit)
   var p=base-Vector2(0,b.body_height(unit)*.51)
   if f.id in [39,311]:p=base
   match m:
    "quake","dust":
     for side in [-1.,1.]:
      for k in 6:
       var q=base+Vector2(side*(12.+reach*(46.+k*14.)),-5.-sin(u*PI)*(6.+k%3*11.))
       halo(h,q,18.+u*24.,c,a*(.48 if m=="dust" else .29))
       if m=="quake":facet(h,q,Vector2(side*7.,-5.+k),2.8,Color(c,a))
     if m=="quake":ripple(h,base,35.+reach*96.,c,a,age)
    "shard","rain","cinder","pollen","bubble":
     for k in 10:
      var d=v.rotated(k*2.4)
      var q=p+d*(14.+reach*(24.+k%4*16.))
      if m=="rain":q=p+Vector2((k-4.5)*15.,-93.+k%3*24.)+v*reach*131.
      if m=="shard":q.y+=u*u*52.
      if m in ["cinder","pollen","bubble"]:q.y-=u*56.
      halo(h,q,14.+k%3*3.,c,.66*a)
      if m=="bubble":h.draw_arc(q,4.+k%4,0.,TAU,14,Color(c,a),1.3,true)
      elif m=="pollen":h.draw_circle(q,2.6,Color(c,a))
      else:facet(h,q,v*17. if m=="rain" else d.rotated(u*.75)*(12. if m=="shard" else 5.),3.,Color(c,a))
    "slash","fang","fan":
     for k in (2 if m=="fang" else 5 if m=="fan" else 1):
      var d=v.rotated((k-2)*.34 if m=="fan" else k*PI)
      var q=p+d*(reach*63.-18.)
      if m=="fang":q=p+d*(1.-reach)*43.
      facet(h,q,d*(85. if m=="slash" else 33.),5.*a,Color(c,a))
      facet(h,q,d*(74. if m=="slash" else 28.),1.8*a,Color(Color.WHITE,a))
    "spark":
     for k in (5 if f.id==337 else 3):
      var d=v.rotated(k*TAU/(5 if f.id==337 else 3)+.35*u)
      bolt(h,p+d*(24.+reach*62.),p+d*15.,c,k+floorf(age*.4),a*.76)
    "moon","tide":
     for k in 2:
      var dir=axis+u*1.9+k*PI
      sweep(h,p,dir,32.+reach*52.+k*12.,8.-k*3.,2.35,c,a)
    "gate","seal","gear","focus","orbit","bloom":
     var n=8 if m=="gear" else (4 if m in ["gate","focus"] else 6)
     for k in n:
      var d=v.rotated(k*TAU/n+reach*.71)
      var r=33.+reach*(59. if m!="focus" else -18.)
      var q=p+d*r
      if m in ["gate","seal"]:h.draw_line(q,p+d.rotated(TAU/n)*r,Color(c,a*.85),2.,true)
      if m=="gear":facet(h,q,d*9.,5.,Color(c,a))
      elif m=="bloom":feather(h,p+d*22.,d,r*.6,c,a)
      else:glint(h,q,10.,c,a,angle)
     if m in ["gear","orbit"]:h.draw_arc(p,33.+reach*59.,0.,TAU,44,Color(c,a*.67),1.8,true)
    "chain":
     for k in range(-5,6):
      var q=p+v.rotated(.18*u)*k*(18.-reach*5.)
      h.draw_arc(q,8.5,0.,TAU,14,Color(c,a),2.7,true)
    "mist","petal","wing":
     for k in 12:
      var d=v.rotated(k*2.4+u*.61)
      var q=p+d*(26.+reach*(43.+k%4*13.))-Vector2(0,37.*u)
      if m=="mist":
       halo(h,q,44.+u*34.,c,.28*a)
       glint(h,q,4.,c,.73*a,angle)
      elif m=="petal":b.lights.director.petal(h,q,angle+k+u*4.,6.,a)
      else:feather(h,q,d,21.+k%3*6.,c,a)

func hand_fx(b,h,f,t,tip):
 var id=int(f.actor.id)
 var secs=b.SCORE.at(f.beat_clock,t)/40.
 var fade=smoothstep(0.,.16,f.beat_clock[-1]/40.-secs)
 var c=f.tone
 for i in f.beats.size():
  var age=secs-f.beats[i]
  if age<-.23 or age>.36:continue
  var a=(1.-smoothstep(.0,.3,absf(age)))*fade
  if f.friendly:
   for j in 4:
    var direction=Vector2.from_angle(j*PI*.5+age*5.)
    glint(h,tip+direction*(16.+age*34.),5.,c,a,age*4.)
  elif id==6:
   var v=Vector2.from_angle(f.axis+age*4.)
   facet(h,tip,v*18.,2.,Color(c,a))
   if age>0.:sparks(h,tip,age*32.,c,5,PI,1.1,4.,.31)
  elif id==7:
   for j in 3:
    var d=Vector2.from_angle(secs*7.+TAU*j/3.)
    var q=tip+d*(21.+age*53.)
    halo(h,q,17.,c,a)
    facet(h,q,d.orthogonal()*7.,1.6,Color(ICE,a))
  elif id==10:
   var u=clampf((age+.11)/.14,0.,1.)
   facet(h,tip+Vector2(-14.,0.),Vector2(21.,0.),5.*sin(u*PI),Color(GOLD,a))
   if age>0.:
    var ejected=tip+Vector2(27.+age*91.,-age*196.+age*age*502.)
    facet(h,ejected,Vector2.from_angle(age*29.)*4.6,1.85,Color(GOLD,a))
    halo(h,tip-Vector2(age*56.,age*79.),10.+age*52.,c,.39*a)

func vehicle(b,h,f,t):
 var tex=b.layers.illustration("ambulance")
 var home=b.body_foot(f.actor)
 var dest=b.body_foot(f.victims[0])
 var secs=b.SCORE.at(f.beat_clock,t)/40.
 var first=f.beats[0]
 var last=f.beats[-1]
 var ready=smoothstep(.04,first*.52,secs)
 var go=smoothstep(first*.51,first,secs)
 var back=smoothstep(last,f.beat_clock[-1]/40.,secs)
 var p=home.lerp(dest,go*(1.-back))
 var drive=clampf((secs-first)/maxf(.1,last-first),0.,1.)
 var direction=-1.
 # Reverse without flipping the body on each contact.
 p.x+=24.*sin(PI*ready)*(1.-go)-98.*sin(TAU*2.*drive)
 var bounce=0.
 for beat in f.beats:bounce=maxf(bounce,1.-smoothstep(0.,.095,absf(secs-beat)))
 var tilt=sin(PI*go)*.105-sin(PI*back)*.105+direction*bounce*.052
 var lift=Vector2(0,-bounce*9.+sin(secs*34.)*1.4*ready)
 reflection(h,p,Color("f6a16a"),91.,.5)
 var wheel_dir=-1. if secs>=last or (secs>=first and cos(TAU*2.*drive)<0.) else 1.
 var speed=sin(PI*go)+sin(PI*back)+float(drive>0. and drive<1.)*absf(cos(TAU*2.*drive))
 for k in 10:
  var u=fposmod(k*.618+secs*2.4,1.)
  var puff=p+Vector2(-direction*wheel_dir*(49.+u*81.),-u*(11.+k%3*10.))
  halo(h,puff,9.+u*26.,Color("dbbb9b"),speed*.5*sin(u*PI))
 h.draw_set_transform(p+lift,tilt,Vector2.ONE)
 h.draw_texture_rect(tex,Rect2(-166.,-218.,332.,221.33),false)
 for k in 2:
  var wheel=Vector2(-95.+k*187.,-23.)
  for spoke in 5:
   var axis=Vector2.from_angle((p.x-home.x)/23.+spoke*TAU/5.)
   h.draw_line(wheel+axis*5.,wheel+axis*12.,Color("d4dbe6",speed*.76),2.,true)
 var lamp=Vector2(-58.,-192.)
 halo(h,lamp,28.,Color("ff4b37"),.5+.45*sin(32.*secs))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

extends RefCounted
const ROSE=Color("ff91c4")
const LILAC=Color("c4a6ff")

func edge(h,p,t):
 var a=.68+.32*sin(t*.34)
 h.skin.glow(p.x,p.y,29.,Color(ROSE,a))
 h.draw_circle(p,2.+a*2.,Color(1,.93,1.,a),true,-1,true)

func petal(h,p,angle,size,a):
 if a<=.01:return
 h.draw_set_transform(p,angle,Vector2(size,size))
 h.draw_polygon(PackedVector2Array([Vector2(-1,0),Vector2(-.27,-.49),Vector2(.51,-.55),Vector2(1,-.18),Vector2(.69,0),Vector2(.96,.3),Vector2(.28,.58),Vector2(-.39,.36)]),PackedColorArray([Color(.94,.25,.5,a),Color(ROSE,a),Color(1,.85,.9,a),Color(1,.95,1,a),Color(ROSE,a),Color(1,.83,.97,a),Color(ROSE,a),Color(.96,.5,.69,a)]))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func flower(h,p,t,r):
 if t<0. or t>=20.:return
 var k=t/20.
 for i in 5:
  var d=Vector2.from_angle(i*TAU/5.+k*.74)
  petal(h,p+d*r*(.18+k),d.angle(),r*(.3+.33*sin(PI*k)),1.-k*k)
 h.skin.glow(p.x,p.y,r*1.44,Color(ROSE,1.-k))

func butterfly(h,p,t,size):
 if size<.01:return
 h.skin.glow(p.x,p.y,54.*size,Color(ROSE,.75))
 for side in [-1,1]:
  h.draw_set_transform(p,.15*sin(t*.18),Vector2(side*(.63+.35*cos(t*.61)),1.)*size)
  for k in 2:
   var wing=PackedVector2Array([Vector2.ZERO,Vector2(5,-14),Vector2(21,-22),Vector2(31,-22),Vector2(25,-7),Vector2(16,1)]) if k==0 else PackedVector2Array([Vector2.ZERO,Vector2(17,0),Vector2(23,9),Vector2(16,17),Vector2(8,12),Vector2(6,20)])
   h.draw_colored_polygon(wing,Color("fc6fad"))
   h.draw_polyline(wing,Color("fff4ff"),1.7,true)
   h.draw_circle(Vector2(15,7 if k else -10),4.,Color("ffe1fe"))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)

# Sample once per cast, independently of combat rolls. Each gust shares
# a starting region and drift, while the petals tumble at different speeds.
func blossom_field():
 var rng=RandomNumberGenerator.new()
 rng.randomize()
 var field=[]
 for group in 43:
  var center=Vector2(rng.randf_range(0.,1280.),rng.randf_range(0.,780.))
  var drift=rng.randf_range(-1.45,1.45)
  var speed=rng.randf_range(1.5,4.3)
  for j in rng.randi_range(5,12):
   field.append([center+Vector2(rng.randfn(0.,74.),rng.randfn(0.,48.)),
    Vector2(drift+rng.randf_range(-.35,.35),speed*rng.randf_range(.76,1.24)),
    rng.randf_range(0.,TAU),rng.randf_range(2.5,8.),rng.randf_range(.035,.11)])
 return field

func falling(h,field,t,a):
 for item in field:
  var p=item[0]+item[1]*t
  var phase=item[2]+t*item[4]
  p.x=fposmod(p.x+24.*sin(phase)+32.*sin(t*.044+p.y*.009),1340.)-30.
  p.y=fposmod(p.y+9.*cos(phase),780.)-30.
  petal(h,p,phase,item[3]*(.77+.23*cos(phase*1.7)),a*(.47+.39*item[3]/8.))

func scatter(h,q,angle,c,age):
 if age<0. or age>=10.94:return
 var u=age/11.
 var d=Vector2.from_angle(angle)
 var normal=d.orthogonal()
 h.skin.glow(q.x,q.y,133.-50.*u,Color(c,1.-u))
 for i in 32:
  var x=sin(i*2.4)
  var v=d*x*41.+normal*(1. if i%2 else -1.)*(23.+i%7*9.)
  var pos=q+d*x*90.+v*u*(2.-u)
  var axis=v.normalized()*(1.-u)
  var shard=PackedVector2Array([pos+axis*13.,pos+axis.orthogonal()*3.,pos-axis*6.,pos-axis.orthogonal()*3.])
  var shade=Color(c.lerp(Color.WHITE,.65),1.-u)
  RenderingServer.canvas_item_add_triangle_array(h.get_canvas_item(),PackedInt32Array([0,1,2,0,2,3]),shard,PackedColorArray([shade,shade,shade,shade]))
  if i%3==0:h.draw_circle(pos,2.8*(1.-u),Color(1,1,1,1.-u),true,-1,true)

func background(b,h,f,t,a):
 if f.pair:
  h.draw_rect(Rect2(0,0,1280,720),Color(.07,.018,.12,.26*a))
  return
 var dark=.29 if f.id<317 else .56
 if f.id==318:dark*=smoothstep(9.,28.,t)
 h.draw_rect(Rect2(0,0,1280,720),Color(.047,.009,.092,dark*a))
 if f.id<317:return
 if f.id==317:
  falling(h,f.petals,t,a*(1.-smoothstep(f.hits[0]-35.,f.hits[0],t)))
  return
 if f.id==318:a*=smoothstep(12.,35.,t)
 for i in 88:
  var x=fposmod(i*137.53,1280.)+33.*sin(i+t*.044)
  var y=fposmod(i*82.87+t*(1.6+i%5*.45),750.)-15.
  petal(h,Vector2(x,y),i+t*.063,3.+i%6,a*.73)

# Bounds, floor pivot, guard or blade tip, native reference height.
# Q版剑士，各帧分别标出脚底及刀尖、手掌或鞘口。
const CELLS=[
 [Rect2(76,0,444,599),Vector2(342,594),Vector2(384,365),584.],
 [Rect2(681,59,449,523),Vector2(916,577),Vector2(990,390),584.],
 [Rect2(681,59,449,523),Vector2(916,577),Vector2(990,390),584.],
 [Rect2(999,9,246,306),Vector2(1092,311),Vector2(1236,42),297.],
 [Rect2(29,319,338,301),Vector2(149,615),Vector2(363,481),297.],
 [Rect2(371,321,246,299),Vector2(472,615),Vector2(607,612),297.],
 [Rect2(682,320,217,300),Vector2(777,615),Vector2(887,447),297.],
 [Rect2(965,323,250,297),Vector2(1114,615),Vector2(1192,453),297.],
 [Rect2(25,694,325,209),Vector2(177,799),Vector2(209,731),297.],
 [Rect2(374,623,215,309),Vector2(471,926),Vector2(570,673),297.],
 [Rect2(670,624,225,308),Vector2(773,926),Vector2(874,762),297.],
 [Rect2(970,629,263,303),Vector2(1077,926),Vector2(1223,642),297.],
 [Rect2(24,946,337,300),Vector2(132,1240),Vector2(353,1113),297.],
 [Rect2(366,935,192,311),Vector2(471,1240),Vector2(496,1129),297.],
 [Rect2(655,969,235,277),Vector2(767,1240),Vector2(798,1184),297.],
 [Rect2(986,934,190,312),Vector2(1095,1240),Vector2(1103,1115),297.],
 [Rect2(615,895,635,266),Vector2(935,1157),Vector2(956,1131),584.]]
const FALLEN=16
const ATTACK=[0,3,4,5]
static var atlas:Texture2D
static var ready_atlas:Texture2D
static func sheet_for(i):
 if i in [0,1,2,FALLEN]:
  if not ready_atlas:
   var im=preload("res://scripts/hd_image.gd").art("res://art/battle/director_ready.png")
   im.fix_alpha_edges()
   im.generate_mipmaps()
   ready_atlas=ImageTexture.create_from_image(im)
  return ready_atlas
 if not atlas:
  var sheet=preload("res://scripts/hd_image.gd").art("res://art/battle/qdirect.png")
  sheet.fix_alpha_edges()
  sheet.generate_mipmaps()
  atlas=ImageTexture.create_from_image(sheet)
 return atlas
static func sample(i,height):
 var cell=CELLS[i]
 var region=cell[0]
 return [sheet_for(i),region.size*height/cell[3],(cell[1].x-region.position.x)/region.size.x,false,region]

func frame(h,i,p,height,face=1.,opacity=1.,angle=0.,breath=0.):
 var cell=CELLS[i]
 var tr=Transform2D(angle,p).scaled_local(Vector2(face,1.-breath*.018)*height/cell[3])
 h.draw_set_transform_matrix(tr)
 h.draw_texture_rect_region(sheet_for(i),Rect2(cell[0].position-cell[1],cell[0].size),cell[0],Color(1,1,1,opacity))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 return tr*(cell[2]-cell[1])

func guard(b,h,a,p,height,hurt,tint,slot_id):
 var phase=.5-.5*cos(b.g.idle_seconds*3.65)
 var pose=0
 var skill=b.foe_cast(slot_id)
 if skill:pose=1 if skill in [314,315] else 6
 for action in b.stationary:
  if is_same(action[0],a):
   var t=b.elapsed*40.-action[1]
   if t>=-6. and t<11.:pose=3 if t< -1. else 4 if t<5. else 5
 if hurt:pose=14 if b.shown_hp(slot_id)>0 and b.hit_age(slot_id)>=7. else 7
 var tip=frame(h,pose,p,height,1.,1.,0.,phase if pose==0 else 0.)
 if tint.a>0.:
  var cell=CELLS[pose]
  var rect=Rect2(p+(cell[0].position-cell[1])*height/cell[3],cell[0].size*height/cell[3])
  h.draw_texture_rect_region(b.mask_for(sheet_for(pose)),rect,cell[0],tint)
 if b.shown_unit(slot_id).effects.has("28") and not hurt:edge(h,tip,b.g.idle_seconds*40.)

func crouch(b,h,f,home,u):
 var size=b.foe_height(f.actor)
 var tip=frame(h,1,home+Vector2(2.,1.)*smoothstep(.15,.95,u),size)
 if f.actor.effects.has("28"):edge(h,tip,b.elapsed*40.)
 return tip

# The sword turns at the guard. Horizontal cuts travel through depth and
# diagonals move above or below the wrists without rocking the whole sprite.
# Coordinates are in the thrust cell. Both fists and the entire weapon
# share this one rigid transform, including during a horizontal sweep.
const GRIP=Vector2(298,276)
const POINT=Vector2(609,249)
# Each cut follows through into the wind-up of the next, with rigid blade and grip.
func cut_transform(kind,age):
 var u=smoothstep(-4.,3.,age)
 var wind=[Vector2(269,150),Vector2(87,309),Vector2(418,259),Vector2(184,166),Vector2(247,364)][kind]
 var end=[Vector2(300,343),Vector2(421,250),Vector2(94,330),Vector2(368,337),Vector2(335,145)][kind]
 var arc=[Vector2(478,216),Vector2(293,243),Vector2(293,354),Vector2(462,199),Vector2(485,297)][kind]
 var hands=wind.lerp(arc,u).lerp(arc.lerp(end,u),u)
 var angle=lerpf([-1.6,.29,-.06,-2.16,.56][kind],[.59,.04,.21,.56,-1.41][kind],u)
 return Transform2D(angle,hands).translated_local(-GRIP)

func motion(kinds,beats,t):
 for i in kinds.size():
  var age=t-beats[i]
  if i>0 and age< -4.:
   var start=cut_transform(kinds[i-1],3.)
   var finish=cut_transform(kinds[i],-4.)
   var u=smoothstep(beats[i-1]+3.,beats[i]-4.,t)
   var grip=(start*GRIP).lerp(finish*GRIP,u)
   return Transform2D(lerpf(start.get_rotation(),finish.get_rotation(),u),grip).translated_local(-GRIP)
  if age<=3. or i==kinds.size()-1:return cut_transform(kinds[i],age)

func swing(b,h,f,home,kinds,beats,t,face=1.):
 var nearest=0
 for j in beats.size():
  if absf(t-beats[j])<absf(t-beats[nearest]):nearest=j
 var phase=t-beats[nearest]
 var rising=kinds[nearest]==4
 var idx=4 if absf(phase)<1.35 else (3 if (phase<0.)!=rising else 5)
 if absf(phase)>=1.35 and absf(phase)<2.75:
  idx=11 if (phase<0.)!=rising else 12
 var end=frame(h,idx,home,b.foe_height(f.actor),face)
 var base=Transform2D(0.,home).scaled_local(Vector2(face,1.)*b.foe_height(f.actor)/555.).translated_local(-Vector2(191,535))
 var waist=Vector2(192,348)
 if f.actor.effects.has("28"):edge(h,end,b.elapsed*40.)
 for i in beats.size():
  var beat=beats[i]
  var age=t-beat
  if age<=-4. or age>=6.:continue
  var path=[]
  for k in 15:
   var past=motion(kinds,beats,maxf(beat-4.,t-(14-k)*.21))
   var tilt=clampf(((past*GRIP).x-285.)*.0012,-.16,.13)
   path.append(base*(waist+(past*POINT-waist).rotated(tilt)))
  if i==nearest:path[-1]=end
  var lateral=kinds[i] in [1,2]
  b.lights.treasures.plume(h,path,17. if lateral else 12.,LILAC if lateral else ROSE,1.-smoothstep(1.,6.,age))
 return end

# Soft core, two opposed sprays of tapered fragments and luminous dust.
func burst(h,p,c,r,a):
 if a<=.001:return
 var progress=1.-a
 h.skin.glow(p.x,p.y,r*.92,Color(c,1.6*a))
 h.skin.glow(p.x,p.y,r*.43,Color(1,.87,.96,2.*a))
 for i in 18:
  var angle=i*2.4+progress*.28
  var d=Vector2.from_angle(angle)
  var n=d.orthogonal()
  var reach=r*(.16+progress*.71)*(.52+.44*absf(cos(angle+.43)))
  var q=p+d*reach
  var w=r*.026*a
  var poly=PackedVector2Array([q-d*reach*.74,q+n*w,q+d*w*2.,q-n*w*.55])
  h.draw_polygon(poly,PackedColorArray([Color(c,0.),Color(c,a*.76),Color(1,.97,1.,a),Color(c,a*.29)]))
  var dust=p+d*(reach+progress*r*.21)+n*r*sin(i)*.09
  h.draw_circle(dust,(1.+i%3)*a,Color(c.lerp(Color.WHITE,.68),a),true,-1,true)

func cut(fx,h,p,angle,c,age,r,bend,hold=0.,impact=true):
 fx.slash(h,p,angle,c,age,r,bend,hold,false,true)
 if impact and age>=0. and age<9.:burst(h,p,c,r*.67,1.-age/9.)

# qdirect 9/10 are hand gestures. Follow through low, guide the sword
# back at the waist, then seat the guard on the scheduled sheath sound.
static func sheath_pose(progress):
 if progress<.24:return 5
 if progress<1.:return 13
 return 0

func body(b,h,f,p,n,face=1.,angle=0.,opacity=1.,close=0.,plant=false):
 var idx=[0,0,3,4][n]
 if plant:idx=5
 elif close>0.:idx=sheath_pose(close)
 elif n==2 and f.id in [316,317,318,319]:idx=15 if b.elapsed*40.-f.start<7. else 6
 var tip=frame(h,idx,p,b.foe_height(f.actor),face,opacity,angle*.28)
 if f.actor.effects.has("28") and (f.id!=317 or b.elapsed*40.-f.start>=f.hits[0]):edge(h,tip,b.elapsed*40.)
 return tip

func spirit(b,h,a,p,alpha):
 if a.actor and int(a.id) in [3,4,5]:
  var height=b.body_height(a)
  h.skin.glow(p.x,p.y,73.,Color(LILAC,.66*alpha))
  b.drawings.draw(h,int(a.id),0,p+Vector2(0,height*.5),height,false,Color(.87,.78,1.,alpha*.71))
  return
 var region=b.trial_region(a)
 if not region.has_area():return
 var size=region.size*b.body_height(a)/region.size.y
 h.skin.glow(p.x,p.y,73.,Color(LILAC,.66*alpha))
 for k in [1,0]:
  var rect=Rect2(p-size*.5-Vector2(k*5.,0),size)
  h.draw_texture_rect_region(b.costume_sheet(a),rect,region,Color(.87,.78,1.,alpha*(.21 if k else .71)))
 for i in 14:
  var v=fposmod(i*.618+b.elapsed*.69,1.)
  var q=p+Vector2(25.*sin(i*2.4+v),49.-v*114.)
  h.draw_circle(q,1.8,Color(.96,.83,1.,alpha*sin(PI*v)),true,-1,true)

func pair(b,h,f,t):
 var bird=b.lights.phoenix
 bird.prepare(b)
 var goal=b.lights.treasures.middle(f)
 var dt=t-f.hits[0]
 var u=clampf((dt+59.)/59.,0.,1.)
 var source=b.body_foot(f.actor)-Vector2(44,54)
 var peak=Vector2(625.,183.)
 var p=source.bezier_interpolate(source+Vector2(-63,-41),peak,goal,u)
 var v=source.bezier_derivative(source+Vector2(-63,-41),peak,goal,u)
 if dt>0.:p+=v.normalized()*dt*20.
 var alpha=smoothstep(-67.,-46.,dt)*(1.-smoothstep(0.,10.,dt))
 if alpha>.001:
  var pitch=(-v).angle()-.28
  var col=[0,1,2,3,2,1][int(t/3.)%6]
  for j in 14:
   var q=p+Vector2(13.*j,29.*sin(t*.32+j)).rotated(pitch)
   bird.fire(h,q,t+j,96.-j*3.,alpha*(1.-j/14.))
  bird.sprite(h,bird.birds[col],p,.71,pitch,alpha*.93)
 for j in f.contacts[0]:
  var hit=f.points[j][0]
  if dt>=0. and dt<18.:
   bird.fire(h,hit,t,175.,1.-dt/18.)
   b.lights.iaido.flash(h,hit,Color("ff9034"),117.,1.-dt/18.)

func draw(b,h,f,t):
 if f.pair:
  pair(b,h,f,t)
  return
 var home=b.body_foot(f.actor)
 var first=f.hits[0]
 var last=f.hits[-1]
 var fade=1.-smoothstep(last,f.end-f.start,t)
 var fx=b.lights.iaido
 var points=f.points
 match f.id:
  314:
   var age=t-first
   if age< -10.:crouch(b,h,f,home,t/(first-10.))
   elif age<11.:
    for j in points.size():
     var at=b.body_foot(f.targets[j])-Vector2(74.-smoothstep(-9.,1.,age)*17.,0)
     if age< -7.:body(b,h,f,at,2)
     else:swing(b,h,f,at,[4,3],[-3.,5.],age)
   else:
    var close=clampf((age-11.)/(last-first-11.),.001,1.)
    body(b,h,f,home,1,-1. if t<last+13. else 1.,0.,1.,close)
    burst(h,home-Vector2(0,53),LILAC,74.,1.-smoothstep(11.,17.,age))
   for j in points.size():
    var q=points[j][0]
    # Slash one breaks on the damage frame. The return cut is drawn
    # before the teleport, and stays intact until the sheath clicks.
    if age<0.:
     cut(fx,h,q,-.69,LILAC,age+5.,118.,-11.,0.,false)
    elif j in f.contacts[0]:
     flower(h,q,age,45.)
     scatter(h,q,-.69,LILAC,age)
     burst(h,q,LILAC,107.,1.-smoothstep(0.,5.,age))
    if age>=1. and t<last:
     cut(fx,h,q,.71,ROSE,age-3.,121.,7.,last-first,false)
    if j in f.contacts[1] and t>=last:
     flower(h,q,t-last,69.)
     scatter(h,q,.71,ROSE,t-last)
     burst(h,q,ROSE,140.,fade)
  315:
   if t<first-4.:
    var guard=crouch(b,h,f,home,t/(first-4.))
    burst(h,guard,ROSE,42.,smoothstep(first-22.,first-9.,t))
   elif t>=last+5.:
    var sheath=clampf((t-last-5.)/11.,.001,1.)
    body(b,h,f,home,1,1.,.13*(1.-sheath),1.,sheath)
    burst(h,home+Vector2(4,-42),ROSE,56.,1.-smoothstep(last+5.,last+12.,t))
   else:
    var i=0
    while i+1<f.hits.size() and t>=f.hits[i+1]-2.:i+=1
    var age=t-f.hits[i]
    var d=Vector2.from_angle(i*2.38)
    var q=b.body_foot(f.targets[0])+d*Vector2(78.,51.)
    if i==8:q=b.body_foot(f.targets[0])+Vector2(94.-188.*smoothstep(-2.,4.,age),0.)
    var face=-1. if q.x>b.body_foot(f.targets[0]).x or i==8 else 1.
    for k in [2,1]:
     body(b,h,f,q-Vector2(face*k*18.,0),2 if age<-.7 else 3,face,.45*d.y*face,.25/k)
    flower(h,q-Vector2(0,50),age*3.,38.)
    swing(b,h,f,q,[[3,4,1][i%3]],[0.],age*1.75,face)
   for i in f.hits.size():
    if 0 in f.contacts[i]:cut(fx,h,points[0][0],i*2.38 if i<8 else .05,ROSE if i%2 else LILAC,t-f.hits[i],91. if i<8 else 154.,sin(i)*35.)
  316:
   var beats=[first-17.,f.hits[3]-17.,f.hits[6]-17.]
   if t<beats[0]-5.:
    var tip=body(b,h,f,home,2)
    var u=smoothstep(0.,31.,t)
    butterfly(h,tip+Vector2(48.*sin(PI*u),-100.*(1.-u)),t,1.-smoothstep(32.,43.,t))
    for k in 9:
     var q=tip-Vector2(7,3)*k
     h.skin.glow(q.x,q.y,23.,Color(ROSE,smoothstep(31.+k,40.+k,t)))
   elif t<last+3.:
    swing(b,h,f,home,[0,1,3],beats,t)
   else:body(b,h,f,home,1)
   for i in f.hits.size():
    var age=t-f.hits[i]
    var launch=beats[int(i/3)]
    if t<launch or age>11.:continue
    for j in points.size():
     var q=points[j][0]
     var start=home+Vector2(74,-51)
     var dir=(q-start).angle()+[0.,-.13,.13,-1.38,-1.5,-1.68,-.91,-.71,-.58][i]
     if age<0.:
      var u=(t-launch)/(f.hits[i]-launch)
      var bend=Vector2.from_angle(dir+PI/2.)*(i%3-1)*82.
      var p=start.lerp(q,u)+bend*sin(PI*u)
      for step in 5:
       var v=maxf(0.,u-step*.031)
       var tail=start.lerp(q,v)+bend*sin(PI*v)
       h.skin.glow(tail.x,tail.y,30.-step*3.,Color(ROSE if i%2 else LILAC,.48-step*.08))
      var tint=ROSE if i%2 else LILAC
      var axis=dir+PI/2.
      for k in 4:
       var v=maxf(0.,u-k*.019)
       var at=start.lerp(q,v)+bend*sin(PI*v)
       var span=(36.+32.*v)*(1.-.1*k)
       var trail=PackedVector2Array()
       for m in 21:
        var x=m*.1-1.
        trail.append(at+Vector2(x*span,29.*x*x).rotated(axis))
       h.draw_polyline(trail,Color(tint,.15-.03*k),10.-k,true)
       if k==0:h.draw_polyline(trail,Color(tint.lightened(.65),.91),2.,true)
      butterfly(h,p,t+i*2.,.37+.16*sin(PI*u))
     elif j in f.contacts[i]:cut(fx,h,q,dir+PI/2.,ROSE if i%2 else LILAC,age,68.,29.)
  317:
   # Keep the extended chant in the hand-raised pose before the blossom release.
   t-=clampf(t-18.,0.,32.)
   last-=32.
   var tip=body(b,h,f,home,2 if t<26. else 3,1.,-.17*(1.-smoothstep(19.,26.,t)),1.,0.,t>=26.)
   if t<26.:return
   burst(h,tip,ROSE,127.,1.-smoothstep(26.,40.,t))
   for i in 9:
    var dir=Vector2.from_angle(t*.046+i*TAU/9.)
    var circle=tip+dir*Vector2(99.,29.)*smoothstep(26.,58.,t)*fade
    butterfly(h,circle,t+i,.34*fade)
   for i in 145:
    var seed_data=f.petals[i]
    var duration=50.+seed_data[3]*3.
    var u=clampf((t-26.-fposmod(seed_data[0].x, last-26.-duration))/duration,0.,1.)
    if u<=0. or u>=1.:continue
    var path=[]
    for k in 10:
     var v=maxf(0.,u-(9-k)*.006)
     var angle=seed_data[2]+v*v*(9.+seed_data[3])
     path.append(tip+Vector2(cos(angle)*(211.+seed_data[3]*89.),-390.-seed_data[3]*24.+sin(angle)*152.)*(1.-v))
    var shine=smoothstep(.34,.69,u)
    petal(h,path[-1],i+t*.13,seed_data[3]+2.,(1.-shine)*smoothstep(0.,.11,u))
    b.lights.treasures.plume(h,path,4.,ROSE,shine)
   h.skin.glow(tip.x,tip.y,90.,Color(ROSE,smoothstep(82.,175.,t)*fade))
   burst(h,tip,ROSE,124.,smoothstep(last-5.,last,t)*fade)
  318:
   var away=t>=first-3. and t<f.hits[7]+5.
   var flow=smoothstep(0.,29.,t)*fade
   for j in points.size():
    var pull=smoothstep(j*3.,45.+j*3.,t)*(1.-smoothstep(last+5.,f.end-f.start,t))
    var q=points[j][0]-Vector2(98.*pull,8.*pull+18.*sin(PI*pull))
    for k in 12:
     var v=fposmod(k*.618+t*.028,1.)
     var w=points[j][0].lerp(q,v)+Vector2(0,15.*sin(PI*v)*sin(k+t*.14))
     h.skin.glow(w.x,w.y,18.,Color(LILAC,flow*sin(PI*v)*.4))
    spirit(b,h,f.targets[j],q,flow)
    for i in 8:
     var at=q+Vector2.from_angle(i*2.4)*Vector2(24.,39.)
     var age=t-f.hits[i]
     if age>=0. and t<f.hits[i+8]:
      petal(h,at+Vector2(0,minf(17.,age*.45)-17.),i+age*.08,7.,flow)
     if j in f.contacts[i]:cut(fx,h,q,i*2.4,ROSE,age,77.,23.)
     var bloom=t-f.hits[i+8]
     flower(h,at,bloom,37.)
     if j in f.contacts[i+8]:cut(fx,h,q,-i*2.4,LILAC,bloom,99.,-31.)
   if away:
    var i=clampi(int((t-first+2.)/4.),0,7)
    var q=points[i%points.size()][0]-Vector2(98,-42)
    var side=1. if i%2==0 else -1.
    swing(b,h,f,q-Vector2(64.*side,0),[3 if i%2==0 else 4],[0.],(t-f.hits[i])*2.,side)
   elif t>=f.hits[7]+5.:
    var back=f.hits[7]+5.
    var sheath=smoothstep(back+5.,f.hits[8]-10.,t)
    if t<back+5.:
     body(b,h,f,home,3,-1.)
    else:
     body(b,h,f,home,1,-1. if t<last+17. else 1.,0.,1.,maxf(.01,sheath) if t<last+17. else 0.)
    burst(h,home-Vector2(0,50),ROSE,88.,1.-smoothstep(back,back+9.,t))
    if t>=f.hits[8]-10.:burst(h,home+Vector2(4,-43),LILAC,46.,1.-smoothstep(f.hits[8]-10.,f.hits[8]-3.,t))
   else:
    var tip=body(b,h,f,home,1 if t<20. else 2)
    if t>=20. and t<first:
     for i in 52:
      var a=i*2.4+t*.18
      var q=tip-Vector2(64,27)*fposmod(i*.613+t*.014,1.)+Vector2(16.*cos(a),28.*sin(a))
      petal(h,q,a,5.,smoothstep(20.,40.,t))
  319:
   var q=points[0][0]
   var ghost=q-Vector2(101,0)
   var rise=smoothstep(0.,first,t)
   var gather=smoothstep(f.hits[4],last,t)
   var shatter=smoothstep(last,last+33.,t)
   var soul=q.lerp(ghost,rise*(1.-gather))-Vector2(0,16.*sin(PI*rise))
   spirit(b,h,f.targets[0],soul,rise*(1.-shatter))
   var tip=home+Vector2(42,-87)
   if t>=f.hits[4]+7.:
    var closure=smoothstep(f.hits[4]+7.,last-5.,t)
    body(b,h,f,home,1,1.,0.,1.,maxf(.01,closure))
    burst(h,home+Vector2(4,-42),ROSE,37.,smoothstep(last-9.,last-5.,t)*(1.-smoothstep(last-5.,last+3.,t)))
   elif t<first-5.:body(b,h,f,home,2)
   else:swing(b,h,f,home,[0,1,4,2,3],f.hits.slice(0,5),t)
   for i in 18:
    var a=i*TAU/18.+t*.036
    var u=smoothstep(7.+i*2.,first+56.+i*2.,t)
    var d=Vector2.from_angle(a)
    var p=tip.lerp(soul+d*Vector2(141,123)*(1.-gather),u)
    if u>.9:petal(h,p-d*19.,a+t*.09,6.,rise*(1.-gather))
    butterfly(h,p,t+i,(.4+.23*sin(a*3.))*rise*(1.-gather))
   for i in 5:
    var age=t-f.hits[i]
    var angle=i*TAU/5.-PI*.5
    var p=soul+Vector2.from_angle(angle)*104.*(1.-gather)
    if age>=0.:
     flower(h,p,age,55.)
     for k in 5:
      var direction=angle+k*TAU/5.
      petal(h,p+Vector2.from_angle(direction)*14.*(1.-gather),direction,16.*(1.-gather),.84)
     h.draw_circle(p,3.*(1.-gather),Color("ffe3a8"),true,-1,true)
     cut(fx,h,soul,[-.72,.74,-.16,1.43,.27][i],LILAC if i%2 else ROSE,age,105.,(i-2)*6.,last-f.hits[i]-7.)
   if t>=last:
    if f.contacts.any(func(group):return 0 in group):
     cut(fx,h,q,-.66,ROSE,t-last,225.,-42.,7.)
     burst(h,q,ROSE,222.,1.-shatter)
    for i in 120:
     var d=Vector2.from_angle(i*2.4)
     var p=q+d*(65.+i%11*32.)*shatter+Vector2(0,shatter*shatter*97.)
     petal(h,p,i+t*.18,4.+i%8,(1.-shatter))

extends RefCounted
# Face, gripping hand, and tip in local pixels per 100 px of stature.
# Each costume retains its own anchors and each planted sole stays pinned.
const JOINTS={
 3:{0:[-6,-61,0,-34,-13,-35],15:[-4,-67,-1,-48,-13,-46]},
 4:{0:[-5,-63,-13,-39,-26,-56],1:[-5,-70,-23,-85,-31,-103],2:[-1,-66,-28,-61,-40,-79],3:[-6,-62,-28,-53,-49,-56],4:[-5,-65,-13,-40,-22,-54],5:[-4,-73,-19,-48,-24,-63],6:[-5,-70,-19,-51,-30,-70],7:[-4,-71,-27,-87,-13,-98]},
 5:{0:[-7,-59,-3,-33,-14,-38],1:[-12,-52,-5,-28,-21,-33],2:[-19,-46,-8,-25,-27,-30],3:[-14,-49,-19,-32,-42,-36],12:[-6,-60,-7,-34,-18,-39],13:[-6,-59,-7,-34,-18,-39]},
 6:{0:[-2,-66,-18.75,-35.6,-68,-14.4],1:[0,-66,-18.2,-63.3,-45,-117],7:[-9,-62,12.2,-76.4,51,-118],8:[-16,-52,-38.3,-45.9,-104,-46]},
 7:{0:[-2,-61,-10,-33,-37,-28],1:[3,-61,-13,-47,-31,-69],7:[-9,-51,-15,-30,-38,-31],8:[-18,-51,-34,-37,-71,-39]},
 8:{0:[0,-62,0,-37,-34,-37],1:[3,-67,-12,-56,-37,-84],2:[-4,-52,-10,-40,-44,-44],7:[-1,-59,-10,-44,-47,-47],8:[-9,-59,-19,-45,-69,-47]},
 10:{0:[-4,-67,-20,-36,-35,-24],1:[2,-67,-18,-60,-23,-82],2:[-7,-58,-20,-49,-36,-55],7:[-2,-68,-21,-54,-39,-61],8:[-2,-68,-20,-54,-55,-61]}
}
# Left/right sole centers. Keep the ground fixed while the stance opens.
const SOLES={
 3:{0:Vector2(-10,10),15:Vector2(-13,15)},
 4:{0:Vector2(-5,5),1:Vector2(-3,2),2:Vector2(-2,4),3:Vector2(-4,2),4:Vector2(-4,4),5:Vector2(-8,-2),6:Vector2(-3,2),7:Vector2(-3,2)},
 5:{0:Vector2(-6,5),1:Vector2(-14,20),2:Vector2(-21,28),3:Vector2(-22,24),12:Vector2(-6,5),13:Vector2(-6,5)},
 6:{0:Vector2(-15,15),1:Vector2(-15,15),7:Vector2(-24,24),8:Vector2(-29,31)},
 7:{0:Vector2(-13,12),1:Vector2(-13,12),7:Vector2(-21,23),8:Vector2(-26,29)},
 8:{0:Vector2(-13,17),1:Vector2(-13,16),2:Vector2(-18,19),7:Vector2(-20,21),8:Vector2(-22,20)},
 10:{0:Vector2(-10,13),1:Vector2(-11,12),2:Vector2(-26,26),7:Vector2(-16,13),8:Vector2(-17,15)}
}
var meshes={}
func joints(id,pose):
 var p=JOINTS[id][pose]
 return [Vector2(p[0],p[1]),Vector2(p[2],p[3]),Vector2(p[4],p[5]),SOLES[id][pose]]

func sample(id,keys,t):
 var key=keys[0][1]
 for i in range(1,keys.size()):
  var next=keys[i]
  if t<next[0]-next[2]:break
  if t<next[0]:
   var u=smoothstep(next[0]-next[2],next[0],t)
   return [key,next[1],u]
  key=next[1]
 return [key,key,0.]

func anchors(id,span):
 var a=joints(id,span[0])
 if span[0]==span[1]:return a
 var b=joints(id,span[1])
 var u=span[2]
 var head=a[0].lerp(b[0],u)
 var hand=a[1].lerp(b[1],u)
 if id==6 and 7 in [span[0],span[1]]:
  hand.y-=10.*sin(PI*u)
 var shaft=(a[2]-a[1]).slerp(b[2]-b[1],u)
 return [head,hand,hand+shaft,a[3].lerp(b[3],u)]

func tip(id,span,foot,height):
 var marks=anchors(id,span)
 if id==6:return foot+(marks[1]+(marks[2]-marks[1]).normalized()*61.)*(height*.01)
 return foot+marks[2]*(height*.01)

# Isolate the straight edge from the supplied atlas once. The guard and
# hands remain on the character. No mesh vertices ever touch the blade.
var unarmed={}
var sword
func separate(b,pose):
 if unarmed.has(pose):return unarmed[pose]
 if sword==null:
  var raw=b.chapter_art.sample(6,8,Vector2.ZERO,100.)[0].get_image()
  var piece=raw.get_region(Rect2i(0,94,230,60))
  piece.generate_mipmaps()
  sword=ImageTexture.create_from_image(piece)
 var item=b.chapter_art.sample(6,pose,Vector2.ZERO,100.)
 var im=item[0].get_image()
 var guard={0:Vector2(184,214),1:Vector2(101,201),7:Vector2(158,156),8:Vector2(244,135)}[pose]
 var end={0:Vector2(0,294),1:Vector2(1,0),7:Vector2(304,0),8:Vector2(0,135)}[pose]
 var axis=(end-guard).normalized()
 for y in im.get_height():
  for x in im.get_width():
   var rel=Vector2(x,y)-guard
   var dist=rel.dot(axis)
   if dist<1.:continue
   if absf(rel.cross(axis))<(17. if dist<24. else 46. if pose in [7,8] else 21.):im.set_pixel(x,y,Color.TRANSPARENT)
 im.generate_mipmaps()
 unarmed[pose]=[ImageTexture.create_from_image(im),item[1]]
 return unarmed[pose]

func draw_sword(h,tr,span):
 var marks=anchors(6,span)
 var dir=(marks[2]-marks[1]).normalized()
 h.draw_set_transform_matrix(tr*Transform2D((-dir).angle(),marks[1]))
 h.draw_texture_rect(sword,Rect2(-61.,-41.*62./230.,62.,60.*62./230.),false)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

func body(b,id,pose):
 if id==6:return separate(b,pose)
 if id>=6:return b.chapter_art.sample(id,pose,Vector2.ZERO,100.)
 var d
 if id==5:d=b.drawings.Q.blade(pose,100.,false)
 elif id==3 and pose==0:d=b.drawings.frame(3,0,100.)
 else:d=b.drawings.Q.spell(pose,100.,false)
 return [d[0],Rect2(-d[1]*Vector2(d[2],1.),d[1])]

# Bind the sleeve near the grip. The rigid weapon pivots about the wrist,
# while the head has its own translation and the skirt tapers to zero motion.
func skin(id,rect,src,dst,wind=0.,lift=Vector2.ZERO):
 var points=PackedVector2Array()
 var uv=PackedVector2Array()
 var indices=PackedInt32Array()
 var arm=src[2]-src[1]
 var new_arm=dst[2]-dst[1]
 var rotation=0. if id==6 else arm.angle_to(new_arm)
 var n=22
 for y in n+1:
  for x in n+1:
   var coord=Vector2(x,y)/float(n)
   var p=rect.position+coord*rect.size
   var offset=p-src[1]
   var u=clampf(offset.dot(arm)/arm.length_squared(),0.,1.)
   var distance=offset.distance_to(arm*u)
   var head=1.-smoothstep(12.,26.,p.distance_to(src[0]))
   var width=5. if id==6 else 10.
   var held=(1.-smoothstep(width,width+12.,distance))*(1.-head)
   if id==6:
    held=maxf(held,1.-smoothstep(5.,16.,offset.length()))
   var neck=smoothstep(11.,absf(src[0].y),-p.y)
   var torso=p+(dst[0]-src[0])*maxf(head,neck)
   var grip=dst[1]+offset.rotated(rotation)
   var v=torso.lerp(grip,held)
   if id in [6,7,8,10]:
    var trail=smoothstep(7.,24.,p.x)*(1.-smoothstep(18.,50.,absf(p.y+39.)))*(1.-held)*(1.-head)
    v.x-=trail*(dst[0].x-src[0].x)*.49
    v.y-=trail*(dst[1].y-src[1].y)*.12
   if wind!=0.:
    var hem=smoothstep(4.,17.,-p.y)*(1.-smoothstep(18.,36.,-p.y))*smoothstep(6.,21.,absf(p.x))
    v+=Vector2(signf(p.x)*4.,-3.)*hem*wind
   var reach=clampf((p.x-src[3].x)/maxf(1.,src[3].y-src[3].x),0.,1.)
   var soles=dst[3]-src[3]
   var grounded=p+Vector2(lerpf(soles.x,soles.y,reach),-lerpf(lift.x,lift.y,reach))
   points.append(grounded.lerp(v,smoothstep(4.,29.,-p.y)))
   uv.append(coord)
   var k=points.size()-1
   if x and y:indices.append_array(PackedInt32Array([k-n-2,k-1,k,k-n-2,k,k-n-1]))
 var surface=[]
 surface.resize(Mesh.ARRAY_MAX)
 surface[Mesh.ARRAY_VERTEX]=points
 surface[Mesh.ARRAY_TEX_UV]=uv
 surface[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
 return mesh

func draw(b,h,id,span,foot,height,rot=0.,face=1.):
 var tr=Transform2D(rot,Vector2(face,1.)*(height*.01),0.,foot)
 var u=span[2]
 if span[0]==span[1] or u<.01 or u>.99:
  var item=body(b,id,span[0] if u<.5 else span[1])
  h.draw_set_transform_matrix(tr)
  h.draw_texture_rect(item[0],item[1],false)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  if id==6:draw_sword(h,tr,span)
  return
 # Quantize the easing parameter only for mesh reuse, not the foot trajectory.
 var slot=roundi(u*24.)
 var dst=anchors(id,[span[0],span[1],slot/24.])
 # Use exactly one source silhouette. The interpolated grip, head and
 # weapon axes are common on both sides of the handoff.
 var layer=int(u>=.5)
 var pose=span[layer]
 var item=body(b,id,pose)
 var key=Vector4i(id,span[0]*100+span[1],slot,layer)
 if not meshes.has(key):
  if meshes.size()>=160:meshes.erase(meshes.keys()[0])
  meshes[key]=skin(id,item[1],joints(id,pose),dst)
 h.draw_mesh(meshes[key],item[0],tr,Color.WHITE)
 if id==6:draw_sword(h,tr,span)

# Read the clock in seconds so anticipation, grip follow-through and
# secondary recoil stay consistent when the old frame spacing varies.
var live_meshes=[]
func perform(b,h,f,t,span,foot,height,rot=0.):
 var id=int(f.actor.id)
 var seconds=b.SCORE.at(f.beat_clock,t)/40.
 var length=f.beat_clock[-1]/40.
 var envelope=smoothstep(0.,.24,seconds)*smoothstep(0.,.24,length-seconds)
 var draw_back=0.
 var thrust=0.
 var follow=0.
 var load=smoothstep(0.,maxf(.2,f.beats[0]-.14),seconds)*(1.-smoothstep(f.beats[0]-.13,f.beats[0]+.03,seconds))
 for beat in f.beats:
  var age=seconds-beat
  draw_back=maxf(draw_back,1.-smoothstep(0.,.23,absf(age+.19)))
  thrust=maxf(thrust,1.-smoothstep(0.,.165,absf(age+.016)))
  follow=maxf(follow,1.-smoothstep(0.,.24,absf(age-.14)))
 var marks=anchors(id,span)
 var head=Vector2.ZERO
 var hand=Vector2.ZERO
 var spin=0.
 var breath=sin(seconds*4.8)
 var balance=0.
 match id:
  6:
   head=Vector2(3.*draw_back-5.*thrust,3.*draw_back+3.*thrust)
   hand=Vector2(5.*draw_back-6.*thrust,-4.*draw_back+2.*follow)
   spin=.19*draw_back-.17*thrust-.09*follow
   balance=3.*thrust
  7:
   head=Vector2(3.*load-4.*thrust,2.*breath-3.*load)
   hand=Vector2(3.*load-8.*thrust,4.*breath-7.*load+3.*follow)
   spin=.14*breath-.18*thrust
  8:
   head=Vector2(-3.*load+4.*follow,3.*draw_back+2.*thrust)
   hand=Vector2(-3.*load+5.*thrust,2.*breath-3.*thrust)
   spin=.11*thrust-.06*follow
   balance=2.*draw_back
  10:
   head=Vector2(-2.*load+3.*follow,1.6*breath+2.*draw_back)
   hand=Vector2(-3.*draw_back+6.*thrust,1.5*breath-4.*thrust)
   spin=.21*thrust-.09*follow
   balance=2.*follow
 if f.friendly:
  head*=.69
  hand=hand*.65+Vector2(0.,-3.*load)
  spin*=.6
 if f.id==76:
  var drive=smoothstep(f.beats[0]-.52,f.beats[0],seconds)
  hand=Vector2(-7.*drive,1.5*breath)
  spin=0.
 var lever=marks[2]-marks[1]
 marks[0]+=head*envelope
 marks[1]+=hand*envelope
 marks[2]=marks[1]+lever.rotated(spin*envelope)
 marks[3]+=Vector2(-balance,balance)*envelope
 var pose=span[0] if span[2]<.5 else span[1]
 var item=body(b,id,pose)
 var lift=Vector2.ZERO
 if f.id==71:
  for i in f.hits.size():
   var u=clampf((t-f.hits[i]+9.)/6.,0.,1.)
   lift[i%2]+=8.*sin(PI*u)
  lift.y+=7.*sin(PI*clampf((t-f.hits[-1]-4.)/maxf(1.,f.end-f.start-f.hits[-1]-4.),0.,1.))
 var mesh=skin(id,item[1],joints(id,pose),marks,envelope*(.72+.32*sin(seconds*11.)) if f.friendly else 0.,lift)
 live_meshes.append(mesh)
 if live_meshes.size()>5:live_meshes.pop_front()
 var tr=Transform2D(rot,Vector2.ONE*(height*.01),0.,foot)
 h.draw_mesh(mesh,item[0],tr,Color.WHITE)
 if id==6:
  var axis=(marks[2]-marks[1]).normalized()
  h.draw_set_transform_matrix(tr*Transform2D((-axis).angle(),marks[1]))
  h.draw_texture_rect(sword,Rect2(-61.,-41.*62./230.,62.,60.*62./230.),false)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
  return tr*(marks[1]+axis*61.)
 return tr*marks[2]

# Wind-up pose, blade angle before/after, reach, lift, cut across the target.
# All distances are normalized to 100 units of body height.
const STRIKES=[
 [1,.22,-.13,22.,0.,PI],         # horizontal draw
 [7,1.88,-.88,12.,13.,PI*.5],    # overhead
 [8,-1.12,1.24,16.,21.,-2.05],   # rising cut
 [1,.44,.32,43.,3.,-2.82],       # thrust toward the far shoulder
 [1,.08,-.19,29.,0.,.04],
 [8,-.94,1.42,18.,14.,-1.26],
 [7,1.92,-.83,17.,26.,1.26],
 [8,-.42,-.29,39.,2.,2.85],
 [7,2.09,-1.04,22.,35.,PI*.5]]
var stride=preload("res://scripts/sword_stride.gd").new()
func combination(b,h,f,t,fx):
 var sec=b.SCORE.at(f.beat_clock,t)/40.
 var home=b.body_foot(f.actor)
 var size=b.body_height(f.actor)
 var end=f.beat_clock[-1]/40.
 var target=b.body_foot(f.victims[0])
 var focus=target-Vector2(0,b.body_height(f.victims[0])*.49)
 var stance=target+Vector2(size*.95,0)
 var arrival=f.beats[0]-.53
 var leave=f.beats[-1]+.34
 if sec<arrival:
  stride.draw(b,h,home,stance,size,sec/arrival,false)
  return
 if sec>leave:
  stride.draw(b,h,stance,home,size,(sec-leave)/(end-leave),true)
  return
 var keys=[[arrival,0]]
 var shift=Vector2.ZERO
 var tilt=0.
 var axis=Vector2.ZERO
 var blend=0.
 var hand=Vector2.ZERO
 for i in f.beats.size():
  var move=STRIKES[i]
  var hit=f.beats[i]
  var prev=f.beats[i-1] if i else .31
  var next=f.beats[i+1] if i+1<f.beats.size() else end
  var wind=minf(.33,(hit-prev)*.58)
  var follow=minf(.23,(next-hit)*.39)
  keys.append([hit-wind,move[0],minf(.22,hit-wind-keys[-1][0])])
  keys.append([hit,8,wind])
  var dt=sec-hit
  if dt< -wind-.11 or dt>follow+.1:continue
  var u=smoothstep(-wind,0.,dt)
  var v=smoothstep(0.,follow,dt)
  var weight=smoothstep(-wind-.11,-wind,dt)*(1.-smoothstep(follow,follow+.1,dt))
  var jab=i in [3,7]
  var rise=i in [2,5]
  var chop=i in [1,6,8]
  var impact_angle=[.08,-.24,.33,.39,-.08,.46,-.32,-.23,-.42][i]
  var sweep_u=clampf((dt+wind)/(wind+follow),0.,1.)
  var angle=lerpf(move[1],impact_angle,u) if dt<0. else lerpf(impact_angle,move[2],v)
  if not jab:
   var pivot=wind/(wind+follow)
   var correction=impact_angle-lerpf(move[1],move[2],pivot)
   angle=lerpf(move[1],move[2],sweep_u)+correction*sin(PI*sweep_u)/sin(PI*pivot)
  var reach=u*(1.-v*.82)
  var lift=v if rise else (1.-.55*u-.45*v if chop else 0.)
  shift+=Vector2(11.*(1.-u)-move[3]*reach,-move[4]*lift+v*4.)*weight
  var drive=[-.075,-.19,.14,-.12,.045,.11,-.2,-.21,-.26][i]
  tilt+=weight*(.105*(1.-u)+reach*drive)
  if rise:shift.y+=10.*(1.-v)*weight
  if i==4:shift.y+=9.*u*weight
  var travel=Vector2(-9.*reach if jab else -4.*reach,0.)
  if rise:travel.y=lerpf(11.,-12.,u*.54+v*.46)
  elif chop:travel.y=lerpf(-8.,10.,.55*u+.45*v)
  elif not jab:travel.y=5.*sin((u+v)*PI)
  hand+=travel*weight
  axis+=Vector2.LEFT.rotated(angle)*weight
  blend+=weight
  if dt>=-.055 and dt<.23:
   fx.edge(h,focus,dt*60.,move[5],112. if i==8 else 87.,0. if jab else (-19. if rise else 14.),f.tone,0.)
   if dt>=0. and not f.contacts[i].is_empty():fx.glint(h,focus,32.,fx.GOLD,1.-dt/.23,move[5])
 keys.append([leave,0,.21])
 var span=sample(6,keys,sec)
 var marks=anchors(6,span)
 var heading=(marks[2]-marks[1]).normalized()
 if axis.length_squared()>.001:heading=heading.slerp(axis.normalized(),minf(1.,blend))
 marks[1]+=hand
 marks[2]=marks[1]+heading*61.
 marks[0]+=Vector2(shift.x*.12,tilt*12.)
 var pose=span[0] if span[2]<.5 else span[1]
 var item=body(b,6,pose)
 var mesh=skin(6,item[1],joints(6,pose),marks)
 live_meshes.append(mesh)
 if live_meshes.size()>5:live_meshes.pop_front()
 var tr=Transform2D(tilt,Vector2.ONE*size*.01,0.,stance+shift*size*.01)
 var point=tr*marks[2]
 var grip=tr*marks[1]
 # Sample the actual displaced tip and grip, including the lunge.
 var trail=f.get("blade_trail",[])
 if trail.size()>0 and (sec<=trail[-1][0] or sec-trail[-1][0]>.085):trail.clear()
 trail.append([sec,grip,point])
 while trail.size()>1 and sec-trail[0][0]>.115:trail.pop_front()
 f.blade_trail=trail
 if sec<leave-.15:
  for k in range(1,trail.size()):
   var a=1.-(sec-trail[k-1][0])/.12
   var r=trail[k-1]
   var q=trail[k]
   var from=r[1].lerp(r[2],.47)
   var to=q[1].lerp(q[2],.47)
   var tint=Color("ffae54",a*.36)
   for tri in [[from,r[2],q[2]],[from,q[2],to]]:
    if absf((tri[1]-tri[0]).cross(tri[2]-tri[0]))>.1:h.draw_colored_polygon(PackedVector2Array(tri),tint)
   h.draw_line(r[2],q[2],Color("fff1ae",a),2.,true)
 h.draw_mesh(mesh,item[0],tr,Color.WHITE)
 h.draw_set_transform_matrix(tr*Transform2D((-heading).angle(),marks[1]))
 h.draw_texture_rect(sword,Rect2(-61.,-41.*62./230.,62.,60.*62./230.),false)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 f.live_tip=tr*marks[2]

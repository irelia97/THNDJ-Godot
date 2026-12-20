extends RefCounted
# Frame 0 in the original 640 x 544 battle atlas. Draw articulated pieces
# directly from that texture so the grip, face and clothing stay together.
const ORIGIN=Vector2(159,168)
const HIP=Vector2(412,395)
const FOOT=Vector2(412,514)

func piece(h,tex,outline,transform):
 var points=PackedVector2Array()
 var uv=PackedVector2Array()
 for p in outline:
  points.append(transform*p)
  uv.append((p-ORIGIN)/tex.get_size())
 h.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,tex)

func hinge(a,b,p,q):
 var src=b-a
 var dst=q-p
 var basis=Transform2D(dst.angle(),Vector2(dst.length()/src.length(),1.),0.,p)
 return basis*Transform2D(-src.angle(),Vector2.ZERO)*Transform2D(0.,-a)

func leg(h,tex,near,hip,ankle,flex,roll):
 var v=ankle-hip
 var mid=hip+.35*v
 var knee=mid+Vector2(-1.,0.)*(5.+flex*22.)
 var at=Vector2(392,424) if near else Vector2(438,425)
 var heel=Vector2(377,481) if near else Vector2(461,481)
 var upper=Vector2(398,399) if near else Vector2(428,399)
 # The boot stays rigid around the ankle. The thigh and calf overlap
 # at the knee rather than stretching the toe to follow the hip.
 var thigh=hinge(upper,at,hip,knee)
 var shin=hinge(at,heel,knee,ankle)
 var shoe=Transform2D(roll,ankle)*Transform2D(0.,-heel)
 if near:
  piece(h,tex,[Vector2(384,400),Vector2(412,404),Vector2(402,427),Vector2(377,427)],thigh)
  piece(h,tex,[Vector2(381,416),Vector2(405,422),Vector2(396,451),Vector2(386,484),Vector2(364,484),Vector2(371,453)],shin)
  piece(h,tex,[Vector2(365,473),Vector2(387,476),Vector2(390,505),Vector2(376,506),Vector2(365,514),Vector2(340,512),Vector2(338,489),Vector2(359,483)],shoe)
 else:
  piece(h,tex,[Vector2(416,402),Vector2(441,404),Vector2(453,425),Vector2(430,430)],thigh)
  piece(h,tex,[Vector2(426,427),Vector2(448,422),Vector2(463,454),Vector2(471,484),Vector2(450,485),Vector2(440,456)],shin)
  piece(h,tex,[Vector2(449,476),Vector2(470,474),Vector2(491,499),Vector2(487,514),Vector2(452,514)],shoe)

func torso(h,tex,hip,lean,sway):
 var tr=Transform2D(lean,hip)*Transform2D(0.,-HIP)
 # Above the sash the free arm, sword hand and hair have separate
 # follow-through. Keep the whole blade rigid in the gripping hand.
 var uv=PackedVector2Array()
 var points=PackedVector2Array()
 var idx=PackedInt32Array()
 var grip=Vector2(355,379)
 var wrist=Transform2D(-lean*.96,grip+Vector2(8.,-5.)*sway)*Transform2D(0.,-grip)
 var n=30
 for row in 19:
  for col in n+1:
   var p=ORIGIN+Vector2(369.*col/n,236.*row/18.)
   var delta=Vector2.ZERO
   var blade=(1.-smoothstep(355.,388.,p.x))*smoothstep(324.,363.,p.y)
   var free=smoothstep(448.,475.,p.x)*smoothstep(324.,378.,p.y)
   var hair=smoothstep(458.,527.,p.x)*smoothstep(242.,298.,p.y)*(1.-free)
   delta+=Vector2(-7.,9.)*sway*free
   delta+=(wrist*p-p)*blade
   delta+=Vector2(-25.*lean,-12.*sway)*hair
   points.append(tr*(p+delta))
   uv.append((p-ORIGIN)/tex.get_size())
   var k=points.size()-1
   if row and col:idx.append_array(PackedInt32Array([k-n-2,k-1,k,k-n-2,k,k-n-1]))
 RenderingServer.canvas_item_add_triangle_array(h.get_canvas_item(),idx,points,PackedColorArray([Color.WHITE]),uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
 # Keep the rest of the blade registered with the upper texture.
 piece(h,tex,[Vector2(159,404),Vector2(302,404),Vector2(302,476),Vector2(159,476)],tr*wrist)
 var skirt=Transform2D(lean*.5+.055*sway,hip)*Transform2D(0.,-HIP)
 # Spread the centre panel behind both legs and retain the outer trim.
 var strip=[Vector2(404,401),Vector2(418,401),Vector2(439,477),Vector2(388,477)]
 var panel=Transform2D(0.,Vector2(2.45,1.),0.,Vector2(-411*1.45,0.))
 piece(h,tex,strip,skirt*panel)
 piece(h,tex,[Vector2(318,395),Vector2(387,395),Vector2(366,475),Vector2(318,485)],skirt)
 piece(h,tex,[Vector2(429,399),Vector2(514,399),Vector2(518,481),Vector2(467,475)],skirt)
 piece(h,tex,[Vector2(382,396),Vector2(435,396),Vector2(443,405),Vector2(373,405)],skirt)

# Position along the ground is distance-based. The support foot remains
# fixed while the hip passes over it, then swings to the next foothold.
func gait(start,finish,size,u,retreat):
 var distance=start.distance_to(finish)
 var count=clampi(roundi(distance/(size*(1.76 if retreat else .88))),2,4)
 var progress=clampf((u-.12)/.78,0.,1.)
 var travel=progress-sin(TAU*progress)*.068
 var ground=start.lerp(finish,travel)
 var load=sin(PI*clampf(u/.2,0.,1.))
 var settle=sin(PI*clampf((u-.87)/.13,0.,1.))
 var stride=travel*count
 var beat=fposmod(stride,1.)
 var run=smoothstep(0.,.15,u)*(1.-smoothstep(.85,1.,u))
 var hold=minf(.3,26.*count*size*.94/(346.*maxf(distance,1.))*2.)
 var step_delta=(finish-start)*346./(.94*size*count)
 var push=run*sin(PI*clampf((beat-hold*.5)/(1.-hold),0.,1.))
 var shift=Vector2((12.*load-6.*settle)*(-1. if retreat else 1.),22.*load+14.*settle)
 var height=(68. if retreat else 29.)*push*push
 var hip=HIP+shift+Vector2(0,8.*run-height)
 var ankles=[]
 for j in 2:
  var rest=Vector2(377,481) if j==0 else Vector2(461,481)
  var phase=fposmod(stride+j+hold*.5,2.)
  var swing=clampf((phase-hold)/(2.-hold),0.,1.)
  var air=sin(PI*swing)
  var offset=step_delta*(hold*.5-phase)
  if phase>hold:
   offset=step_delta*hold*(smoothstep(.0,1.,swing)-.5)
   offset-=step_delta.normalized()*24.*sin(TAU*swing)
  var foot=Vector2(412.+(-12. if j==0 else 12.),481.-height*.84-42.*air)+offset
  var ankle=rest.lerp(foot,run)
  ankles.append([ankle,run*air+.36*load+.24*settle,run*air*lerpf(-.76,.24,smoothstep(.35,.72,swing))])
 return [ground,hip,ankles,(-.27 if not retreat else .16)*run-.09*load,sin(PI*stride)*run,run,beat]

func draw(b,h,start,finish,size,u,retreat):
 var tex=b.chapter_art.sample(6,0,Vector2.ZERO,100.)[0]
 var state=gait(start,finish,size,u,retreat)
 var ground=state[0]
 var hip=state[1]
 var scale=size*.94/346.
 h.draw_set_transform(ground,0.,Vector2(1.,.19))
 h.draw_circle(Vector2.ZERO,size*.31,Color(.04,.025,.085,.29),true,-1,true)
 h.draw_set_transform_matrix(Transform2D(0.,Vector2.ONE*scale,0.,ground)*Transform2D(0.,-FOOT))
 torso(h,tex,hip,state[3],state[4])
 for i in [1,0]:
  var pose=state[2][i]
  leg(h,tex,i==0,hip+Vector2(-14 if i==0 else 16,5),pose[0],pose[1],pose[2])
 h.draw_set_transform_matrix(Transform2D.IDENTITY)

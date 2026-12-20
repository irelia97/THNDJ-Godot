extends RefCounted

# Clock relative to the original damage cue, at 40 Hz.
const SLAM=-78.
var atlas=[]
func prepare():
 if not atlas.is_empty():return
 var sheet=preload("res://scripts/hd_image.gd").art("res://art/battle/eruption.png")
 for box in [Rect2i(42,0,345,790),Rect2i(443,0,345,790),Rect2i(850,0,345,790),Rect2i(0,920,1254,334)]:
  var tile=sheet.get_region(box)
  tile.fix_alpha_edges()
  tile.generate_mipmaps()
  atlas.append(ImageTexture.create_from_image(tile))

 sheet=preload("res://scripts/hd_image.gd").art("res://art/battle/eruption_magma.png")
 for box in [Rect2i(0,0,604,915),Rect2i(628,0,613,915),Rect2i(54,970,190,264),Rect2i(364,970,190,264),Rect2i(674,970,190,264),Rect2i(998,970,190,264)]:
  var tile=sheet.get_region(box)
  tile.fix_alpha_edges()
  tile.generate_mipmaps()
  atlas.append(ImageTexture.create_from_image(tile))

func perform(b,h,f,home,height):
 prepare()
 var t=b.elapsed*40.-f.start
 var age=t-f.hits[0]
 var d=age-SLAM
 var power=smoothstep(0.,-SLAM+f.hits[0]-12.,t)
 var early=int(f.actor.id)==1
 var palm=home+Vector2(-.09,-.26)*height
 var span=height*.089
 h.draw_set_transform(home,0.,Vector2(1.,.23))
 h.draw_circle(Vector2.ZERO,height*.34,Color("18090d80"))
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 if int(f.actor.id)==3:
  var index=16 if d< -18. else 8 if d< -6. else 9 if d<0. else 23 if age<28. else 11 if age<46. else 0
  b.drawings.draw(h,3,index,home,height)
  if index==23:palm=home+Vector2(-.13,-.045)*height
  elif index==16:
   palm=home+Vector2(-.02,-.54)*height
   span=.04*height
 elif d< -12. or age>=55.:
  var region=b.trial_region(f.actor)
  var size=region.size*(height/region.size.y)
  var box=Rect2(home-Vector2(size.x*.5,height),size)
  h.draw_texture_rect_region(b.costume_sheet(f.actor),box,region)
  b.lights.enhanced(h,f.actor,box,0,b.g.clock)
 else:
  var pose=24 if d< -4. else 31 if age<28. else 7
  var s=b.motion.sprite(b,f.actor,pose,height)
  var pos=home
  if pose==24:
   pos.y-=height*.035*sin(PI*clampf((d+12.)/8.,0.,1.))
   palm=pos+Vector2(-.18,-.65)*height
   span=height*.21
  elif pose==31:
   pos.x-=height*.12
   pos.y-=height*.17*(1.-smoothstep(-4.,0.,d))
   palm=pos+Vector2(-.035,-.025)*height
   span=height*.087
  else:
   pos.x-=height*.085
  b.motion.paint(h,s,pos,Color.WHITE)
 if d<9.:
  for side in [-1,1]:
   var hand=palm+Vector2(side*span,0)
   var fade=1.-smoothstep(0.,9.,d)
   var heat=fade*power
   h.skin.glow(hand.x,hand.y,34.,Color(1,.22,.01,heat))
   var size=Vector2(20.,32.)*(.55+power)
   h.draw_texture_rect(atlas[int(t/3.+side+3)%3],Rect2(hand-size*Vector2(.5,.86),size),false,Color(1,1,1,fade*smoothstep(1.,24.,t)))
   for i in 16:
    var k=fposmod(i*.618+t*(.021+power*.013),1.)
    var a=i*2.4+side*(k+t*.024)
    var q=hand+Vector2.from_angle(a)*Vector2(72.,39.)*(1.-k)
    h.draw_circle(q,(1.+k)*1.5,Color(1,.29+.58*k,.09,sin(PI*k)*fade*smoothstep(0.,12.,t)))
 if d>=0. and d<17.:
  var k=d/17.
  h.skin.glow(palm.x,palm.y,92.,Color(1,.55,.14,1.-k))
  for i in 24:
   var v=Vector2.from_angle(i*2.4)*Vector2(88.,19.)
   var q=palm+v*k-Vector2(0,sin(k*PI)*(i%5)*7.)
   h.draw_circle(q,3.*(1.-k),Color(1,.62,.08,1.-k))

func field(h,f,t,front):
 var age=t-f.hits[0]
 var d=age-SLAM
 if d<0.:return
 prepare()
 var fade=1.-smoothstep(43.,f.end-f.start-f.hits[0],age)
 if not front:
  h.draw_rect(Rect2(0,0,1280,720),Color(1,.48,.16,.19*(1.-smoothstep(0.,6.,d))))
 for index in f.feet.size():
  var p=f.feet[index]
  var heat=smoothstep(12.,44.,d)
  if not front:
   for i in 9:
    var a=i*TAU/9.+index*.8
    var prev=p
    for j in 5:
     var k=clampf((d-3.*j-i%3)/3.,0.,1.)
     if k<=0.:break
     var dir=Vector2.from_angle(a+.55*sin(i*8.+j*3.1))
     var q=prev+dir*Vector2(19.,7.)*k
     h.draw_line(prev,q,Color("280f14",fade),6.-j,true)
     if heat>0.:h.draw_line(prev,q,Color(1,.39,.04,heat*fade),3.-.55*j,true)
     prev=q
   var size=Vector2(201.,63.)*smoothstep(8.,38.,d)
   h.skin.glow(p.x,p.y,91.,Color(1,.22,.01,heat*fade))
   if heat>0.:h.draw_texture_rect(atlas[3],Rect2(p-size*.5,size),false,Color(1,1,1,heat*fade))
   continue
  if heat<=0.:continue
  for i in 23:
   var k=fposmod(i*.618+t*.047,1.)
   var q=p+Vector2(sin(i*2.4+k*.51)*68.,cos(i)*14.-sin(k*PI)*(12.+i%5*6.)*heat)
   h.draw_circle(q,(1.5+i%3)*sin(k*PI),Color(1,.31+k*.57,.045,heat*fade))
  if age>=0.:geyser(h,p,index,age,fade)

func crest(age,index):
 var rise=1.-pow(1.-clampf((age+1.)/12.,0.,1.),2.)
 var fall=clampf((age-11.)/25.,0.,1.)
 return rise*(259.+index*4.)*(1.-fall*fall)

func geyser(h,p,index,age,fade):
 var height=crest(age,index)
 if height>0.:
  var tex=atlas[4+index%2]
  var width=175.+9.*sin(age*.31+index)+26.*smoothstep(5.,36.,age)
  var box=Rect2(p-Vector2(width*.5,height),Vector2(width,height))
  # Reveal the crest above the vent first, then let the column drain back.
  var region=Rect2(Vector2.ZERO,tex.get_size()*Vector2(1.,height/274.))
  h.skin.glow(p.x,p.y-height*.5,124.,Color(1,.22,.01,minf(1.,height/70.)))
  h.draw_texture_rect_region(tex,box,region)
  for side in [-1,1]:
   if age>=11.:break
   var flare=Vector2(89.,minf(114.,height)*(.87+.13*sin(age*.29+side*1.7)))
   var base=p+Vector2(side*width*.28,5.)
   h.draw_texture_rect(atlas[int((age+39.)/4.+side)%3],Rect2(base-flare*Vector2(.5,.955),flare),false,Color(1,.76,.41,.73))
  h.draw_set_transform(p,0.,Vector2(1.,.19))
  h.skin.glow(0.,0.,width*.49,Color(1,.62,.08,1.))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 # The lava separates from the crown at different times. Each drop follows
 # its own parabola to the floor and splashes only at contact.
 const G=.82
 for i in 26:
  var seed_angle=i*2.4+index
  var release=8.+i*.82
  var t=age-release
  if t<0.:break
  var side=1. if i%2 else -1.
  var y0=crest(release,index)*(.71+.1*sin(seed_angle))
  var up=lerpf(3.,-8.,smoothstep(8.,19.,release))+1.5*sin(seed_angle)
  var flight=(up+sqrt(up*up+2.*G*y0))/G
  var vx=side*(.75+1.95*fposmod(i*.327,1.))
  var x0=side*(28.+20.*cos(seed_angle))
  var ground=p+Vector2(0,15.*sin(seed_angle))
  if t<flight:
   var q=ground+Vector2(x0+vx*t,.5*G*t*t-up*t-y0)
   var size=(18.+15.*fposmod(i*.73,1.))*smoothstep(0.,3.,t)
   var dim=Vector2(size,size*(.85+.045*absf(G*t-up)))
   var angle=Vector2.DOWN.angle_to(Vector2(vx,G*t-up))
   h.draw_set_transform(q,angle,Vector2.ONE)
   h.draw_texture_rect(atlas[6+i%4],Rect2(-dim*Vector2(.5,.72),dim),false,Color(1,1,1,fade))
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
  elif t<flight+10.:
   var k=(t-flight)/10.
   var land=ground+Vector2(x0+vx*flight,0)
   h.draw_set_transform(land,0.,Vector2(1.,.27))
   h.draw_circle(Vector2.ZERO,9.+k*9.,Color(1,.48,.02,(1.-k)*fade),true,-1,true)
   h.draw_set_transform_matrix(Transform2D.IDENTITY)
   for j in 4:
    var q=land+Vector2((j-1.5)*17.*k,-(13.+j*4.)*4.*k*(1.-k))
    h.draw_circle(q,3.5*(1.-k),Color(1,.69,.15,fade),true,-1,true)

extends RefCounted
# Original HD atlas in normalized local canvas coordinates. Independent
# shoulder, wrist, hip, ankle and wing pivots for the second chapter.
const ACTORS=[24,25,26,28,29,30,31,32,33,34,35,36,37,38,176]
const STEPS=[348,358]
const APPROACH=[334,335,340,341,342,343,353,354]
const WINGS=[26,28,34]
const ONI=[35,36,37,38]
const PIVOTS={
 30:[.34,.53,.30,.7,.63,.55],31:[.38,.49,.33,.68,.67,.56],
 32:[.39,.49,.37,.64,.58,.57],33:[.44,.53,.33,.67,.74,.64],
 35:[.46,.48,.37,.67,.72,.53],36:[.45,.47,.39,.67,.79,.61],
 37:[.37,.45,.27,.68,.78,.43],38:[.43,.49,.34,.64,.74,.53],
 176:[.42,.44,.35,.64,.7,.55]}
var retained=[]
var uv=PackedVector2Array()
var ix=PackedInt32Array()
func _init():
 var n=24
 for y in n+1:
  for x in n+1:
   uv.append(Vector2(x,y)/float(n))
   var k=uv.size()-1
   if x*y>0:ix.append_array(PackedInt32Array([k-n-2,k-1,k,k-n-2,k,k-n-1]))

func pulse(x,w):
 return 1.-smoothstep(0.,w,absf(x))

func state(b,f,t):
 var id=int(f.actor.id)
 var first=f.hits[0]
 var last=f.hits[-1]
 var end=f.end-f.start
 var home=b.body_foot(f.actor)
 var target=b.body_foot(f.victims[0])
 var size=b.body_height(f.actor)
 var reach=clampf(size*.48,46.,108.)
 var dest=target-Vector2(reach,0.)
 var life=smoothstep(0.,minf(first*.4,12.),t)*smoothstep(0.,minf(10.,end-last),end-t)
 var time=b.SCORE.at(f.beat_clock,t)/40.
 var p=home
 var hop=0.
 var compress=0.
 var leg=0.
 var arm=0.
 var lean=0.
 var contact=0.
 var brace=0.
 var cast=0.
 var flap=sin(time*9.)*life
 var side=1.
 var back=smoothstep(last+minf(4.,(end-last)*.18),end-.3,t)
 for i in f.hits.size():
  var dt=(b.SCORE.at(f.beat_clock,f.hits[i])/40.-time)
  var fire=pulse(dt+.024,.19)
  if fire>contact:
   contact=fire
   side=1. if i%2==0 else -1.
  brace=maxf(brace,pulse(dt-.18,.2))
  cast=maxf(cast,smoothstep(-.36,-.03,dt)*(1.-smoothstep(.015,.175,dt)))
 if f.id in STEPS:
  var knots=f.beats
  var distance=[0.,.42,.73,1.]
  for i in 3:
   var span=[.53,.42,.51][i]
   var at=knots[i]
   var u=clampf((time-at+span)/span,0.,1.)
   var s=1. if i%2==0 else -1.
   var arc=4.*u*(1.-u)
   var push=pulse(time-at+span+.075,.16)
   var plant=pulse(time-at-.04,.145)
   compress+=push*.57+plant*.84
   leg+=s*(arc*.98+plant*.16)
   arm+=s*(-arc*.9+cast*.85*float(absf(time-at)<.32))
   hop+=arc*[.24,.34,.55][i]*size
   p+=(dest-home)*(distance[i+1]-distance[i])*smoothstep(0.,1.,u)
   lean+=.25*arc-.14*push+.19*plant
  if time<knots[0]-.44:
   var wind=sin(PI*clampf(time/(knots[0]-.44),0.,1.))
   arm-=wind*.84
   lean-=wind*.17
   compress+=wind*.84
  if t>=last:
   var hold=1.-smoothstep(.13,.46,time-knots[2])
   lean+=.15*hold
   p=p.lerp(home,back)
   hop+=size*.64*sin(PI*back)
   leg-=sin(PI*back)
   arm-=sin(PI*back)*.86
   lean-=.21*sin(PI*back)
 elif f.id in APPROACH:
  var rush=smoothstep(first-minf(first*.61,22.),first-.3,t)
  var u=rush*(1.-back)
  var arc=sin(PI*u)
  var wind=smoothstep(0.,first*.5,t)*(1.-rush)
  p=home.lerp(dest,u)
  hop=size*arc*({334:.36,335:1.,340:.1,341:.31,342:.35,343:.53,353:.63,354:.74}[f.id])
  leg=arc*(1. if back==0. else -1.)
  compress=wind*.6+contact*.69
  arm=-wind+cast*side
  lean=-.16*wind+.27*arc+.2*contact
  if PIVOTS.has(id) and id!=33:
   # Alternate the leading knee on ground rushes. Keep leaping attacks airborne.
   var returning=back>0.
   var phase=back if returning else rush
   var steps=2 if returning or f.id in [343,353,354] else 3
   var cycle=PI*phase*steps
   var bound=sin(cycle)
   var drive=-1. if returning else 1.
   leg=bound*drive
   arm-=.46*leg*(1.-contact)
   lean+=.07*bound-.32*arc*float(returning)
   compress+=.36*arc*(1.-bound*bound)
   if f.id in [340,341,342]:
    hop=size*.105*bound*bound
   else:
    hop+=size*.044*bound*bound
  if f.id==335:hop+=life*size*.34
  if f.id in [341,343,353]:
   var dash=smoothstep(first-2.,first+5.,t)*(1.-back)
   p.x+=(cos((t-first)*(.785 if f.id==343 else .54))-1.)*21.*dash
   hop+=(1.-cos((t-first)*.34))*size*.22*dash
   leg+=sin((t-first)*.57)*dash*.61
  if f.id==354:arm-=.6*pulse(t-first+36.,30.)
 else:
  var load=smoothstep(0.,first*.8,t)*(1.-smoothstep(first-6.,first+2.,t))
  arm=(cast-.78*load)*life
  lean=(.16*cast-.11*load+.04*flap)*life
  compress=(.64*load+.54*contact)*life
  match f.id:
   337,338,339,345,346,347:
    hop=size*life*(.22+.085*flap+.15*load-.11*cast)
    flap=sin(time*(12. if id==34 else 8.5))*life
    lean+=.12*contact
   349:
    arm=sin(t*.26)*life
    lean+=arm*.18
    hop=sin(PI*clampf((t-12.)/39.,0.,1.))*size*.48
    leg=arm*.68
   350,351,352:
    arm=1.2*load-cast
    lean-=.1*load
    hop=sin(PI*clampf((t-first+17.)/24.,0.,1.))*size*(.46 if f.id==352 else .12)
   355,356,357,359:
    arm+=.66*flap
    hop=life*size*(.07+.055*flap) if f.id!=355 else 0.
    lean+=.07*flap
   294:hop=life*size*(.49+.14*flap)
   336,344:lean+=.18*cast-.1*load
   300:arm=.84*load
 return [p,maxf(0.,hop),compress,leg,arm,lean,flap,contact,time,life]

func warp(tex,d,id,s):
 var points=PackedVector2Array()
 points.resize(uv.size())
 var lift=clampf(s[2],0.,1.)
 var step=clampf(s[3],-1.,1.)
 var arm=clampf(s[4],-1.,1.)
 var turn=clampf(s[5],-.2,.28)
 var wave=s[6]
 var power=s[7]
 var hip=d*Vector2(.5,.68)
 var joint=PIVOTS.get(id)
 var shoulder=Vector2.ZERO
 var elbow=Vector2.ZERO
 var far=Vector2.ZERO
 if joint!=null:
  shoulder=d*Vector2(joint[0],joint[1])
  elbow=d*Vector2(joint[2],joint[3])
  far=d*Vector2(joint[4],joint[5])
 var w=d.y
 for i in uv.size():
  var q=uv[i]
  var v=q*d
  var x=q.x
  var y=q.y
  var r=v
  var upper=1.-smoothstep(.52,.91,y)
  var hip_drop=Vector2(-w*.018*lift,w*.049*lift)
  if joint!=null:
   var local=v-shoulder
   var bone=elbow-shoulder
   var u=clampf(local.dot(bone)/bone.length_squared(),0.,1.)
   var influence=(1.-smoothstep(.073,.166,(local-bone*u).length()/w))*smoothstep(0.,.67,u)
   var swing=arm*(-.32 if id in [30,31,32] else -.34)
   var wrist=shoulder+local.rotated(swing)
   if id in [30,31,32]:
    var weapon=smoothstep(.46,.62,y)*(1.-smoothstep(.71,.94,y))
    influence=maxf(influence,weapon)
   r=r.lerp(wrist,influence)
   var front=(1.-smoothstep(.07,.19,(v-far).length()/w))*smoothstep(.53,.72,x)
   if id==37:front=smoothstep(.59,.81,x)*(1.-smoothstep(.08,.18,absf(y-.4)))
   r+=Vector2(arm*.041,-arm*.039)*w*front
   if id==33:
    r.x+=w*(.065*wave+.09*arm)*sin(y*PI)
    upper=1.-smoothstep(.52,.87,y)
   else:
    var leg=smoothstep(.59,.86,y)
    var split=smoothstep(.42,.64,x)*2.-1.
    var knee=Vector2(d.x*(.53+.112*split),w*.67)
    var raised=maxf(0.,step*split)
    var arc=(v-knee).rotated(-step*(.13 if id==38 else .25))
    var ankle=knee+arc+Vector2(split*w*.015*lift,-w*raised*(.048 if id==38 else .081))
    ankle.y=lerpf(ankle.y,v.y,smoothstep(.74,.95,y)*(1.-smoothstep(.0,.15,raised)))
    r+=(ankle-v)*leg
   if id in ONI:
    r.x-=(.054*wave+.12*turn)*w*(1.-smoothstep(.12,.32,x))*smoothstep(.2,.66,y)
  elif id in WINGS:
   var wing=(1.-smoothstep(.37,.69,x))*(1.-smoothstep(.51,.74,y))
   if id==26:wing=smoothstep(.06,.32,absf(x-.5))
   var root=d*Vector2(.54,.43)
   r=r.lerp(root+(v-root).rotated((.43*wave+.18*arm)*(1. if x<.5 else -1.)),wing)
   r.y-=w*power*.08*smoothstep(.58,.81,x)
  elif id==25:
   r.x+=w*(.13*wave+.19*arm)*(1.-smoothstep(.25,.9,y))
  elif id==24:
   r+=Vector2(.15*arm,-.12*wave)*w*(1.-smoothstep(.35,.72,y))
  elif id==29:
   r.x-=w*.09*lift*(1.-y)
   r.y-=w*.11*absf(step)*smoothstep(.7,1.,y)
  r=r.lerp(hip+(r-hip).rotated(turn)+hip_drop,upper)
  points[i]=r-Vector2(d.x*.5,d.y)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=ix
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 retained.append(mesh)
 if retained.size()>4:retained.pop_front()
 return mesh

func draw(b,h,f,t,fx):
 var id=int(f.actor.id)
 var s=state(b,f,t)
 var p=s[0]
 var foot=p-Vector2(0,s[1])
 var c=f.tone
 var time=s[8]
 var size=b.body_height(f.actor)
 var tex=b.g.artwork(f.actor.img)
 var dim=tex.get_size()*b.foe_scale(f.actor)
 var shadow=1.-minf(.47,s[1]/size*.48)
 h.draw_set_transform(p,0.,Vector2(1.,.21))
 h.draw_circle(Vector2.ZERO,dim.x*.46*shadow,Color(.045,.023,.07,.47*shadow),true,-1,true)
 h.draw_set_transform_matrix(Transform2D.IDENTITY)
 fx.reflection(h,p,c,dim.x*.8,s[9]*(.24+s[7]*.42))
 var center=foot-Vector2(0,size*.55)
 var trail=smoothstep(.04,.27,s[1]/size)*s[9]
 if f.id in STEPS or f.id in APPROACH:
  var dir=1. if t<f.hits[-1]+3. else -1.
  for k in 7:
   var u=fposmod(time*4.6+k*.618,1.)
   var v=Vector2(dir,(-.24+.08*k)*dir)
   var q=center-v*size*(.26+u*1.34)+Vector2(0,(k-3)*size*.075)
   fx.facet(h,q,v*size*.29,1.8,Color(c,trail*.46*sin(PI*u)))
 if f.id in STEPS:
  for i in 3:
   var age=time-f.beats[i]
   if age<0. or age>.54:continue
   var step=state(b,f,f.hits[i])[0]
   var u=age/.54
   var strength=1.-smoothstep(.03,1.,u)
   var radius=(1.-pow(1.-u,3.))*(68.+i*42.)
   fx.ripple(h,step,12.+radius,c,strength*1.16,age*38.)
   for k in 14:
    var v=Vector2.from_angle(k*2.4)
    var q=step+v*Vector2(1.,.23)*radius*(.5+k%5*.14)
    q.y-=4.*u*(1.-u)*(15.+k%4*10.)*(1.+i*.39)
    fx.halo(h,q,18.+i*5.,c,strength*.44)
    fx.facet(h,q,v.rotated(u*5.)*(4.+i*2.),3.,Color(c.lerp(Color("624240"),.47),strength))
   if i==2:
    for j in f.contacts[i]:
     var unit=f.victims[j]
     var hit=b.body_foot(unit)-Vector2(0,b.body_height(unit)*.49)
     for ray in 12:
      var vec=Vector2.from_angle(ray*2.4)
      var tip=hit+vec*(24.+92.*u)
      fx.facet(h,tip,vec*(18.+ray%4*6.),4.,Color(c,strength))
     fx.halo(h,hit,95.,c,strength*.7)
    fx.sweep(h,step-Vector2(0,size*.41),.24-u*.42,size*(.69+u*.66),14.,2.85,c,strength)
    fx.glint(h,step+Vector2(size*.4,-size*.42),49.,c,strength,.53)
   elif not f.contacts[i].is_empty():
    var target=b.body_foot(f.victims[f.contacts[i][0]])
    var q=step.lerp(target,1.-pow(1.-u,5.))
    fx.reflection(h,q,c,64.,strength)
 if f.id in [341,342,343]:
  var blade=center+Vector2(.22*size,.02*size)
  for i in f.hits.size():
   var age=time-f.beats[i]
   if age<-.12 or age>.19:continue
   var u=clampf((age+.12)/.31,0.,1.)
   if t>f.hits[-1]+.6:continue
   var angle=(u-.5)*3.8*(1. if i%2==0 else -1.)
   fx.sweep(h,blade,angle,size*.89,11.,1.93,c,sin(PI*u)*.88)
 if f.id in [337,338,339,345,346,347,336,344,294]:
  var inlet=center+Vector2(size*.27,-size*.1)
  for i in f.hits.size():
   var age=time-f.beats[i]
   if age<-.42 or age>.06:continue
   var u=clampf(1.+age/.42,0.,1.)
   fx.halo(h,inlet,42.,c,sin(PI*u)*.72)
   for j in f.victims.size():
    var dest=b.body_foot(f.victims[j])-Vector2(0,b.body_height(f.victims[j])*.54)
    if not j in f.contacts[i]:dest.y-=91.
    var q=inlet.lerp(dest,u*u)-Vector2(0,48.*sin(PI*u))
    if f.id==345:continue
    fx.halo(h,q,32.,c,.85*sin(PI*u))
    if f.id in [337,338,339]:fx.bolt(h,q-Vector2(49.,21.),q,c,i+floorf(time*20.),sin(PI*u)*.5)
    else:fx.glint(h,q,16.,c,sin(PI*u),time*5.)
 if f.id in [350,351,352,356,357,359,355,349,353,354]:
  var fist=center+Vector2(size*(.32+s[4]*.09),-size*.07*s[4])
  var strength=s[9]*(.37+.46*absf(s[4]))
  fx.halo(h,fist,42.,c,strength)
  for k in 8:
   var u=fposmod(k*.618+time*1.7,1.)
   var d=Vector2.from_angle(k*2.4+time*2.)
   fx.facet(h,fist+d*size*(.58-u*.48),d*8.,2.4,Color(c,sin(PI*u)*strength))
 if f.id==348 and f.has("puffs"):
  for j in f.puffs.size():
   var age=time-f.beats[j]
   if age<0. or age>1.25:continue
   var hit=state(b,f,f.hits[j])[0]
   var scale_px=270.+j*51.
   var area=Vector2(scale_px,scale_px*.67)
   h.draw_texture_rect(f.puffs[j].get_texture(),Rect2(hit-area*Vector2(.5,.54),area),false,Color(1.,.91,.77,(1.-smoothstep(.69,1.25,age))*.91))
 var mesh=warp(tex,dim,id,s)
 if f.id in STEPS or f.id in [341,343,353,354]:
  for k in [2,1]:
   var echo=state(b,f,maxf(0.,t-k*.95))
   var prev=echo[0]-Vector2(0,echo[1])
   var weight=smoothstep(6.,34.,prev.distance_to(foot))
   if weight>.01:h.draw_mesh(mesh,tex,Transform2D(0.,prev),Color(c,weight*.16/k))
 h.draw_mesh(mesh,tex,Transform2D(0.,foot),Color.WHITE)

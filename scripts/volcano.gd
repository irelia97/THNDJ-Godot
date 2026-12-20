extends RefCounted

var cells=[]
func prepare(b):
 if not cells.is_empty():return
 b.lights.eruption.prepare()
 var sheet=preload("res://scripts/hd_image.gd").art("res://art/battle/volcano_wind.png")
 for i in 6:
  var im=sheet.get_region(Rect2i(i%3*512,int(i/3)*512,512,512))
  im.fix_alpha_edges()
  im.generate_mipmaps()
  cells.append(ImageTexture.create_from_image(im))

# Sample once per cast, independently of the battle RNG and the enemy formation.
func scatter():
 var rng=RandomNumberGenerator.new()
 rng.randomize()
 var rain=[]
 for i in 31:
  var p=Vector2.ZERO
  for attempt in 12:
   p=Vector2(rng.randf_range(45.,628.),rng.randf_range(297.,557.))
   if not rain.any(func(d):return ((p-d[0])*Vector2(1.,1.6)).length()<59.):break
  rain.append([p,rng.randf_range(0.,42.),rng.randf_range(14.,23.),rng.randf_range(.68,1.38),rng.randf_range(0.,17.)])
 rain.sort_custom(func(a,b):return a[0].y<b[0].y)
 return rain

func backdrop_kick(h,age):
 var force=smoothstep(-19.,0.,age)*(1.-smoothstep(10.,17.,age))
 var z=1.+force*.024
 var kick=Vector2(5.*sin(age*2.2),3.8*cos(age*2.7))*force
 h.draw_set_transform(Vector2(640.,360.)*(1.-z)+kick,0.,Vector2.ONE*z)

func field(b,h,f,t,front):
 prepare(b)
 var age=t-f.hits[0]
 var fade=1.-smoothstep(f.hits[-1]-5.,f.hits[-1]+4.,t)
 var center=Vector2(341.,561.)
 var height=570.
 var width=745.
 var surge=smoothstep(-19.,1.,age)*(1.-smoothstep(10.,18.,age))
 var rise=smoothstep(-52.,-27.,age)
 var fusion=smoothstep(-39.,-3.,age)
 if not front:
  h.draw_rect(Rect2(0,0,1280,720),Color(.12,.026,.06,.23*rise*fade))
  h.skin.glow(center.x,center.y-height*.48,width*.69,Color(1,.24,.05,fusion*fade))
 for i in f.rain.size():
  var ember=f.rain[i]
  var landing=ember[0]
  var drop=clampf((t-ember[1])/ember[2],0.,1.)
  if drop<=0.:continue
  var lift=smoothstep(-51.+ember[4],-18.+ember[4],age)
  var p=Vector2(landing.x,lerpf(-24.,landing.y,drop*drop))
  var turn=(landing-center).angle()+lift*5.7
  var orbit=center+Vector2(cos(turn)*width*(.13+.28*lift),sin(turn)*55.-height*(.16+.64*lift))
  p=p.lerp(orbit,lift)
  if (lerpf(landing.y-418.,sin(turn)*108.,lift)>0.)!=front:continue
  var strength=(1.-smoothstep(.72,1.,lift))*fade
  if strength<=0.:continue
  var size=Vector2(46.,66.+11.*sin(t*.26+i))*ember[3]
  if drop<1.:size=Vector2(34.,104.)*ember[3]
  h.skin.glow(p.x,p.y-12.,39.,Color(1,.22,.01,strength))
  if drop>=1. and lift<.28:
   h.draw_set_transform(p,0.,Vector2(1.,.27))
   h.skin.glow(0.,0.,41.*ember[3],Color(1,.45,.04,1.-lift/.28))
  h.draw_set_transform(p,lift*1.16*sin(turn),Vector2.ONE)
  h.draw_texture_rect(b.lights.eruption.atlas[(int(t/3.)+i)%3],Rect2(-size*Vector2(.5,.94),size),false,Color(1,1,1,strength))
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 if rise<=0.:return
 var dim=Vector2(width*(.45+.55*rise),height*rise)*(.8+.2*fade)*(1.+.15*surge)
 var base=center+Vector2(19.*sin(t*.17)+6.*surge*sin(age*2.2),0.)
 var phase=t*.31+fusion*2.
 var frame=int(phase)%3
 var blend=smoothstep(.32,1.,fposmod(phase,1.))
 for layer in 2:
  var opacity=rise*fade*(fusion if layer else 1.-fusion)*(.81 if front else .5)
  if opacity<=0.:continue
  for k in 2:
   var tex=cells[layer*3+(frame+k)%3]
   var weight=opacity*(blend if k else 1.-blend)
   h.draw_texture_rect(tex,Rect2(base-dim*Vector2(.48,.96),dim),false,Color(1,1,1,weight))
   # Low, wide skirt of the funnel sweeps across the ground.
   var sweep=dim*Vector2(.89+.05*sin(t*.23),.33+.04*cos(t*.19))
   h.draw_texture_rect(cells[3*layer+(frame+k+1)%3],Rect2(base-sweep*Vector2(.48,.92),sweep),false,Color(1,1,1,weight*.68))
 for i in 32:
  var u=fposmod(i*.618+age*.025,1.)
  var a=i*2.4+age*.22-3.*u
  if (sin(a)>0.)!=front:continue
  var q=base+Vector2(cos(a)*dim.x*(.17+.27*u),-dim.y*u*.78+sin(a)*51.)
  var scale=(3.+i%6)*sin(PI*u)*rise*fade
  if scale<.3:continue
  h.draw_set_transform(q,a*1.7,Vector2.ONE*scale)
  h.draw_colored_polygon(PackedVector2Array([Vector2(-1,0),Vector2(-.5,-.7),Vector2(.8,-.4),Vector2(.6,.65)]),Color("412333"))
  h.draw_line(Vector2(-.5,-.7),Vector2(.8,-.4),Color("ff9850"),.24,true)
  h.draw_set_transform_matrix(Transform2D.IDENTITY)
 for i in 117:
  var u=fposmod(i*.618+t*.017,1.)
  var a=i*2.4+age*.18-4.*u
  if (sin(a)>0.)!=front:continue
  var q=base+Vector2(cos(a)*dim.x*(.092+.38*u),-dim.y*u+sin(a)*23.)
  var c=Color("c5d9ff").lerp(Color("ffae27"),fusion)
  h.draw_circle(q,(1.4+i%3)*sin(u*PI),Color(c,rise*fade),true,-1,true)
 if front and age>=0.:
  var hit=0
  while hit+1<f.hits.size() and t>=f.hits[hit+1]:hit+=1
  var pulse=1.-smoothstep(0.,7.,t-f.hits[hit])
  for i in f.contacts[hit]:
   var p=f.points[i][0]
   h.skin.glow(p.x,p.y,76.,Color(1,.57,.14,fade*pulse))
   for j in 7:
    var q=p+Vector2.from_angle(j*2.4+age*.21)*(50.-pulse*37.)
    h.draw_line(q,q+Vector2(9.,-21.)*pulse,Color(1,.73,.2,pulse*fade),3.,true)

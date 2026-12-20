extends RefCounted
# Positions are in each source cell. Head, grips and weapon turn as rigid units.
# Pose IDs 1/3 and 2/4 share motion but use different costume attachments.
const PERIOD=[0.,.88,1.92,.88,1.92,1.24]
const OFFSET=[0.,.08,.19,.08,.19,.53]
const GRID=Vector2i(18,24)
var cells={}
var cycles={}
var indices=PackedInt32Array()
var uv=PackedVector2Array()

func _init():
 for j in GRID.y+1:
  for i in GRID.x+1:
   uv.append(Vector2(float(i)/GRID.x,float(j)/GRID.y))
   if i==GRID.x or j==GRID.y:continue
   var k=j*(GRID.x+1)+i
   var n=k+GRID.x+1
   indices.append_array(PackedInt32Array([k,n,k+1,k+1,n,n+1]))

func cell(b,id):
 if cells.has(id):return cells[id]
 var tex
 if id in [1,3]:
  tex=b.poses.pose("mokou_combo",0 if id==1 else 8)
 elif id==5:
  tex=b.poses.dojo(0)
 else:
  var a={"id":id}
  var sample=b.trial_region(a)
  var image=b.costume_sheet(a).get_image().get_region(Rect2i(sample))
  image.fix_alpha_edges()
  image.generate_mipmaps()
  tex=ImageTexture.create_from_image(image)
 cells[id]=tex
 return tex

func motion(id,p,t):
 var x=p.x
 var y=p.y
 var swing=sin(t)
 if id in [1,3]:
  # A quick push off the rear leg and a softer return to the guard.
  var down=cos(t)+.16*cos(2.*t-.5)
  var neck=Vector2(-.021-.019*sin(t+.6),.014+.016*down)
  var head=neck+(p-Vector2(.36,.51)).rotated(-.034-.021*sin(t+.15))-(p-Vector2(.36,.51))
  var delta=head.lerp(neck*.58,smoothstep(.49,.81,y))
  var hand=smoothstep(.505,.63,y)*(1.-smoothstep(.68,.79,y))*(1.-smoothstep(.53,.68,x))
  delta+=Vector2(-.012*sin(t+.4),-.017+.014*cos(t+.94))*hand
  var hair=smoothstep(.57,.84,x)*smoothstep(.22,.84,y)
  # Hair passes behind the rear boot. Keep both soles on the ground.
  hair*=1.-smoothstep(.78,.913,y)*(1.-smoothstep(.716,.85,x))
  var trail=sin(t-2.8*y)+.24*sin(2.*t-4.*y)
  var tail=neck*.5+Vector2(.045+.068*trail,-.018-.024*trail)*smoothstep(.27,1.,y)
  delta=delta*(1.-smoothstep(.77,.927,y))
  delta=delta.lerp(tail,hair)
  delta+=Vector2(.018*sin(t-1.2),-.013*cos(t-.7))*(1.-smoothstep(.04,.17,y))*smoothstep(.22,.7,x)
  return delta
 if id in [2,4]:
  # The branch turns about the wrist. Hair and the free sleeve trail the torso.
  var pivot=Vector2(.32,.62 if id==2 else .65)
  var neck=Vector2(.012*sin(t),-.009*cos(t))
  var axis=p-Vector2(.45,.50)
  var delta=neck+axis.rotated(.015*sin(t-.5))-axis
  delta*=1.-smoothstep(.54,.925,y)
  var wrist=Vector2(-.006+.013*sin(t-.8),-.009+.019*cos(t-.32))
  var twig=p-pivot
  var branch=wrist+twig.rotated(.073*sin(t-.6))-twig
  var front=1.-smoothstep(.245,.37,x-.23*(y-.5))
  delta=delta.lerp(branch,front*smoothstep(.16,.36,y)*(1.-smoothstep(.69,.81,y)))
  var sleeve=smoothstep(.43,.56,x)*(1.-smoothstep(.67,.79,x))*smoothstep(.49,.68,y)*(1.-smoothstep(.735,.84,y))
  delta+=sleeve*Vector2(.032*sin(t-1.35),.017*cos(t-1.1))
  var back=smoothstep(.67,.86,x)*smoothstep(.38,.91,y)
  delta+=back*Vector2(.039+.061*sin(t-2.55*y),-.013+.011*cos(t-2.*y))
  var hem=smoothstep(.74,.95,y)*smoothstep(.065,.24,absf(x-.47))*(1.-back)
  return delta+hem*Vector2(.033*sin(t-1.9),-.006+.006*cos(2.*t+x*3.))
 # Weight moves onto the front foot. Both grips share the scabbard pivot.
 var load_leg=.84*cos(t)+.16*cos(t*2.-.3)
 var lean=Vector2(-.021*load_leg,.016*load_leg)
 var neck_axis=p-Vector2(.42,.48)
 var head=lean+neck_axis.rotated(-.024*sin(t+.8))-neck_axis
 var grip=p-Vector2(.54,.63)
 var blade=lean*.67+Vector2(-.008*swing,.006*cos(t-.6))+grip.rotated(.045*sin(t-.52))-grip
 var body=head.lerp(blade,smoothstep(.455,.588,y))
 var hem=Vector2(.012*sin(t-1.2),.004*cos(t))*smoothstep(.11,.38,absf(x-.5))
 body=body.lerp(hem,smoothstep(.72,.89,y))
 return body*(1.-smoothstep(.875,.93,y))

func dizzy_motion(id,p,t):
 var head=1.-smoothstep(.45,.61,p.y)
 var torso=1.-smoothstep(.69,.94,p.y)
 var neck=p-Vector2(.45,.51)
 if id in [1,3]:
  # Knees give way on the second beat. Fists drop together, ponytail follows.
  var dip=pow(.5+.5*sin(2.*t-.45),3.)
  var shift=Vector2(-.034+.061*sin(t),.04+.043*dip)
  var delta=shift*torso+(neck.rotated(-.12+.10*cos(t)) - neck)*head
  var arms=smoothstep(.49,.61,p.y)*(1.-smoothstep(.68,.8,p.y))*(1.-smoothstep(.51,.68,p.x))
  delta+=Vector2(.012,.048-.013*cos(2.*t))*arms
  var hair=smoothstep(.64,.82,p.x)*smoothstep(.35,.77,p.y)
  return delta+Vector2(.05*sin(t-2.1*p.y),-.015*dip)*hair
 if id in [2,4]:
  # Long, off-centre sway. Lower the branch at the wrist, then trail the hair.
  var sway=.076*sin(t)+.018*sin(2.*t)
  var shift=Vector2(sway,.031+.018*cos(2.*t))
  var tilt=neck.rotated(.14*sin(t-.66))-neck
  var twig=p-Vector2(.32,.63)
  var grip=twig.rotated(-.27+.10*cos(t))-twig+Vector2(.005,.047)
  var front=(1.-smoothstep(.245,.37,p.x-.23*(p.y-.5)))*smoothstep(.16,.36,p.y)
  var delta=shift+tilt.lerp(grip,front)*maxf(head,front)
  delta.x+=.049*sin(t-2.*p.y)*smoothstep(.65,.88,p.x)
  return delta*torso
 # Youmu braces over the scabbard, with a short involuntary head dip.
 var dip=pow(.5+.5*cos(t),4.)
 var shift=Vector2(-.037-.023*dip,.04+.059*dip)
 var grip=p-Vector2(.54,.63)
 var blade=shift*.65+grip.rotated(-.08+.044*sin(t))-grip
 return blade.lerp(shift+neck.rotated(-.13-.105*dip)-neck,head)*torso

func frame(id,seconds,dizzy=false):
 var period=[0.,1.48,2.48,1.48,2.48,1.78][id] if dizzy else PERIOD[id]
 var count=roundi(period*120.)
 var tick=roundi(fposmod(seconds/period+OFFSET[id],1.)*count)%count
 var key=1000*id+tick+int(dizzy)*10000
 if cycles.has(key):return cycles[key]
 var angle=TAU*tick/count
 var vertices=PackedVector2Array()
 for p in uv:vertices.append(p+(dizzy_motion(id,p,angle) if dizzy else motion(id,p,angle)))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var hands=[]
 if id in [1,3] and not dizzy:
  for p in ([Vector2(.177,.67),Vector2(.47,.67)] if id==1 else [Vector2(.2,.67),Vector2(.46,.67)]):
   hands.append(p+motion(id,p,angle))
 cycles[key]=[mesh,hands]
 return cycles[key]

func paint(b,h,id,foot,height,time,tint,mirror=false,dizzy=false):
 var tex=cell(b,id)
 var reference=562. if id==5 else (294. if id in [1,3] else float(tex.get_height()))
 var dim=tex.get_size()*height/reference
 var base=Vector2(.54,.977) if id==5 else (Vector2(.405,.994) if id in [1,3] else Vector2(.49,.982))
 if mirror:dim.x*=-1.
 var box=Rect2(foot-dim*base,dim)
 var sample=frame(id,time,dizzy)
 var transform=Transform2D(Vector2(dim.x,0.),Vector2(0.,dim.y),box.position)
 h.draw_mesh(sample[0],tex,transform)
 if tint.a>0.:h.draw_mesh(sample[0],b.mask_for(tex),transform,tint)
 return [box,sample[1]]

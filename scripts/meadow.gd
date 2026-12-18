extends RefCounted

# World-space insects with separate wing hinges. No navigation or combat nodes.
var insects=[]
var meshes={}
var field

func triangle(st,a,b,c,color):
 st.set_color(color)
 for point in [a,b,c]:st.add_vertex(Vector3(point.x,0.,point.y))

func wing(palette):
 if meshes.has(palette):return meshes[palette]
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ink=Color("382940")
 var tint=[Color("ffc24e"),Color("84dcff"),Color("fff6cd")][palette]
 for outline in [[Vector2(.024,-.02),Vector2(.138,-.154),Vector2(.192,-.166),Vector2(.203,-.114),Vector2(.169,-.016),Vector2(.075,.032)],
                 [Vector2(.03,.014),Vector2(.17,-.015),Vector2(.156,.078),Vector2(.102,.123),Vector2(.048,.114)]]:
  var center=Vector2.ZERO
  for v in outline:center+=v/outline.size()
  for i in outline.size():
   var a=outline[i]
   var b=outline[(i+1)%outline.size()]
   var u=a.lerp(center,.17)
   var v=b.lerp(center,.17)
   triangle(st,a,b,u,ink)
   triangle(st,b,v,u,ink)
   triangle(st,u,v,center,tint.lightened(.34) if i%2 else tint)
 triangle(st,Vector2(0,-.102),Vector2(.025,0),Vector2(0,.142),ink)
 var mesh=st.commit()
 var mat=StandardMaterial3D.new()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.vertex_color_use_as_albedo=true
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mesh.surface_set_material(0,mat)
 meshes[palette]=mesh
 return mesh

func setup(g):
 insects.clear()
 field=null
 if g.map_id!=2 or not g.field_art.outdoor:return
 field=Node3D.new()
 field.name="Meadow"
 g.world.add_child(field)
 var rng=RandomNumberGenerator.new()
 rng.seed=7129
 for flower in g.field_art.flowers:
  if insects.any(func(b):return b.home.distance_to(flower)<7.2):continue
  var pivot=Node3D.new()
  field.add_child(pivot)
  var mesh=wing(rng.randi_range(0,2))
  for side in [-1,1]:
   var part=MeshInstance3D.new()
   part.mesh=mesh
   pivot.add_child(part)
   if side<0:part.rotation.y=PI
  pivot.scale=Vector3.ONE*rng.randf_range(.74,1.06)
  insects.append({"home":flower,"body":pivot,"phase":rng.randf()*TAU,"rate":rng.randf_range(.81,1.26)})

func tick(g,seconds):
 if not is_instance_valid(field):return
 field.visible=g.mode=="field" and not g.forest_mask.visible
 if not field.visible:return
 for b in insects:
  var t=seconds*b.rate+b.phase
  var drift=smoothstep(-.84,-.18,sin(.64*t))
  var p=b.home+Vector2(sin(1.64*t)*.95,cos(2.14*t)*.57)*drift
  var body=b.body
  body.position=Vector3(p.x,.38+drift*(.65+.22*sin(3.5*t)),p.y)
  body.visible=not g.party.any(func(a):return a.visible and a.position.distance_squared_to(body.position)<2.25)
  body.rotation.y=t*.46+.65*sin(1.3*t)
  var flap=.57+(.22+.61*drift)*sin(34.*t+sin(t*2.))
  body.get_child(0).rotation.z=flap
  body.get_child(1).rotation.z=flap


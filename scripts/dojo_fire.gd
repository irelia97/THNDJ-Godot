extends RefCounted
const BREAK_KEY="024/4/1:205"
var wall
var age=-1.
var shards=[]
var debris

func setup(g):
 wall=null
 age=-1.
 if g.map_id!=24 or not g.field_art.materials.has("dojo"):return
 wall=g.field_art.materials.dojo
 wall.set_shader_parameter("ward",0. if g.combat.state.history.has(BREAK_KEY) else 1.)
 if debris==null:
  var img=preload("res://scripts/hd_image.gd").art("res://art/field/dojo_debris.png")
  img.generate_mipmaps()
  debris=ImageTexture.create_from_image(img)
 # Position the debris in the side aisles, leaving the path at x=19 clear.
 for row in [[0,17.,11.65,3.7],[1,21.94,11.92,4.25],[2,12.84,10.58,3.9],[3,24.1,13.64,3.25]]:
  var prop=Sprite3D.new()
  prop.texture=debris
  prop.hframes=2
  prop.vframes=2
  prop.frame=row[0]
  prop.rotation.x=-PI/2
  prop.pixel_size=row[3]*2./debris.get_width()
  prop.position=Vector3(row[1],.11,row[2])
  prop.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  g.world.add_child(prop)
 for a in g.npcs:
  var sprite=a[2].get_child(1)
  if not sprite.has_meta("fire_phase"):continue
  sprite.hide()
  var flame=MeshInstance3D.new()
  var patch=QuadMesh.new()
  var col=int(a[2].position.x)
  var size=Vector2(5.65,5.1) if col in [13,24] else Vector2(4.7,5.85)
  patch.size=size
  flame.mesh=patch
  flame.rotation.x=-atan(1./.6)
  flame.position=Vector3(0,0,.2)+Vector3(0,.6,-1).normalized()*size.y*.34+Vector3(0,1,.6)*1.35
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://shaders/dojo_fire.gdshader")
  mat.set_shader_parameter("seed",col*1.79)
  mat.render_priority=1
  flame.material_override=mat
  a[2].add_child(flame)
 if not shards.is_empty():return
 var rng=RandomNumberGenerator.new()
 rng.seed=240205
 var pts=PackedVector2Array()
 for i in 42:pts.append(Vector2.from_angle(TAU*i/42.)*Vector2(6.4,4.8))
 for i in 95:pts.append(Vector2.from_angle(rng.randf()*TAU)*Vector2(6.2,4.6)*sqrt(rng.randf()))
 var indices=Geometry2D.triangulate_delaunay(pts)
 for i in range(0,indices.size(),3):
  var tri=PackedVector2Array([pts[indices[i]],pts[indices[i+1]],pts[indices[i+2]]])
  var center=(tri[0]+tri[1]+tri[2])/3.
  var delta=center-Vector2(0,4.6)
  shards.append([tri,center,delta.length()*.026,delta.normalized()*rng.randf_range(1.,5.),rng.randf_range(-7.,7.)])

func crack(g,t,fast):
 if wall==null:return
 if age<0. and not fast:
  g.effect("se_099-Attack11",1.,.68)
  g.effect("ward_break")
 age=t
 wall.set_shader_parameter("ward",1.-smoothstep(0.,.26,t))

func draw(h,g):
 if age<0. or age>=1. or wall==null:return
 var origin=g.cam.unproject_position(Vector3(19.5,0,6.4))
 var scale=g.cam.unproject_position(Vector3(20.5,0,6.4)).x-origin.x
 for shard in shards:
  var t=age-shard[2]
  if t<0. or t>.68:continue
  var c=shard[1]
  var p=origin+scale*(c+shard[3]*t+Vector2(0,9.*t*t))
  var fade=1.-smoothstep(.17,.68,t)
  var tr=Transform2D(t*shard[4],p).scaled_local(Vector2(cos(t*9.+shard[4]*t),1.)*scale*fade)
  tr.origin-=tr.basis_xform(c)
  var v=tr*shard[0]
  h.draw_colored_polygon(v,Color(.8,.92,1.,fade*(.24+.21*abs(sin(t*19.+c.x)))))
  h.draw_line(v[0],v[1],Color(.95,.99,1.,fade*.92),1.35,true)

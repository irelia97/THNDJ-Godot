extends RefCounted
static func seal(node,hd):
 # Walkable sigil. Keep the feet and the party shadows above the light.
 var sprite=node.get_child(1)
 node.get_child(0).hide()
 sprite.billboard=BaseMaterial3D.BILLBOARD_DISABLED
 sprite.rotation.x=-PI/2
 sprite.position=Vector3(0,.016,0)
 sprite.pixel_size=1./32.
 sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
 sprite.render_priority=-6
 if hd and not sprite.material_override:
  sprite.material_override=ShaderMaterial.new()
  sprite.material_override.shader=preload("res://shaders/return_seal.gdshader")
  sprite.material_override.render_priority=-6

static func crystal(node,violet=false,opacity=1.,forest=false):
 node.get_child(0).hide()
 node.get_child(1).hide()
 if node.has_node("Prism"):
  var current=node.get_node("Prism")
  current.show()
  current.material_override.set_shader_parameter("opacity",opacity)
  current.get_node("Glow").material_override.set_shader_parameter("opacity",opacity)
  return
 var gem=MeshInstance3D.new()
 gem.name="Prism"
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var radius=[0.,.4,.4,0.]
 var heights=[1.54,1.08,-.01,-.44]
 for i in 7:
  for j in 3:
   for step in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.ZERO,Vector2i.ONE,Vector2i.DOWN]:
    var a=(i+step.x)*TAU/7.
    var k=j+step.y
    st.set_uv(Vector2(step.x,k/3.))
    st.add_vertex(Vector3(cos(a)*radius[k],heights[k],sin(a)*radius[k]))
 gem.mesh=st.commit()
 gem.rotation.x=-.91
 gem.position=Vector3(0,.9,.14) if violet else Vector3(0,.65,.3)
 if forest:
  gem.scale=Vector3.ONE*.82
  gem.position+=Vector3(0,.69,-.21)
 var tint=Color("d78cff") if violet else Color("56deff")
 gem.material_override=ShaderMaterial.new()
 gem.material_override.shader=preload("res://shaders/hall_crystal.gdshader")
 gem.material_override.set_shader_parameter("tint",tint)
 gem.material_override.set_shader_parameter("opacity",opacity)
 var glow=MeshInstance3D.new()
 glow.name="Glow"
 glow.mesh=QuadMesh.new()
 glow.mesh.size=Vector2(2.8,3.6)
 glow.position=Vector3(0,.52,.46)
 glow.material_override=ShaderMaterial.new()
 glow.material_override.shader=preload("res://shaders/crystal_glow.gdshader")
 glow.material_override.set_shader_parameter("tint",tint)
 glow.material_override.set_shader_parameter("opacity",opacity)
 glow.material_override.render_priority=1
 gem.add_child(glow)
 node.add_child(gem)

# Keep the same gilded frame when the second destination unlocks.
static func desert(art):
 if not art.images.has("hall_desert"):
  var frame=art.picture("hall_relics").get_image().get_region(Rect2i(0,0,512,512))
  var view=preload("res://scripts/hd_image.gd").art("res://art/battle/desert.png")
  view.resize(600,338,Image.INTERPOLATE_LANCZOS)
  for y in range(96,432):
   for x in range(158,355):
    var color=frame.get_pixel(x,y)
    var glass=smoothstep(.005,.08,color.b-color.r)
    if glass>0. and color.a>.99:
     frame.set_pixel(x,y,color.lerp(view.get_pixel(x+211,y-96),glass*.91))
  frame.generate_mipmaps()
  art.images["hall_desert"]=ImageTexture.create_from_image(frame)
 return art.images["hall_desert"]

static func build(art,g,ground,atlas):
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/mirror_hall.gdshader")
 mat.set_shader_parameter("floor_map",atlas)
 ground.material_override=mat
 for tile in g.m.tops:art.detail.cleaned[int(tile[0])]=1
 for side in [-1,1]:
  var x=15.5+side*2.5
  art.quad("hall_relics",5,Vector2(x,21.35),3.1,3.45,.1)
  art.quad("hall_relics",3,Vector2(x-side*.51,20.18),2.16,3.21,1.,.37)
  var pillar=15.5+side*9.
  art.quad("hall_relics",2,Vector2(pillar,27.),2.75,3.31,1.,.38)
  art.quad("hall_relics",4,Vector2(pillar,23.37),1.04,1.08,.1)
  art.quad("hall_relics",2,Vector2(pillar-side*2,28.44),2.75,2.37,1.,.38)
  art.quad("hall_relics",4,Vector2(pillar-side*2,28.25),.92,1.02,1.,.68)

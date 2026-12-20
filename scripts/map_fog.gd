extends ColorRect
var maps=JSON.parse_string(FileAccess.get_file_as_string("res://assets/map_fog.json"))
var drift=Vector2.ZERO
var velocity=Vector2.ZERO
var current=-1
func configure(g):
 if current!=g.map_id:drift=Vector2.ZERO
 current=g.map_id
 var row=maps.get(str(current))
 visible=row!=null
 if row==null:return
 size=Vector2(1280,720)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 if not material:
  material=ShaderMaterial.new()
  material.shader=preload("res://shaders/fog.gdshader")
 var texture=g.artwork(g.media.visual.fog_images.get(row[0],row[0]))
 material.set_shader_parameter("mist",texture)
 material.set_shader_parameter("extent",texture.get_size()*row[4]/100.)
 material.set_shader_parameter("density",clampf(row[2]/255.*g.media.visual.fog_density,0.,1.))
 material.set_shader_parameter("hue",deg_to_rad(row[1]))
 velocity=-Vector2(row[5],row[6])/8.
 tick(g,0.)

func tick(g,dt):
 if not maps.has(str(g.map_id)):return
 if current==69 and g.field_art.road!=null:
  visible=false
  if g.world.visible and g.mode not in ["title","intro","battle","win","lost"]:
   drift+=velocity*dt*g.actions.fps
  g.field_art.road.set_shader_parameter("drift",drift.x)
  return
 visible=g.world.visible and g.mode not in ["title","intro","battle","win","lost"]
 if not visible:return
 drift+=velocity*dt*g.actions.fps
 var center=Vector2(g.cam.position.x,g.cam.position.z-8.4)
 material.set_shader_parameter("offset",(center-Vector2(10.,7.5))*32.+drift)

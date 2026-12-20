extends ColorRect
var rng=RandomNumberGenerator.new()
var pause=0.
var duration=0.
var age=0.
var speed=0.
var peak=0.
var game
var in_town=false

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 material=ShaderMaterial.new()
 material.shader=preload("res://shaders/sand_gust.gdshader")
 pause=rng.randf_range(30.,35.) if in_town else rng.randf_range(.4,1.5)
 hide()

func _process(dt):
 if game.mode not in ["field","talk","pick","read"]:
  hide()
  return
 if pause>0.:
  pause-=dt
  if pause>0.:
   hide()
   return
  dt=-pause
  age=0.
  duration=rng.randf_range(5.,8.)
  peak=rng.randf_range(.46,.64) if in_town else rng.randf_range(.86,1.)
  speed=rng.randf_range(.78,1.7)
 age+=dt
 if age>=duration:
  hide()
  pause=rng.randf_range(30.,35.)-age if in_town else rng.randf_range(2.,5.)
  return
 size=get_viewport_rect().size
 show()
 material.set_shader_parameter("strength",peak*sin(PI*age/duration)*(.74 if game.mode!="field" else 1.))
 material.set_shader_parameter("drift",age*speed)

extends SceneTree
func _initialize():
 var n=FastNoiseLite.new()
 n.seed=813
 n.frequency=.024
 n.fractal_octaves=5
 var size=512
 var im=Image.create(size,size,false,Image.FORMAT_RGBA8)
 var heights=PackedFloat32Array()
 heights.resize(size*size)
 for y in size:
  for x in size:
   var p=Vector2(x-256,y-256)/197.
   var d=maxf(absf(p.x+.19*p.y),maxf(absf(.57*p.x-.84*p.y),absf(.65*p.x+.82*p.y)))
   var grain=n.get_noise_2d(x,y)
   d=maxf(d,absf(p.y-.1*p.x))+.13*grain
   if d>=1.:continue
   var z=minf(1.-d*.45,1.9*(1.-d))
   z+=.08*grain+.12*absf(n.get_noise_2d(x*.47,y*.47))
   heights[x+y*size]=maxf(.001,z)
 for y in range(1,511):
  for x in range(1,511):
   var i=x+size*y
   var z=heights[i]
   if z==0.:continue
   var normal=Vector3((heights[i-1]-heights[i+1])*72.,(heights[i-size]-heights[i+size])*72.,1.).normalized()
   var light=normal.dot(Vector3(-.46,-.71,.54))
   var tone=n.get_noise_2d(x*2.,y*2.)+.5*n.get_noise_2d(x*9.,y*9.)
   var clay=Color("564033").lerp(Color("ceac7f"),clampf(.19+light*.44+tone*.55+z*.24,0.,1.))
   var vein=absf(n.get_noise_2d(x*.42,y*.42))
   clay*=.55+.45*smoothstep(.004,.035,vein)
   im.set_pixel(x,y,Color(clay,1.))
 im.fix_alpha_edges()
 im.save_png("res://art/earth_boulder.png")
 quit()


extends RefCounted
const Poses=preload("res://scripts/battle_poses.gd")
const READY=0
const LOAD=1
const PUNCH=2
const DASH=3
const KNEE=4
const KICK=5
const RISE=6
const LAND=7
var texture
# Ordinary attack: a step-in straight, low driving blow, then a rising hook.
# The time origin is the first contact, in 40 Hz ticks.
func attack(_actions,obj,actor,home,target,t,first,end):
 var origin=Vector2(home.get_center().x,home.end.y-5)
 var foot=origin
 var pose=READY
 if t< -6:
  var u=(t+first)/(first-6.)
  var p=smoothstep(.18,1.,u)
  foot=origin.lerp(target+Vector2(72,0),p)
  foot.x+=10.*sin(PI*clampf(u/.35,0.,1.))
  foot.y-=sin(p*PI)*18.
  pose=READY if u<.08 else LOAD if u<.3 else KNEE if u<.47 else DASH if u<.8 else KNEE
 elif t<15.:
  var keys=[[-6,LOAD,72,0],[-2,LOAD,61,0],[-1,PUNCH,54,0],[0,PUNCH,41,0],
   [2,PUNCH,45,0],[3,READY,55,0],[4,LOAD,61,0],[5,DASH,53,-2],[6,DASH,39,-4],
   [8,DASH,43,-1],[9,LOAD,52,0],[11,LOAD,47,0],[12,RISE,35,-7],[14,RISE,38,-17],[15,KNEE,45,-16]]
  var i=0
  while keys[i+1][0]<=t:i+=1
  var a=keys[i]
  var b=keys[i+1]
  pose=a[1]
  foot=target+Vector2(a[2],a[3]).lerp(Vector2(b[2],b[3]),(t-a[0])/(b[0]-a[0]))
 else:
  var u=(t-15.)/maxf(1.,end-15.)
  var p=smoothstep(.05,.88,u)
  foot=(target+Vector2(45,-16)).lerp(origin,p)
  foot.y-=sin(p*PI)*27.
  pose=KNEE if u<.32 else DASH if u<.55 else LOAD if u<.74 else LAND if u<.9 else READY
 draw_pose(obj,actor,home,foot,pose,false)
 if t>=15.:
  var retreat=clampf((t-15.)/maxf(1.,end-15.),0.,1.)
  obj.rotation=.15*sin(TAU*retreat)
  obj.position=foot+(obj.position-foot).rotated(obj.rotation)

func draw_pose(obj,actor,home,foot,pose,right):
 if texture==null:
  var image=preload("res://scripts/hd_image.gd").art("res://art/battle/mokou_combo.png")
  image.generate_mipmaps()
  texture=ImageTexture.create_from_image(image)
 var row=int(pose/4)+(0 if int(actor.id)==1 else 2)
 var top=[0,314,625,934][row]
 var bottom=[312,623,933,1252][row]
 var baseline=[306,617,929,1240][row]
 var x=[0,314,627,930][pose%4]
 var end=[310,624,925,1254][pose%4]
 var scale=home.size.y/Poses.MOKOU_HEIGHT
 obj.texture=texture
 obj.region_rect=Rect2(x,top,end-x,bottom-top)
 obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 obj.material=null
 obj.modulate=Color.WHITE
 obj.rotation=0.
 obj.scale=Vector2.ONE*scale
 obj.flip_h=right
 obj.position=foot+Vector2(0,((top+bottom)*.5-baseline)*scale)
 obj.show()

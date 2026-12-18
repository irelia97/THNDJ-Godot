extends RefCounted

# Local coordinates use projected height and actual ground depth.
var rng=RandomNumberGenerator.new()
var bark
var origin
var size
var tint

func tube(path,radii,sides):
 var rings=[]
 var phase=rng.randf()*TAU
 for j in path.size():
  var center=path[j]
  var axis=(path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
  var u=axis.cross(Vector3.FORWARD).normalized()
  var v=axis.cross(u)
  var ring=[]
  for i in sides+1:
   var angle=TAU*i/sides+phase+.14*j
   var dir=u*cos(angle)+v*sin(angle)
   var local=center+dir*radii[j]*(1.+.13*sin(angle*5.+j))
   var light=.44+.46*maxf(0.,dir.dot(Vector3(-.77,.42,.48)))+.08*sin(angle*5.)
   var pt=origin+local*size
   # Compress depth along the viewing ray so adjacent trees interleave by foot.
   var pos=Vector3(pt.x,0.,pt.z-pt.y)+Vector3(0,1,.6)*(.055+pt.y*.51)
   ring.append([pos,Vector2(float(i)/sides,j*.43),Color(light,tint,clampf(local.y*2.+.35,.25,1.),1.)])
  rings.append(ring)
  if j==0:continue
  for i in sides:
   for point in [rings[j-1][i],ring[i],ring[i+1],rings[j-1][i],ring[i+1],rings[j-1][i+1]]:
    bark.set_uv(point[1])
    bark.set_color(point[2])
    bark.add_vertex(point[0])

func grow(art,foot,w,h):
 rng.seed=hash(Vector3(foot.x,foot.y,h))
 origin=Vector3(foot.x,0,foot.y-.15)
 size=Vector3(w/3.5,h/4.3,w/3.5)
 tint=rng.randf()
 bark=art.batch("bark")
 var lean=rng.randf_range(-.49,.49)
 var bend=Vector3(rng.randf_range(-.17,.17),.71,0.)
 var fork=Vector3(lean*.68,1.34,0.)
 var crown=Vector3(lean,rng.randf_range(2.72,3.17),0.)
 tube([Vector3(0,.015,0),Vector3(0,.23,0),bend,fork,crown],[.34,.26,.21,.16,.035],12)
 for i in 7:
  var angle=i*.8976+rng.randf_range(-.26,.26)
  var dir=Vector3(cos(angle),0,sin(angle)*.48)
  var kink=Vector3(-dir.z,0,dir.x)*rng.randf_range(-.11,.11)
  var reach=rng.randf_range(.54,.89)
  tube([bend*.67,dir*.25+Vector3.UP*.17,dir*.4+kink+Vector3.UP*.073,dir*reach*.86+kink*.6+Vector3.UP*.035,dir*reach],[.112,.109,.066,.038,.008],7)
 var spread=rng.randf_range(.8,1.2)
 var low_side=1 if tint>.5 else -1
 for layer in 3:
  for side in [-1,1]:
   var reach=side*spread*rng.randf_range(.83,1.23)*(1.-layer*.18)
   var end=Vector3(lean+reach,1.78+layer*.52+rng.randf_range(-.17,.23),rng.randf_range(-.16,.18))
   var start=bend.lerp(fork,.44+layer*.35)
   if side==low_side:end.y-=.24
   var elbow=start.lerp(end,rng.randf_range(.4,.7))+Vector3(.1*side,rng.randf_range(-.18,.15),0)
   var joint=start.lerp(elbow,.53)+Vector3(.05*side,.08,0)
   var tip=elbow.lerp(end,.52)+Vector3(-.06*side,.06,0)
   tube([start,joint,elbow,tip,end],[.13-layer*.024,.097,.074,.052,.019],7)
   tube([elbow,elbow.lerp(end,.74)+Vector3(-side*.24,.29,.08)],[.068,.013],5)
   tuft(art,end-Vector3.UP*.07,rng.randi_range(3,5) if layer==0 else rng.randi_range(0,8),rng.randf_range(1.48,2.02),.69+layer*.12,layer*.12)
 tuft(art,Vector3(lean+.38*low_side,1.77,.12),rng.randi_range(3,5),1.51,.72,.43)
 tuft(art,crown-Vector3.UP*.71,rng.randi_range(0,2),1.94,.8,.39)
 tuft(art,crown,rng.randi_range(6,8),rng.randf_range(1.64,2.24),1.,.54)

func tuft(art,center,id,span,light,depth):
 var width=span*size.x
 var height=span*size.y*(.72 if id in [3,4,5] else .95)
 var p=origin+center*size
 var base=Vector2(p.x,p.z-p.y+height*.52)
 art.quad("trees",id,base,width,height,light,.6*(origin.z-base.y)+.86+depth,tint)


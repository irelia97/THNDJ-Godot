extends Node2D

# Logical canvas coordinates. UVs always address the full-resolution capture.
const SIZE=Vector2(1280,720)
const BREAK_AT=.52
const END=1.2
const ICE=Color("dcf8ff")
var frame:ImageTexture
var elapsed=0.
var origin:Vector2
var shards=[]
var cracks=[]
var rng=RandomNumberGenerator.new()

func _ready():
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 hide()

func begin():
 var viewport=get_viewport()
 if viewport.get_visible_rect().size!=SIZE:return
 var image=viewport.get_texture().get_image()
 if image==null or image.is_empty():return
 frame=ImageTexture.create_from_image(image)
 elapsed=0.
 fracture()
 show()
 queue_redraw()

func fracture():
 shards.clear()
 cracks.clear()
 origin=SIZE*.5+Vector2(rng.randf_range(-48,48),rng.randf_range(-24,24))
 # Include all four corners so the outer band covers the entire viewport.
 var edge=[]
 var corners=[Vector2.ZERO,Vector2(SIZE.x,0),SIZE,Vector2(0,SIZE.y)]
 for side in 4:
  var count=6 if side%2==0 else 4
  for j in count:
   var f=(j+rng.randf_range(-.32,.32) if j else 0.)/count
   edge.append(corners[side].lerp(corners[(side+1)%4],f))
 var inner=[]
 inner.resize(edge.size())
 inner.fill(origin)
 for band in 5:
  var outer=[]
  for point in edge:
   var ray=point-origin
   var radius=ray.length()
   var distance=radius
   match band:
    0:distance=rng.randf_range(18,52)
    1:distance=rng.randf_range(78,128)
    2:distance=rng.randf_range(150,minf(285,radius*.64))
    3:distance=inner[outer.size()].distance_to(origin)+rng.randf_range(.32,.83)*(radius-inner[outer.size()].distance_to(origin))
   var bend=0. if band==4 else rng.randf_range(-.043,.043)
   outer.append(origin+ray.normalized().rotated(bend)*distance)
  for j in edge.size():
   var k=(j+1)%edge.size()
   var a=inner[j]
   var b=outer[j]
   var c=outer[k]
   var d=inner[k]
   cracks.append([a,b,[0.,.065,.227,.31,.397][band],1.65 if j%3==0 else .88])
   if band<4 and rng.randf()>.24:cracks.append([b,c,.04+[0.,.065,.227,.31,.397][band],.75])
   if band==0:
    piece(a,b,c)
   elif b.distance_squared_to(d)<a.distance_squared_to(c):
    piece(a,b,d)
    piece(b,c,d)
   else:
    piece(a,b,c)
    piece(a,c,d)
  inner=outer

func piece(a,b,c):
 var center=(a+b+c)/3.
 var ray=center-origin
 var direction=ray.normalized().rotated(rng.randf_range(-.38,.38))
 var velocity=direction*rng.randf_range(150,510)+Vector2(0,rng.randf_range(-280,-60))
 var axis=Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-.45,.45)).normalized()
 shards.append({"center":center,"points":[a,b,c],"uv":PackedVector2Array([a/SIZE,b/SIZE,c/SIZE]),
  "axis":axis,"spin":rng.randf_range(3.,10.),"velocity":velocity,"depth":rng.randf_range(-400,650),
  "delay":ray.length()*.00016+rng.randf_range(0.,.045),"life":rng.randf_range(.32,.56)})

func tick(dt):
 elapsed+=dt
 if elapsed>=END:
  hide()
  frame=null
  shards.clear()
  cracks.clear()
 queue_redraw()

func _draw():
 if frame==null:return
 if elapsed<BREAK_AT:
  draw_texture_rect(frame,Rect2(Vector2.ZERO,SIZE),false)
  for line in cracks:
   var f=smoothstep(line[2],line[2]+.083,elapsed)
   if f<=0:continue
   var delta=line[1]-line[0]
   var mid=line[0]+.54*delta+delta.orthogonal()*.045*sin(line[1].x)
   var path=PackedVector2Array([line[0],line[0].lerp(mid,minf(1.,f*2))])
   if f>.5:path.append(mid.lerp(line[1],f*2.-1.))
   draw_polyline(path,Color("071b3bc9"),line[3]+2,true)
   draw_polyline(path,ICE,line[3],true)
   if f<1.:draw_circle(path[-1],2.,ICE)
  for r in 12:
   draw_circle(origin,(r+1)*5,Color(ICE,.065*(1.-elapsed/BREAK_AT)))
 else:
  for shard in shards:draw_shard(shard)
 var flash=1.-smoothstep(0.,.112,absf(elapsed-BREAK_AT))
 if flash>0:draw_rect(Rect2(Vector2.ZERO,SIZE),Color(ICE,.31*flash))

func draw_shard(s):
 var t=maxf(0.,elapsed-BREAK_AT-s.delay)
 var age=t/s.life
 if age>=1.:return
 var alpha=1.-smoothstep(.56,1.,age)
 var rotation=Basis(s.axis,t*s.spin)
 var offset=s.velocity*t+Vector2(0,1320*t*t)
 var points=PackedVector2Array()
 for point in s.points:
  var local=point-s.center
  var p=rotation*Vector3(local.x,local.y,0)
  points.append(s.center+offset+Vector2(p.x,p.y)*(950./(950.-p.z-s.depth*t)))
 # Skip edge-on slivers to avoid degenerate triangles during a flip.
 if absf((points[1]-points[0]).cross(points[2]-points[0]))<1.:return
 var normal=rotation.z
 var light=pow(absf(normal.dot(Vector3(-.45,-.5,.74).normalized())),16)
 var tint=Color.WHITE.lerp(Color("719dce"),.56*(1.-absf(normal.z)))
 draw_polygon(points,PackedColorArray([Color(tint,alpha)]),s.uv,frame)
 if light>.025:draw_colored_polygon(points,Color(ICE,.77*light*alpha))
 points.append(points[0])
 draw_polyline(points,Color(ICE,alpha*(.38+.5*light)),1.1,true)

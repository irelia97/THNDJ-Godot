extends Node2D

# Use the two costumes in watch.png. The original event still owns the page,
# direction and visibility. Both performers share one continuous clock.
var atlas
var time=0.
var alternate=false
var panel
var shadows=[]
var clack=AudioStreamPlayer.new()
var contacts=0
var touching=false
const BEAT=1.6
const INK=Color("422017")

func attach(node,source):
 clack.stream=AudioStreamWAV.load_from_file("res://assets/dojo_clack.wav")
 node.add_child(clack)
 atlas=ImageTexture.create_from_image(source)
 var view=SubViewport.new()
 view.size=Vector2i(960,480)
 view.disable_3d=true
 view.transparent_bg=true
 view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
 node.add_child(view)
 view.add_child(self)
 scale=Vector2(2,2)
 panel=Sprite3D.new()
 panel.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 panel.texture=view.get_texture()
 panel.pixel_size=.0045
 panel.position.y=1.48
 panel.alpha_cut=SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
 panel.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
 node.add_child(panel)
 for side in [-1,1]:
  var shade=node.get_child(0).duplicate()
  shade.show()
  shade.pixel_size=.013
  shade.position.z=.04
  node.add_child(shade)
  shadows.append(shade)

func update_pair(g,node,dt):
 node.get_child(0).hide()
 node.get_child(1).hide()
 alternate=node.get_child(1).frame>=12
 time+=dt
 # Only trigger on the leading edge of an overlap, even at high frame rates.
 var left=blade(0)
 var right=blade(1)
 var meet=Geometry2D.segment_intersects_segment(left[0],left[1],right[0],right[1])
 if meet!=null and not touching:
  contacts+=1
  var distance=node.position.distance_to(g.player.position)
  if not g.muted and distance<9. and node.is_visible_in_tree():
   clack.volume_db=-4.-distance*2.
   clack.pitch_scale=1.04 if contacts%2 else .96
   clack.play()
 touching=meet!=null
 for i in 2:
  shadows[i].position.x=(1 if i else -1)*(.009*(108-pose(i).x))
 queue_redraw()

func pose(i):
 var t=fposmod(time+BEAT*i,2.*BEAT)
 var attack=smoothstep(.29,.60,t)*(1.-smoothstep(.63,1.04,t))
 var block=smoothstep(1.83,2.10,t)*(1.-smoothstep(2.32,2.76,t))
 var lift=smoothstep(.02,.30,t)*(1.-smoothstep(.30,.56,t))
 var breath=sin(t*TAU/BEAT)
 return Vector3(26*attack-5*block+2*breath,5*attack-4*lift+breath*2,-.98-.47*lift+.61*attack+.12*block+.045*breath)

func torso(i,motion):
 var side=1 if i==0 else -1
 var base=Transform2D(Vector2(side,0),Vector2(0,1),Vector2(240-side*(108-motion.x),216))
 return base*Transform2D(-motion.x*.002,Vector2.ZERO).scaled_local(Vector2(1,1-motion.y/180.))

func grip(motion):
 return Vector2(33+motion.x*.24,-61+motion.z*12)

func blade(i):
 var m=pose(i)
 var tr=torso(i,m)*Transform2D(m.z,grip(m))
 return [tr*Vector2(14,0),tr*Vector2(108,-6)]

func shape(points,color):
 var p=PackedVector2Array()
 for j in range(0,points.size(),2):p.append(Vector2(points[j],points[j+1]))
 draw_colored_polygon(p,Color(color))

func _draw():
 for i in 2:
  var motion=pose(i)
  var sign_x=1 if i==0 else -1
  var body=torso(i,motion)
  draw_set_transform_matrix(body)
  var outline=PackedVector2Array([Vector2(-78,-199),Vector2(48,-199),Vector2(48,-118),Vector2(27,-118),Vector2(18,-91),Vector2(15,-74),Vector2(17,-54),Vector2(36,-39),Vector2(36,5),Vector2(-78,5)])
  var uv=PackedVector2Array()
  for p in outline:
   uv.append((Vector2(75+(80 if i==0 else 195)+sign_x*p.x,400+192+p.y+(314 if alternate else 0)))/atlas.get_size())
  draw_polygon(outline,PackedColorArray([Color.WHITE]),uv,atlas)
  var hand=grip(motion)
  var prop=body*Transform2D(motion.z,hand)
  draw_set_transform_matrix(prop)
  shape([-22,-5,70,-6,99,-10,111,-10,104,-1,77,4,12,6,-22,5],"371812")
  shape([10,-3,70,-4,106,-8,101,-3,75,2,10,4],"c27a36")
  shape([14,-3,72,-4,106,-8,100,-5,75,-2,14,0],"ffde93")
  shape([-20,-3,11,-3,11,3,-20,3],"854630")
  draw_line(Vector2(12,-12),Vector2(12,12),INK,6,true)
  draw_line(Vector2(12,-10),Vector2(12,10),Color("d59853"),2,true)
  draw_set_transform_matrix(body)
  var shoulder=Vector2(-4,-83)
  var cuff=hand-Vector2(6,0)
  draw_line(shoulder,cuff,INK,23,true)
  draw_line(shoulder,cuff,Color("d5c6b9"),19,true)
  draw_line(shoulder+Vector2(0,-2),cuff+Vector2(0,-3),Color("fff7ed"),11,true)
  draw_circle(hand,8,INK)
  draw_circle(hand,5.6,Color("f4bc91"))
  draw_circle(hand-Vector2(1,2),3.6,Color("ffe2bf"))

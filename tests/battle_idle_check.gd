extends SceneTree
const Idle=preload("res://scripts/battle_idle.gd")
func _initialize():
 var rig=Idle.new()
 for id in range(1,6):
  var sole=Vector2(.42 if id in [2,4] else .6,.98)
  var left=100.
  var right=-100.
  var min_area=1.
  var worst=0.
  for tick in 96:
   var phase=TAU*tick/96.
   var step=rig.motion(id,Vector2(.41,.33),phase)
   left=minf(step.x,left)
   right=maxf(step.x,right)
   worst=maxf(worst,rig.motion(id,sole,phase).length())
   var points=PackedVector2Array()
   for p in rig.uv:points.append(p+rig.motion(id,p,phase))
   for k in range(0,rig.indices.size(),3):
    var a=points[rig.indices[k]]
    var b=points[rig.indices[k+1]]
    var c=points[rig.indices[k+2]]
    min_area=minf(min_area,(c-a).cross(b-a)*rig.GRID.x*rig.GRID.y)
  print(id," movement ",right-left," sole ",worst," area ",min_area)
  assert(min_area>.02 and right-left>.01 and worst<.0001)
  assert(rig.frame(id,.12)[0]==rig.frame(id,rig.PERIOD[id]+.12)[0])
 print("Idle checks OK")
 quit()

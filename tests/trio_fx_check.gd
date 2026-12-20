extends SceneTree
func _initialize():
 var fx=preload("res://scripts/trio_fx.gd").new()
 var f={"id":39,"actor":{"actor":true},"contacts":[[0]],"hits":[45,51,57,63,69,75,81,87],"start":0,"end":110}
 assert(fx.lift(f,0,44.)==0.)
 assert(fx.lift(f,0,57.)>80.)
 assert(fx.lift(f,0,106.)==0.)
 assert(fx.lift(f,1,57.)==0.)
 f.contacts=[[]]
 assert(fx.lift(f,0,57.)==0.)
 f.id=311
 f.actor.actor=false
 f.contacts=[[],[0],[],[0],[0],[],[],[0]]
 assert(fx.lift(f,0,50.)==0. and fx.lift(f,0,60.)>80.)
 assert(fx.lift(f,0,105.)==0.)
 var db=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat.json"))
 var hits=db.skills["15"].hits
 assert(hits.size()==5 and hits.size()==fx.GEMS.size())
 for i in hits.size():
  assert(hits[i][1]==8 and (i==0 or hits[i][0]>hits[i-1][0]))
 var drawings=preload("res://scripts/action_frames.gd").new()
 for id in [3,4,5]:
  for k in range(25)+range(50,54):
   var s=drawings.frame(id,k,110.)
   assert(Rect2(Vector2.ZERO,s[0].get_size()).encloses(s[4]))
   assert(s[2]>0 and s[2]<1 and s[1].y>25.)
   assert(is_equal_approx(drawings.frame(id,k,110.,true)[2]+s[2],1.))
 var phoenix=preload("res://scripts/phoenix.gd").new()
 for goal in [Vector2(197,242),Vector2(170,468),Vector2(470,361)]:
  var origin=Vector2(627,93)
  var radius=Vector2(116,53)
  assert(phoenix.flight(origin,goal,radius,0.).is_equal_approx(origin))
  var rear=phoenix.flight(origin,goal,radius,20.)
  assert(rear.is_equal_approx(phoenix.flight(origin,goal,radius,64.)))
  assert(phoenix.flight(origin,goal,radius,31.).x<goal.x)
  assert(phoenix.flight(origin,goal,radius,42.).y>goal.y)
  assert(phoenix.flight(origin,goal,radius,53.).x>goal.x)
  assert(phoenix.flight(origin,goal,radius,80.).y<rear.y)
  for tick in range(80,92):
   assert(phoenix.flight(origin,goal,radius,tick+1).y>phoenix.flight(origin,goal,radius,tick).y)
  assert(phoenix.flight(origin,goal,radius,phoenix.TRAVEL).is_equal_approx(goal))
 for first in [176.,177.]:
  var drop=phoenix.dive_tick(first)
  for tick in range(60,int(drop)+1):assert(phoenix.altitude(tick,first)==1.)
  assert(phoenix.altitude(drop,first)==1. and phoenix.altitude(drop+1.,first)<1.)
  assert(phoenix.altitude(first+13.,first)==0.)
 var beats=[51,57,63,69,75,81,87,93,99]
 for i in beats.size():
  assert(fx.satellite_pose(beats,beats[i]-fx.TRAVEL)==(6 if i%2==0 else 20))
  var follow=fx.satellite_pose(beats,beats[i]-fx.TRAVEL+2.)
  assert(follow==(drawings.SETTLE if i%2==0 else drawings.RELEASE))
 for flip in [false,true]:
  for index in [1,2,3,17,18]:
   var sample=drawings.frame(5,index,108.,flip)
   assert(sample[3]==flip and sample[0]==drawings.Q.blade(1 if index in [1,17] else (2 if index in [2,18] else 3),108.,flip)[0])
   var slot=Sprite2D.new()
   drawings.slot(slot,5,index,Vector2.ZERO,108.,flip)
   assert(slot.flip_h==sample[3])
   slot.free()
 var opponents=preload("res://scripts/dojo_opponents.gd").new()
 for unit in db.groups["16"]+db.groups["27"]+db.groups["2"]:
  if not opponents.handles(unit):continue
  for i in 12:
   var pose=opponents.sample(unit,i,108.)
   assert(pose[0]!=null and pose[2]>0. and pose[2]<1.)
   var reverse=opponents.sample(unit,i,108.,true)
   assert(is_equal_approx(pose[2]+reverse[2],1.))
 assert(opponents.tile(22,0)!=opponents.tile(22,3))
 assert(opponents.tile(10,0)!=opponents.tile(11,0))
 var master=preload("res://scripts/director_fx.gd").new()
 for i in master.CELLS.size():
  var cell=master.CELLS[i]
  assert(Rect2(Vector2.ZERO,master.sheet_for(i).get_size()).encloses(cell[0]))
  assert(cell[0].has_point(cell[1]) and cell[0].has_point(cell[2]))
  var pose=master.sample(i,108.)
  assert(pose[2]>0. and pose[2]<1.)
  if i!=8:assert(absf(cell[1].y-cell[0].end.y)<=7.)
 var guard=preload("res://scripts/trio_guard.gd").new()
 for id in [1,2,3,4,5]:
  var poses={}
  for phase in 3:
   var s=guard.Sprites.hit(id,phase,108.,false)
   poses[s[0]]=true
   if phase==2:assert(s[1].x>s[1].y)
  assert(poses.size()==3)
  for tick in 120:
   var mesh=guard.frame(id,tick/60.)[0].surface_get_arrays(0)
   for k in guard.uv.size():
    var uv=guard.uv[k]
    if uv.y==1. and absf(uv.x-(.44 if id in [2,4] else .6))<.025:
     assert(mesh[Mesh.ARRAY_VERTEX][k].distance_to(uv)<.0001)
 print("Trio guard contact and aerial cues OK")
 quit()


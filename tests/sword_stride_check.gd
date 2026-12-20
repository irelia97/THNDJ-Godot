extends SceneTree

func _initialize():
 var rig=preload("res://scripts/sword_stride.gd").new()
 var a=Vector2(851,566)
 var b=Vector2(433,431)
 var size=124.2144
 var checks=0
 for back in [false,true]:
  var start=b if back else a
  var finish=a if back else b
  var before=checks
  var prev=[]
  for i in 1001:
   var state=rig.gait(start,finish,size,i*.001,back)
   if i==0 or i==1000:
    assert(state[0].is_equal_approx(start if i==0 else finish))
    assert(state[1].is_equal_approx(rig.HIP))
    assert(state[2][0][0].is_equal_approx(Vector2(377,481)))
    assert(state[2][1][0].is_equal_approx(Vector2(461,481)))
   for j in 2:
    var boot=state[2][j]
    if i>0:
     var prior=prev[2][j]
     assert(boot[0].distance_to(prior[0])<8.)
     if state[5]==1. and prev[5]==1. and boot[1]<.00001 and prior[1]<.00001:
      var drift=state[0]-prev[0]+(boot[0]-prior[0])*(size*.94/346.)
      assert(drift.length()<.001)
      checks+=1
   prev=state
  print(back," support ",checks-before)
  assert(checks>before)
 print("stride OK, stationary foot samples ",checks)
 quit()

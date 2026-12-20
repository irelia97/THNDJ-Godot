extends SceneTree
func _initialize():
 var b=preload("res://scripts/battle.gd").new()
 b.tracks=[{"at":0,"end_tick":40},{"title":[40,80,"A",true]},{"at":60,"end_tick":80},{"title":[80,120,"B",false]},{"at":120,"end_tick":160}]
 for fps in [12,24,40,60,144]:
  for speed in [1.,2.,3.,4.]:
   b.elapsed=0.
   for j in range(1,ceili(5.*fps/speed)+1):
    var dt=speed/fps
    b.elapsed+=b.presentation_delta(dt)
    var wall=j*dt
    var expected=wall if wall<=1. else (1.+(wall-1.)/1.5 if wall<=4. else wall-1.)
    assert(absf(b.elapsed-expected)<.00001)
 b.elapsed=0.
 assert(is_equal_approx(b.presentation_delta(5.),4.))
 b.tracks.clear()
 assert(is_equal_approx(b.presentation_delta(1.),1.))
 print("Pacing OK: normal, chained, multitrack and exit at 12..144 FPS and 1..4x")
 quit()

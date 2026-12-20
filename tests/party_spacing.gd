extends "res://tests/ring_check.gd"
func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://spacing_"+str(Time.get_ticks_usec())
 root.add_child(g)
 b=g.combat
 g.muted=true
 g.set_process(false)
 g.title.hide()
 setup(15,13)
 g.town.place(2,18,40,8)
 g.mode="field"
 var w=int(g.m.w)
 assert(g.party.size()==3)
 var crossed=false
 for step in [-w,-w,-w,-w,-w,-w,w,w,w,w,w,w,1,1,1,1,1,-1,-1,-1]:
  g.train.step(g,g.cell+step,[w,-1,1,-w].find(step),0,true)
  for tick in 12:
   g.train.tick(g,1./60)
   for i in g.party.size():
    if not g.party[i].visible:continue
    for j in i:
     if g.party[j].visible and g.party[i].position.distance_to(g.party[j].position)<.4:
      assert(absf(g.party[i].get_child(1).offset.x)>0.)
      crossed=true
   if step==w or step==-1:
    assert(g.party.all(func(unit):return unit.visible))
  if g.cell==34*w+18:
   var rows=JSON.parse_string(JSON.stringify(g.train.trail))
   g.train.restore(g,rows)
   for i in 3:
    assert(g.party[i].visible and g.party[i].position.is_equal_approx(g.at(g.cell+i*2*w)))
  if g.cell==40*w+18 and step==w:
   for i in 3:
    assert(g.party[i].visible and g.party[i].position.is_equal_approx(g.at(g.cell-i*2*w)))
 assert(crossed)
 g.train.reset(g)
 g.train.step(g,g.cell+1,2)
 g.train.tick(g,.2)
 assert(g.train.trail[1][0]==g.cell-1)
 print("Spacing, reversal, turn, restored trail and scripted step OK")
 g.queue_free()
 await create_timer(.4).timeout
 quit()

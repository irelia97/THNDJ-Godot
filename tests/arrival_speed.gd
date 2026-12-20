extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://landing_%d.json"%Time.get_ticks_usec()
 root.add_child(g)
 g.set_process(false)
 g.set_process_unhandled_input(false)
 g.muted=true
 g.title.hide()
 b=g.combat
 for fps in [60,24,12]:
  for speed in [4,1,2,3]:
   setup(31,9)
   g.town.place(11,16,37,6)
   g.mode="field"
   g.speeds[0]=speed
   g.apply_speed()
   g.controls.active["test"]="right"
   var steps=[]
   for frame in range(fps*3):
    g._process(speed/float(fps))
    var pos=[int(g.cell)%35,int(g.cell)/35,g.mode]
    if steps.is_empty() or steps.back()!=pos:steps.append(pos)
    if g.mode not in ["field","crossing"] or g.cell%35>19:break
   g.controls.clear()
   print("Rescue ",speed,"x @",fps," ",steps)
   assert(g.cell==19+37*35 and g.mode not in ["field","crossing"])
   g.actions.finish()

 for tile in [Vector2i(18,35),Vector2i(18,36),Vector2i(20,37)]:
  setup(31,9)
  g.town.place(11,tile.x,tile.y,6)
  g.mode="field"
  g.controls.active["test"]="right"
  for frame in 30:
   g._process(4./60.)
   if g.mode!="field":break
  g.controls.clear()
  assert(g.mode=="talk" and g.cell==19+37*35 and g.ix==1)
  g.actions.finish()
 print("Alternate paths and skipped landing recovery OK")
 setup(31,9)
 g.town.place(11,16,37,6)
 g.mode="field"
 g.town.guide()
 for frame in 60:
  g._process(4./60.)
  if g.mode!="field":break
 assert(g.mode=="talk" and g.ix==1 and g.cell==19+37*35)
 g.actions.finish()
 setup(11,10)
 g.town.place(11,20,37,6)
 g.mode="field"
 g._process(4./60.)
 assert(g.mode=="field" and g.stage==11)
 print("Guided landing and completed rescue OK")
 Engine.time_scale=1.
 print("Landing speed OK")
 g.queue_free()
 await create_timer(.5).timeout
 quit()

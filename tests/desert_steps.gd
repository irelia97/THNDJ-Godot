extends "res://tests/ring_check.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://desert-steps-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 b=g.combat
 g.title.hide()
 setup(3,4)
 g.mode="field"
 for page in ["010/11/3","019/10/2"]:
  g.enter(g.route.find_custom(func(r):return r[5]==page),true)
  if page=="010/11/3":
   g.cues(0)
   assert(is_equal_approx(g.music.pitch_scale,.9))
  else:
   g.cues(72)
   assert(is_equal_approx(g.bg.pitch_scale,1.1) and is_equal_approx(g.ambient_gain,.8))
 for mid in [67,68,71]:
  setup(3,35)
  g.mode="field"
  g.town.place(mid,13,100,8)
  assert(b.state.desert_steps>0 and b.state.desert_steps<2*g.events.DESERT_STEPS[mid])
  b.state.desert_steps=2
  assert(not g.events.desert_step() and b.state.desert_steps==1)
  assert(g.events.desert_step())
  print(mid," ",g.mode," ",g.item)
  assert(g.mode in ["battle","lost"])
  var troop=b.state.troop
  assert(g.events.can_escape() and int(troop) in g.events.DESERT_TROOPS[mid])
  assert(g.save_game())
  g.restore()
  assert(g.mode in ["battle","lost"] and g.map_id==mid and g.item[3]==troop)
  g.events.outcome="escape"
  assert(g.events.finish() and g.mode=="field")
 print("Desert encounters OK")
 quit()

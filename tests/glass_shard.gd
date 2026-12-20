extends "res://tests/network_shop.gd"

func run():
 g=load("res://main.tscn").instantiate()
 g.SAVE="user://glass-%d.json"%OS.get_process_id()
 root.add_child(g)
 g.set_process(false)
 g.muted=true
 for trial in 3:
  var f=FileAccess.open(g.SAVE,FileAccess.WRITE)
  f.store_string(FileAccess.get_file_as_string("res://verification/saves/v2-interlude.json"))
  f.close()
  g.restore()
  var s=g.combat.state
  s.variables["25"]=26 if trial<2 else 33
  s.variables["42"]=6
  s.variables["53"]=2
  g.town.place(37,8,38,8)
  var cell=int(8+37*g.m.w)
  var hp=800 if trial==0 else 1500
  var actor=g.kit.actor(0)
  actor.hp=mini(hp,actor.maxhp)
  hp=actor.hp
  g.combat.remember_unit(actor)
  var ally=g.kit.actor(1).hp
  var owned=g.kit.count("玻璃的碎片")
  next()
  assert(g.route[g.stage][5]=="037/35/1",str([g.at(g.cell),g.mode,g.route[g.stage][5]]))
  until("pick",trial==2)
  assert(g.save_game())
  g.restore()
  assert(g.mode=="pick")
  g.sel=1 if trial==1 else 0
  next()
  until("field",trial==2)
  assert(g.save_game())
  g.restore()
  s=g.combat.state
  var bonus=0 if trial==1 else 1
  assert(s.variables["42"]==6+bonus and s.variables["53"]==2+bonus)
  assert(g.kit.count("玻璃的碎片")==owned+bonus)
  assert(g.kit.actor(0).hp==maxi(1,hp-1000*bonus))
  assert(g.kit.actor(1).hp==ally)
  assert(s.self_switches["037/35/A"]==1 and s.flags["3"]==1)
  assert(not g.second.interact(cell,true))
  print("Glass ",trial," hp ",hp," -> ",g.kit.actor(0).hp)
 print("Glass shard OK")
 quit()

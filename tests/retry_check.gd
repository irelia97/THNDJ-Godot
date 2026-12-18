extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var g=load("res://main.tscn").instantiate()
 g.SAVE="user://retry_test_"+str(Time.get_ticks_usec())
 var cfg=ConfigFile.new()
 cfg.set_value("platform","display",0)
 assert(cfg.save(g.SAVE+".device")==OK)
 root.add_child(g)
 DirAccess.remove_absolute(g.SAVE+".device")
 g.muted=true
 g.set_process(false)
 g.set_process_unhandled_input(false)
 var b=g.combat
 b.reset()
 g.town.init_state()
 b.state.variables={"25":13,"41":0}
 g.enter(15)
 g.item=g.seq.filter(func(x):return x[0]=="fight")[0]
 g.ix=g.seq.find(g.item)+1
 b.state.vitals={"3":[0,0,{"1":0}],"4":[1,1,{}]}
 b.start()
 assert(b.state.foes[0].maxhp==120000 and b.state.team[0].hp==0)
 for pct in [85,70,55,55]:
  g.mode="lost"
  b.start()
  assert(b.state.foes[0].hp==1200*pct)
  assert(b.state.foes[0].limits[0]==1200*pct)
  for a in b.state.team:
   assert(a.hp>=a.maxhp*.75 and a.sp>=a.maxsp*.6 and not a.effects.has("1"))
  if pct==85:
   assert(g.save_game())
   g.restore()
   assert(b.state.retry_count==1 and b.state.foes[0].maxhp==102000)
 print("Retry limits and restore OK")
 b.start()
 assert(not b.state.has("retry_count") and b.state.foes[0].maxhp==120000)
 for troop in [1,2,16,27,28]:assert(not b.retry_support(troop))
 b.state.flags["711"]=1
 g.mode="lost"
 b.start()
 assert(b.state.foes[0].maxhp==120000 and b.state.team[0].hp==0)
 print("Hero and story exclusions OK")
 DirAccess.remove_absolute(g.SAVE)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 await create_timer(.45).timeout
 g.queue_free()
 await create_timer(.7).timeout
 quit()

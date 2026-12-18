extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.muted=true
 g.SAVE="user://p0_choices.json"
 var b=g.combat
 var completed=0
 var routes=[[0],[1,0],[1,1,0],[1,1,1]]
 for a in 3:
  for c in 2:
   for d in routes.size():
    b.reset()
    g.town.init_state()
    b.state.variables["25"]=0
    g.enter(0)
    for stage in 2:
     var choices=[a,c] if stage==0 else routes[d].duplicate()
     if stage==1:g.enter(1)
     g.advance(true)
     for n in 15:
      if g.mode=="battle":break
      if g.mode=="pick":
       assert(not choices.is_empty())
       g.sel=choices.pop_front()
       g.key(KEY_ENTER)
      elif g.mode=="reveal":g.key(KEY_X)
      else:g.advance(true)
     assert(choices.is_empty() and g.mode=="battle")
     if stage==0:
      assert(b.state.variables["41"]==[1,0,2][a]+c)
     else:
      assert(b.state.variables["41"]==[1,0,2][a]+c+[0,1,3,2][d])
      assert(b.state.gold==1500+[0,1000,5000,2000][d])
      assert(b.state.loot["看似无用的魔兽骨头"]==0)
     for n in 160:
      if g.mode!="battle":break
      if g.events.scene!="":
       if g.events.scene=="1-0" and g.events.db.dialogue["1-0"][g.events.line][0]=="pick":
        if completed%2:g.key(KEY_DOWN)
        g.key(KEY_ENTER)
       else:g.key(KEY_X)
      else:
       g.sel=0
       g.key(KEY_ENTER)
     assert(g.mode=="win" and g.events.outcome=="victory")
     assert(b.state.flags.get("26",0)==completed%2)
     g.key(KEY_ENTER)
     for n in 400:
      if g.stage!=stage:break
      g.key(KEY_ENTER)
     assert(g.stage==stage+1)
    for n in 400:
     if g.stage==41:break
     g.key(KEY_ESCAPE if g.mode=="task_intro" else KEY_ENTER)
    assert(g.stage==41 and b.state.variables["25"]==3)
    assert(b.state.loot["英雄之书"]==1 and b.state.bag[0]==3 and b.state.bag[1]==0)
    assert(b.state.gold==2000+[0,1000,5000,2000][d])
    completed+=1
 print("P0 choice routes OK ",completed)
 g.music.stop()
 g.bg.stop()
 g.title.sound.stop()
 g.intro.se.stop()
 await create_timer(.4).timeout
 g.queue_free()
 await process_frame
 quit()
